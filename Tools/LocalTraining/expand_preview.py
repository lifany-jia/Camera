"""Render identical anti-aliasing for baseline and fine-tuned PyTorch weights."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

from refine_strokes import refine
from stroke_study import CROPS, EX, GPT, reconstruct, sheet

OUT = Path("样张/九组微调")


def render(folder, name, step):
    p = np.load(folder/f"{name}-{step}.npy")
    layer = Image.new("RGBA", p.shape[::-1])
    layer.putalpha(Image.fromarray(np.uint8(255*p*(p>.5))))
    mask = reconstruct(np.asarray(refine(layer).getchannel("A"), np.float32)/255, p)
    line = Image.new("RGBA", mask.size, (255, 243, 219))
    line.putalpha(mask)
    return line


def main(folder, step):
    for sub in ("全幅", "局部", "候选"):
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
        old, new = [render(folder, name, s).resize(size) for s in (0, step)]
        new.save(OUT/"候选"/(name+".png"))
        panels = [src, old, new, Image.open(target).convert("RGBA").resize(size),
                  Image.alpha_composite(src, new)]
        sheet(panels, OUT/"全幅"/(name+".jpg"), 480, "4 PAIRS")
        x, y = CROPS[name]
        box = (3*x, 3*y, 3*(x+124), 3*(y+136))
        sheet([p.crop(box) for p in panels], OUT/"局部"/(name+".jpg"), 420, "4 PAIRS")


if __name__ == "__main__":
    main(Path(sys.argv[1]), int(sys.argv[2]))
