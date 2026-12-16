"""Optional display pass for the 1536-pixel research previews."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, maximum_filter


def face_overlay(layer, faces):
    size = layer.size
    mask = Image.new("L", size)
    axes = Image.new("L", tuple(2*v for v in size))
    for face in faces:
        if not all(face[k] for k in ("jaw", "left", "right", "nose")):
            continue
        jaw, left, right, nose = [np.asarray(face[k])*size for k in ("jaw", "left", "right", "nose")]
        eye = right.mean(0)-left.mean(0)
        if np.linalg.norm(eye) < 15 or len(nose) < 3:
            continue
        tangent = eye/np.linalg.norm(eye)
        down = np.array([-tangent[1], tangent[0]])
        center = nose[0]
        chin = jaw[len(jaw)//2]
        height = (chin-center) @ down
        if height < 21:
            continue
        span = (jaw-center) @ tangent
        upper = [jaw[-1]-.38*height*down, center-.82*height*down, jaw[0]-.38*height*down]
        ImageDraw.Draw(mask).polygon([tuple(v) for v in [*jaw, *upper]], 255)

        def stroke(points):
            ImageDraw.Draw(axes).line([tuple(2*v) for v in points], fill=215, width=7, joint="curve")

        stroke(jaw)
        stroke([center + tangent*v*(span.max() if v > 0 else -span.min())*.92
                - down*.085*height*v*v for v in np.linspace(-1, 1, 40)])
        stroke([center-.58*height*down, center, nose[2], chin])

    old = np.asarray(layer.getchannel("A"), np.float32)
    fade = gaussian_filter(maximum_filter(np.asarray(mask, np.float32), 23), 3)/255
    alpha = np.maximum(old*(1-fade), np.asarray(axes.resize(size, Image.Resampling.LANCZOS)))
    result = layer.copy()
    result.putalpha(Image.fromarray(alpha.astype("uint8")))
    return result
