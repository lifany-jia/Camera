"""Rebuild comparison sheets from the frozen V3 split, without touching earlier runs."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import gaussian_filter as blur, maximum_filter, label
import torch

from guide_v3 import GuideV3, CACHE, OUT, ROOT, sample
from round_train import GuideV2, base, dev, item, predict, read
from round_preview import board, centers
from round_field import stats
from stroke_study import GPT
from face_overlay import face_overlay
from expand_preview import render
from hand_study import regions, local_f1, resize
from paired_guides import GuideNet, metrics
from v2_preview import calibrated

PREV = Path("样张/扩集50")
EXTRA = [dict(id=n, photo=f"例子/{n}.jpg", guide=f"样张/GPT-Image/{g}.png") for n, g in GPT.items()]
EXTRA.append(dict(id="IMG_6332", photo="例子/PoseGuides-10/IMG_6332.JPG",
                  guide="例子/PoseGuides-10/07_IMG_6332.png"))


def load(model, path):
    model.load_state_dict(torch.load(path, weights_only=True, map_location="cpu"))
    return model.eval()


def models(tag):
    best = json.loads((OUT/(tag+".json")).read_text())["best"]
    return (load(GuideNet(), "样张/九组微调/guide-300.pt"), load(GuideV2(), base),
            load(GuideV3(), OUT/f"{tag}-{best}.pt"))


def sources(r):
    src = ImageOps.contain(read(r["photo"]).convert("RGBA"), (1536, 1536))
    ref = read(r["guide"]).convert("RGBA").resize(src.size)
    info = json.loads((ROOT/(r["id"]+".json")).read_text())
    return src, ref, info


def field(p, size):
    value = blur(p, .8)
    peak = blur(maximum_filter(value, 5), 1)
    # Soft relative contrast and density compensate for variations in stroke confidence.
    confidence = value - .46*peak - .19*blur(value, 4) - .158
    groups, _ = label(confidence > -.018, np.ones((3, 3)))
    area = np.bincount(groups.ravel())
    confidence[(groups > 0) & (area[groups] < 32)] -= .09
    t = np.clip(.5+resize(confidence, size)/.095, 0, 1)
    layer = Image.new("RGBA", size, (255, 243, 219))
    layer.putalpha(Image.fromarray(np.uint8(205*t*t*(3-2*t))))
    return layer


def protected(layer, faces, heat, features=None):
    axes = face_overlay(layer, faces, features)
    # Leave original learned strokes untouched where detected hands occlude a face.
    protect = resize(np.clip((heat-.09)*4, 0, 1), layer.size).clip(0, 1)
    mask = Image.fromarray(np.uint8(255*protect))
    return axes, Image.composite(layer, axes, mask)


def compare(r, models, tag):
    name = r["id"]
    src, ref, info = sources(r)
    nine, old, model = models
    for side in (512, 768):
        x, _ = item(r, side)
        if side == 512:
            np.save(CACHE/f"{name}-9.npy", predict(nine, x[:4]).numpy())
        suffix = "-512" if side == 512 else ""
        np.save(CACHE/f"{name}-A{suffix}.npy", predict(old, x).numpy())
    first = render(CACHE, name, "9").resize(src.size)
    a = face_overlay(calibrated(ROOT, CACHE, name, "A")[0].resize(src.size), info["faces"])
    d = Image.open(PREV/"透明"/(name+".png"))
    x, y = sample(r, 768)
    p = predict(model, x)
    no_hand = x.clone()
    no_hand[6:] = 0
    no_hand[5] = item(r, 768)[0][5]
    off = predict(model, no_hand)
    np.save(CACHE/f"{name}-{tag}.npy", p.numpy())
    raw = field(p.numpy(), src.size)
    axes, final = protected(raw, info["faces"], x[7].numpy(), x.numpy())
    target = OUT/tag
    (target/"透明").mkdir(parents=True, exist_ok=True)
    final.save(target/"透明"/(name+".png"))
    panels = [src, first, a, d, final, ref, Image.alpha_composite(src, final)]
    labels = ["TRAIN ONLY" if name == "IMG_6332" else "PHOTO", "9 PAIRS", "A / V2",
              "D / MIX", tag+" / V3", "TARGET", "V3 OVERLAY"]
    board(panels, labels, target/"全幅"/(name+".jpg"), 440)
    u, v = centers[name]
    cx, cy = round(u*src.width), round(v*src.height)
    radius = min(295, cx, cy, src.width-cx, src.height-cy)
    box = cx-radius, cy-radius, cx+radius, cy+radius
    board([im.crop(box) for im in panels], labels, target/"局部"/(name+".jpg"), 410)
    board([src, field(off.numpy(), src.size), raw, axes, final, ref],
          ["PHOTO", "NO HAND INPUT", "V3 FIELD", "+ AXES", "PROTECTED", "TARGET"],
          target/"分解"/(name+".jpg"), 420)
    if r.get("split") == "dev":
        roi = regions(info["hands"], tuple(p.shape[::-1]))
        return dict(raw=metrics(p, y[0]), no_hand=metrics(off, y[0]),
                    render={k: stats(im, ref) for k, im in
                            [("D", d), ("field", raw), ("axes", axes), ("protected", final)]},
                    hands=local_f1([src, d, final, ref], roi))


def main(tag):
    CACHE.mkdir(parents=True, exist_ok=True)
    nets = models(tag)
    report = {}
    for r in dev+EXTRA:
        print(r["id"], flush=True)
        result = compare(r, nets, tag)
        if result:
            report[r["id"]] = result
    (OUT/tag/"report.json").write_text(json.dumps(report, indent=2)+"\n")


if __name__ == "__main__":
    import sys
    main(sys.argv[1])
