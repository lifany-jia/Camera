"""Compare the nine-pair baseline, further training and the six-channel experiment."""
import sys
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import maximum_filter
from hand_study import regions

from expand_preview import render
from stroke_study import CROPS, EX, GPT, sheet

OUT = Path("样张/六通道续训")


def score(line, target):
    rgba = np.asarray(target, dtype=np.float32)/255
    truth = rgba[:, :, :3].mean(axis=2)*rgba[:, :, 3] > .38
    pred = np.asarray(line.getchannel("A")) > 85
    for a in (truth, pred):
        a[:18] = a[-18:] = a[:, :18] = a[:, -18:] = False

    def ratio(a, b):
        return (a & maximum_filter(b, 11)).sum()/max(1, a.sum())

    p, r = ratio(pred, truth), ratio(truth, pred)
    return tuple(round(float(v), 3) for v in (p, r, 2*p*r/max(p+r, 1e-9)))


def main(root):
    for sub in ("全幅", "局部", "候选", "训练对照"):
        (OUT/sub).mkdir(exist_ok=True, parents=True)
    for name in (*GPT, "IMG_6285", "IMG_6290"):
        if name in GPT:
            photo = EX/(name+".jpg")
            target = Path("样张/GPT-Image")/(GPT[name]+".png")
        else:
            photo = EX/"pose-guides"/(name+".JPG")
            target, = photo.parent.glob("*_"+name+".png")
        src = ImageOps.exif_transpose(Image.open(photo)).convert("RGBA")
        size = round(1536*src.width/src.height), 1536
        src = src.resize(size, Image.Resampling.LANCZOS)
        ref = Image.open(target).convert("RGBA").resize(size)
        old = render(root/"control", name, 0).resize(size)
        longer = render(root/"control", name, 900).resize(size)
        semantic = root/"semantic"
        same = render(semantic, name, 900).resize(size)
        high = render(semantic, name, "900-768").resize(size)
        # Keep the existing body and blend only around detected hands and faces.
        info = json.loads((root/(name+".json")).read_text())
        region = regions(info["hands"], (round(size[0]*2/3), 1024))
        mix = np.array(Image.fromarray(region).resize(size)).clip(0, 1)
        y, x = np.ogrid[:size[1], :size[0]]
        for face in info["faces"]:
            if not face["nose"] or not face["jaw"]:
                continue
            u, v = np.array(face["nose"][0])*size
            radius = np.ptp(np.array(face["jaw"])[:, 0])*size[0]*.78
            weight = np.clip(3-2*np.hypot(x-u, y-v)/max(radius, 1), 0, 1)
            mix = np.maximum(mix, weight*weight*(3-2*weight))
        base = np.asarray(old.getchannel("A"), np.float32)
        detail = np.asarray(high.getchannel("A"), np.float32)
        result = base + mix*(np.maximum(.62*base, detail)-base)
        new = Image.new("RGBA", size, (255, 243, 219))
        new.putalpha(Image.fromarray(np.uint8(np.rint(result))))
        assert np.array_equal(result[mix == 0], base[mix == 0])
        new.save(OUT/"候选"/(name+".png"))
        if name not in GPT:
            print(name, [score(im, ref) for im in (old, longer, same, high, new)])
        panels = [src, old, new, ref, Image.alpha_composite(src, new)]
        sheet(panels, OUT/"全幅"/(name+".jpg"), 520, "9 PAIRS")
        x, y = CROPS[name]
        box = (3*x, 3*y, 3*(x+124), 3*(y+136))
        sheet([p.crop(box) for p in panels], OUT/"局部"/(name+".jpg"), 440, "9 PAIRS")
        sheet([old, longer, same, high, new], OUT/"训练对照"/(name+".jpg"), 420,
              labels=["START", "+900", "6CH 512", "6CH 768", "LOCAL MIX"])


if __name__ == "__main__":
    main(Path(sys.argv[1]))
