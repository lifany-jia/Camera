"""Compare V2 inference scales and disable each added path without retraining."""
from pathlib import Path
import sys

import torch
from guide_v2 import GuideV2, check, development


@torch.no_grad()
def main(root, out):
    torch.set_num_threads(4)
    model = GuideV2().eval()
    for side in (512, 768, 1024):
        dev = list(development(root, side))
        for step in (300, 600, 900):
            weights = torch.load(out/f"v2-{step}.pt", map_location="cpu", weights_only=True)
            model.load_state_dict(weights)
            if side != 768:
                check(model, dev, out, f"{step}-{side}")
                continue
            for name in ("hand", "residual"):
                model.load_state_dict(weights)
                layer = getattr(model, name)[-1]
                layer.weight.zero_()
                layer.bias.zero_()
                check(model, dev, out, f"{step}-no-{name}")


if __name__ == "__main__":
    main(*map(Path, sys.argv[1:]))
