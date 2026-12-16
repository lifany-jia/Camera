"""Measure threshold sensitivity on development only, retaining per-image results."""
import json
import sys

import numpy as np
import torch
from torch.nn import functional as F

from guide_v3 import OUT, CACHE, GuideV3, sample, dev, predict
from v3_preview import load, field, board, sources, EXTRA


def sweep(tag):
    best = json.loads((OUT/(tag+".json")).read_text())["best"]
    validation = [(r, *sample(r, 768)) for r in dev]
    result = {}
    for step in sorted({best, 1008, 2016}):
        net = load(GuideV3(), CACHE/f"{tag}-{step}.pt")
        scores = {}
        for r, x, y in validation:
            p = predict(net, x)
            t = y[0] > .15
            thresholds = torch.arange(1, 8)[:, None, None]/10
            ink = p[None] > thresholds
            near = lambda a: F.max_pool2d(a.float(), 7, 1, 3) > 0
            hit = lambda a, b: (a & near(b)).sum((1, 2))/a.sum((1, 2)).clamp_min(1)
            prec, rec = hit(ink, t[None]), hit(t[None], ink)
            scores[r["id"]] = (2*prec*rec/(prec+rec).clamp_min(.0001)).tolist()
        print(tag, step, np.mean(list(scores.values()), axis=0).round(3))
        result[step] = scores
        if step == 2016:
            for r in [a for a in dev if a["id"] in ("020", "026", "038")]+EXTRA[:1]:
                src, ref, _ = sources(r)
                p = predict(net, sample(r, 768)[0]).numpy()
                imgs = [field((p*gain).clip(0, 1), src.size) for gain in (1, 1.25, 1.5)]
                board([src, *imgs, ref], ["PHOTO", "1.0", "1.25", "1.50", "TARGET"],
                      CACHE/f"{tag}-late-{r['id']}.jpg", 410)
    (OUT/(tag+"-thresholds.json")).write_text(json.dumps(result, indent=2)+"\n")


if __name__ == "__main__":
    sweep(sys.argv[1])
