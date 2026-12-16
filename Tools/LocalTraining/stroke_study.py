"""Run from the project root on macOS. Requires Pillow, NumPy and SciPy."""
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image, ImageDraw, ImageOps
from scipy.ndimage import gaussian_filter as blur, maximum_filter
from scipy.special import expit

OUT = Path("样张/连续概率")
EX = Path("例子")
GPT = {"咖啡馆双人自拍": "咖啡馆双人线稿", "淡奶油色女孩": "单人托脸-简化头发"}
CROPS = {"咖啡馆双人自拍": (105, 342), "淡奶油色女孩": (83, 125),
         "IMG_6291": (226, 8), "IMG_6288": (58, 307),
         "IMG_6285": (148, 70), "IMG_6290": (191, 184),
         "IMG_6286": (120, 265), "IMG_6287": (151, 231)}


def predict(tmp, photos):
    # Instrument a disposable source copy. Capture the very logits used by feather.
    source = Path("Camera/LocalPoseModel.swift").read_text()
    marker = "        var alpha = [UInt8]"
    if source.count(marker) != 1:
        raise ValueError("LocalPoseModel changed, check logit export")
    capture = """
        var raw = [Float]()
        for y in 0..<height {
            for x in 0..<width { raw.append(values[y*strides[2]+x*strides[3]]) }
        }
        let url = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("current.f32")
        try raw.withUnsafeBytes { try Data($0).write(to: url) }
"""
    model = tmp / "Model.swift"
    model.write_text(source.replace(marker, capture + marker))
    run(["swiftc", "-O", model, Path(__file__).with_name("StrokeStudy.swift"),
         "-o", tmp / "study"], check=True)
    run([tmp / "study", tmp, *photos], check=True)


def reconstruct(alpha, probability):
    # Retain thin strokes by raising the cutoff only in ink-dense neighborhoods.
    smooth = blur(alpha, .85)
    density = blur(alpha, 3)
    field = smooth + .42 * (blur(probability, .72) - .53)
    field -= .18 + .26 * density + .26 * blur(maximum_filter(smooth, 5), 1)
    size = (alpha.shape[1]*3, alpha.shape[0]*3)
    fine = np.asarray(Image.fromarray(field).resize(size, Image.Resampling.BICUBIC))
    t = np.clip(.5 + fine/.26, 0, 1)
    return Image.fromarray(np.uint8(170*t*t*(3-2*t)))


def sheet(panels, path, width, baseline="B8457D5", labels=None):
    height = round(width*panels[0].height/panels[0].width)
    board = Image.new("RGB", (5*width, height+36), "#222326")
    draw = ImageDraw.Draw(board)
    labels = labels or ["PHOTO", baseline, "CANDIDATE", "GPT IMAGE" if path.stem in GPT else "PAIRED", "OVERLAY"]
    for i, (im, label) in enumerate(zip(panels, labels)):
        thumb = im.resize((width, height), Image.Resampling.LANCZOS)
        board.paste(thumb, (i*width, 36), thumb)
        draw.text((i*width+10, 9), label, fill="#fff3db", font_size=16)
    board.save(path, quality=95, subsampling=0)


def compare(tmp, photo):
    name = photo.stem
    old = Image.open(tmp / (name+".png")).convert("RGBA")
    old.save(OUT / "基线" / (name+".png"))
    a = np.asarray(old.getchannel("A"), dtype=np.float32)/255
    p = expit(np.fromfile(tmp / (name+".f32"), np.float32).reshape(a.shape))
    assert np.array_equal(a > 0, p > .5)
    mask = reconstruct(a, p)
    new = Image.new("RGBA", mask.size, (255, 243, 219))
    new.putalpha(mask)
    new.save(OUT / "候选" / (name+".png"))
    target = (Path("样张/GPT-Image") / (GPT[name]+".png") if name in GPT
              else next(photo.parent.glob("*_"+name+".png")))
    src = ImageOps.exif_transpose(Image.open(photo)).convert("RGBA")
    size = (round(1536*src.width/src.height), 1536)
    src = src.resize(size, Image.Resampling.LANCZOS)
    base = old.resize(size, Image.Resampling.BILINEAR)
    line = new.resize(size, Image.Resampling.BILINEAR)
    panels = [src, base, line, Image.open(target).convert("RGBA").resize(size),
              Image.alpha_composite(src, line)]
    sheet(panels, OUT / "全幅" / (name+".jpg"), 540)
    x, y = CROPS[name]
    sx = size[0] / old.width
    box = (round(sx*x), 3*y, round(sx*(x+124)), 3*(y+136))
    sheet([im.crop(box) for im in panels], OUT / "局部" / (name+".jpg"), 480)
    b = np.asarray(mask, dtype=np.float32)/255
    near = maximum_filter(b, 7)[1::3, 1::3]
    print(name, round(float(b.sum()/9/a.sum()), 3), round(float((near[a>.49]>.25).mean()), 4))


if __name__ == "__main__":
    for folder in ("基线", "候选", "全幅", "局部"):
        (OUT / folder).mkdir(parents=True, exist_ok=True)
    photos = [EX / (key+".jpg") for key in GPT] + sorted((EX/"pose-guides").glob("*.JPG"))
    with TemporaryDirectory() as work:
        predict(Path(work), photos)
        for photo in photos:
            compare(Path(work), photo)
