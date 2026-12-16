"""GuideNet overlapping tile inference. Pass a directory of Vision masks."""
from pathlib import Path
import sys

import numpy as np
import torch
from PIL import Image, ImageOps

from paired_guides import GuideNet


def tiled(model, x):
    # Pooling grid is aligned every four pixels. Discard context near tile edges.
    h, w = x.shape[-2:]
    result = torch.empty((h, w))
    for y in range(0, h, 448):
        for u in range(0, w, 448):
            top, left = max(y-32, 0), max(u-32, 0)
            tile = x[:, :, top:y+480, left:u+480]
            y0, x0 = y-top, u-left
            result[y:y+448, u:u+448] = model(tile)[0, 0, y0:y0+448, x0:x0+448]
    return result


@torch.inference_mode()
def main(folder):
    torch.set_num_threads(4)
    model = GuideNet()
    model.load_state_dict(torch.load("样张/六组配对试训/本地试训.pt", map_location="cpu", weights_only=True))
    model.eval()
    for photo in sorted(Path("例子").rglob("*.[jJ][pP][gG]")):
        src = ImageOps.exif_transpose(Image.open(photo)).convert("RGB")
        mask = Image.open(folder / (photo.stem+"-person.png")).convert("L")
        for side in (512, 1024):
            image = ImageOps.contain(src, (side, side), Image.Resampling.LANCZOS)
            data = np.dstack((image, mask.resize(image.size)))
            x = torch.from_numpy(data).permute(2, 0, 1)[None].float()/255
            h, w = x.shape[-2:]
            x = torch.nn.functional.pad(x, (0, -w%4, 0, -h%4))
            logits = tiled(model, x)
            if side == 1024 and photo.stem == "IMG_6285":
                torch.testing.assert_close(logits, model(x)[0, 0], atol=1e-4, rtol=1e-4)
            np.save(folder / f"{photo.stem}-{side}.npy", logits[:h, :w].sigmoid().numpy())
        print(photo.stem)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
