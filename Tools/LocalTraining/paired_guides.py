"""Local paired experiment. Usage: python paired_guides.py PHOTO_DIR VISION_MASK_DIR OUTPUT_DIR"""
import argparse
import json
from pathlib import Path

import numpy as np
import torch
from PIL import Image, ImageOps
from torch import nn
from torch.nn import functional as F

# Hold out whole compositions, including every crop derived from these photos.
HELD_OUT = {"IMG_6290", "IMG_6285"}


def block(inputs, outputs):
    return nn.Sequential(nn.Conv2d(inputs, outputs, 3, padding=1), nn.ReLU(),
                         nn.Conv2d(outputs, outputs, 3, padding=1), nn.ReLU())


class GuideNet(nn.Module):
    def __init__(self):
        super().__init__()
        self.detail = block(4, 12)
        self.middle = block(12, 24)
        self.context = block(24, 32)
        self.decode = block(56, 24)
        self.stroke = nn.Sequential(block(36, 12), nn.Conv2d(12, 1, 1))

    def forward(self, image):
        detail = self.detail(image)
        middle = self.middle(F.avg_pool2d(detail, 2))
        context = self.context(F.avg_pool2d(middle, 2))
        up = F.interpolate(context, size=middle.shape[-2:], mode="bilinear", align_corners=False)
        decoded = self.decode(torch.cat([up, middle], dim=1))
        up = F.interpolate(decoded, size=detail.shape[-2:], mode="bilinear", align_corners=False)
        return self.stroke(torch.cat([up, detail], dim=1))


def sample(photo, mask_dir, side=512):
    source = ImageOps.exif_transpose(Image.open(photo)).convert("RGB")
    guide_path, = photo.parent.glob("*_" + photo.stem + ".png")
    guide = Image.open(guide_path)
    assert source.size == guide.size and "A" in guide.getbands()
    image = ImageOps.contain(source, (side, side))
    # These RGBA guides include translucent shadows and underpainting.
    # Supervise visible ivory strokes, not their dark halo.
    rgba = np.array(guide.convert("RGBA"), dtype=np.float32)/255
    light = rgba[:, :, :3].mean(axis=2) * rgba[:, :, 3]
    stroke = Image.fromarray(np.uint8(np.clip((light-.30)/.55,0,1)*255))
    alpha = np.array(stroke.resize(image.size, Image.Resampling.LANCZOS))
    # The decorative frame is drawn at the canvas edge on every target.
    alpha[:6] = alpha[-6:] = alpha[:, :6] = alpha[:, -6:] = 0
    mask = Image.open(mask_dir / (photo.stem + "-person.png")).convert("L").resize(image.size)
    features = torch.from_numpy(np.dstack((image, mask))).permute(2, 0, 1).float()/255
    target = torch.from_numpy(alpha).float().unsqueeze(0)/255
    return features, target


def patches(data, rng):
    inputs, targets = [], []
    for _ in range(6):
        x, y = data[rng.integers(len(data))]
        h, w = y.shape[-2:]
        points = torch.nonzero(y[0] > .15)
        if rng.random() < .75 and len(points):
            row, col = points[rng.integers(len(points))].tolist()
        else:
            row, col = rng.integers(h), rng.integers(w)
        row = int(np.clip(row-rng.integers(24,72), 0, h-96))
        col = int(np.clip(col-rng.integers(24,72), 0, w-96))
        a, b = x[:,row:row+96,col:col+96], y[:,row:row+96,col:col+96]
        if rng.random() < .5:
            a, b = a.flip(-1), b.flip(-1)
        inputs.append(a)
        targets.append(b)
    return torch.stack(inputs), torch.stack(targets)


def ink_layer(alpha):
    mask = Image.fromarray(np.uint8(alpha.numpy().clip(0,1)*255))
    layer = Image.new("RGBA", mask.size, (255,242,215))
    layer.putalpha(mask)
    return layer


def metrics(prediction, target):
    pred = prediction > .5
    true = target > .15
    def overlap(a,b):
        near = F.max_pool2d(b.float()[None,None],7,1,3)[0,0] > 0
        return (a & near).sum().item()/max(a.sum().item(),1)
    p,r = overlap(pred,true),overlap(true,pred)
    return {"precision":round(p,3),"recall":round(r,3),"f1":round(2*p*r/max(p+r,1e-9),3)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("photos","masks","out"):
        parser.add_argument(key,type=Path)
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True,parents=True)
    torch.manual_seed(72)
    torch.set_num_threads(3)
    rng = np.random.default_rng(72)
    photos = sorted(args.photos.glob("*.JPG"))
    assert HELD_OUT <= {p.stem for p in photos}
    training = [sample(p,args.masks) for p in photos if p.stem not in HELD_OUT]
    model = GuideNet()
    optimizer = torch.optim.Adam(model.parameters(),lr=.002)
    for _ in range(1200):
        x,y = patches(training,rng)
        logits = model(x)
        # Soften the supervision slightly because the artist's trace can move.
        soft = torch.maximum(y, .55*F.max_pool2d(y,3,1,1))
        probability = logits.sigmoid()
        dice = (2*(probability*soft).sum()+1)/(probability.sum()+soft.sum()+1)
        loss = F.binary_cross_entropy_with_logits(logits,soft,pos_weight=torch.tensor(2.)) + (1-dice)
        optimizer.zero_grad()
        loss.backward()
        optimizer.step()
    model.eval()
    torch.save(model.state_dict(),args.out/"本地试训.pt")
    sheet = Image.new("RGB",(4*280,len(HELD_OUT)*380),"#272727")
    report = {"train":[p.name for p in photos if p.stem not in HELD_OUT],"test":{}}
    with torch.no_grad():
        for i,p in enumerate(p for p in photos if p.stem in HELD_OUT):
            x,y = sample(p,args.masks)
            pred = model(x[None]).sigmoid()[0,0]
            line = ink_layer(pred * (pred>.5))
            line.save(args.out/(p.stem+"-预测.png"))
            src = Image.fromarray(np.uint8(x[:3].permute(1,2,0).numpy()*255))
            overlay = Image.alpha_composite(Image.blend(src,Image.new("RGB",src.size),.5).convert("RGBA"),line)
            for j,img in enumerate([src,line,overlay,ink_layer(y[0])]):
                thumb = ImageOps.contain(img.convert("RGBA"),(274,374))
                sheet.paste(thumb,(j*280+(280-thumb.width)//2,i*380),thumb)
            mask = x[3:4]
            border = F.max_pool2d(mask,3,1,1) + F.max_pool2d(-mask,3,1,1)
            report["test"][p.name] = {"trained":metrics(pred,y[0]), "mask_boundary":metrics(border[0],y[0])}
    sheet.save(args.out/"留出对照.jpg",quality=94)
    (args.out/"结果.json").write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n")
    print(report)


if __name__ == "__main__":
    main()
