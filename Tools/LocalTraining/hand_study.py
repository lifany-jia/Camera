"""Compare hand-local fusion against the approved anti-aliased previews."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import distance_transform_edt, gaussian_filter, maximum_filter

from refine_strokes import refine
from stroke_study import EX, GPT, OUT, reconstruct, sheet

DEST = Path("样张/手部双尺度")
# Display crops only. Coordinates are fractions of the photo.
CENTERS = {"IMG_6285": (.57, .22), "IMG_6286": (.42, .64),
           "IMG_6287": (.56, .59), "IMG_6288": (.29, .75),
           "IMG_6290": (.18, .58), "IMG_6291": (.33, .73),
           "咖啡馆双人自拍": (.42, .80), "淡奶油色女孩": (.37, .35)}


def resize(values, size):
    return np.asarray(Image.fromarray(values).resize(size, Image.Resampling.BICUBIC))


def regions(hands, size):
    width, height = size
    weight = np.zeros((height, width), np.float32)
    for hand in hands:
        if len(hand) < 10:
            continue
        points = np.array(list(hand.values()))
        if points[:, 2].mean() < .28:
            continue
        xy = points[:, :2] * size
        radius = np.clip(np.ptp(xy, axis=0).max()*.32, 18, 58)
        seeds = np.ones_like(weight, dtype=bool)
        x, y = np.rint(xy).astype(int).T
        seeds[y.clip(0, height-1), x.clip(0, width-1)] = False
        distance = distance_transform_edt(seeds)
        t = np.clip(1.65 - distance/radius, 0, 1)
        np.maximum(weight, t*t*(3-2*t), out=weight)
    return weight


def fuse(old, low, high, hands):
    size = high.shape[::-1]
    weight = regions(hands, size)
    if not weight.any():
        return old.copy()
    anchor = resize(np.asarray(old, np.float32)/170, size).clip(0, 1)
    coarse = resize(low, size).clip(0, 1)
    # Avoid amplifying isolated image texture far from any coarse evidence.
    support = gaussian_filter(maximum_filter(coarse, 17), 2)
    score = .72*high + .28*coarse + .035 + .035*anchor
    score *= np.clip((support-.24)/.20, 0, 1)
    score = score.clip(0, 1)
    layer = Image.new("RGBA", size)
    layer.putalpha(Image.fromarray(np.uint8(255*score*(score > .5))))
    alpha = np.asarray(refine(layer).getchannel("A"), np.float32)/255
    fine = reconstruct(alpha, score).resize(old.size, Image.Resampling.LANCZOS)
    base = np.asarray(old, np.float32)
    detail = np.maximum(np.asarray(fine), .40*base)
    mix = resize(weight, old.size).clip(0, 1)
    return Image.fromarray(np.uint8(np.rint(base + mix*(detail-base))))


def local_f1(panels, region):
    # Evaluate only paired examples in the hand region, excluding decorative borders.
    rgba = np.asarray(panels[3], np.float32)/255
    target = rgba[:, :, :3].mean(axis=2)*rgba[:, :, 3] > .38
    roi = resize(region, panels[0].size) > .5
    roi[:18] = roi[-18:] = roi[:, :18] = roi[:, -18:] = False
    if not (roi & target).any():
        return "N/A"
    def hit(a, b):
        return (a & roi & maximum_filter(b, 11)).sum()/max(1, (a & roi).sum())
    results = []
    for layer in panels[1:3]:
        ink = np.asarray(layer.getchannel("A")) > 85
        p, r = hit(ink, target), hit(target, ink)
        results.append(round(float(2*p*r/max(p+r, 1e-9)), 3))
    return results


def compare(folder, name):
    prev = Image.open(OUT/"候选"/(name+".png")).convert("RGBA")
    hands = json.loads((folder/(name+".json")).read_text())["hands"]
    low, high = [np.load(folder/f"{name}-{side}.npy") for side in (512, 1024)]
    mask = fuse(prev.getchannel("A"), low, high, hands)
    candidate = prev.copy()
    candidate.putalpha(mask)
    candidate.save(DEST/"候选"/(name+".png"))
    if name in GPT:
        photo = EX/(name+".jpg")
        target = Path("样张/GPT-Image")/(GPT[name]+".png")
    else:
        photo = EX/"pose-guides"/(name+".JPG")
        target, = photo.parent.glob("*_"+name+".png")
    src = ImageOps.exif_transpose(Image.open(photo)).convert("RGBA")
    size = (round(1536*src.width/src.height), 1536)
    src = src.resize(size, Image.Resampling.LANCZOS)
    line = candidate.resize(size)
    panels = [src, prev.resize(size), line, Image.open(target).convert("RGBA").resize(size),
              Image.alpha_composite(src, line)]
    sheet(panels, DEST/"全幅"/(name+".jpg"), 480, "E8C45B7")
    cx, cy = CENTERS[name]
    x = max(0, min(size[0]-480, round(cx*size[0])-240))
    y = max(0, min(size[1]-480, round(cy*size[1])-240))
    crops = [im.crop((x, y, x+480, y+480)) for im in panels]
    sheet(crops, DEST/"局部"/(name+".jpg"), 480, "E8C45B7")
    region = regions(hands, high.shape[::-1])
    changed = np.asarray(mask) != np.asarray(prev.getchannel("A"))
    assert not changed[resize(region, mask.size) <= 0].any()
    print(name, changed.sum(), local_f1(panels, region) if name not in GPT else "")


if __name__ == "__main__":
    for sub in ("候选", "全幅", "局部"):
        (DEST/sub).mkdir(parents=True, exist_ok=True)
    for stem in CENTERS:
        compare(Path(sys.argv[1]), stem)
