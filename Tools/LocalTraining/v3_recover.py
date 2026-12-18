"""V3 calibration and foreground repair. Compare identical weights across input variants."""
import json

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, maximum_filter, label
import torch

from guide_v3 import GuideV3, sample, OUT, CACHE, dev, predict, save
from round_preview import board, centers
from hand_study import resize, regions, local_f1
from paired_guides import metrics
from round_field import stats
from v3_preview import sources, load, EXTRA, protected, PREV


def repair(x):
    z = x.clone()
    strength = ((z[3]-.55)/.35).clamp(0, 1)
    z[4] = torch.maximum(z[4], z[3]*strength)
    return z


def paint(p, size):
    sm = blur(p, .74)
    peak = blur(maximum_filter(sm, 5), .8)
    field = sm-.61*peak-.18*blur(sm, 4)-.058
    groups, _ = label(field > -.008, np.ones((3, 3)))
    counts = np.bincount(groups.ravel())
    field[(groups > 0) & (counts[groups] < 40)] -= .06
    t = np.clip(.5+resize(field, size)/.048, 0, 1)
    line = Image.new("RGBA", size, (255, 243, 219))
    line.putalpha(Image.fromarray(np.uint8(205*t*t*(3-2*t))))
    return line


def probabilities(r, model):
    x, y = sample(r, 768)
    p = predict(model, x)
    q = predict(model, repair(x))
    high = predict(model, repair(sample(r, 1024)[0]))
    low = predict(model, repair(sample(r, 512)[0]))
    return x, y, p, q, high, low


def compare(r, model, out):
    name = r["id"]
    src, ref, info = sources(r)
    x, y, p, q, high, low = probabilities(r, model)
    np.savez(CACHE/f"{name}-fields.npz", p=p.numpy(), q=q.numpy(), high=high.numpy(), low=low.numpy())
    size = tuple(high.shape[::-1])
    weight = resize(x[6].numpy(), size).clip(0, 1)
    mix = (.38+.22*weight)*high.numpy()+.4*resize(q.numpy(), size)+(.22-.22*weight)*resize(low.numpy(), size)
    initial = paint(p.numpy(), src.size)
    fixed = paint(q.numpy(), src.size)
    fused = paint(mix, src.size)
    axes, final = protected(fused, info["faces"], x[7].numpy(), x.numpy())
    old = Image.open(PREV/"透明"/(name+".png"))
    (out/"透明").mkdir(exist_ok=True, parents=True)
    final.save(out/"透明"/(name+".png"))
    panels = [src, old, initial, fixed, fused, final, ref, Image.alpha_composite(src, final)]
    labels = ["TRAIN ONLY" if name == "IMG_6332" else "PHOTO", "D", "E END", "UNION",
              "MULTI", "PROTECTED", "TARGET", "OVERLAY"]
    board(panels, labels, out/"全幅"/(name+".jpg"), 440)
    u, v = centers[name]
    cx, cy = round(u*src.width), round(v*src.height)
    d = min(315, cx, cy, src.width-cx, src.height-cy)
    box = (cx-d, cy-d, cx+d, cy+d)
    board([im.crop(box) for im in panels], labels, out/"局部"/(name+".jpg"), 420)
    if r.get("split") == "dev":
        roi = regions(info["hands"], tuple(p.shape[::-1]))
        return dict(raw=metrics(p/.4, y[0]), union=metrics(q/.4, y[0]),
                    render={k: stats(im, ref) for k, im in
                            [("D", old), ("single", initial), ("union", fixed),
                             ("multi", fused), ("axes", axes), ("protected", final)]},
                    hands=local_f1([src, old, final, ref], roi))


if __name__ == "__main__":
    path = OUT/"E-2016.pt"
    if not path.exists():
        save(torch.load(CACHE/path.name, map_location="cpu", weights_only=True), path)
    net = load(GuideV3(), path)
    out = OUT/"校准"
    result = {}
    for r in dev+EXTRA:
        print(r["id"], flush=True)
        scores = compare(r, net, out)
        if scores:
            result[r["id"]] = scores
    (out/"report.json").write_text(json.dumps(result, indent=2)+"\n")
