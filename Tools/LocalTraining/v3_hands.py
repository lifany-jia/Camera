"""GuideNet V3 实验 H：手区高分辨率重推理，以及以 F-1848 为起点的接触/道具加权微调。

固定清单：42 组训练、7 组开发。七组盲测从不读取。手点只用于确定裁切范围和损失权重，
不生成骨架、中心线或路径。渲染沿用 v3_mobile.render 与 v3_texture 的局部抑制，便于与基线逐项对照。

用法（仓库根目录）：
    python3 Tools/LocalTraining/v3_hands.py train   # 训练 H，断点在 .round/v3/H.pt
    python3 Tools/LocalTraining/v3_hands.py eval    # 生成 样张/GuideNet-V3/H 下的全幅、局部、手区、透明图与 report.json
"""
import argparse
import hashlib
import json
import time

import numpy as np
import torch
from torch.nn import functional as F
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, maximum_filter, distance_transform_edt, label

from guide_v3 import (OUT, CACHE, SEED, BATCH, PATCH, PERIOD, SCALES, ROOT, GuideV3, sample,
                      evaluate, save, dev, train, manifest, device, predict)
from round_train import item, TEST, SKIP
from v3_mobile import render
from v3_texture import attenuate
from v3_preview import load, EXTRA, sources, board, centers, protected
from v3_recover import repair
from hand_study import regions, local_f1, resize
from round_field import stats
from paired_guides import metrics

TAG = "H"
HIGH = 1344          # 手区高分辨率训练尺度（长边）
SIDES = (1152, 1536)  # 推理时手区重推理的长边
assert not ({r["id"] for r in train+dev+EXTRA} & (TEST | SKIP.keys()))


# ---------- 训练 ----------

def halo(name, size):
    """手点周围较大的邻域，用来找握持的道具和手与道具的交界。"""
    w, h = size
    plane = np.zeros((h, w), np.float32)
    for hand in json.loads((ROOT/(name+".json")).read_text())["hands"]:
        xy = np.array([v[:2] for v in hand.values() if v[2] >= .32])
        if len(xy) < 6:
            continue
        xy = xy*size
        seeds = np.ones((h, w), bool)
        u, v = np.rint(xy).astype(int).T
        seeds[v.clip(0, h-1), u.clip(0, w-1)] = False
        sigma = max(4., .45*np.ptp(xy, axis=0).max())
        np.maximum(plane, np.exp(-.5*(distance_transform_edt(seeds)/sigma)**2), out=plane)
    return plane


def weighted(r, side):
    """在 F 的目标上追加第三个通道：道具笔画 ×3，手与道具/人物边界的接触笔画 ×2.5。"""
    x, y, points, hands = sample(r, side, "F")
    size = tuple(x.shape[-2:][::-1])
    near = halo(r["id"], size) > .25
    ink = y[0].numpy() > .4
    person = blur(x[3].numpy(), 2)
    prop = ink & near & (person < .5)
    contact = ink & near & (np.abs(person-.5) < .35)
    extra = 1+2*prop+1.5*contact
    y = torch.cat([y, torch.from_numpy(extra.astype(np.float32))[None]])
    return x, y, points, hands, dict(prop=int(prop.sum()), contact=int(contact.sum()))


def crop(x, y, i, j, rng):
    h, w = x.shape[-2:]
    i = int(np.clip(i-rng.integers(40, PATCH-40), 0, h-PATCH))
    j = int(np.clip(j-rng.integers(40, PATCH-40), 0, w-PATCH))
    parts = [t[:, i:i+PATCH, j:j+PATCH] for t in (x, y)]
    if rng.random() < .5:
        parts = [a.flip(-1) for a in parts]
    return parts


def batch(data, high, rng):
    samples = []
    for k in range(BATCH):
        # 每批第一块有 60% 概率取自 1344 尺度、以手点为中心的高分辨率裁片。
        if k == 0 and high and rng.random() < .6:
            x, y, points, hands = high[rng.integers(len(high))]
            h, w = x.shape[-2:]
            u, v = hands[rng.integers(len(hands))]
            samples.append(crop(x, y, int(v*h), int(u*w), rng))
            continue
        x, y, points, hands = data[rng.integers(len(data))]
        h, w = x.shape[-2:]
        choice = rng.random()
        if hands and choice < .34:
            u, v = hands[rng.integers(len(hands))]
            i, j = int(v*h), int(u*w)
        elif choice < .89 and len(points):
            i, j = points[rng.integers(len(points))]
        else:
            i, j = rng.integers(h), rng.integers(w)
        samples.append(crop(x, y, i, j, rng))
    x, y = [torch.stack(parts) for parts in zip(*samples)]
    x[:, :3].mul_(rng.uniform(.75, 1.25)).add_(rng.uniform(-.09, .09)).clamp_(0, 1)
    return x.to(device), y.to(device)


def objective(logits, y, x):
    target, extra = y[:, :2], y[:, 2:3]
    p = logits.sigmoid()
    weight = (1+1.5*x[:, 6:7])*extra
    bce = F.binary_cross_entropy_with_logits(logits, target, reduction="none")
    axes = (0, 2, 3)
    dice = (2*(p*target*weight).sum(axes)+1)/(((p+target)*weight).sum(axes)+1)
    loss = (bce*weight*(1+2*target)).mean(axes)+1-dice
    return loss[0]+.45*loss[1]


def run_train():
    CACHE.mkdir(parents=True, exist_ok=True)
    torch.manual_seed(SEED)
    rng = np.random.default_rng(SEED)
    model = GuideV3().to(device)
    model.load_state_dict(torch.load(OUT/"F-1848.pt", map_location="cpu", weights_only=True))
    lr, periods = .0003, 6
    config = dict(tag=TAG, init="F-1848", manifest=hashlib.sha256(manifest.read_bytes()).hexdigest(),
                  seed=SEED, params=sum(p.numel() for p in model.parameters()), device=device, lr=lr,
                  scales=list(SCALES), high=HIGH, patch=PATCH, batch=BATCH, period=PERIOD, periods=periods,
                  weights=dict(prop=3, contact=2.5))
    print(config, flush=True)
    opt = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=.005)
    path = CACHE/(TAG+".pt")
    log = []
    if path.exists():
        state = torch.load(path, map_location="cpu", weights_only=True)
        if config != state["config"]:
            raise ValueError("Incompatible checkpoint")
        model.load_state_dict(state["weights"])
        opt.load_state_dict(state["optimizer"])
        rng.bit_generator.state = state["rng"]
        log = state["log"]
    prep = time.monotonic()
    validation = {r["id"]: sample(r, 768) for r in dev}
    data, counts = [], dict(prop=0, contact=0)
    for side in SCALES:
        for r in train:
            x, y, points, hands, n = weighted(r, side)
            data.append((x, y, points, hands))
            if side == SCALES[-1]:
                counts = {k: counts[k]+n[k] for k in counts}
    high = []
    for r in train:
        x, y, points, hands, _ = weighted(r, HIGH)
        if hands:
            high.append((x, y, points, hands))
    prep = round(time.monotonic()-prep, 1)
    print("prep", prep, "s; high-res hand images", len(high), "; weighted px @896", counts, flush=True)
    start = time.monotonic()-(log[-1]["seconds"] if log else 0)
    # 第 0 步（F-1848 原样）作为对照。
    if not log:
        base = evaluate(model, validation)
        print("F-1848 dev raw F1", base["mean"], flush=True)
    for epoch in range(len(log), periods):
        model.train()
        loss_sum = 0
        for group in opt.param_groups:
            group["lr"] = lr*(.1+.9*np.cos(epoch*np.pi/(2*periods))**2).item()
        for _ in range(PERIOD):
            x, y = batch(data, high, rng)
            loss = objective(model(x), y, x)
            opt.zero_grad(set_to_none=True)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 2.)
            opt.step()
            loss_sum = loss_sum+loss.detach()
        step = (epoch+1)*PERIOD
        entry = dict(step=step, loss=round(loss_sum.item()/PERIOD, 6), **evaluate(model, validation))
        entry["seconds"] = round(time.monotonic()-start, 2)
        log.append(entry)
        print(step, entry["loss"], entry["mean"], entry["seconds"], flush=True)
        save(model.state_dict(), CACHE/f"{TAG}-{step}.pt")
        save(dict(config=config, log=log, weights=model.state_dict(), optimizer=opt.state_dict(),
                  rng=rng.bit_generator.state), path)
    best = max(log, key=lambda e: e["mean"])["step"]
    save(torch.load(CACHE/f"{TAG}-{best}.pt", map_location="cpu", weights_only=True), OUT/f"{TAG}-{best}.pt")
    (OUT/(TAG+".json")).write_text(json.dumps(dict(config=config, prep_seconds=prep, weighted_px_896=counts,
                                                   log=log, best=best), indent=2)+"\n")


# ---------- 推理与对照 ----------

def boxes(hands, size):
    """与 regions() 相同的手部筛选条件；方框边长为手点跨度的 2.2 倍，包含握持的道具。"""
    w, h = size
    found = []
    for hand in hands:
        if len(hand) < 10:
            continue
        pts = np.array(list(hand.values()))
        if pts[:, 2].mean() < .28:
            continue
        xy = pts[:, :2]*size
        c = (xy.min(0)+xy.max(0))/2
        half = max(np.ptp(xy, axis=0).max()*1.1, .09*max(size))
        found.append([c[0]-half, c[1]-half, c[0]+half, c[1]+half])
    merged = True
    while merged:
        merged = False
        for i in range(len(found)):
            for j in range(i+1, len(found)):
                a, b = found[i], found[j]
                if a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]:
                    found[i] = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
                    found.pop(j)
                    merged = True
                    break
            if merged:
                break
    return [[max(0, int(b[0])), max(0, int(b[1])), min(w, int(np.ceil(b[2]))), min(h, int(np.ceil(b[3])))]
            for b in found]


def layer_768(model, feats, size, guard):
    p = predict(model, feats).numpy()
    hand = feats[6].numpy()
    return Image.composite(render(p, size, hand), render(attenuate(p, feats), size, hand), guard)


def hires(model, r, info, base, guard, side, pad=32, limit=False):
    """在长边 side 的输入上只裁手区重推理，按原尺度渲染后羽化贴回 768 渲染结果。"""
    feats = repair(sample(dict(id=r["id"], photo=r["photo"]), side)[0])
    h, w = feats.shape[-2:]
    scale = base.width/w
    layer = base.copy()
    found = boxes(info["hands"], (w, h))
    for b in found:
        x0, y0, x1, y1 = max(0, b[0]-pad), max(0, b[1]-pad), min(w, b[2]+pad), min(h, b[3]+pad)
        part = feats[:, y0:y1, x0:x1]
        p = predict(model, part).numpy()
        box = [round(v*scale) for v in (x0, y0, x1, y1)]
        size = (box[2]-box[0], box[3]-box[1])
        hand = part[6].numpy()
        piece = Image.composite(render(p, size, hand), render(attenuate(p, part), size, hand), guard.crop(box))
        inner = np.zeros(p.shape, np.float32)
        inner[b[1]-y0+8:b[3]-y0-8, b[0]-x0+8:b[2]-x0-8] = 1
        weight = resize(blur(inner, 6), size).clip(0, 1)
        if limit:
            # 只在手周保护区内替换，方框里其余衣物仍用 768 渲染，减少印花被高分辨率放大。
            weight = weight*np.asarray(guard.crop(box), np.float32)/255
        mask = Image.fromarray(np.uint8(255*weight))
        layer.paste(Image.composite(piece, layer.crop(box), mask), box[:2])
    return layer, [[round(v*scale) for v in b] for b in found]


LAYERS = CACHE/"H-layers"
CHOICE = "F+1152"
ORDER = ["F", "F+1152", "F+1152g", "F+1536", "H", "H+1152"]


def grid(src, ref, final, b, path, w=420):
    """手区放大：两行四列，线稿压在深色底上，便于看指缝、握点和道具。"""
    side = max(b[2]-b[0], b[3]-b[1])
    cx, cy = (b[0]+b[2])//2, (b[1]+b[3])//2
    box = (cx-side//2, cy-side//2, cx+side//2, cy+side//2)
    dark = Image.new("RGBA", src.size, "#242529")
    tiles = [("PHOTO", src), ("TARGET", Image.alpha_composite(dark, ref))]
    tiles += [(k, Image.alpha_composite(dark, final[k])) for k in ORDER]
    out = Image.new("RGB", (4*w, 2*(w+28)), "#242529")
    from PIL import ImageDraw
    for i, (text, im) in enumerate(tiles):
        x, y = (i % 4)*w, (i//4)*(w+28)
        out.paste(im.crop(box).resize((w, w), Image.Resampling.LANCZOS).convert("RGB"), (x, y+28))
        ImageDraw.Draw(out).text((x+8, y+5), text, font_size=16, fill="#fff3db")
    path.parent.mkdir(parents=True, exist_ok=True)
    out.save(path, quality=93)


def overlays(src, ref, final, b, path, w=400):
    """手区叠加：线稿按同一画幅压回原照，对照位置与握持关系。"""
    side = max(b[2]-b[0], b[3]-b[1])
    cx, cy = (b[0]+b[2])//2, (b[1]+b[3])//2
    box = (cx-side//2, cy-side//2, cx+side//2, cy+side//2)
    tiles = [("PHOTO", src)] + [(k+" OVERLAY", Image.alpha_composite(src, final[k])) for k in ("F", "F+1152", "F+1536")]
    tiles.append(("TARGET OVERLAY", Image.alpha_composite(src, ref)))
    out = Image.new("RGB", (len(tiles)*w, w+28), "#242529")
    from PIL import ImageDraw
    for i, (text, im) in enumerate(tiles):
        out.paste(im.crop(box).resize((w, w), Image.Resampling.LANCZOS).convert("RGB"), (i*w, 28))
        ImageDraw.Draw(out).text((i*w+8, 5), text, font_size=16, fill="#fff3db")
    path.parent.mkdir(parents=True, exist_ok=True)
    out.save(path, quality=93)


def hand_width(layer, roi):
    a = np.asarray(layer.getchannel("A")) > 85
    a &= resize(roi, layer.size) > .5
    if not a.any():
        return None
    d = distance_transform_edt(a)
    peaks = d[a & (d == maximum_filter(d, 3))]
    return round(float(2*np.median(peaks)), 2)


def run_eval():
    record = json.loads((OUT/(TAG+".json")).read_text())
    nets = {"F": load(GuideV3(), OUT/"F-1848.pt"), "H": load(GuideV3(), OUT/f"{TAG}-{record['best']}.pt")}
    out = OUT/TAG
    report, timing = {}, {}
    for r in dev+EXTRA:
        name = r["id"]
        print(name, flush=True)
        src, ref, info = sources(r)
        feats = repair(sample(dict(id=name, photo=r["photo"]), 768)[0])
        roi = regions(info["hands"], tuple(feats.shape[-2:][::-1]))
        guard = Image.fromarray(np.uint8(255*resize(blur(maximum_filter((roi > .15).astype(np.float32), 23), 3),
                                                    src.size).clip(0, 1)))
        layers, found = {}, []
        for key, net in nets.items():
            t = time.monotonic()
            base = layer_768(net, feats, src.size, guard)
            timing.setdefault(key, []).append(time.monotonic()-t)
            layers[key] = base
            for side in SIDES:
                t = time.monotonic()
                layers[f"{key}+{side}"], found = hires(net, r, info, base, guard, side)
                timing.setdefault(f"{key}+{side}", []).append(time.monotonic()-t)
            if key == "F":
                t = time.monotonic()
                layers["F+1152g"], _ = hires(net, r, info, base, guard, 1152, limit=True)
                timing.setdefault("F+1152g", []).append(time.monotonic()-t)
        final = {k: protected(v, info["faces"], feats[7].numpy(), feats.numpy())[1] for k, v in layers.items()}
        for k, im in final.items():
            # 全部变体只存本地缓存；样张目录只放 CHOICE 的透明图，避免重复大文件入库。
            folder = LAYERS/k
            folder.mkdir(parents=True, exist_ok=True)
            im.save(folder/(name+".png"))
        (out/"透明").mkdir(parents=True, exist_ok=True)
        final[CHOICE].save(out/"透明"/(name+".png"))
        show = ["F", "F+1152", "F+1152g", "F+1536"]
        panels = [src]+[final[k] for k in show]+[ref, Image.alpha_composite(src, final[CHOICE])]
        labels = ["TRAIN ONLY" if name == "IMG_6332" else "PHOTO", "F LOCAL (BASE)", "F + HAND 1152",
                  "F + HAND 1152 GUARD", "F + HAND 1536", "TARGET", CHOICE+" OVERLAY"]
        board(panels, labels, out/"全幅"/(name+".jpg"), 400)
        u, v = centers[name]
        cx, cy = round(u*src.width), round(v*src.height)
        d = min(315, cx, cy, src.width-cx, src.height-cy)
        board([im.crop((cx-d, cy-d, cx+d, cy+d)) for im in panels], labels, out/"局部"/(name+".jpg"), 380)
        for n, b in enumerate(found):
            grid(src, ref, final, b, out/"手区"/f"{name}-{n+1}.jpg")
            overlays(src, ref, final, b, out/"叠加"/f"{name}-{n+1}.jpg")
        if r.get("split") == "dev":
            x, y = sample(r, 768)
            z = repair(x)
            no_hand = z.clone()
            no_hand[6:] = 0
            no_hand[5] = item(r, 768)[0][5]
            entry = dict(render={k: stats(im, ref) for k, im in final.items()},
                         hands={k: local_f1([src, final["F"], im, ref], roi) for k, im in final.items()},
                         hand_width={k: hand_width(im, roi) for k, im in final.items()},
                         raw_F=metrics(predict(nets["F"], z), y[0]), raw_H=metrics(predict(nets["H"], z), y[0]),
                         raw_H_nohand=metrics(predict(nets["H"], no_hand), y[0]),
                         raw_F_nohand=metrics(predict(nets["F"], no_hand), y[0]))
            report[name] = entry
    keys = list(next(iter(report.values()))["render"])
    summary = {}
    for k in keys:
        hands = [v["hands"][k][1] for v in report.values() if v["hands"][k] != "N/A"]
        widths = [v["hand_width"][k] for v in report.values() if v["hand_width"][k]]
        summary[k] = dict(f1=round(float(np.mean([v["render"][k]["f1"] for v in report.values()])), 4),
                          hands=round(float(np.mean(hands)), 4), hand_images=len(hands),
                          width=round(float(np.mean([v["render"][k]["width"] for v in report.values()])), 3),
                          hand_width=round(float(np.mean(widths)), 3),
                          components=round(float(np.mean([v["render"][k]["components"] for v in report.values()])), 1),
                          seconds=round(float(np.mean(timing[k])), 3))
    for m in ("raw_F", "raw_H", "raw_F_nohand", "raw_H_nohand"):
        summary[m] = round(float(np.mean([v[m]["f1"] for v in report.values()])), 4)
    (out/"report.json").write_text(json.dumps(dict(summary=summary, images=report), indent=2, ensure_ascii=False)+"\n")
    print(json.dumps(summary, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=["train", "eval"])
    mode = parser.parse_args().mode
    run_train() if mode == "train" else run_eval()
