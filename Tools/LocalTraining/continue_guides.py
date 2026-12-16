"""Compare two continuations from the nine-pair checkpoint."""
import sys
from pathlib import Path

import numpy as np
import torch
from torch.nn import functional as F

from expand_guides import OLD, NEW, photo, validation, evaluate
from semantic_inputs import features, training_item, focused_patches
from paired_guides import GuideNet, sample, patches


def train(masks, out, mode):
    out.mkdir(parents=True, exist_ok=True)
    torch.manual_seed(173)
    torch.set_num_threads(4)
    rng = np.random.default_rng(173)
    dev = validation(masks)
    assert mode in ("control", "semantic")
    model = GuideNet()
    model.load_state_dict(torch.load("样张/九组微调/guide-300.pt", map_location="cpu", weights_only=True))
    sampler = patches
    if mode == "semantic":
        first = torch.nn.Conv2d(6, 12, 3, padding=1)
        with torch.no_grad():
            first.weight.zero_()
            first.weight[:, :4].copy_(model.detail[0].weight)
            first.bias.copy_(model.detail[0].bias)
        model.detail[0] = first
        dev = {k: features(masks, k, pair) for k, pair in dev.items()}
        data = [training_item(masks, photo(n).stem, sample(photo(n), masks, side))
                for side in (512, 768) for n in OLD + NEW]
        sampler = focused_patches
    else:
        data = [sample(photo(n), masks) for n in OLD + NEW]
    evaluate(model, dev, out, 0)
    opt = torch.optim.Adam(model.parameters(), lr=.0003)
    for step in range(1, 901):
        x, y = sampler(data, rng)
        logits = model(x)
        soft = torch.maximum(y, .55*F.max_pool2d(y, 3, 1, 1))
        prob = logits.sigmoid()
        dice = (2*(prob*soft).sum()+1)/(prob.sum()+soft.sum()+1)
        loss = F.binary_cross_entropy_with_logits(logits, soft, pos_weight=torch.tensor(2.)) + 1-dice
        opt.zero_grad()
        loss.backward()
        opt.step()
        if step % 300 == 0:
            evaluate(model, dev, out, step)
            torch.save(model.state_dict(), out/f"guide-{step}.pt")


if __name__ == "__main__":
    root = Path(sys.argv[1])
    train(root, root/sys.argv[2], sys.argv[2])
