"""Export the trained six-pair experiment for iOS 17 and later."""
from pathlib import Path

import coremltools as ct
import torch

from paired_guides import GuideNet

root = Path(__file__).resolve().parents[2]
model = GuideNet()
model.load_state_dict(torch.load(root / "样张/六组配对试训/本地试训.pt", map_location="cpu", weights_only=True))
model.eval()
with torch.no_grad():
    traced = torch.jit.trace(model, torch.zeros(1, 4, 512, 512))
    exported = ct.convert(
        traced,
        inputs=[ct.TensorType(name="photoAndMask", shape=(1, 4, 512, 512))],
        outputs=[ct.TensorType(name="logits")],
        minimum_deployment_target=ct.target.iOS17,
        compute_precision=ct.precision.FLOAT32,
        skip_model_load=True,
    )
exported.save(str(root / "Camera/PoseGuide.mlpackage"))
