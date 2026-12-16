"""Narrow existing line predictions one thinning iteration at their native size."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image


def refine(image):
    alpha = np.asarray(image.getchannel("A"))
    initial = alpha > 0
    ink = np.pad(initial, 1)
    for phase in (0, 1):
        # Clockwise from north. Remove simple boundary points only, preserving tips and junctions.
        n = [np.roll(ink, shift, axis=(0, 1)) for shift in
             [(1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1)]]
        degree = np.sum(n, axis=0)
        crossings = np.sum([~n[i] & n[(i+1) % 8] for i in range(8)], axis=0)
        removable = (degree >= 2) & (degree <= 6) & (crossings == 1)
        if phase == 0:
            removable &= ~(n[0] & n[2] & n[4]) & ~(n[2] & n[4] & n[6])
        else:
            removable &= ~(n[0] & n[2] & n[6]) & ~(n[0] & n[4] & n[6])
        ink[removable] = False
    # Feather the retired boundary instead of cutting away the original contour.
    result = image.copy()
    result.putalpha(Image.fromarray(np.where(ink[1:-1, 1:-1], alpha, alpha * .22).astype('uint8')))
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    with Image.open(args.source) as source:
        refine(source.convert("RGBA")).save(args.output)
