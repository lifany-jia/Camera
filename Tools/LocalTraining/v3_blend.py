"""Two-network development experiment at one scale. No tracing or vector fitting."""
import json
import numpy as np
from scipy.ndimage import gaussian_filter as blur, maximum_filter, map_coordinates, label
from PIL import Image

from guide_v3 import CACHE, OUT, GuideV3, sample, predict
from v3_preview import load, protected, dev, EXTRA, sources, PREV, board, centers
from v3_recover import repair
from round_field import stats
from hand_study import resize, regions, local_f1


def smooth(a):
    # Structure tensor of predicted probabilities, not gradients from the photo.
    dy, dx = np.gradient(blur(a, 1))
    u = blur(dx*dx-dy*dy, 2)
    v = blur(2*dx*dy, 2)
    coherence = np.hypot(u, v)/(blur(dx*dx+dy*dy, 2)+1e-6)
    angle = .5*np.arctan2(v, u)
    normal_x, normal_y = np.cos(angle), np.sin(angle)
    y, x = np.indices(a.shape, dtype=np.float32)
    result = .28*a
    for offset, weight in [(1, .22), (2, .11), (3, .03)]:
        for sign in (-1, 1):
            delta = sign*offset
            result += weight*map_coordinates(a, (y+delta*normal_x, x-delta*normal_y),
                                             order=1, mode="nearest")
    return a+(result-a)*coherence


def render_mix(e, f, size):
    p = .58*e+.42*f
    sm = smooth(blur(p, .7))
    peak = blur(maximum_filter(sm, 5), .95)
    field = sm-.72*peak-.12*blur(sm, 5)-.056
    groups, _ = label(field > -.007, np.ones((3, 3)))
    counts = np.bincount(groups.ravel())
    field[(groups > 0) & (counts[groups] < 35)] -= .07
    t = np.clip(.5+resize(field, size)/.05, 0, 1)
    layer = Image.new("RGBA", size, (255, 243, 219))
    layer.putalpha(Image.fromarray(np.uint8(210*t*t*(3-2*t))))
    return layer


def compare(r, nets, out):
    n = r["id"]
    src, ref, info = sources(r)
    x = repair(sample(r, 768)[0])
    e, f = [predict(m, x).numpy() for m in nets]
    np.savez(CACHE/f"{n}-blend.npz", e=e, f=f)
    raw = render_mix(e, f, src.size)
    _, final = protected(raw, info["faces"], x[7].numpy(), x.numpy())
    old = Image.open(PREV/"透明"/(n+".png"))
    first = Image.open(OUT/"校准"/"透明"/(n+".png"))
    second = Image.open(OUT/"F"/"透明"/(n+".png"))
    (out/"透明").mkdir(exist_ok=True, parents=True)
    final.save(out/"透明"/(n+".png"))
    panels = [src, old, first, second, final, ref, Image.alpha_composite(src, final)]
    labels = ["TRAIN ONLY" if n == "IMG_6332" else "PHOTO", "D", "E MULTI", "F",
              "E + F", "TARGET", "OVERLAY"]
    board(panels, labels, out/"全幅"/(n+".jpg"), 440)
    u, v = centers[n]
    cx, cy = round(u*src.width), round(v*src.height)
    d = min(315, cx, cy, src.width-cx, src.height-cy)
    box = (cx-d, cy-d, cx+d, cy+d)
    board([im.crop(box) for im in panels], labels, out/"局部"/(n+".jpg"), 420)
    if r.get("split") == "dev":
        roi = regions(info["hands"], e.shape[::-1])
        return dict(render={"mix": stats(raw, ref), "protected": stats(final, ref)},
                    hands=local_f1([src, old, final, ref], roi))


if __name__ == "__main__":
    out = OUT/"融合"
    nets = [load(GuideV3(), OUT/name) for name in ("E-2016.pt", "F-1848.pt")]
    report = {}
    for r in dev+EXTRA:
        print(r["id"], flush=True)
        scores = compare(r, nets, out)
        if scores:
            report[r["id"]] = scores
    (out/"report.json").write_text(json.dumps(report, indent=2)+"\n")
