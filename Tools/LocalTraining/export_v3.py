"""把 GuideNet V3 F-1848 导出为 iOS 17 Core ML（mlprogram，float32，可变输入尺寸），并保存 Swift 一致性检查用的参考数据。

用法（仓库根目录）：python3 Tools/LocalTraining/export_v3.py [参考数据目录]
只处理开发集 7 张和 EXTRA 3 张；盲测图从不读取。
"""
import json
import sys
from pathlib import Path

import numpy as np
import torch
from torch.nn import functional as F
import coremltools as ct

from guide_v3 import OUT, GuideV3, sample, dev, predict
from round_train import TEST, SKIP
from v3_preview import load, EXTRA
from v3_recover import repair

TARGET = Path("Camera/GuideNetV3.mlpackage")


class Export(torch.nn.Module):
    """与 GuideV3 相同的权重和计算；输入边长为 16 的倍数时，join 的插值恰好是 2 倍双线性，
    这里改写为 scale_factor=2 以便导出可变尺寸。输出第一通道的 sigmoid 概率。"""

    def __init__(self, net):
        super().__init__()
        self.net = net

    def forward(self, x):
        net = self.net
        skips = []
        x = net.encoder[0](x)
        for layer in net.encoder[1:]:
            skips.append(x)
            x = layer(F.avg_pool2d(x, 2))
        for layer, skip in zip(net.decoder, reversed(skips)):
            up = F.interpolate(x, scale_factor=2., mode="bilinear", align_corners=False)
            x = layer(torch.cat([up, skip], 1))
        return torch.sigmoid(net.head(x)[:, :1])


def main(refs):
    net = load(GuideV3(), OUT/"F-1848.pt")
    wrapper = Export(net).eval()
    rows = dev+EXTRA
    assert not ({r["id"] for r in rows} & (TEST | SKIP.keys()))
    # 改写前后在 10 张图上逐像素对照。
    feats = {r["id"]: repair(sample(dict(id=r["id"], photo=r["photo"]), 768)[0]) for r in rows}
    worst = 0
    for name, x in feats.items():
        h, w = x.shape[-2:]
        z = F.pad(x[None], (0, -w % 16, 0, -h % 16))
        with torch.no_grad():
            a = wrapper(z)[0, 0, :h, :w]
        worst = max(worst, float((a-predict(net, x)).abs().max()))
    print("wrapper vs predict max abs", worst)
    example = torch.zeros(1, 8, 768, 576)
    traced = torch.jit.trace(wrapper, example)
    shape = ct.Shape(shape=(1, 8, ct.RangeDim(64, 1024, default=768), ct.RangeDim(64, 1024, default=576)))
    model = ct.convert(traced, convert_to="mlprogram", minimum_deployment_target=ct.target.iOS17,
                       compute_precision=ct.precision.FLOAT32,
                       inputs=[ct.TensorType(name="features", shape=shape, dtype=np.float32)],
                       outputs=[ct.TensorType(name="probability", dtype=np.float32)])
    model.short_description = "GuideNet V3 F-1848：八通道（RGB、人物、前景、脸轴、手区、手部热图）→ 笔画概率"
    model.author = "Camera 本地训练"
    model.save(str(TARGET))
    print("saved", TARGET)
    refs = Path(refs)
    refs.mkdir(parents=True, exist_ok=True)
    meta = {}
    worst = []
    for r in rows:
        name = r["id"]
        x = feats[name]
        h, w = x.shape[-2:]
        p = predict(net, x).numpy().astype(np.float32)
        z = F.pad(x[None], (0, -w % 16, 0, -h % 16)).numpy().astype(np.float32)
        q = model.predict({"features": z})["probability"][0, 0, :h, :w]
        worst.append((name, float(np.abs(q-p).max()), float(np.abs(q-p).mean())))
        x.numpy().astype(np.float32).tofile(refs/f"{name}-features.f32")
        p.tofile(refs/f"{name}-prob.f32")
        meta[name] = dict(photo=r["photo"], width=w, height=h)
    (refs/"meta.json").write_text(json.dumps(meta, ensure_ascii=False, indent=1))
    for row in worst:
        print("coreml(mac) vs torch", *row)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "/tmp/camwork/v3ref")
