"""Single pass F with local probability normalization. Offline mobile candidate only."""
import json
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, maximum_filter, label

from guide_v3 import OUT, sample, dev, GuideV3, predict
from v3_blend import smooth
from v3_preview import EXTRA, PREV, protected, load, sources, board, centers
from v3_recover import repair
from round_field import stats
from hand_study import local_f1, resize, regions


def render(p, size, hand):
    sm = smooth(smooth(blur(p, .85)))
    peak = blur(maximum_filter(sm, 7), .7)
    field = sm-.67*peak-.16*blur(sm, 6)-.083+.027*hand
    # Restrict broad strokes along the normal only where the local peak is well-defined.
    gy, gx = np.gradient(sm)
    yy, yx = np.gradient(gy)
    xy, xx = np.gradient(gx)
    angle = .5*np.arctan2(xy+yx, xx-yy)
    nx, ny = -np.sin(angle), np.cos(angle)
    curvature = -(xx*nx*nx+(xy+yx)*nx*ny+yy*ny*ny)
    distance = np.abs(nx*gx+ny*gy)
    field = np.minimum(field, 1.23*curvature-distance+.016+.012*hand)
    groups, _ = label(field > -.0005, np.ones((3, 3)))
    counts = np.bincount(groups.ravel())
    # Fade weak islands together with their anti-aliased fringe.
    keep = maximum_filter((groups > 0) & (counts[groups] >= 34), 3)
    field[~keep] = -.04
    t = np.clip(.5+resize(field, size)/.036, 0, 1)
    line = Image.new("RGBA", size, (255, 243, 219))
    line.putalpha(Image.fromarray(np.uint8(210*t*t*(3-2*t))))
    return line


def compare(r, model, out):
    name = r["id"]
    src, ref, info = sources(r)
    x = repair(sample(r, 768)[0])
    p = predict(model, x).numpy()
    raw = render(p, src.size, x[6].numpy())
    axes, final = protected(raw, info["faces"], x[7].numpy(), x.numpy())
    d = Image.open(PREV/"透明"/(name+".png"))
    (out/"透明").mkdir(exist_ok=True, parents=True)
    final.save(out/"透明"/(name+".png"))
    panels = [src, d, Image.open(OUT/"融合"/"透明"/(name+".png")), final, ref, Image.alpha_composite(src, final)]
    labels = ["TRAIN ONLY" if name == "IMG_6332" else "PHOTO", "D", "E + F", "F SINGLE", "TARGET", "OVERLAY"]
    board(panels, labels, out/"全幅"/(name+".jpg"), 480)
    u, v = centers[name]
    cx, cy = round(u*src.width), round(v*src.height)
    dxy = min(315, cx, cy, src.width-cx, src.height-cy)
    box = (cx-dxy, cy-dxy, cx+dxy, cy+dxy)
    board([im.crop(box) for im in panels], labels, out/"局部"/(name+".jpg"), 440)
    if r.get("split") == "dev":
        roi = regions(info["hands"], p.shape[::-1])
        return dict(render={"raw": stats(raw, ref), "axes": stats(axes, ref), "protected": stats(final, ref)},
                    hands=local_f1([src, d, final, ref], roi))


if __name__ == "__main__":
    out = OUT/"单次"
    net = load(GuideV3(), OUT/"F-1848.pt")
    report = {}
    for r in dev+EXTRA:
        print(r["id"], flush=True)
        scores = compare(r, net, out)
        if scores:
            report[r["id"]] = scores
    (out/"report.json").write_text(json.dumps(report, indent=2)+"\n")
