"""Check V3 experiment integrity and summarize its registered development metrics."""
import hashlib
import json

import numpy as np
from PIL import Image
import torch

from guide_v3 import OUT, CACHE, dev, train, manifest, GuideV3
from round_train import TEST, SKIP, DEV
from v3_preview import EXTRA


def check_train(tag):
    record = json.loads((OUT/(tag+".json")).read_text())
    config = record["config"]
    assert config["manifest"] == hashlib.sha256(manifest.read_bytes()).hexdigest()
    assert [e["step"] for e in record["log"]] == [
        i*config["period"] for i in range(1, 1+config["periods"])]
    assert record["best"] == max(record["log"], key=lambda e: e["mean"])["step"]
    model = GuideV3()
    assert sum(p.numel() for p in model.parameters()) == config["params"]
    model.load_state_dict(torch.load(OUT/f"{tag}-{record['best']}.pt", weights_only=True, map_location="cpu"))
    checkpoint = CACHE/(tag+".pt")
    if checkpoint.exists():
        state = torch.load(checkpoint, weights_only=True, map_location="cpu")
        assert state["config"] == config and state["log"] == record["log"]
        model.load_state_dict(state["weights"])
        opt = torch.optim.AdamW(model.parameters())
        opt.load_state_dict(state["optimizer"])
        assert len(opt.state) == len(list(model.parameters()))
        rng = np.random.default_rng()
        rng.bit_generator.state = state["rng"]
        print(tag, "resume OK", len(opt.state), "parameter tensors")


def check_output(tag, root=OUT):
    folder = root/tag
    approved = {r["id"] for r in dev+EXTRA}
    for sub, pattern in [("全幅", "*.jpg"), ("局部", "*.jpg"), ("透明", "*.png")]:
        assert {p.stem for p in (folder/sub).glob(pattern)} == approved
    for path in (folder/"透明").glob("*.png"):
        with Image.open(path) as im:
            assert max(im.size) == 1536 and im.mode == "RGBA"
            lo, hi = im.getchannel("A").getextrema()
            assert lo == 0 and hi > 85
            assert im.getextrema()[:3] == ((255, 255), (243, 243), (219, 219))
    scores = json.loads((folder/"report.json").read_text())
    assert set(scores) == DEV
    first = next(iter(scores.values()))
    for name in first["render"]:
        means = {k: round(float(np.mean([r["render"][name][k] for r in scores.values()])), 4)
                 for k in ("f1", "width", "components", "coverage")}
        print(tag, name, means)
    print("hands", {k: v["hands"] for k, v in scores.items()})
    for key in first.keys()-{"hands", "render"}:
        print(key, np.mean([r[key]["f1"] for r in scores.values()]).round(4))


def check_all():
    assert len(train) == 42 and len(DEV) == len(TEST) == 7
    assert not ({r["id"] for r in train+dev+EXTRA} & (TEST | SKIP.keys()))
    for tag in ("E", "F"):
        check_train(tag)
        check_output(tag)
    check_output("校准")
    check_output("融合")
    check_output("单次")


def review():
    from v3_preview import sources, board, centers, PREV
    boards = []
    for name in ["咖啡馆双人自拍", "020", "026", "038", "淡奶油色女孩"]:
        r = next(r for r in dev+EXTRA if r["id"] == name)
        src, ref, _ = sources(r)
        d, new = [Image.open(folder/"透明"/(name+".png")) for folder in (PREV, OUT/"单次")]
        u, v = centers[name]
        x, y = round(u*src.width), round(v*src.height)
        radius = min(330, x, y, src.width-x, src.height-y)
        box = (x-radius, y-radius, x+radius, y+radius)
        panels = [im.crop(box) for im in [src, d, new, ref]]
        path = CACHE/f"{name}-review.jpg"
        board(panels, ["PHOTO", "V2 / D", "V3 / SINGLE", "TARGET"], path, 360)
        boards.append(Image.open(path))
    output = Image.new("RGB", (1440, len(boards)*392))
    for i, row in enumerate(boards):
        output.paste(row, (0, i*392))
    output.save(OUT/"重点对照.jpg", quality=95, subsampling=0)


if __name__ == "__main__":
    CACHE.mkdir(exist_ok=True, parents=True)
    check_all()
    review()
