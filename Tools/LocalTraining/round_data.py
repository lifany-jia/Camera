"""Local audit. No test images or labels are exported to the working cache."""
import json
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps, ImageDraw
from scipy import ndimage as nd
from scipy.signal import fftconvolve

OUT = Path("样张/扩集50")
WORK = Path(".round")
ROOT = WORK/"vision"
rng = random.Random(1214)
blind, dev = zip(*(rng.sample(range(i, i+10), 2) for i in range(1, 51, 10)))
TEST = {f"{i:03}" for i in blind} | {"IMG_6330", "IMG_6331"}
DEV = {f"{i:03}" for i in dev} | {"IMG_6285", "IMG_6290"}
SKIP = {"IMG_6334": "6286", "IMG_6336": "6290", "IMG_6337": "offset"}
SKIP.update(dict.fromkeys("004 014 017 021 040 045 049".split(), "alignment"))
DEV = (DEV - SKIP.keys()) | {"020", "026"}



def read(path):
    return ImageOps.exif_transpose(Image.open(path))


def pairs():
    for folder in sorted(Path("例子").glob("*[gG]uides*")):
        files = sorted(folder.iterdir())
        labels = [p for p in files if p.suffix.lower() == ".png"]
        for p in files:
            if p.suffix.lower() in (".jpg", ".jpeg"):
                g, = [q for q in labels if q.stem == p.stem or q.stem.endswith("_"+p.stem)]
                labels.remove(g)
                yield p, g
        if labels:
            raise ValueError(labels)


def audit(p, g):
    name = p.stem
    split = "test" if name in TEST else "exclude" if name in SKIP else "dev" if name in DEV else "train"
    src, guide = read(p).convert("RGB"), read(g)
    rgba = np.asarray(guide.convert("RGBA"))
    a = rgba[:, :, 3]/255
    light = rgba[:, :, :3].mean(2)/255*a
    ink = light > .4
    distance = nd.distance_transform_edt(ink)
    peaks = ink & (distance == nd.maximum_filter(distance, 3))
    width = 2*np.median(distance[peaks])*1536/max(guide.size) if peaks.any() else 0
    frame = max(ink[:15].mean(1).max(), ink[:, :15].mean(0).max(),
                ink[-15:].mean(1).max(), ink[:, -15:].mean(0).max())
    line = Image.fromarray(np.uint8(np.clip((light-.30)/.55, 0, 1)*255))
    small = ImageOps.contain(src, (384, 384))
    edges = nd.gaussian_gradient_magnitude(np.asarray(small.convert("L"), float), 1.3)
    mask = np.array(line.resize(small.size), float)/255
    mask[:6] = mask[-6:] = mask[:, :6] = mask[:, -6:] = 0
    corr = fftconvolve(edges, mask[::-1, ::-1], mode="full")
    y, x = np.array(mask.shape)-1
    local = corr[y-24:y+25, x-24:x+25]
    shift = np.array(np.unravel_index(local.argmax(), local.shape))-24
    row = dict(id=name, split=split, reason=SKIP.get(name, ""), photo=str(p), guide=str(g),
               exif=[Image.open(q).getexif().get(274, 1) for q in (p, g)],
               sizes=[src.size, guide.size], aspect=src.width*guide.height/src.height/guide.width,
               alpha="A" in guide.getbands(), clear=(a == 0).mean(), ink=ink.mean(),
               shadow=((a > .05) & ~ink).mean(), fill=(distance > 9).mean(), frame=frame,
               rgb=np.median(rgba[ink, :3], axis=0).tolist() if ink.any() else [],
               width=width, dy_dx=shift.tolist(), gain=local.max()/max(1, local[24, 24]))
    if split in ("train", "dev"):
        line.resize(src.size, Image.Resampling.LANCZOS).save(WORK/(name+".png"))
        board = Image.new("RGB", (720, 335), "#25252a")
        thumb = ImageOps.contain(src, (238, 310))
        board.paste(thumb)
        m = line.resize(thumb.size).point(lambda v: min(255, v*2))
        board.paste((255, 243, 219), (240, 0, 240+thumb.width, thumb.height), m)
        board.paste(thumb, (480, 0))
        board.paste((255, 40, 90), (480, 0, 480+thumb.width, thumb.height), m)
        ImageDraw.Draw(board).text((4, 312), name+" "+split, font_size=16)
        board.save(WORK/(name+".jpg"), quality=94)
    return {k: round(float(v), 5) if isinstance(v, float) else v for k, v in row.items()}


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    ROOT.mkdir(parents=True, exist_ok=True)
    rows = [audit(p, g) for p, g in pairs()]
    assert len(set(r["id"] for r in rows)) == len(rows) == 66
    # Compare luminance across the full frame and overlapping 75% crops, including flips.
    signatures = []
    for path in [r["photo"] for r in rows] + sorted(Path("例子").glob("*.jpg")):
        im = read(path).convert("L").resize((64, 64))
        crops = [im]+[im.crop((x, y, x+48, y+48)) for x in (0, 8, 16) for y in (0, 8, 16)]
        signatures.append([np.array(c.resize((16, 16)), float) for c in crops])
    s = np.array(signatures)
    s -= s.mean((2, 3), keepdims=True)
    s /= np.linalg.norm(s, axis=(2, 3), keepdims=True).clip(1)
    full = s[:, 0].reshape(len(s), -1)
    sim = np.maximum(*[(full @ a.reshape(-1, 256).T).reshape(len(s), len(s), -1).max(2)
                       for a in (s, s[:, :, :, ::-1])])
    sim = np.maximum(sim, sim.T)
    np.fill_diagonal(sim, 0)
    ids = [r["id"] for r in rows]+["cafe", "cream"]
    for r, scores in zip(rows, sim):
        r.update(nearest=ids[scores.argmax()], similarity=round(scores.max(), 4))
        print(r["id"], r["nearest"], r["similarity"], r["aspect"], r["clear"], r["width"], r["gain"])
    (OUT/"manifest.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2)+"\n")
    (WORK/"photos").write_text("\n".join(r["photo"] for r in rows if r["split"] in ("train", "dev"))+"\n")
