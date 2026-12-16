"""Expanded GuideV2 comparison. Run from repository root after round_data and Vision."""
import hashlib
import json
import time

import numpy as np
import torch
from torch.nn import functional as F
from PIL import Image, ImageOps

from round_data import WORK, ROOT, OUT, TEST, DEV, SKIP, read
from guide_v2 import GuideV2, add_region
from semantic_inputs import features, focused_patches
from paired_guides import metrics

manifest = OUT/"manifest.json"
rows = json.loads(manifest.read_text())
train = [r for r in rows if r["split"] == "train"]
dev = [r for r in rows if r["split"] == "dev"]
assert {r["id"] for r in dev} == DEV
assert len(train) == 42 and not ({r["id"] for r in train} & (DEV | TEST | SKIP.keys()))
torch.set_num_threads(4)
device = "mps" if torch.backends.mps.is_available() else "cpu"
base = "样张/GuideNet-V2/v2-300.pt"


def item(r, side):
    name = r["id"]
    assert name not in TEST and name not in SKIP
    src = ImageOps.contain(read(r["photo"]).convert("RGB"), (side, side))
    mask = Image.open(ROOT/(name+"-person.png")).convert("L").resize(src.size)
    x = torch.from_numpy(np.dstack([src, mask])).permute(2, 0, 1).float()/255
    x, _ = features(ROOT, name, (x, None))
    x = add_region(ROOT, name, x)
    if "split" not in r:
        return x, None
    y = np.array(Image.open(WORK/(name+".png")).resize(src.size, Image.Resampling.LANCZOS))
    if name.startswith("IMG"):
        y[:6] = y[-6:] = y[:, :6] = y[:, -6:] = 0
    y = torch.from_numpy(y)[None].float()/255
    if r["split"] == "dev":
        return x, y
    hands = json.loads((ROOT/(name+".json")).read_text())["hands"]
    points = [v[:2] for hand in hands if len(hand) >= 10 for v in hand.values() if v[2] >= .35]
    y = torch.maximum(y, .85*x[5:6])
    return x, y, torch.nonzero(y[0] > .15).numpy(), points


@torch.no_grad()
def predict(model, x):
    h, w = x.shape[-2:]
    z = F.pad(x[None], (0, -w % 16, 0, -h % 16))
    return model(z.to(next(model.parameters()).device))[0, 0, :h, :w].sigmoid().cpu()


def evaluate(model, val):
    scores = {name: metrics(predict(model, x), y[0]) for name, (x, y) in val.items()}
    return dict(mean=round(float(np.mean([v["f1"] for v in scores.values()])), 5), images=scores)


def save(obj, path):
    temp = path.with_suffix(".part")
    torch.save(obj, temp)
    temp.replace(path)


def run(tag, data, val):
    torch.manual_seed(1214)
    rng = np.random.default_rng(1214)
    model = GuideV2()
    if tag != "C":
        model.load_state_dict(torch.load(base, map_location="cpu", weights_only=True))
    model.to(device)
    lr = .0002 if tag != "C" else .0015
    opt = torch.optim.Adam(model.parameters(), lr=lr)
    interval = len(train)*6
    steps = interval*(6 if tag != "C" else 10)
    config = dict(tag=tag, sha=hashlib.sha256(manifest.read_bytes()).hexdigest(),
                  steps=steps, lr=lr, params=sum(p.numel() for p in model.parameters()), device=device)
    path = WORK/(tag+".pt")
    log = []
    if path.exists():
        state = torch.load(path, weights_only=True, map_location="cpu")
        assert state["config"] == config
        model.load_state_dict(state["weights"])
        opt.load_state_dict(state["opt"])
        rng.bit_generator.state = state["rng"]
        log = state["log"]
    start = time.monotonic()-(log[-1]["seconds"] if log else 0)
    loss_sum = 0
    for step in range(len(log)*interval+1, steps+1):
        x, y = focused_patches(data, rng)
        if tag == "D":
            x[:, :3] = (x[:, :3]*rng.uniform(.8, 1.2)+rng.uniform(-.08, .08)).clamp(0, 1)
        x, y = x.to(device), y.to(device)
        for group in opt.param_groups:
            group["lr"] = lr*(.25 if step > steps*.75 else 1)
        logits = model(x)
        soft = torch.maximum(y, .38*F.max_pool2d(y, 3, 1, 1))
        weight = 1+1.5*x[:, 6:7]
        p = logits.sigmoid()
        dice = (2*(p*soft*weight).sum()+1)/(((p+soft)*weight).sum()+1)
        loss = F.binary_cross_entropy_with_logits(logits, soft, weight=weight,
                                                  pos_weight=x.new_tensor(2.))+1-dice
        if tag == "D":
            # Reward coverage near each annotated stroke without forcing wide plateaus.
            near = F.max_pool2d(p, 5, 1, 2)
            loss = loss+.35*((1-near)*y*weight).sum()/(y*weight).sum().clamp_min(1)
        opt.zero_grad()
        loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 2.)
        opt.step()
        loss_sum = loss_sum+loss.detach()
        if step % interval == 0:
            entry = dict(step=step, loss=round(loss_sum.item()/interval, 6), **evaluate(model, val))
            entry["seconds"] = round(time.monotonic()-start, 2)
            print(tag, step, entry["loss"], entry["mean"], entry["seconds"], flush=True)
            loss_sum = 0
            save(model.state_dict(), WORK/f"{tag}-{step}.pt")
            log.append(entry)
            save(dict(config=config, weights=model.state_dict(), opt=opt.state_dict(),
                      rng=rng.bit_generator.state, log=log), path)
    best = max(log, key=lambda a: a["mean"])["step"]
    (OUT/(tag+".json")).write_text(json.dumps(dict(config=config, log=log, best=best), indent=2)+"\n")


if __name__ == "__main__":
    import sys
    print(device)
    val = {r["id"]: item(r, 768) for r in dev}
    model = GuideV2()
    model.load_state_dict(torch.load(base, weights_only=True, map_location="cpu"))
    result = evaluate(model.to(device), val)
    print(result)
    (OUT/"A.json").write_text(json.dumps(result, indent=2)+"\n")
    data = [item(r, side) for side in (512, 768, 1024) for r in train]
    for tag in sys.argv[1:]:
        run(tag, data, val)
