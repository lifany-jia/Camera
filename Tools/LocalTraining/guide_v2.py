"""GuideNet V2: deeper context and a hand-specific residual. Run from project root."""
import json
import sys
from pathlib import Path

import numpy as np
import torch
from PIL import Image, ImageOps, ImageDraw, ImageFilter
from torch import nn
from torch.nn import functional as F

from expand_guides import DEV, NEW, OLD, photo
from paired_guides import GuideNet, block, sample, metrics
from semantic_inputs import features, focused_patches, training_item


def join(a, b):
    up = F.interpolate(b, size=a.shape[-2:], mode="bilinear", align_corners=False)
    return torch.cat([up, a], dim=1)


class GuideV2(GuideNet):
    def __init__(self):
        super().__init__()
        self.detail[0] = nn.Conv2d(6, 12, 3, padding=1)
        self.deep = block(32, 48)
        self.coarse = block(48, 64)
        self.up = block(112, 48)
        self.residual = nn.Sequential(block(80, 32), nn.Conv2d(32, 32, 1))
        self.hand = nn.Sequential(block(36, 12), nn.Conv2d(12, 1, 1))
        for branch in (self.residual, self.hand):
            nn.init.zeros_(branch[-1].weight)
            nn.init.zeros_(branch[-1].bias)

    def forward(self, image):
        detail = self.detail(image[:, :6])
        middle = self.middle(F.avg_pool2d(detail, 2))
        context = self.context(F.avg_pool2d(middle, 2))
        deep = self.deep(F.avg_pool2d(context, 2))
        coarse = self.coarse(F.avg_pool2d(deep, 2))
        context = context + self.residual(join(context, self.up(join(deep, coarse))))
        decoded = self.decode(join(middle, context))
        full = join(detail, decoded)
        return self.stroke(full) + image[:, 6:7]*self.hand(full)


def add_region(root, name, x):
    size = tuple(x.shape[-2:][::-1])
    mask = Image.new("L", size)
    draw = ImageDraw.Draw(mask)
    for hand in json.loads((root/(name+".json")).read_text())["hands"]:
        points = np.array([v[:2] for v in hand.values() if v[2] >= .35])
        if len(points) < 6:
            continue
        xy = points*size
        radius = np.clip(np.ptp(xy, axis=0).max()*.45, 12, 60)
        for u, v in xy:
            draw.ellipse((u-radius, v-radius, u+radius, v+radius), fill=255)
    region = torch.from_numpy(np.array(mask.filter(ImageFilter.GaussianBlur(6)))).float()/255
    return torch.cat([x, region[None]])


def development(root, side):
    for path in [photo(n) for n in DEV] + sorted(Path("例子").glob("*.jpg")):
        if path.parent == Path("例子"):
            im = ImageOps.contain(ImageOps.exif_transpose(Image.open(path)).convert("RGB"), (side, side))
            mask = Image.open(root/(path.stem+"-person.png")).convert("L").resize(im.size)
            pair = torch.from_numpy(np.dstack((im, mask))).permute(2, 0, 1).float()/255, None
        else:
            pair = sample(path, root, side)
        x, y = features(root, path.stem, pair)
        yield path.stem, add_region(root, path.stem, x), y


@torch.no_grad()
def check(model, dev, out, step, original=None):
    for name, x, y in dev:
        h, w = x.shape[-2:]
        tensor = F.pad(x[None], (0, -w%16, 0, -h%16))
        logits = model(tensor)
        if original is not None:
            torch.testing.assert_close(logits, original(tensor[:, :6]))
        prob = logits[0, 0, :h, :w].sigmoid()
        np.save(out/f"{name}-{step}.npy", prob.numpy())
        if y is not None:
            print(step, name, metrics(prob, y[0]), flush=True)


def train(root, out):
    torch.set_num_threads(4)
    torch.manual_seed(290)
    rng = np.random.default_rng(290)
    out.mkdir(parents=True, exist_ok=True)
    old = GuideNet()
    old.detail[0] = nn.Conv2d(6, 12, 3, padding=1)
    old.load_state_dict(torch.load("样张/六通道续训/六通道-900.pt", weights_only=True, map_location="cpu"))
    model = GuideV2()
    model.load_state_dict(old.state_dict(), strict=False)
    print("parameters", sum(p.numel() for p in old.parameters()), sum(p.numel() for p in model.parameters()))
    dev = list(development(root, 768))
    check(model, dev, out, 0, old)
    data = []
    for side in (512, 768, 1024):
        for n in OLD + NEW:
            name = photo(n).stem
            x, y, ink, hands = training_item(root, name, sample(photo(n), root, side))
            data.append((add_region(root, name, x), y, ink, hands))
    opt = torch.optim.Adam(model.parameters(), lr=.00025)
    for step in range(1, 901):
        x, y = focused_patches(data, rng)
        logits = model(x)
        soft = torch.maximum(y, .38*F.max_pool2d(y, 3, 1, 1))
        weight = 1 + 1.5*x[:, 6:7]
        p = logits.sigmoid()
        dice = (2*(p*soft*weight).sum()+1)/(((p+soft)*weight).sum()+1)
        loss = F.binary_cross_entropy_with_logits(logits, soft, weight=weight,
                                                   pos_weight=torch.tensor(2.)) + 1-dice
        opt.zero_grad()
        loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 2.)
        opt.step()
        if step % 300 == 0:
            check(model, dev, out, step)
            torch.save(model.state_dict(), out/f"v2-{step}.pt")


if __name__ == "__main__":
    train(*map(Path, sys.argv[1:]))
