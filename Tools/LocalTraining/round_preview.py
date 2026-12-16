"""Full-frame, detail and rendering ablations for the expanded set."""
import json
import sys
import torch
import numpy as np
from PIL import Image, ImageDraw, ImageOps
from round_train import GuideV2, base, predict, item, dev, OUT, WORK, ROOT, read
from paired_guides import GuideNet
from stroke_study import GPT
from expand_preview import render
from v2_preview import calibrated
from semantic_preview import score
from face_overlay import face_overlay

centers = {"002": (.52, .37), "020": (.46, .55), "026": (.3, .71), "030": (.55, .62),
           "038": (.62, .36), "IMG_6285": (.54, .21), "IMG_6290": (.69, .52),
           "咖啡馆双人自拍": (.42, .72), "淡奶油色女孩": (.39, .38), "IMG_6332": (.51, .49)}


def board(images, labels, path, w):
    h = round(images[0].height*w/images[0].width)
    out = Image.new("RGB", (len(images)*w, h+32), "#242529")
    for i, (im, label) in enumerate(zip(images, labels)):
        panel = im.resize((w, h), Image.Resampling.LANCZOS)
        out.paste(panel, (i*w, 32), panel)
        ImageDraw.Draw(out).text((i*w+10, 6), label, font_size=16, fill="#fff3db")
    path.parent.mkdir(exist_ok=True, parents=True)
    out.save(path, quality=95, subsampling=0)


def compare(r, models, winner):
    name = r["id"]
    src = ImageOps.contain(read(r["photo"]).convert("RGBA"), (1536, 1536))
    ref = read(r["guide"]).convert("RGBA").resize(src.size)
    faces = json.loads((ROOT/(name+".json")).read_text())["faces"]
    inputs = {s: item(r, s)[0] for s in (512, 768)}
    images, results = {}, {}
    for key, model in models.items():
        for side, x in inputs.items():
            if key == "9":
                if side == 768:
                    continue
                x = x[:4]
            suffix = "-512" if side == 512 and key != "9" else ""
            np.save(WORK/f"{name}-{key}{suffix}.npy", predict(model, x).numpy())
        raw = render(WORK, name, key).resize(src.size)
        mixed = raw if key == "9" else calibrated(ROOT, WORK, name, key)[0].resize(src.size)
        final = mixed if key == "9" else face_overlay(mixed, faces)
        images[key] = final
        if r.get("split") == "dev":
            results[key] = [score(im, ref) for im in (raw, mixed, final)]
        if key == winner:
            board([src, raw, mixed, final, ref], ["PHOTO", "768", "MIX", "+ AXES", "TARGET"],
                  OUT/"分解"/(name+".jpg"), 390)
            (OUT/"透明").mkdir(exist_ok=True)
            final.save(OUT/"透明"/(name+".png"))
    panels = [src, *images.values(), ref, Image.alpha_composite(src, images[winner])]
    labels = ["TRAIN ONLY" if name == "IMG_6332" else "PHOTO", "9 PAIRS", "A / V2",
              *list(images)[2:], "TARGET", winner+" OVERLAY"]
    board(panels, labels, OUT/"全幅"/(name+".jpg"), 420)
    u, v = centers[name]
    x, y = round(u*src.width), round(v*src.height)
    radius = min(315, x, y, src.width-x, src.height-y)
    box = x-radius, y-radius, x+radius, y+radius
    board([im.crop(box) for im in panels], labels, OUT/"局部"/(name+".jpg"), 410)
    return results


if __name__ == "__main__":
    paths = {"9": "样张/九组微调/guide-300.pt", "A": base}
    for tag in sys.argv[1:]:
        best = json.loads((OUT/(tag+".json")).read_text())["best"]
        file = f"{tag}-{best}.pt"
        paths[tag] = WORK/file if (WORK/file).exists() else OUT/file
    models = {}
    for tag, path in paths.items():
        m = GuideNet() if tag == "9" else GuideV2()
        m.load_state_dict(torch.load(path, map_location="cpu", weights_only=True))
        models[tag] = m.eval()
    extra = [dict(id=n, photo=f"例子/{n}.jpg", guide=f"样张/GPT-Image/{g}.png") for n, g in GPT.items()]
    extra.append(dict(id="IMG_6332", photo="例子/PoseGuides-10/IMG_6332.JPG",
                      guide="例子/PoseGuides-10/07_IMG_6332.png"))
    report = {}
    for r in dev+extra:
        print(r["id"])
        result = compare(r, models, sys.argv[-1])
        if result:
            report[r["id"]] = result
    (OUT/"render.json").write_text(json.dumps(report, indent=2)+"\n")
