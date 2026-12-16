"""Mobile-sized dual-output U-Net. Only the train split supplies supervision."""
import argparse
import hashlib
import json
import time
from pathlib import Path

import numpy as np
import torch
from torch import nn
from torch.nn import functional as F
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt

from guide_v2 import join
from paired_guides import metrics
from round_train import WORK, ROOT, dev, train, item, manifest, device, save, predict

OUT = Path("样张/GuideNet-V3")
CACHE = WORK/"v3"
SEED = 31415
BATCH = 4
PATCH = 192
PERIOD = len(train)*4
SCALES = (448, 672, 896)


def stage(a, b):
    return nn.Sequential(nn.Conv2d(a, b, 3, padding=1, bias=False), nn.BatchNorm2d(b), nn.SiLU(),
                         nn.Conv2d(b, b, 3, padding=1, bias=False), nn.BatchNorm2d(b), nn.SiLU())


class GuideV3(nn.Module):
    def __init__(self):
        super().__init__()
        self.encoder = nn.ModuleList(stage(a, b) for a, b in
                                     [(8, 16), (16, 24), (24, 40), (40, 56), (56, 80)])
        self.decoder = nn.ModuleList(stage(a, b) for a, b in
                                     [(136, 56), (96, 40), (64, 24), (40, 16)])
        self.head = nn.Conv2d(16, 2, 1)

    def forward(self, x):
        skips = []
        x = self.encoder[0](x)
        for layer in self.encoder[1:]:
            skips.append(x)
            x = layer(F.avg_pool2d(x, 2))
        for layer, skip in zip(self.decoder, reversed(skips)):
            x = layer(join(skip, x))
        return self.head(x)


def hand_prior(name, size):
    """Soft local evidence only. Never render joint connections."""
    plane = np.zeros(size[::-1], np.float32)
    for hand in json.loads((ROOT/(name+".json")).read_text())["hands"]:
        xy = np.array([v[:2] for v in hand.values() if v[2] >= .32])
        if len(xy) < 6:
            continue
        xy *= size
        sigma = np.clip(np.ptp(xy, axis=0).max()*.105, 2, max(size)*.035)
        seeds = np.ones_like(plane, bool)
        u, v = np.rint(xy).astype(int).T
        seeds[v.clip(0, size[1]-1), u.clip(0, size[0]-1)] = False
        heat = np.exp(-.5*(distance_transform_edt(seeds)/sigma)**2)
        np.maximum(plane, heat, out=plane)
    return torch.from_numpy(plane)


def sample(r, side, tag="E"):
    name = r["id"]
    x, y, *rest = item(r, side)
    size = tuple(x.shape[-2:][::-1])
    heat = hand_prior(name, size)
    x[5] *= (1-2*heat).clamp_min(0)
    x = torch.cat([x, heat[None]])
    if r.get("split") != "train":
        return x, y
    # Read the original supervision again to avoid V2's unconditional face overwrite.
    ink = np.array(Image.open(WORK/(name+".png")).resize(size, Image.Resampling.LANCZOS))
    if name.startswith("IMG"):
        ink[:6] = ink[-6:] = ink[:, :6] = ink[:, -6:] = 0
    guide = np.maximum(ink.astype(np.float32)/255, .85*x[5].numpy())
    narrow = gaussian_filter(guide, .65)
    d = distance_transform_edt(guide < .22)
    broad = np.exp(-.5*(d/3.5)**2).astype(np.float32)
    if tag in ("F", "G"):
        # Give displaced thin labels a soft shoulder. The second output is unchanged.
        shoulder = np.exp(-.5*(d/1.15)**2).astype(np.float32)
        narrow = .35*narrow + .65*shoulder
    target = torch.from_numpy(np.stack([narrow, broad]))
    return x, target, np.argwhere(guide > .2), rest[-1]


def batch(data, rng):
    samples = []
    for _ in range(BATCH):
        x, y, points, hands = data[rng.integers(len(data))]
        h, w = x.shape[-2:]
        choice = rng.random()
        if hands and choice < .34:
            u, v = hands[rng.integers(len(hands))]
            i, j = int(v*h), int(u*w)
        elif choice < .89 and len(points):
            i, j = points[rng.integers(len(points))]
        else:
            i, j = rng.integers(h), rng.integers(w)
        i = int(np.clip(i-rng.integers(40, PATCH-40), 0, h-PATCH))
        j = int(np.clip(j-rng.integers(40, PATCH-40), 0, w-PATCH))
        crops = [t[:, i:i+PATCH, j:j+PATCH] for t in (x, y)]
        if rng.random() < .5:
            crops = [a.flip(-1) for a in crops]
        samples.append(crops)
    x, y = [torch.stack(parts) for parts in zip(*samples)]
    rgb = x[:, :3]
    rgb.mul_(rng.uniform(.75, 1.25)).add_(rng.uniform(-.09, .09)).clamp_(0, 1)
    return x.to(device), y.to(device)


def objective(logits, y, x):
    p = logits.sigmoid()
    weight = 1+1.5*x[:, 6:7]
    bce = F.binary_cross_entropy_with_logits(logits, y, reduction="none")
    axes = (0, 2, 3)
    dice = (2*(p*y*weight).sum(axes)+1)/(((p+y)*weight).sum(axes)+1)
    loss = (bce*weight*(1+2*y)).mean(axes)+1-dice
    return loss[0]+.45*loss[1]


def evaluate(model, validation):
    model.eval()
    scores = {n: metrics(predict(model, x), y[0]) for n, (x, y) in validation.items()}
    return dict(mean=round(float(np.mean([s["f1"] for s in scores.values()])), 5), images=scores)


def texture_batch(x, rng):
    # Simulate fabric patterns without changing geometry or drawing over hands.
    person = x[:, 3:4]
    x[:, 4:5] = torch.maximum(x[:, 4:5], person*((person-.55)/.35).clamp(0, 1))
    if rng.random() < .55:
        y, u = np.mgrid[:PATCH, :PATCH].astype(np.float32)
        freq = rng.uniform(.2, .95)
        theta = rng.uniform(0, np.pi)
        a, b = freq*np.cos(theta), freq*np.sin(theta)
        pattern = np.tanh(3*np.sin(a*y+b*u)*np.sin(b*y-a*u))
        noise = torch.from_numpy(pattern.astype(np.float32)).to(x.device)
        x[:, :3] = (x[:, :3]+rng.uniform(.05, .21)*noise*person*(1-x[:, 6:7])).clamp(0, 1)


def run(tag):
    OUT.mkdir(exist_ok=True)
    CACHE.mkdir(exist_ok=True, parents=True)
    torch.manual_seed(SEED)
    rng = np.random.default_rng(SEED)
    model = GuideV3().to(device)
    lr = .0015
    periods = 12
    if tag == "G":
        model.load_state_dict(torch.load(OUT/"F-1848.pt", map_location="cpu", weights_only=True))
        lr, periods = .00018, 6
    config = dict(tag=tag, manifest=hashlib.sha256(manifest.read_bytes()).hexdigest(),
                  seed=SEED, params=sum(p.numel() for p in model.parameters()), device=device,
                  lr=lr, scales=list(SCALES), patch=PATCH, batch=BATCH, period=PERIOD, periods=periods)
    print(config, flush=True)
    opt = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=.005)
    path = CACHE/(tag+".pt")
    log = []
    if path.exists():
        state = torch.load(path, map_location="cpu", weights_only=True)
        if config != state["config"]:
            raise ValueError("Incompatible checkpoint")
        model.load_state_dict(state["weights"])
        opt.load_state_dict(state["optimizer"])
        rng.bit_generator.state = state["rng"]
        log = state["log"]
    if len(log) < periods:
        validation = {r["id"]: sample(r, 768) for r in dev}
        data = [sample(r, side, tag) for side in SCALES for r in train]
        assert min(min(a.shape[-2:]) for a, *_ in data) >= PATCH
    start = time.monotonic()-(log[-1]["seconds"] if log else 0)
    for epoch in range(len(log), periods):
        model.train()
        loss_sum = 0
        for group in opt.param_groups:
            group["lr"] = lr*(.1+.9*np.cos(epoch*np.pi/(2*periods))**2).item()
        for _ in range(PERIOD):
            x, y = batch(data, rng)
            if tag == "G":
                texture_batch(x, rng)
            loss = objective(model(x), y, x)
            opt.zero_grad(set_to_none=True)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 2.)
            opt.step()
            loss_sum = loss_sum+loss.detach()
        step = (epoch+1)*PERIOD
        entry = dict(step=step, loss=round(loss_sum.item()/PERIOD, 6), **evaluate(model, validation))
        entry["seconds"] = round(time.monotonic()-start, 2)
        log.append(entry)
        print(step, entry["loss"], entry["mean"], entry["seconds"], flush=True)
        save(model.state_dict(), CACHE/f"{tag}-{step}.pt")
        save(dict(config=config, log=log, weights=model.state_dict(), optimizer=opt.state_dict(),
                  rng=rng.bit_generator.state), path)
    best = max(log, key=lambda e: e["mean"])["step"]
    weights = torch.load(CACHE/f"{tag}-{best}.pt", map_location="cpu", weights_only=True)
    save(weights, OUT/f"{tag}-{best}.pt")
    (OUT/(tag+".json")).write_text(json.dumps(dict(config=config, log=log, best=best), indent=2)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("tag", choices=["E", "F", "G"])
    run(parser.parse_args().tag)
