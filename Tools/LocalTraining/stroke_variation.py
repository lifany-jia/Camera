"""线条粗细变化（实验 L-STROKE）的 Python 镜像。

只调制已有线稿像素的粗细和不透明度：不重新描线，不从骨架、中心线或曲线重建线条。
骨架细化只用来定位笔画端点和分叉点；距离变换只用来估计局部半径。
与 Camera/GuideV3Kernels.c 的 gv3_stroke_variation 对应。
"""
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, grey_dilation, gaussian_filter

def skeletonize(mask):
    """Zhang-Suen 细化，只用来找端点和分叉，估计到端点的距离。"""
    img = np.pad(mask.astype(np.uint8), 1)
    changed = True
    while changed:
        changed = False
        for step in (0, 1):
            P = img
            p2 = np.roll(P, -1, 0); p6 = np.roll(P, 1, 0); p4 = np.roll(P, -1, 1); p8 = np.roll(P, 1, 1)
            p3 = np.roll(p2, -1, 1); p9 = np.roll(p2, 1, 1); p5 = np.roll(p6, -1, 1); p7 = np.roll(p6, 1, 1)
            B = p2+p3+p4+p5+p6+p7+p8+p9
            seq = [p2,p3,p4,p5,p6,p7,p8,p9,p2]
            A = sum(((seq[i] == 0) & (seq[i+1] == 1)).astype(np.uint8) for i in range(8))
            if step == 0:
                c1 = (p2*p4*p6 == 0); c2 = (p4*p6*p8 == 0)
            else:
                c1 = (p2*p4*p8 == 0); c2 = (p2*p6*p8 == 0)
            rem = (P == 1) & (B >= 2) & (B <= 6) & (A == 1) & c1 & c2
            rem[0,:]=rem[-1,:]=rem[:,0]=rem[:,-1]=False
            if rem.any():
                img = img.copy(); img[rem] = 0; changed = True
    return img[1:-1, 1:-1].astype(bool)


PARAMS = dict(base=0.72, end_min=0.40, end_len=30.0, corner_gain=0.22, alpha_floor=0.72, min_half=1.9)


def modulate(alpha, base=0.80, end_min=0.45, end_len=22.0, corner_gain=0.18, alpha_floor=0.75, min_half=0.0, thin_protect=0.0):
    a = alpha.astype(np.float32)
    mask = a > 40
    dt = distance_transform_edt(mask)
    skel = skeletonize(mask)
    # 端点：骨架上 8 邻域内只有 1 个骨架邻居
    k = np.ones((3,3), np.uint8)
    from scipy.ndimage import convolve
    cnt = convolve(skel.astype(np.uint8), k, mode='constant') - skel.astype(np.uint8)
    ends = skel & (cnt == 1)
    branch = skel & (cnt >= 3)
    # 测地距离：从端点出发沿笔画传播（chamfer 近似）
    INF = 1e9
    g = np.where(ends, 0.0, INF)
    g[~mask] = INF
    # 迭代 chamfer
    for _ in range(int(end_len*2)+4):
        prev = g
        c = g.copy()
        for dy, dx, w in [(0,1,1),(0,-1,1),(1,0,1),(-1,0,1),(1,1,1.4142),(1,-1,1.4142),(-1,1,1.4142),(-1,-1,1.4142)]:
            sh = np.full_like(g, INF)
            ys = slice(max(dy,0), g.shape[0]+min(dy,0)); yd = slice(max(-dy,0), g.shape[0]+min(-dy,0))
            xs = slice(max(dx,0), g.shape[1]+min(dx,0)); xd = slice(max(-dx,0), g.shape[1]+min(-dx,0))
            sh[yd, xd] = g[ys, xs]
            c = np.minimum(c, sh + w)
        c[~mask] = INF
        g = c
        if np.array_equal(prev, g): break
    t = np.clip(g/end_len, 0, 1)
    t = t*t*(3-2*t)
    scale = base * (end_min/base + (1-end_min/base)*t)  # 端点处 end_min，远处 base? 
    # 上面写法：端点 g=0 -> t=0 -> scale = end_min；远处 -> base。OK
    # 局部半径：骨架上的 dt 扩展到笔画内
    ridge = np.where(skel, dt, 0)
    R = grey_dilation(ridge, size=15)
    R = np.maximum(R, 1.0)
    # 角点/分叉处略加粗
    bj = gaussian_filter(branch.astype(np.float32), 6)
    bj = bj / max(bj.max(), 1e-6)
    scale = scale * (1 + corner_gain*np.clip(bj*3, 0, 1))
    if min_half > 0:
        # 细笔画保护：原来就细的地方不再削薄
        floor_scale = np.minimum(1.0, min_half / R)
        scale = np.maximum(scale, floor_scale)
    if thin_protect > 0:
        scale = np.where(R < thin_protect, np.maximum(scale, 1.0), scale)
    # 到中心线的距离近似 R - dt
    inside = dt - R*(1-scale)   # >0 保留
    cov = np.clip(inside + 0.5, 0, 1)
    out = a * cov
    # 端点附近轻微透明度下降
    fa = alpha_floor + (1-alpha_floor)*t
    out = out * fa
    out[~mask] = a[~mask]  # 保留弱像素? 低于阈值的边缘
    # 对 alpha<=40 的边缘像素：按邻近 scale 处理，简化为同样乘
    weak = (~mask) & (a > 0)
    out[weak] = a[weak] * cov[weak] * fa[weak]
    return np.clip(out, 0, 255).astype(np.uint8), dict(ends=int(ends.sum()), branch=int(branch.sum()))


def vary(image):
    """对透明线稿做粗细变化：RGBA 只改透明度通道，L 模式视为透明度。"""
    if image.mode == 'RGBA':
        arr = np.asarray(image).copy()
        arr[..., 3], _ = modulate(arr[..., 3], **PARAMS)
        return Image.fromarray(arr)
    out, _ = modulate(np.asarray(image), **PARAMS)
    return Image.fromarray(out)
