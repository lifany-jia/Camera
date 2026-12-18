"""Optional display pass for the 1536-pixel research previews."""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, maximum_filter

# 与 Camera/GuideV3.swift 的 faceOverlay 一致。
# 中线额头段自适应长度（实验 L-FACEARC2，单位为下颌高度 h）：从鼻梁顶点沿头部竖轴向上试探，
# 越出画面/人物分割、碰到加十字前线稿里横穿的线（帽檐、刘海、发际线）、颜色连续偏离肤色时停下并回退 ARC_GAP。
ARC_MAX = 0.48; ARC_MIN = 0.20; ARC_START = 0.06; ARC_STEP = 0.01; ARC_GAP = 0.03
ARC_SKIN = 0.55; ARC_SKIN_RUN = 4; ARC_LINE = 128
ARC_INSIDE = 0.03   # 弧线 t∈[0.08,0.85] 须在人物分割内（无特征时改用下颌轮廓多边形，距边界至少 ARC_INSIDE*h）；越出则凸出量逐级收小


def taper_stroke(img, points, width=7, end_ratio=0.3, value=215, end_alpha=0.6):
    """两端逐渐变细、略变淡的笔画，与 GuideV3Kernels.c 的 gv3_taper_stroke 相同。"""
    h, w = img.shape
    pts = [np.asarray(p, float) for p in points]
    if len(pts) < 2:
        return
    lens = [float(np.hypot(*(pts[i+1]-pts[i]))) for i in range(len(pts)-1)]
    total = sum(lens)
    if total <= 0:
        return
    acc = 0.0
    for i, ln in enumerate(lens):
        a, b = pts[i], pts[i+1]
        d = b - a
        reach = width/2 + 2
        x0 = max(0, int(math.floor(min(a[0], b[0]) - reach))); x1 = min(w-1, int(math.ceil(max(a[0], b[0]) + reach)))
        y0 = max(0, int(math.floor(min(a[1], b[1]) - reach))); y1 = min(h-1, int(math.ceil(max(a[1], b[1]) + reach)))
        if x0 > x1 or y0 > y1:
            acc += ln
            continue
        xs = np.arange(x0, x1+1) + 0.5 - a[0]
        ys = np.arange(y0, y1+1) + 0.5 - a[1]
        px, py = np.meshgrid(xs, ys)
        t = (px*d[0] + py*d[1]) / (ln*ln) if ln > 0 else np.zeros_like(px)
        t = np.clip(t, 0, 1)
        dist = np.hypot(px - t*d[0], py - t*d[1])
        s = (acc + t*ln) / total
        sn = np.sin(np.pi*s)
        half = width/2 * (end_ratio + (1-end_ratio) * sn**0.8)
        cover = np.clip(half + 0.5 - dist, 0, 1)
        alpha = end_alpha + (1-end_alpha) * sn**0.6
        v = np.floor(value * alpha * cover + 0.5).astype(np.int32)
        region = img[y0:y1+1, x0:x1+1]
        np.maximum(region, v, out=region, where=cover > 0)
        acc += ln


def _pick(F, c, p, W, H):
    fh, fw = F.shape[-2:]
    x = int(min(max(p[0]*fw/W, 0), fw-1)); y = int(min(max(p[1]*fh/H, 0), fh-1))
    return float(F[c, y, x])


def _color_distance(a, b):
    la = sum(a)+1e-3; lb = sum(b)+1e-3
    return abs(math.log(la/lb))*0.5 + sum(abs(a[i]/la-b[i]/lb) for i in range(3))*4


def forehead_top(center, tip, down, tangent, height, F, A):
    """额头段上端，与 GuideV3.foreheadTop 相同。A 是加十字之前的线稿透明度，F 是 8×h×w 输入特征（可为 None）。"""
    H, W = A.shape
    def line(p):
        x, y = int(round(p[0])), int(round(p[1]))
        return float(A[y, x]) if 0 <= x < W and 0 <= y < H else 0.0
    def rgb(p):
        return [_pick(F, c, p, W, H) for c in range(3)]
    if F is not None:
        ref = list(np.median([rgb(center+(tip-center)*(0.2+0.7*i/11)) for i in range(12)], 0))
    d = max(0.045*height, 8.0)
    hist = []; stop = None
    for i in range(int(round((ARC_MAX-ARC_START)/ARC_STEP))+1):
        k = ARC_START + i*ARC_STEP
        p = center - down*(k*height)
        if not (0 <= p[0] < W and 0 <= p[1] < H): stop = k; break
        if F is not None and _pick(F, 3, p, W, H) < 0.5: stop = k; break
        cross = min(max(line(p+tangent*s+down*e) for e in (-2.0, 0.0, 2.0)) for s in (-d, 0.0, d))
        if cross >= ARC_LINE: stop = k; break
        if F is not None:
            hist.append(_color_distance(rgb(p), ref))
            if len(hist) >= ARC_SKIN_RUN and sum(hist[-ARC_SKIN_RUN:])/ARC_SKIN_RUN > ARC_SKIN:
                stop = k-(ARC_SKIN_RUN-1)*ARC_STEP; break
    if stop is None:
        return ARC_MAX
    return max(ARC_MIN, stop-ARC_GAP)


def _inside(poly, p, m):
    c = False; dmin = float("inf")
    for i in range(len(poly)):
        a = poly[i]; b = poly[(i+1) % len(poly)]
        if (a[1] > p[1]) != (b[1] > p[1]):
            x = a[0] + (p[1]-a[1])*(b[0]-a[0])/(b[1]-a[1])
            if p[0] < x: c = not c
        e = b-a
        t = min(max(float((p-a) @ e)/max(float(e @ e), 1e-9), 0.0), 1.0)
        dmin = min(dmin, float(np.hypot(*(a+e*t-p))))
    return c and dmin >= m


def face_arc(center, chin, nose, jaw, down, tangent, height, F, A):
    """额头到鼻尖再到下巴的平滑凸弧（三次贝塞尔），与 GuideV3.faceArc 相同：上端沿竖轴竖直出发、经过山根无折角，
    在鼻尖投影位置经过鼻尖；越出人物分割时把凸出量按 0.1 步长向弦收小。"""
    q0 = np.asarray(nose[3] if len(nose) > 3 else nose[2], float)
    top = forehead_top(center, q0, down, tangent, height, F, A)
    P0 = center - down*(top*height); P3 = np.asarray(chin, float)
    jaw = [np.asarray(v, float) for v in jaw]
    poly = jaw + [jaw[-1]-down*(0.38*height), center-down*(0.82*height), jaw[0]-down*(0.38*height)]
    axis = P3-P0; L2 = float(axis @ axis)
    P1 = P0 + down*(math.sqrt(L2)/3)
    tq = float(np.clip(float((q0-P0) @ axis)/L2, 0.2, 0.8))
    base = P0*(1-tq)**3 + P1*(3*(1-tq)**2*tq) + P3*tq**3
    chord = P0 + axis*tq
    gain = 1.0
    while True:
        Q = chord + (q0-chord)*gain
        P2 = (Q-base)/(3*(1-tq)*tq*tq)
        ts = [i/47 for i in range(48)]
        pts = [P0*(1-t)**3 + P1*(3*(1-t)**2*t) + P2*(3*(1-t)*t*t) + P3*t**3 for t in ts]
        def ok(t, p):
            if t < 0.08 or t > 0.85:
                return True
            if F is not None:
                return _pick(F, 3, p, A.shape[1], A.shape[0]) >= 0.5
            return _inside(poly, p, ARC_INSIDE*height)
        if gain <= 0 or all(ok(t, p) for t, p in zip(ts, pts)):
            return pts
        gain = max(0.0, gain-0.1)


# ---- 实验 L-LOOMIS：Loomis 十字定位（头部球体 + 下颌）----
# 与 Camera/GuideV3.swift 的 facePose / profileArc / browRing / trimJaw 一致。
# 1) 姿态：12 个面部点（眼、眉、眉心、山根、鼻尖、鼻底、上唇、嘴角、下巴）与通用 3D 脸模型做正交投影最小二乘
#    （确定性的 Levenberg–Marquardt，5 个初始 yaw），yaw 取 PnP、下颌左右不对称和 Vision yaw 三者平均，roll 取眼线，再单独拟合 pitch。
# 2) 横线：颅骨球体上眉高的纬线圈，按姿态加透视投影（越偏越弧），中点对到中线上；在脸朝外一侧、人物分割、下颌宽度处截断，
#    眼睛范围以外遇到横穿的线稿（发际线、刘海边）或颜色持续偏离肤色（头发）时停下。
# 3) 中线：|yaw| < LOOMIS_YAW0 时与 face_arc 完全相同；> LOOMIS_YAW1 时改用侧脸中线：沿人物分割的脸部前缘向内 PROF_M·h 的
#    一条二次曲线（跳过鼻子），在可见眼睛前方至少 EYE_CLEAR·h，额头段上端再回退 PROF_GAP·h 且不超过 PROF_CAP·h；两者之间平滑混合。
#    侧脸时下颌轮廓里与中线重合或跑到中线前方的一段去掉，避免两条平行线。
LOOMIS_MODEL = (("eyeL", (-32., -35., -30.)), ("eyeR", (32., -35., -30.)), ("browL", (-30., -55., -22.)), ("browR", (30., -55., -22.)),
                ("glab", (0., -50., -18.)), ("tip", (0., 0., 0.)), ("sub", (0., 13., -14.)), ("lipU", (0., 24., -11.)),
                ("mouthL", (-24., 32., -30.)), ("mouthR", (24., 32., -30.)), ("chin", (0., 72., -16.)), ("nasion", (0., -40., -21.)))
SPHERE_R = 66.0; SPHERE_C = (0.0, -48.0, -84.0); RING_Y = -44.0; CAM_D = 450.0
LOOMIS_YAW0 = 40.0; LOOMIS_YAW1 = 50.0
PROF_M = 0.06; PROF_IN = 0.035; PROF_GAP = 0.06; PROF_CAP = 0.30; EYE_CLEAR = 0.06
RING_EYE = 0.03; RING_CORE = 0.25; RING_SKIN = 0.65; RING_WIN = 0.10
LOOMIS_KEYS = ("median", "noseOut", "lips", "lbrow", "rbrow")


def _v(x, y):
    return np.array([float(x), float(y)])


def _dot(a, b):
    return float(a[0]*b[0] + a[1]*b[1])


def _mid(vals):
    s = sorted(vals); n = len(s)
    return s[n//2] if n % 2 else 0.5*(s[n//2-1] + s[n//2])


def _searchsorted(L, x):
    for i, v in enumerate(L):
        if v >= x:
            return i
    return len(L)


def _interp(x, xs, ys):
    if x <= xs[0]:
        return ys[0]
    for i in range(1, len(xs)):
        if x <= xs[i]:
            t = (x-xs[i-1])/(xs[i]-xs[i-1]) if xs[i] > xs[i-1] else 0.0
            return ys[i-1] + (ys[i]-ys[i-1])*t
    return ys[-1]


def _rot(yaw, pitch, roll):
    cy, sy, cp, sp, cr, sr = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch), math.cos(roll), math.sin(roll)
    # R = Rz(roll)·Ry(yaw)·Rx(pitch)
    a = [[cy, sy*sp, sy*cp], [0.0, cp, -sp], [-sy, cy*sp, cy*cp]]
    return [[cr*a[0][j] - sr*a[1][j] for j in range(3)], [sr*a[0][j] + cr*a[1][j] for j in range(3)], a[2]]


def _solve(A, b):
    n = len(b); M = [list(A[i]) + [b[i]] for i in range(n)]
    for c in range(n):
        r = max(range(c, n), key=lambda i: abs(M[i][c]))
        if abs(M[r][c]) < 1e-300:
            return [0.0]*n
        M[c], M[r] = M[r], M[c]
        for i in range(c+1, n):
            f = M[i][c]/M[c][c]
            for j in range(c, n+1):
                M[i][j] -= f*M[c][j]
    x = [0.0]*n
    for i in range(n-1, -1, -1):
        s = M[i][n]
        for j in range(i+1, n):
            s -= M[i][j]*x[j]
        x[i] = s/M[i][i]
    return x


def _lm(res, p, lo, hi, iters=80):
    """确定性 Levenberg–Marquardt（中心差分雅可比、参数截断到边界），与 GuideV3.levenberg 相同。"""
    n = len(p); r = res(p); c = sum(v*v for v in r); lam = 1e-3
    for _ in range(iters):
        J = []
        for j in range(n):
            e = 1e-6*max(1.0, abs(p[j]))
            q = list(p); q[j] += e; rp = res(q)
            q[j] = p[j]-e; rm = res(q)
            J.append([(rp[k]-rm[k])/(2*e) for k in range(len(r))])
        A = [[sum(J[i][k]*J[j][k] for k in range(len(r))) for j in range(n)] for i in range(n)]
        g = [sum(J[i][k]*r[k] for k in range(len(r))) for i in range(n)]
        while True:
            Md = [[A[i][j] + ((lam*A[i][i] + 1e-12) if i == j else 0.0) for j in range(n)] for i in range(n)]
            d = _solve(Md, [-v for v in g])
            q = [min(max(p[i]+d[i], lo[i]), hi[i]) for i in range(n)]
            rq = res(q); cq = sum(v*v for v in rq)
            if cq < c:
                break
            lam *= 10
            if lam > 1e12:
                return p, c
        small = c-cq <= 1e-10*c
        p, r, c = q, rq, cq; lam = max(lam*0.3, 1e-12)
        if small:
            break
    return p, c


def face_points(face, size, tangent, down):
    """姿态拟合用的 12 个观测点（像素坐标）。"""
    P = {k: [np.asarray(v, float)*size for v in face[k]] for k in ("left", "right", "nose", *LOOMIS_KEYS)}
    def side(a, b):
        return (a, b) if _dot(a, tangent) <= _dot(b, tangent) else (b, a)
    mean = lambda s: sum(s[1:], s[0].copy())/len(s)
    el, er = side(mean(P["left"]), mean(P["right"]))
    bl, br = side(mean(P["lbrow"]), mean(P["rbrow"]))
    L = P["lips"]; st = [_dot(q, tangent) for q in L]; sd = [_dot(q, down) for q in L]
    ml, mr = L[int(np.argmin(st))], L[int(np.argmax(st))]
    nose, crest, med = P["noseOut"], P["nose"], P["median"]
    sub = nose[int(np.argmax([_dot(q, down) for q in nose]))]
    mt = (_dot(ml, tangent)+_dot(mr, tangent))/2; md = _mid(sd)
    top = [q for q, d in zip(L, sd) if d < md] or L
    lipU = top[int(np.argmin([abs(_dot(q, tangent)-mt) for q in top]))]
    chin = med[int(np.argmax([_dot(q, down) for q in med]))]
    return dict(eyeL=el, eyeR=er, browL=bl, browR=br, glab=(bl+br)/2, tip=crest[-1], sub=sub, lipU=lipU,
                mouthL=ml, mouthR=mr, chin=chin, nasion=crest[0])


def face_pose(O, jaw_yaw, vision_yaw, tangent):
    keys = [k for k, _ in LOOMIS_MODEL]; P = [m for _, m in LOOMIS_MODEL]; Q = [O[k] for k in keys]
    s0 = max(float(np.hypot(*(O["eyeR"]-O["eyeL"])))/64+1e-3, float(np.hypot(*(O["chin"]-O["glab"])))/122)
    roll = math.atan2(tangent[1], tangent[0])
    def project(R, s, tx, ty):
        out = []
        for m, q in zip(P, Q):
            out.append(((R[0][0]*m[0]+R[0][1]*m[1]+R[0][2]*m[2])*s+tx-q[0])/s0)
            out.append(((R[1][0]*m[0]+R[1][1]*m[1]+R[1][2]*m[2])*s+ty-q[1])/s0)
        return out
    pmx = sum(m[0] for m in P)/len(P); pmy = sum(m[1] for m in P)/len(P)
    qmx = sum(q[0] for q in Q)/len(Q); qmy = sum(q[1] for q in Q)/len(Q)
    best = None
    for y0 in (-70.0, -35.0, 0.0, 35.0, 70.0):
        p, c = _lm(lambda v: project(_rot(v[0], v[1], v[2]), v[3], v[4], v[5]),
                   [math.radians(y0), 0.0, roll, s0, qmx-pmx*s0, qmy-pmy*s0],
                   [-1.55, -0.9, -math.pi, 0.3*s0, -1e9, -1e9], [1.55, 0.9, math.pi, 3*s0, 1e9, 1e9])
        if best is None or c < best[1]:
            best = (p, c)
    p = best[0]
    ja = -math.asin(min(max(jaw_yaw, -0.99), 0.99))
    yaw = (p[0] + ja + (vision_yaw if abs(vision_yaw) > 1e-3 else 0.0))/3
    q, _ = _lm(lambda v: project(_rot(yaw, v[0], roll), v[1], v[2], v[3]), [p[1], p[3], p[4], p[5]],
               [-0.9, 0.3*s0, -1e9, -1e9], [0.9, 3*s0, 1e9, 1e9])
    return dict(yaw=yaw, pitch=q[0], roll=roll, s=q[1], t=_v(q[2], q[3]), R=_rot(yaw, q[0], roll), pnp=p[0], jaw=ja)


def _project(ps, X):
    R = ps["R"]
    q = [R[i][0]*X[0]+R[i][1]*X[1]+R[i][2]*X[2] for i in range(3)]
    k = CAM_D/(CAM_D-q[2])
    return _v(ps["t"][0]+ps["s"]*k*q[0], ps["t"][1]+ps["s"]*k*q[1])


def _facing(ps, X):
    R = ps["R"]; d = [(X[i]-SPHERE_C[i])/SPHERE_R for i in range(3)]
    return R[2][0]*d[0]+R[2][1]*d[1]+R[2][2]*d[2]


def _fit2(U, V, Wt, u0, h):
    """加权二次拟合 v = a·t² + b·t + c，t = (u-u0)/h；残差乘权重（与 numpy.polyfit 的 w 相同）。"""
    S = [[0.0]*3 for _ in range(3)]; b = [0.0]*3
    for u, v, w in zip(U, V, Wt):
        t = (u-u0)/h; x = (t*t, t, 1.0); w2 = w*w
        for i in range(3):
            b[i] += w2*x[i]*v
            for j in range(3):
                S[i][j] += w2*x[i]*x[j]
    return _solve(S, b)


def _eval2(coef, u, u0, h):
    t = (u-u0)/h
    return coef[0]*t*t + coef[1]*t + coef[2]


def _walk_top(pts, h, F, A, ref, tangent, down):
    """沿曲线（从山根向上）用 forehead_top 的停止条件试探，返回保留点数与累计弧长。"""
    H, W = A.shape
    def line(p):
        x, y = int(round(p[0])), int(round(p[1]))
        return float(A[y, x]) if 0 <= x < W and 0 <= y < H else 0.0
    d = max(0.045*h, 8.0); hist = []; L = [0.0]
    for i in range(1, len(pts)):
        L.append(L[-1] + float(np.hypot(*(pts[i]-pts[i-1]))))
    stop = None; nxt = 0.0
    for i, p in enumerate(pts):
        if L[i] < ARC_START*h or L[i] < nxt:
            continue
        nxt = L[i] + ARC_STEP*h
        if not (0 <= p[0] < W and 0 <= p[1] < H) or _pick(F, 3, p, W, H) < 0.5:
            stop = i; break
        if min(max(line(p+tangent*s+down*e) for e in (-2.0, 0.0, 2.0)) for s in (-d, 0.0, d)) >= ARC_LINE:
            stop = i; break
        if L[i] < 0.17*h:
            continue
        hist.append((i, _color_distance([_pick(F, c, p, W, H) for c in range(3)], ref)))
        if len(hist) >= ARC_SKIN_RUN and sum(v for _, v in hist[-ARC_SKIN_RUN:])/ARC_SKIN_RUN > ARC_SKIN:
            stop = hist[-ARC_SKIN_RUN][0]; break
    if stop is None:
        return max(1, min(len(pts), _searchsorted(L, ARC_MAX*h))), L
    return max(1, _searchsorted(L, L[stop]-ARC_GAP*h)), L


def _ref_color(F, pts, W, H):
    return [_mid([_pick(F, c, p, W, H) for p in pts]) for c in range(3)]


def profile_arc(c, dn, tg, h, O, ps, near_eye, F, A, dbg=None):
    """侧脸中线：贴着脸部前缘（人物分割）向内 PROF_M·h 的平滑二次曲线，额头段自适应停下。"""
    H, W = A.shape
    fwd = 1.0 if _dot(O["tip"]-c, tg) >= 0 else -1.0
    uv = lambda p: (_dot(p-c, dn), _dot(p-c, tg))
    off = O["nasion"] - _project(ps, LOOMIS_MODEL[11][1])
    fh = [_project(ps, (SPHERE_C[0], SPHERE_C[1]-SPHERE_R*math.sin(a), SPHERE_C[2]+SPHERE_R*math.cos(a))) + off
          for a in (math.radians(5+80*i/11) for i in range(12))]
    u_na, v_na = uv(O["nasion"]); u_sub = uv(O["sub"])[0]; u_ch, v_ch = uv(O["chin"])
    U, V, Wt = [], [], []
    for i in range(60):
        u = u_na-0.04*h + (u_ch-(u_na-0.04*h))*i/59
        if u_na+0.08*h < u < u_sub+0.02*h:
            continue
        p = c + dn*u + tg*(_interp(u, [u_na, u_ch], [v_na, v_ch]) - fwd*0.25*h)
        k = 0.0
        while k < 0.8*h and _pick(F, 3, p+tg*(fwd*k), W, H) >= 0.5:
            k += 0.004*h
        U.append(u); V.append(uv(p)[1] + fwd*(k-PROF_M*h)); Wt.append(2.0)
    for e in near_eye:
        ue, ve = uv(e); U.append(ue); V.append(ve + fwd*EYE_CLEAR*h); Wt.append(3.0)
    for p in fh:
        ue, ve = uv(p); U.append(ue); V.append(ve); Wt.append(0.7)
    coef = _fit2(U, V, Wt, u_na, h)
    u_top = min(U)
    us = [u_top + (u_ch-u_top)*i/159 for i in range(160)]
    def ok(p):
        return all(_pick(F, 3, p+tg*(fwd*PROF_IN*h*j/4), W, H) >= 0.5 for j in range(5))
    for _ in range(8):
        vs = [_eval2(coef, u, u_na, h) for u in us]; push = [0.0]*len(us)
        for i, (u, v) in enumerate(zip(us, vs)):
            if u < u_na:
                continue
            p = c + dn*u + tg*v; k = 0.0
            while k < 0.6*h and not ok(p-tg*(fwd*k)):
                k += 0.01*h
            push[i] = k
        if max(push) <= 0.005*h:
            break
        for i in range(len(us)):
            if push[i] > 0:
                U.append(us[i]); V.append(vs[i]-fwd*push[i]*1.15); Wt.append(4.0)
        coef = _fit2(U, V, Wt, u_na, h)
    curve = [c + dn*u + tg*_eval2(coef, u, u_na, h) for u in us]
    ina = int(np.argmin([abs(u-u_na) for u in us])); isub = int(np.argmin([abs(u-u_sub) for u in us]))
    ref = _ref_color(F, curve[ina:isub+1] or curve[ina:ina+1], W, H)
    up = curve[:ina+1][::-1]
    j, L = _walk_top(up, h, F, A, ref, tg, dn)
    stop = max(min(L[min(j, len(L))-1]-PROF_GAP*h, PROF_CAP*h), 0.10*h)
    j = max(1, min(len(up), _searchsorted(L, stop)+1))
    if dbg is not None:
        dbg.update(ptop=round(L[j-1]/h, 3), eye_clear=round(min(fwd*(_eval2(coef, uv(e)[0], u_na, h)-uv(e)[1]) for e in near_eye)/h, 3))
    return curve[ina-(j-1):]


def _resample(pts, n=48):
    L = [0.0]
    for i in range(1, len(pts)):
        L.append(L[-1] + float(np.hypot(*(pts[i]-pts[i-1]))))
    if L[-1] <= 0:
        return [np.asarray(pts[0], float)]*n
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    return [_v(_interp(L[-1]*i/(n-1), L, xs), _interp(L[-1]*i/(n-1), L, ys)) for i in range(n)]


def brow_ring(c, dn, tg, h, jaw, eyes, O, ps, mer, F, A, ref, dbg=None):
    """眉高纬线圈：颅骨球体上的一圈纬线按姿态透视投影，中点对到中线；在脸背面、人物分割外、下颌宽度外截断，
    眼睛范围以外遇到横穿的线稿或持续偏离肤色（头发、刘海）时停下。"""
    H, W = A.shape
    fwd = 1.0 if _dot(O["tip"]-c, tg) >= 0 else -1.0
    rr = math.sqrt(SPHERE_R**2 - (RING_Y-SPHERE_C[1])**2)
    P, Z = [], []
    for i in range(181):
        t = -math.pi/2*1.15 + math.pi*1.15*i/180
        X = (SPHERE_C[0]+rr*math.sin(t), RING_Y, SPHERE_C[2]+rr*math.cos(t))
        P.append(_project(ps, X)); Z.append(_facing(ps, X))
    u0 = _dot(P[90]-c, dn)
    i = int(np.argmin([abs(_dot(q-c, dn)-u0) for q in mer]))
    off = mer[i]-P[90]; P = [q+off for q in P]
    sp = [_dot(q-c, tg) for q in jaw]; lo, hi = min(sp), max(sp); wd = hi-lo
    m = 0.05*h
    def basic(k):
        p = P[k]; v = _dot(p-c, tg)
        if Z[k] <= 0.03 or not (0 <= p[0] < W and 0 <= p[1] < H) or not (lo-0.04*wd <= v <= hi+0.04*wd):
            return False
        return all(_pick(F, 3, p+tg*(fwd*m*j/4), W, H) >= 0.5 for j in range(5))
    def line(p):
        x, y = int(round(p[0])), int(round(p[1]))
        return float(A[y, x]) if 0 <= x < W and 0 <= y < H else 0.0
    ev = [_dot(q-c, tg) for q in eyes]
    e_lo, e_hi = min(ev)-RING_EYE*h, max(ev)+RING_EYE*h
    vc = _dot(P[90]-c, tg)
    ends = []; why = []
    for step in (1, -1):
        k = 90; acc = 0.0; win = []; reason = "end"
        while 0 <= k+step < len(P):
            acc += float(np.hypot(*(P[k+step]-P[k]))); k += step
            if not basic(k):
                reason = "face"; break
            p = P[k]
            v = _dot(p-c, tg)
            if e_lo <= v <= e_hi or abs(v-vc) < RING_CORE*h:
                continue
            t = P[min(k+1, len(P)-1)]-P[max(k-1, 0)]; t = t/(float(np.hypot(*t))+1e-9)
            if line(p) >= ARC_LINE and min(line(p+t*s) for s in (-0.03*h, 0.03*h)) < ARC_LINE*0.5:
                reason = "line"; k -= step; break
            win.append((acc, _color_distance([_pick(F, ch, p, W, H) for ch in range(3)], ref)))
            while win and win[0][0] < acc-RING_WIN*h:
                win.pop(0)
            if acc-win[0][0] >= 0.8*RING_WIN*h and sum(d for _, d in win)/len(win) > RING_SKIN:
                reason = "skin"; back = RING_WIN*h*0.5
                while k != 90 and back > 0:
                    seg = float(np.hypot(*(P[k]-P[k-step]))); back -= seg; k -= step
                break
        ends.append(k-step if reason == "face" else k); why.append(reason)
    a, b = sorted(ends)
    if dbg is not None:
        dbg["ring"] = why[0]+"/"+why[1]
    return P[a:b+1] if b > a else []


def trim_jaw(jaw, mer, c, dn, tg, fwd, h, front):
    """侧脸：下颌轮廓两端与中线重合（<0.07h）或跑到中线前方的点去掉，避免与中线成两条平行线。"""
    mu = [_dot(q-c, dn) for q in mer]; mv = [_dot(q-c, tg) for q in mer]
    order = sorted(range(len(mu)), key=lambda i: mu[i]); xs = [mu[i] for i in order]; ys = [mv[i] for i in order]
    def drop(p):
        if min(float(np.hypot(*(q-p))) for q in mer) < 0.07*h:
            return True
        u = _dot(p-c, dn)
        return front and xs[0] <= u <= xs[-1] and fwd*(_dot(p-c, tg)-_interp(u, xs, ys)) > -0.02*h
    a, b = 0, len(jaw)
    while a < b-2 and drop(jaw[a]):
        a += 1
    while b > a+2 and drop(jaw[b-1]):
        b -= 1
    return jaw[a:b]



def face_overlay(layer, faces, features=None, info=None):
    """features：8×h×w 输入特征（numpy），用于人物分割与肤色判断；缺省或脸缺少 Loomis 所需点时退回眼高横线 + face_arc。"""
    size = layer.size; W, H = size
    pre = np.asarray(layer.getchannel("A"), np.float32)
    F = None if features is None else np.asarray(features, np.float32)
    mask = Image.new("L", size)
    axes_img = Image.new("L", tuple(2*v for v in size))
    axes = np.zeros((2*size[1], 2*size[0]), np.int32)
    for fi, face in enumerate(faces):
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
        hi, lo = span.max(), span.min()
        upper = [jaw[-1]-.38*height*down, center-.82*height*down, jaw[0]-.38*height*down]
        ImageDraw.Draw(mask).polygon([tuple(v) for v in [*jaw, *upper]], 255)
        vertical = face_arc(center, chin, nose, jaw, down, tangent, height, F, pre)
        jaw_pts = [np.asarray(v, float) for v in jaw]
        loomis = F is not None and all(len(face.get(k) or []) >= 2 for k in LOOMIS_KEYS)
        if loomis:
            O = face_points(face, np.asarray(size, float), tangent, down)
            ps = face_pose(O, float((hi+lo)/(hi-lo)), float(face.get("yaw") or 0.0), tangent)
            yaw = abs(math.degrees(ps["yaw"]))
            t = min(max((yaw-LOOMIS_YAW0)/(LOOMIS_YAW1-LOOMIS_YAW0), 0.0), 1.0); w = t*t*(3-2*t)
            dbg = {}
            fwd = 1.0 if _dot(O["tip"]-center, tangent) >= 0 else -1.0
            if w > 0:
                # 可见的眼睛：离脸朝向一侧较远的那只（另一只在侧脸时藏在鼻梁后面）
                near = min((left, right), key=lambda E: fwd*float(np.mean([_dot(e-center, tangent) for e in E])))
                prof = _resample(profile_arc(center, down, tangent, height, O, ps, list(near), F, pre, dbg), 48)
                vertical = [a*(1-w) + b*w for a, b in zip(_resample(vertical, 48), prof)]
                mid = vertical[16:32]
                jaw_pts = trim_jaw(jaw_pts, vertical, center, down, tangent, fwd, height, w >= 0.5)
            else:
                mid = [center+(O["tip"]-center)*(0.2+0.7*i/11) for i in range(12)]
            ref = _ref_color(F, mid, W, H)
            curve = brow_ring(center, down, tangent, height, jaw_pts if w > 0 else [np.asarray(v, float) for v in jaw],
                              [*left, *right], O, ps, vertical, F, pre, ref, dbg)
            if info is not None:
                info[fi] = dict(yaw=round(math.degrees(ps["yaw"]), 1), pitch=round(math.degrees(ps["pitch"]), 1),
                                pnp=round(math.degrees(ps["pnp"]), 1), jaw=round(math.degrees(ps["jaw"]), 1), w=round(w, 2), **dbg)
        else:
            eye_mid = (left.mean(0)+right.mean(0))/2
            eye_level = (eye_mid-center) @ down
            curve = [center + down*eye_level + tangent*v*(hi if v > 0 else -lo)*.92
                     - down*.085*height*v*v for v in np.linspace(-1, 1, 40)]
        ImageDraw.Draw(axes_img).line([tuple(2*v) for v in jaw_pts], fill=215, width=7, joint="curve")
        for pts in (curve, vertical):
            if len(pts) > 1:
                taper_stroke(axes, [2*np.asarray(v) for v in pts])
    axes = np.maximum(axes, np.asarray(axes_img, np.int32))

    old = np.asarray(layer.getchannel("A"), np.float32)
    fade = gaussian_filter(maximum_filter(np.asarray(mask, np.float32), 23), 3)/255
    alpha = np.maximum(old*(1-fade), np.asarray(Image.fromarray(axes.astype(np.uint8)).resize(size, Image.Resampling.LANCZOS)))
    result = layer.copy()
    result.putalpha(Image.fromarray(alpha.astype("uint8")))
    return result
