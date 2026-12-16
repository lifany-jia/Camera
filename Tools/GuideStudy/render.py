"""Render a semantic guide from the masks and landmarks exported by Landmarks.swift."""
import argparse
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageOps

BODY = (234, 229, 213, 240)
HAND = (255, 197, 134, 255)
PROP = (133, 232, 220, 255)


def curve(canvas, points, color, closed=False, width=2):
    points = np.array(points, np.float32).reshape(-1, 2)
    if len(points) < 2:
        return
    for _ in range(3):
        a = points if closed else points[:-1]
        b = np.roll(points, -1, axis=0) if closed else points[1:]
        rounded = np.stack((.75*a+.25*b, .25*a+.75*b), axis=1).reshape(-1, 2)
        points = rounded if closed else np.vstack([points[0], rounded, points[-1]])
    cv2.polylines(canvas, [np.int32(points * 16)], closed, color, width, cv2.LINE_AA, 4)


def regions(mask, minimum):
    paths, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    return [p for p in paths if cv2.contourArea(p) >= minimum]


def boundary(canvas, contour, color, epsilon, width=2):
    points = cv2.approxPolyDP(contour, epsilon, True)
    curve(canvas, points, color, True, width)


def draw_hand(canvas, photo, joints, grip_tips):
    # Use the bone locations to seed a local foreground cut around each hand.
    size = np.array(photo.shape[1::-1])
    points = {k.removeprefix('VNHLK'): np.array(v[:2])*size for k,v in joints.items()}
    xy = np.int32(list(points.values()))
    if len(xy) < 5:
        return
    hull = np.zeros(photo.shape[:2], np.uint8)
    cv2.fillConvexPoly(hull, cv2.convexHull(xy), 255)
    spread = max(5, int(np.linalg.norm(np.ptp(xy,axis=0))*.15))
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*spread+1,)*2)
    labels = np.zeros_like(hull)
    labels[cv2.dilate(hull,kernel)>0] = cv2.GC_PR_BGD
    lab=cv2.cvtColor(photo,cv2.COLOR_RGB2LAB).astype(float)
    samples=lab[xy[:,1].clip(0,photo.shape[0]-1),xy[:,0].clip(0,photo.shape[1]-1)]
    tone=np.median(samples,axis=0)
    near=cv2.dilate(hull,kernel)>0
    for tip in grip_tips:
        if np.min(np.linalg.norm(xy-tip,axis=1)) < photo.shape[0]*.12:
            # Include the grip/contact region without growing into nearby skin or plates.
            contact=np.uint8(hull.copy())
            cv2.circle(contact,tuple(np.int32(tip)),spread,255,-1)
            outline=cv2.convexHull(cv2.findNonZero(contact))
            cv2.fillConvexPoly(contact,outline,255)
            near |= contact>0
    skin=(np.linalg.norm(lab[:,:,1:]-tone[1:],axis=2)<14)&(np.abs(lab[:,:,0]-tone[0])<52)
    labels[near]=cv2.GC_PR_BGD
    labels[near&skin]=cv2.GC_PR_FGD
    labels[hull>0] = cv2.GC_PR_FGD
    for x,y in xy:
        cv2.circle(labels,(x,y),2,cv2.GC_FGD,-1)
    cv2.grabCut(photo,labels,None,None,None,4,cv2.GC_INIT_WITH_MASK)
    paths = regions(np.uint8(labels%2)*255, 12)
    if paths:
        boundary(canvas,max(paths,key=cv2.contourArea),HAND,1.7,3)
    for finger in ['I','M','R','T']:
        chain = [finger+k for k in (['CMC','MP','IP','TIP'] if finger=='T' else ['MCP','PIP','DIP','TIP'])]
        if all(k in points for k in chain):
            curve(canvas,[points[k] for k in chain],HAND,width=2)


def extend_handle(contour, photo):
    """Extend a narrow upright handle only along supported image segments."""
    points=contour.reshape(-1,2)
    x,y,w,h=cv2.boundingRect(contour)
    cut=y+int(h*.88)
    upper=points[:,1]<cut
    if not np.any(~upper):
        return contour
    end=points[~upper]
    center=np.median(end[:,0])
    segments=cv2.createLineSegmentDetector().detect(cv2.cvtColor(photo,cv2.COLOR_RGB2GRAY))[0]
    if segments is None:
        return contour
    candidates=[]
    for ax,ay,bx,by in segments.reshape(-1,4):
        if ay>by:
            ax,ay,bx,by=bx,by,ax,ay
        if by-ay<12 or abs(bx-ax)>.22*(by-ay) or abs(ax-center)>w*.18:
            continue
        if by>=cut and ay<y+h*1.4:
            candidates.append((ay,by,bx))
    reach=cut
    for start,stop,_ in sorted(candidates):
        if start<=reach+photo.shape[0]*.016:
            reach=max(reach,stop)
    if reach<=y+h or reach>y+h*1.45:
        return contour
    tips=[bx for _,by,bx in candidates if by>=reach-15]
    mid=np.mean(tips)
    radius=max(2,min(w*.05,np.ptp(end[:,0])*.25))
    # Insert the recovered tip between the two contour crossings.
    order=np.roll(points,-int(np.argmax(upper)),axis=0)
    low=np.flatnonzero(order[:,1]>=cut)
    if np.any(np.diff(low)>1):
        return contour
    sign=1 if order[low[0],0]<order[low[-1],0] else -1
    bridge=[[mid-sign*radius,reach],[mid+sign*radius,reach]]
    return np.int32(np.vstack((order[:low[0]],bridge,order[low[-1]+1:]))).reshape(-1,1,2)


def render(path, work, out):
    src = ImageOps.exif_transpose(Image.open(path)).convert('RGB')
    original = src.size
    image = np.array(ImageOps.contain(src,(1024,1024)))
    h,w = image.shape[:2]
    scale = np.array([w,h])
    data = json.loads((work/(path.stem+'.json')).read_text())
    def mask(label):
        raw = cv2.imread(str(work/(path.stem+'-'+label+'.png')),0)
        return cv2.resize(raw,(w,h))
    person, foreground = mask('person'), mask('foreground')
    canvas = np.zeros((h,w,4),np.uint8)
    for contour in regions(np.uint8(person>118)*255,h*w*.005):
        boundary(canvas,contour,BODY,2.2)
    for face in data['faces']:
        if any(not face[key] for key in ('left','right','nose','jaw')):
            continue
        eyes = [np.mean(face[key],axis=0)*scale for key in ('left','right')]
        jaw = np.array(face['jaw'])*scale
        chin = jaw[len(jaw)//2]
        axis = eyes[1]-eyes[0]
        if axis[0]<0:
            axis = -axis
        unit = axis/np.linalg.norm(axis)
        down = np.array([-unit[1],unit[0]])
        nose = np.array(face['nose'])*scale
        eye_level = np.mean(eyes,axis=0)
        crossing = eye_level + np.dot(nose[0]-eye_level,unit)*unit
        length = np.dot(chin-crossing,down)
        curve(canvas,jaw,BODY)
        curve(canvas,[eye_level-.87*axis,eye_level+.87*axis],BODY)
        curve(canvas,[crossing-down*.65*length,crossing,chin],BODY)
    # Recover prominent non-person foreground adjoining a detected hand.
    extra = np.uint8((foreground>155)&(person<100))*255
    grip_tips=[]
    for c in regions(extra,h*w*.002):
        coords = [np.array(v[:2])*scale for hand in data['hands'] for v in hand.values()]
        distance = min((-cv2.pointPolygonTest(c,tuple(pt),True) for pt in coords),default=np.inf)
        if cv2.boundingRect(c)[3] > 1.5*cv2.boundingRect(c)[2] and distance < h*.15 and cv2.arcLength(c,True)>h*.16:
            prop=extend_handle(c,image)
            grip_tips.append(prop.reshape(-1,2)[np.argmax(prop[:,0,1])])
            boundary(canvas,prop,PROP,1.7,3)
    for segment in data['arms']:
        endpoints=np.array(segment)*scale
        curve(canvas,endpoints,BODY,width=2)
        for pt in endpoints:
            cv2.circle(canvas,tuple(np.int32(pt)),3,BODY,-1,cv2.LINE_AA)
    for hand in data['hands']:
        draw_hand(canvas,image,hand,grip_tips)
    # Resize premultiplied colors with Pillow to keep transparent edges clean.
    lines = Image.fromarray(canvas).resize(original,Image.Resampling.LANCZOS)
    lines.save(out/(path.stem+'-线稿.png'))
    overlay=Image.alpha_composite(Image.blend(src,Image.new('RGB',original),.52).convert('RGBA'),lines)
    overlay.convert('RGB').save(out/(path.stem+'-叠加.jpg'),quality=92)


if __name__ == '__main__':
    args=argparse.ArgumentParser()
    for key in ('work','out'):
        args.add_argument(key,type=Path)
    args.add_argument('photos',type=Path,nargs='+')
    config=args.parse_args()
    config.out.mkdir(parents=True,exist_ok=True)
    for photo in config.photos:
        render(photo,config.work,config.out)
