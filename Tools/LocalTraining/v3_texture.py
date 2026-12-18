"""Compare G training and a local texture penalty on F. No annotations at inference."""
import json
import os
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, maximum_filter

from guide_v3 import OUT, GuideV3, dev, sample, predict
from v3_mobile import render
from v3_preview import load, EXTRA, sources, board, centers, PREV, protected
from v3_recover import repair
from v3_check import check_train, check_output
from hand_study import regions, local_f1, resize
from round_field import stats

# 输出写到 样张/ 以外（默认 .round/v3_texture，已被 .gitignore 忽略；可用环境变量 V3_TEXTURE_OUT 指定），
# 重跑镜像或核对 Swift 时不会改动已入库的样张。模型与对照图仍从 OUT（样张/GuideNet-V3）读取。
RESULTS = Path(os.environ.get("V3_TEXTURE_OUT", ".round/v3_texture"))


def attenuate(p, x):
    # Require dense detail with varying directions, away from hands and silhouettes.
    grey = x[:3].mean(0).numpy()
    y, z = np.gradient(blur(grey, 1))
    energy = blur(y*y+z*z, 10)
    coherence = np.hypot(blur(y*y-z*z, 10), blur(2*y*z, 10))/(energy+1e-6)
    detail = blur(np.abs(grey-blur(grey, 2)), 10)
    interior = np.clip((blur(x[3].numpy(), 9)-.82)/.16, 0, 1)
    texture = np.clip((detail-.025)/.04, 0, 1)*np.clip((.65-coherence)/.4, 0, 1)
    gate = texture*interior*(1-maximum_filter(x[6].numpy(), 51))*(1-np.clip(blur(x[5].numpy(), 5)*10, 0, 1))
    return p*(1-.36*gate)


def run(tag):
    step = json.loads((OUT/(tag+".json")).read_text())["best"]
    model = load(GuideV3(), OUT/f"{tag}-{step}.pt")
    out = RESULTS/("局部抑制" if tag == "F" else tag)
    (out/"透明").mkdir(parents=True, exist_ok=True)
    report = {}
    for r in dev+EXTRA:
        name = r["id"]
        src, ref, info = sources(r)
        features = repair(sample(dict(id=name, photo=r["photo"]), 768)[0])
        p = predict(model, features).numpy()
        roi = regions(info["hands"], p.shape[::-1])
        hand = features[6].numpy()
        raw = render(p, src.size, hand)
        if tag == "F":
            filtered = render(attenuate(p, features), src.size, hand)
            # Component filtering can remove a hand stroke connected to a patterned sleeve.
            guard = blur(maximum_filter((roi > .15).astype(np.float32), 23), 3)
            mask = Image.fromarray(np.uint8(255*resize(guard, src.size).clip(0, 1)))
            raw = Image.composite(raw, filtered, mask)
        _, g = protected(raw, info["faces"], features[7].numpy(), features.numpy())
        g.save(out/"透明"/(name+".png"))
        d, f = [Image.open(folder/"透明"/(name+".png")) for folder in (PREV, OUT/"单次")]
        if r.get("split") == "dev":
            report[name] = dict(render={"protected": stats(g, ref)},
                                hands=local_f1([src, f, g, ref], roi))
        panels = [src, d, f, g, ref, Image.alpha_composite(src, g)]
        version = "G" if tag == "G" else "F LOCAL"
        labels = ["TRAIN ONLY" if name == "IMG_6332" else "PHOTO", "D", "F", version, "TARGET", "OVERLAY"]
        board(panels, labels, out/"全幅"/(name+".jpg"), 430)
        u, v = centers[name]
        x, y = round(u*src.width), round(v*src.height)
        dxy = min(315, x, y, src.width-x, src.height-y)
        box = (x-dxy, y-dxy, x+dxy, y+dxy)
        board([a.crop(box) for a in panels], labels, out/"局部"/(name+".jpg"), 420)
    (out/"report.json").write_text(json.dumps(report, indent=2)+"\n")
    check_output(out.name, RESULTS)


if __name__ == "__main__":
    check_train("G")
    run("G")
    run("F")
