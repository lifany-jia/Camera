"""Fine-tune the original GuideNet on an explicit allowlist. Pass mask and output directories."""
import sys
from pathlib import Path

import numpy as np
import torch
from PIL import Image, ImageOps
from torch.nn import functional as F

from paired_guides import GuideNet, sample, patches, metrics

OLD = (6286, 6287, 6288, 6291)
NEW = (6329, 6332, 6333, 6335, 6338)
DEV = (6285, 6290)


def photo(n):
    folder = Path("例子") / ("pose-guides" if n < 6300 else "PoseGuides-10")
    path, = folder.glob(f"IMG_{n}.[jJ][pP][gG]")
    return path


@torch.no_grad()
def evaluate(model, data, out, step):
    for name, (x, target) in data.items():
        h, w = x.shape[-2:]
        pred = model(F.pad(x[None], (0, 512-w, 0, 512-h)))[0, 0, :h, :w].sigmoid()
        np.save(out/f"{name}-{step}.npy", pred.numpy())
        if target is not None:
            print(step, name, metrics(pred, target[0]), flush=True)


def validation(masks):
    dev = {photo(n).stem: sample(photo(n), masks) for n in DEV}
    for p in sorted(Path("例子").glob("*.jpg")):
        im = ImageOps.contain(ImageOps.exif_transpose(Image.open(p)).convert("RGB"), (512, 512))
        mask = Image.open(masks/(p.stem+"-person.png")).convert("L").resize(im.size)
        dev[p.stem] = torch.from_numpy(np.dstack((im, mask))).permute(2, 0, 1).float()/255, None
    return dev


def main(masks, out):
    out.mkdir(exist_ok=True, parents=True)
    torch.set_num_threads(4)
    torch.manual_seed(72)
    rng = np.random.default_rng(72)
    train = [sample(photo(n), masks) for n in OLD + NEW]
    dev = validation(masks)
    model = GuideNet()
    model.load_state_dict(torch.load("样张/六组配对试训/本地试训.pt", map_location="cpu", weights_only=True))
    evaluate(model, dev, out, 0)
    opt = torch.optim.Adam(model.parameters(), lr=.0003)
    for step in range(1, 601):
        x, y = patches(train, rng)
        logits = model(x)
        soft = torch.maximum(y, .55*F.max_pool2d(y, 3, 1, 1))
        prob = logits.sigmoid()
        dice = (2*(prob*soft).sum()+1)/(prob.sum()+soft.sum()+1)
        loss = F.binary_cross_entropy_with_logits(logits, soft, pos_weight=torch.tensor(2.)) + 1-dice
        opt.zero_grad()
        loss.backward()
        opt.step()
        if step in (150, 300, 600):
            evaluate(model, dev, out, step)
            torch.save(model.state_dict(), out/f"guide-{step}.pt")


if __name__ == "__main__":
    main(*map(Path, sys.argv[1:]))
