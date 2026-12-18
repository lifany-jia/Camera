"""比较 Swift 端 GuideV3（Camera/GuideV3.swift）与 Python 局部抑制方案的透明线稿。

只读取开发集与 EXTRA；盲测组不在 dev+EXTRA 中。先运行 v3_texture.py（输出在 RESULTS，默认 .round/v3_texture）和 Tools/GuideStudy/V3Check 生成 B/D 两组 PNG。
用法：python v3_ios_check.py <V3Check 输出目录>
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter

from guide_v3 import dev
from v3_preview import EXTRA, sources, board, centers
from round_field import stats
from v3_texture import RESULTS


def agree(a, b):
    a, b = [np.asarray(im.getchannel("A"), np.float32) for im in (a, b)]
    d = np.abs(a-b)
    ma, mb = a > 85, b > 85
    exact = 2*(ma & mb).sum()/max(ma.sum()+mb.sum(), 1)
    # 1 px 容差：对方 3x3 邻域内有线即算命中。
    pa, pb = (ma & maximum_filter(mb, 3)).sum()/max(ma.sum(), 1), (mb & maximum_filter(ma, 3)).sum()/max(mb.sum(), 1)
    return dict(mean_abs=round(float(d.mean()), 3), over32=round(float((d > 32).mean()), 5),
                f1=round(float(exact), 4), f1_1px=round(float(2*pa*pb/max(pa+pb, 1e-9)), 4))


def diff(a, b):
    a, b = [np.asarray(im.getchannel("A")) for im in (a, b)]
    rgb = np.stack([a, b, np.minimum(a, b)], 2)  # 红 = 只有 Python，绿 = 只有 Swift，白 = 两者都有
    return Image.fromarray(np.uint8(rgb)).convert("RGBA")


if __name__ == "__main__":
    swift = Path(sys.argv[1])
    out = swift/"并排"
    out.mkdir(exist_ok=True)
    report = {}
    for r in dev+EXTRA:
        name = r["id"]
        src, ref, info = sources(r)
        py = Image.open(RESULTS/"局部抑制"/"透明"/(name+".png")).convert("RGBA")
        b, d = [Image.open(swift/k/(name+".png")).convert("RGBA") for k in "BD"]
        assert b.size == py.size == d.size, name
        row = dict(render=agree(py, b), end_to_end=agree(py, d))
        if r.get("split") == "dev":
            row["target_f1"] = dict(python=stats(py, ref)["f1"], swift=stats(d, ref)["f1"])
            row["width"] = dict(python=stats(py, ref)["width"], swift=stats(d, ref)["width"])
        report[name] = row
        panels = [src, py, d, diff(py, d), Image.alpha_composite(src, d)]
        labels = ["PHOTO", "PYTHON", "SWIFT", "DIFF R=PY G=SWIFT", "SWIFT OVERLAY"]
        board(panels, labels, out/(name+".jpg"), 430)
        u, v = centers[name]
        x, y = round(u*src.width), round(v*src.height)
        s = min(315, x, y, src.width-x, src.height-y)
        board([p.crop((x-s, y-s, x+s, y+s)) for p in panels], labels, out/(name+"-局部.jpg"), 420)
        print(name, row)
    (swift/"compare.json").write_text(json.dumps(report, indent=2, ensure_ascii=False)+"\n")
