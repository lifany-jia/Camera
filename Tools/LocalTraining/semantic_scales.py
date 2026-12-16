"""Inspect multi-scale predictions of six-channel checkpoints on development photos."""
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageOps
import torch

from expand_guides import DEV, photo
from paired_guides import GuideNet
from semantic_inputs import features
from tile_predict import tiled


@torch.inference_mode()
def main(root):
    torch.set_num_threads(4)
    model = GuideNet()
    model.detail[0] = torch.nn.Conv2d(6, 12, 3, padding=1)
    out = root/"semantic"
    for path in [photo(n) for n in DEV] + sorted(Path("例子").glob("*.jpg")):
        src = ImageOps.exif_transpose(Image.open(path)).convert("RGB")
        mask = Image.open(root/(path.stem+"-person.png")).convert("L")
        for side in (768, 1024):
            im = ImageOps.contain(src, (side, side))
            x = torch.from_numpy(np.dstack((im, mask.resize(im.size)))).permute(2, 0, 1).float()/255
            x, _ = features(root, path.stem, (x, None))
            h, w = x.shape[-2:]
            x = torch.nn.functional.pad(x[None], (0, -w%4, 0, -h%4))
            for step in (300, 600, 900):
                model.load_state_dict(torch.load(out/f"guide-{step}.pt", map_location="cpu", weights_only=True))
                p = tiled(model, x).sigmoid()[:h, :w]
                np.save(out/f"{path.stem}-{step}-{side}.npy", p.numpy())


if __name__ == "__main__":
    main(Path(sys.argv[1]))
