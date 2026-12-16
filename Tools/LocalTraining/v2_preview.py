"""Render the V2 checkpoint against both prior previews, and report ablations."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import gaussian_filter, maximum_filter

from expand_preview import render
from face_overlay import face_overlay
from hand_study import regions, local_f1
from semantic_preview import score
from stroke_study import EX, GPT, CROPS, sheet

OUT = Path("样张/GuideNet-V2")


def calibrated(root, predictions, name, step):
    p = np.load(predictions/f"{name}-{step}.npy")
    size = p.shape[::-1]
    low = np.load(predictions/f"{name}-{step}-512.npy")
    q = np.asarray(Image.fromarray(low).resize(size, Image.Resampling.BICUBIC))
    mask = Image.open(root/(name+"-person.png")).convert("L").resize(size)
    support = gaussian_filter(maximum_filter(np.asarray(mask, np.float32)/255, 17), 3)
    hands = json.loads((root/(name+".json")).read_text())["hands"]
    roi = regions(hands, size)
    # Retain low-contrast strokes while limiting expansion in dense areas.
    field = .55*p + .45*q + .09 - .35*(gaussian_filter(p, 4)-.4)
    field -= .25*(1-support)*(1-.8*roi)
    np.save(predictions/f"{name}-mix.npy", field.clip(0, 1))
    return render(predictions, name, "mix"), roi


def compare(root, predictions, name):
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
    nine, previous = [Image.open(Path("样张")/run/"候选"/(name+".png")).convert("RGBA")
                      for run in ("九组微调", "六通道续训")]
    line, roi = calibrated(root, predictions, name, 300)
    new = Image.new("RGBA", size, (255, 243, 219))
    new.putalpha(line.getchannel("A").resize(size, Image.Resampling.BICUBIC))
    mixed = new
    faces = json.loads((root/(name+".json")).read_text())["faces"]
    new = face_overlay(mixed, faces)
    sheet([src, mixed, new, ref, Image.alpha_composite(src, new)], OUT/"脸轴"/(name+".jpg"),
          440, "V2 MIX")
    new.save(OUT/"候选"/(name+".png"))
    panels = [src, previous, new, ref, Image.alpha_composite(src, new)]
    sheet(panels, OUT/"全幅"/(name+".jpg"), 520, "6CH MIX")
    x, y = CROPS[name]
    box = (3*x, 3*y, 3*(x+124), 3*(y+136))
    sheet([im.crop(box) for im in panels], OUT/"局部"/(name+".jpg"), 440, "6CH MIX")
    raw = render(predictions, name, 300).resize(size)
    series = [nine, previous, raw, new, ref]
    sheet(series, OUT/"版本"/(name+".jpg"), 450,
          labels=["9 PAIRS", "6CH MIX", "V2 768", "V2 + AXES", "REFERENCE"])
    if name not in GPT:
        print(name, [score(im, ref) for im in [nine, previous, raw, mixed, new]], "hands", local_f1(panels, roi))
    ablation = [render(predictions, name, key).resize(size)
                for key in (0, "300-no-hand", "300-no-residual", 300, 900)]
    sheet(ablation, OUT/"分支"/(name+".jpg"), 400,
          labels=["START", "300 NO HAND", "300 NO DEEP", "300 BOTH", "900 BOTH"])


if __name__ == "__main__":
    for folder in ("全幅", "局部", "版本", "候选", "分支", "脸轴"):
        (OUT/folder).mkdir(exist_ok=True, parents=True)
    for stem in (*GPT, "IMG_6285", "IMG_6290"):
        compare(Path(sys.argv[1]), Path(sys.argv[2]), stem)
