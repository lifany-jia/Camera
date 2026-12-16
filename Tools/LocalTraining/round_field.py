"""Direct continuous rendering of D probabilities. Run after round_preview B C D."""
import json

import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import gaussian_filter as blur, maximum_filter, label, distance_transform_edt

from round_preview import OUT, WORK, ROOT, board, read, dev, GPT, score, face_overlay, centers


def continuous(name, size):
    p = np.load(WORK/f"{name}-D.npy")
    q = np.asarray(Image.fromarray(np.load(WORK/f"{name}-D-512.npy")).resize(p.shape[::-1]))
    mask = Image.open(ROOT/(name+"-person.png")).convert("L").resize(p.shape[::-1])
    support = blur(maximum_filter(np.array(mask, np.float32)/255, 19), 4)
    # Compare each continuous response to its local peak and surrounding density.
    response = blur(.76*p+.24*q, 1.05)
    peak = blur(maximum_filter(response, 5), 1)
    field = response-.57*peak-.16*blur(response, 5)-.099-.07*(1-support)
    # Estimate distance across the stroke from the directional derivatives.
    gy, gx = np.gradient(response)
    yy, yx = np.gradient(gy)
    xy, xx = np.gradient(gx)
    theta = .5*np.arctan2(xy+yx, xx-yy)
    nx, ny = -np.sin(theta), np.cos(theta)
    curvature = -(xx*nx*nx+(xy+yx)*nx*ny+yy*ny*ny)
    margin = 1.13*curvature - np.abs(nx*gx+ny*gy)
    field = np.minimum(field, 1.4*margin)

    groups, _ = label(field > -.012)
    area = np.bincount(groups.ravel())
    field[(groups > 0) & (area[groups] < 36)] -= .09
    fine = np.asarray(Image.fromarray(field).resize(size, Image.Resampling.BICUBIC))
    t = np.clip(.5+fine/.065, 0, 1)
    layer = Image.new("RGBA", size, (255, 243, 219))
    layer.putalpha(Image.fromarray(np.uint8(205*t*t*(3-2*t))))
    faces = json.loads((ROOT/(name+".json")).read_text())["faces"]
    return face_overlay(layer, faces)


def stats(im, ref):
    a = np.array(im.getchannel("A")) > 85
    d = distance_transform_edt(a)
    peaks = d[a & (d == maximum_filter(d, 3))]
    return dict(f1=score(im, ref)[2], width=float(2*np.median(peaks)),
                components=label(a, np.ones((3, 3)))[1], coverage=round(a.mean(), 5))


if __name__ == "__main__":
    out = OUT/"连续场"
    out.mkdir(exist_ok=True)
    result = {}
    for r in dev+[dict(id=n, photo=f"例子/{n}.jpg", guide=f"样张/GPT-Image/{g}.png")
                  for n, g in GPT.items()]:
        n = r["id"]
        src = ImageOps.contain(read(r["photo"]).convert("RGBA"), (1536, 1536))
        ref = read(r["guide"]).convert("RGBA").resize(src.size)
        old = Image.open(OUT/"透明"/(n+".png"))
        line = continuous(n, src.size)
        line.save(out/(n+".png"))
        if "split" in r:
            result[n] = [stats(im, ref) for im in (old, line)]
        panels = [src, old, line, ref, Image.alpha_composite(src, line)]
        labels = ["PHOTO", "D / MIX", "D / FIELD", "TARGET", "FIELD OVERLAY"]
        board(panels, labels, out/(n+".jpg"), 460)
        u, v = centers[n]
        x, y = round(u*src.width), round(v*src.height)
        box = (x-260, y-260, x+260, y+260)
        board([im.crop(box) for im in panels], labels, out/"局部"/(n+".jpg"), 410)
    (OUT/"field.json").write_text(json.dumps(result, indent=2)+"\n")
