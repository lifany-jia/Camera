"""Extra Vision inputs and hand-centered sampling, independent of guide annotations."""
import json

import numpy as np
import torch
from PIL import Image, ImageDraw


def face_prior(faces, size):
    # Draw at 3x to preserve narrow axes on distant faces.
    canvas = Image.new("L", tuple(3*s for s in size))
    draw = ImageDraw.Draw(canvas)
    for face in faces:
        if not all(face[k] for k in ("jaw", "left", "right", "nose")):
            continue
        jaw, left, right, nose = [np.asarray(face[k])*size for k in ("jaw", "left", "right", "nose")]
        eyes = right.mean(0)-left.mean(0)
        if np.linalg.norm(eyes) < 5:
            continue
        tangent = eyes/np.linalg.norm(eyes)
        down = np.array([-tangent[1], tangent[0]])
        center = nose[0]
        chin = jaw[len(jaw)//2]
        height = (chin-center) @ down
        if height < 7:
            continue
        spans = (jaw-center) @ tangent
        def stroke(points, brightness):
            draw.line([tuple(p*3) for p in points], fill=brightness, width=5, joint="curve")
        stroke(jaw, 190)
        t = np.linspace(-1, 1, 41)
        stroke([center + tangent*(v*(spans.max() if v>0 else -spans.min())*.93)
                - down*(v*v*.085*height) for v in t], 255)
        stroke([center - .75*height*down, center, nose[min(2, len(nose)-1)], chin], 255)
    return canvas.resize(size, Image.Resampling.LANCZOS)


def features(root, name, pair):
    x, target = pair
    size = tuple(x.shape[-2:][::-1])
    info = json.loads((root/(name+".json")).read_text())
    axes = face_prior(info["faces"], size)
    fg = Image.open(root/(name+"-foreground.png")).convert("L").resize(size)
    extra = torch.from_numpy(np.stack([fg, axes])).float()/255
    return torch.cat([x, extra]), target


def training_item(root, name, pair):
    x, y = features(root, name, pair)
    info = json.loads((root/(name+".json")).read_text())
    hands = [v[:2] for hand in info["hands"] if len(hand) >= 10
             for v in hand.values() if v[2] >= .35]
    # Supplement the style annotations with aligned Vision axes only in training.
    target = torch.maximum(y, .85*x[5:6])
    return x, target, torch.nonzero(target[0] > .15).numpy(), hands


def focused_patches(data, rng):
    xs, ys = [], []
    for _ in range(6):
        x, y, ink, hands = data[rng.integers(len(data))]
        h, w = y.shape[-2:]
        choice = rng.random()
        if choice < .32 and hands:
            u, v = hands[rng.integers(len(hands))]
            row, col = int(v*h), int(u*w)
        elif choice < .85 and len(ink):
            row, col = ink[rng.integers(len(ink))]
        else:
            row, col = rng.integers(h), rng.integers(w)
        row = int(np.clip(row-rng.integers(24, 72), 0, h-96))
        col = int(np.clip(col-rng.integers(24, 72), 0, w-96))
        a = x[:, row:row+96, col:col+96]
        b = y[:, row:row+96, col:col+96]
        if rng.random() < .5:
            a, b = a.flip(-1), b.flip(-1)
        xs.append(a)
        ys.append(b)
    return torch.stack(xs), torch.stack(ys)
