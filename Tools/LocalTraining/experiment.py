"""Run from the repository root: python Tools/LocalTraining/experiment.py MODEL.onnx MASK_DIR OUT_DIR."""
import argparse
import json
from pathlib import Path

import cv2
import numpy as np
import onnxruntime as ort
from PIL import Image, ImageOps


def multiply(inputs, weights):
    return np.einsum("...i,ij->...j", inputs, weights)


def base_prediction(session, photo):
    image = np.asarray(ImageOps.contain(photo, (512, 512)))
    h, w = image.shape[:2]
    top, left = (512-h)//2, (512-w)//2
    padded = np.pad(image, ((top,512-h-top),(left,512-w-left),(0,0)), mode='edge')
    values = padded.transpose(2,0,1)[None].astype('float32') / 255
    prediction = session.run(None, {session.get_inputs()[0].name:values})[0].squeeze()
    return image, 1 - prediction[top:top+h,left:left+w]


def load_example(session, path, masks):
    photo = ImageOps.exif_transpose(Image.open(path)).convert('RGB')
    image, ink = base_prediction(session, photo)
    h, w = ink.shape
    def read_mask(kind):
        with Image.open(masks / (path.stem+'-'+kind+'.png')) as m:
            return np.asarray(m.convert('L').resize((w,h)),dtype='float32') / 255
    person, obj = read_mask('person'), read_mask('foreground')
    foreground = np.maximum(person,obj)
    base = np.clip(ink,0,1)*foreground
    gray = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY).astype('float32')/255
    columns = [ink, person, obj, obj-person, gray]
    for radius in [1,4,12]:
        columns.extend(cv2.GaussianBlur(channel,(0,0),radius) for channel in [ink,person,obj,gray])
    target = Image.open(path.with_name(path.stem+'姿态线稿.png')).getchannel('A')
    label = np.asarray(target.resize((w,h)))>64
    return image,base,np.stack(columns,axis=-1),label


def fit(features, label):
    # Style references contain small registration errors. Label a neighborhood around each stroke.
    nearby = cv2.distanceTransform((~label).astype('uint8'),cv2.DIST_L2,5) <= 3
    rng = np.random.default_rng(42)
    groups = [np.flatnonzero(nearby),np.flatnonzero(~nearby)]
    n = min(12000,*(len(g) for g in groups))
    rows = np.concatenate([rng.choice(g,n,replace=False) for g in groups])
    x=features.reshape(-1,features.shape[-1])[rows]
    y=nearby.ravel()[rows,None].astype('float32')
    mean=x.mean(0)
    scale=x.std(0)+.02
    x=(x-mean)/scale
    weights=rng.normal(0,.18,(x.shape[1],24)).astype('float32')
    bias=np.zeros(24,'float32')
    out=rng.normal(0,.18,(24,1)).astype('float32')
    intercept=np.zeros(1,'float32')
    for _ in range(1200):
        batch=rng.integers(len(x),size=256)
        z=x[batch]
        hidden=np.tanh(multiply(z, weights)+bias)
        prob=1/(1+np.exp(-np.clip(multiply(hidden, out)+intercept,-30,30)))
        error=(prob-y[batch])/len(z)
        back=(multiply(error, out.T))*(1-hidden**2)
        weights-=.06*(multiply(z.T, back)+.0003*weights)
        bias-=.06*back.sum(0)
        out-=.06*(multiply(hidden.T, error)+.0003*out)
        intercept-=.06*error.sum(0)
    return dict(mean=mean,scale=scale,weights=weights,bias=bias,out=out,intercept=intercept)



def score(ink, target):
    pred = ink > .25
    def distance(binary):
        return cv2.distanceTransform((~binary).astype('uint8'),cv2.DIST_L2,5)
    precision = np.mean(distance(target)[pred]<=3) if pred.any() else 0
    recall = np.mean(distance(pred)[target]<=3)
    return dict(precision=round(float(precision),3),recall=round(float(recall),3),
                f1=round(float(2*precision*recall/max(precision+recall,1e-9)),3))


def layer(ink):
    out=Image.new('RGBA',(ink.shape[1],ink.shape[0]),(255,243,219))
    out.putalpha(Image.fromarray(np.uint8(np.clip(ink,0,1)*255)))
    return out


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for key in ['model','masks','out']:
        parser.add_argument(key,type=Path)
    args=parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    session=ort.InferenceSession(str(args.model),providers=['CPUExecutionProvider'])
    photos=sorted(Path('例子').glob('*.jpg'))
    if len(photos)!=2:
        raise ValueError('This paired cross-validation experiment expects two source photos')
    examples=[load_example(session,p,args.masks) for p in photos]
    sheet=Image.new('RGB',(1200,820),'#252525')
    report=[]
    for i,(image,base,features,label) in enumerate(examples):
        _,_,train_x,train_y=examples[1-i]
        model=fit(train_x,train_y)
        np.savez_compressed(args.out/('训练-'+photos[1-i].stem+'.npz'),**model)
        x=(features-model['mean'])/model['scale']
        hidden=np.tanh(multiply(x, model['weights'])+model['bias'])
        prob=1/(1+np.exp(-np.clip(multiply(hidden, model['out'])+model['intercept'],-30,30)))
        prob=prob.squeeze(-1)
        ink=np.clip(base*prob*1.4,0,1)
        guide=layer(ink)
        guide.save(args.out/(photos[i].stem+'-测试输出.png'))
        src=Image.fromarray(image)
        overlay=Image.alpha_composite(Image.blend(src,Image.new('RGB',src.size),.50).convert('RGBA'),guide)
        for j,item in enumerate([layer(base),guide,overlay,layer(label.astype(float))]):
            thumb=ImageOps.contain(item,(295,405))
            sheet.paste(thumb,(j*300+(300-thumb.width)//2,i*410),thumb)
        report.append(dict(train=photos[1-i].stem,test=photos[i].stem,baseline=score(base,label),learned=score(ink,label)))
    sheet.save(args.out/'留出对照.jpg',quality=93)
    (args.out/'指标.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
    print(report)


if __name__=='__main__':
    main()
