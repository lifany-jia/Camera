// GuideV3 的逐像素热点，用 C 实现。
// Debug 构建里 Swift 是 -Onone，逐像素循环慢几十倍；C 即使 -O0 也快得多，数值结果与原 Swift 实现逐位一致。
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <Accelerate/Accelerate.h>

static int gv3_reflect(int i, int n) {
    if (n == 1) return 0;
    while (i < 0 || i >= n) {
        if (i < 0) i = -i - 1;
        if (i >= n) i = 2 * n - i - 1;
    }
    return i;
}

static uint8_t gv3_clip8(int v) {
    int s = v >> 22;
    return (uint8_t)(s < 0 ? 0 : s > 255 ? 255 : s);
}

// 8 位重采样：先水平后垂直，中间结果为 8 位。k 为按输出位置拼接的定点系数，off 为各位置起点。
__attribute__((noinline)) void gv3_resample8(const uint8_t *src, int w, int h, int bands, uint8_t *out, int ow, int oh,
                   const int32_t *hmin, const int32_t *hn, const int32_t *hk, const int32_t *hoff,
                   const int32_t *vmin, const int32_t *vn, const int32_t *vk, const int32_t *voff) {
    uint8_t *temp = (uint8_t *)malloc((size_t)ow * h * bands);
    for (int y = 0; y < h; y++) {
        for (int xx = 0; xx < ow; xx++) {
            int xmin = hmin[xx], n = hn[xx];
            const int32_t *k = hk + hoff[xx];
            for (int b = 0; b < bands; b++) {
                int acc = 1 << 21;
                for (int x = 0; x < n; x++) acc += (int)src[(y * w + x + xmin) * bands + b] * k[x];
                temp[(y * ow + xx) * bands + b] = gv3_clip8(acc);
            }
        }
    }
    for (int yy = 0; yy < oh; yy++) {
        int ymin = vmin[yy], n = vn[yy];
        const int32_t *k = vk + voff[yy];
        for (int x = 0; x < ow; x++) {
            for (int b = 0; b < bands; b++) {
                int acc = 1 << 21;
                for (int y = 0; y < n; y++) acc += (int)temp[((y + ymin) * ow + x) * bands + b] * k[y];
                out[(yy * ow + x) * bands + b] = gv3_clip8(acc);
            }
        }
    }
    free(temp);
}

// 32 位浮点重采样，双精度累加，双三次。
__attribute__((noinline)) void gv3_resampleF(const float *src, int w, int h, float *out, int ow, int oh,
                   const int32_t *hmin, const int32_t *hn, const double *hk, const int32_t *hoff,
                   const int32_t *vmin, const int32_t *vn, const double *vk, const int32_t *voff) {
    float *temp = (float *)malloc(sizeof(float) * (size_t)ow * h);
    for (int y = 0; y < h; y++) {
        for (int xx = 0; xx < ow; xx++) {
            int xmin = hmin[xx], n = hn[xx];
            const double *k = hk + hoff[xx];
            double acc = 0.0;
            for (int x = 0; x < n; x++) acc += (double)src[y * w + x + xmin] * k[x];
            temp[y * ow + xx] = (float)acc;
        }
    }
    for (int yy = 0; yy < oh; yy++) {
        int ymin = vmin[yy], n = vn[yy];
        const double *k = vk + voff[yy];
        for (int x = 0; x < ow; x++) {
            double acc = 0.0;
            for (int y = 0; y < n; y++) acc += (double)temp[(y + ymin) * ow + x] * k[y];
            out[yy * ow + x] = (float)acc;
        }
    }
    free(temp);
}

// 可分离最大值滤波，窗口 size（奇数），reflect 边界。
__attribute__((noinline)) void gv3_maximum(const float *v, int w, int h, int size, float *out) {
    int r = size / 2;
    float *a = (float *)malloc(sizeof(float) * (size_t)w * h);
    for (int x = 0; x < w; x++) {
        for (int y = 0; y < h; y++) {
            float m = -INFINITY;
            for (int j = -r; j <= r; j++) { float t = v[gv3_reflect(y + j, h) * w + x]; if (t > m) m = t; }
            a[y * w + x] = m;
        }
    }
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            float m = -INFINITY;
            for (int j = -r; j <= r; j++) { float t = a[y * w + gv3_reflect(x + j, w)]; if (t > m) m = t; }
            out[y * w + x] = m;
        }
    }
    free(a);
}

// 沿行方向（axis 0）的一维高斯相关，reflect 边界；列方向由调用方转置后再次调用。
__attribute__((noinline)) void gv3_correlate_rows(const float *src, int w, int h, const float *k, int r, float *out) {
    float *padded = (float *)malloc(sizeof(float) * (size_t)(w + 2 * r));
    for (int y = 0; y < h; y++) {
        const float *row = src + (size_t)y * w;
        for (int i = 0; i < w + 2 * r; i++) padded[i] = row[gv3_reflect(i - r, w)];
        vDSP_conv(padded, 1, k, 1, out + (size_t)y * w, 1, (vDSP_Length)w, (vDSP_Length)(2 * r + 1));
    }

    free(padded);
}

// numpy.gradient，返回 (沿行, 沿列)。
__attribute__((noinline)) void gv3_gradient(const float *v, int w, int h, float *gy, float *gx) {
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            int i = y * w + x;
            gy[i] = 0; gx[i] = 0;
            if (h > 1) gy[i] = y == 0 ? v[i + w] - v[i] : y == h - 1 ? v[i] - v[i - w] : (v[i + w] - v[i - w]) / 2;
            if (w > 1) gx[i] = x == 0 ? v[i + 1] - v[i] : x == w - 1 ? v[i] - v[i - 1] : (v[i + 1] - v[i - 1]) / 2;
        }
    }
}

static float gv3_bilinear(const float *v, int w, int h, float row, float col) {
    double r = fmin(fmax((double)row, 0), (double)(h - 1)), c = fmin(fmax((double)col, 0), (double)(w - 1));
    int r0 = (int)r, c0 = (int)c;
    int r1 = r0 + 1 < h ? r0 + 1 : h - 1, c1 = c0 + 1 < w ? c0 + 1 : w - 1;
    double fr = r - r0, fc = c - c0;
    double top = (double)v[r0 * w + c0] * (1 - fc) + (double)v[r0 * w + c1] * fc;
    double bottom = (double)v[r1 * w + c0] * (1 - fc) + (double)v[r1 * w + c1] * fc;
    return (float)(top * (1 - fr) + bottom * fr);
}

// v3_blend.smooth 的逐像素部分。
__attribute__((noinline)) void gv3_smooth(const float *a, int w, int h, const float *u, const float *v, const float *e, float *out) {
    static const float offsets[3] = {1, 2, 3};
    static const float weights[3] = {0.22f, 0.11f, 0.03f};
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            int i = y * w + x;
            float coherence = sqrtf(u[i] * u[i] + v[i] * v[i]) / (e[i] + 1e-6f);
            float angle = 0.5f * atan2f(v[i], u[i]);
            float nx = cosf(angle), ny = sinf(angle);
            float result = 0.28f * a[i];
            for (int t = 0; t < 3; t++) {
                float o = offsets[t];
                result += weights[t] * (gv3_bilinear(a, w, h, (float)y - o * nx, (float)x + o * ny)
                                        + gv3_bilinear(a, w, h, (float)y + o * nx, (float)x - o * ny));
            }
            out[i] = a[i] + (result - a[i]) * coherence;
        }
    }
}

// Pillow 盒式模糊的一行。
static void gv3_box_lines(const uint8_t *src, int w, int h, float floatRadius, uint8_t *out) {
    int radius = (int)floatRadius;
    uint32_t ww = (uint32_t)((float)(1 << 24) / (floatRadius * 2 + 1));
    uint32_t fw = ((uint32_t)(1 << 24) - (uint32_t)(radius * 2 + 1) * ww) / 2;
    int edgeA = radius + 1 < w ? radius + 1 : w;
    int edgeB = w - radius - 1 > 0 ? w - radius - 1 : 0;
    int lastx = w - 1;
    for (int y = 0; y < h; y++) {
        int base = y * w;
        uint32_t acc = (uint32_t)src[base] * (uint32_t)(radius + 1);
        int x = 0;
        while (x < edgeA - 1) { acc += src[base + x]; x += 1; }
        acc += (uint32_t)src[base + lastx] * (uint32_t)(radius - edgeA + 1);
        if (edgeA <= edgeB) {
            for (x = 0; x < edgeA; x++) {
                acc = acc + src[base + x + radius] - src[base];
                uint32_t bulk = acc * ww + ((uint32_t)src[base] + src[base + x + radius + 1]) * fw;
                out[base + x] = (uint8_t)((bulk + (1 << 23)) >> 24);
            }
            for (x = edgeA; x < (edgeA > edgeB ? edgeA : edgeB); x++) {
                acc = acc + src[base + x + radius] - src[base + x - radius - 1];
                uint32_t bulk = acc * ww + ((uint32_t)src[base + x - radius - 1] + src[base + x + radius + 1]) * fw;
                out[base + x] = (uint8_t)((bulk + (1 << 23)) >> 24);
            }
            for (x = edgeB; x <= lastx; x++) {
                acc = acc + src[base + lastx] - src[base + x - radius - 1];
                uint32_t bulk = acc * ww + ((uint32_t)src[base + x - radius - 1] + src[base + lastx]) * fw;
                out[base + x] = (uint8_t)((bulk + (1 << 23)) >> 24);
            }
        } else {
            for (x = 0; x < edgeB; x++) {
                acc = acc + src[base + x + radius] - src[base];
                uint32_t bulk = acc * ww + ((uint32_t)src[base] + src[base + x + radius + 1]) * fw;
                out[base + x] = (uint8_t)((bulk + (1 << 23)) >> 24);
            }
            for (x = edgeB; x < edgeA; x++) {
                acc = acc + src[base + lastx] - src[base];
                uint32_t bulk = acc * ww + ((uint32_t)src[base] + src[base + lastx]) * fw;
                out[base + x] = (uint8_t)((bulk + (1 << 23)) >> 24);
            }
            for (x = edgeA; x <= (edgeA > lastx ? edgeA : lastx); x++) {
                if (x > lastx) break;
                acc = acc + src[base + lastx] - src[base + x - radius - 1];
                uint32_t bulk = acc * ww + ((uint32_t)src[base + x - radius - 1] + src[base + lastx]) * fw;
                out[base + x] = (uint8_t)((bulk + (1 << 23)) >> 24);
            }
        }
    }
}

static void gv3_transpose8(const uint8_t *s, int w, int h, uint8_t *o) {
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) o[x * h + y] = s[y * w + x];
}

__attribute__((noinline)) void gv3_gaussian_blur(const uint8_t *src, int w, int h, float radius, uint8_t *out) {
    float sigma2 = radius * radius / 3;
    float L = sqrtf(12 * sigma2 + 1);
    float l = floorf((L - 1) / 2);
    float a = (2 * l + 1) * (l * (l + 1) - 3 * sigma2);
    a /= 6 * (sigma2 - (l + 1) * (l + 1));
    float box = l + a;
    size_t n = (size_t)w * h;
    uint8_t *img = (uint8_t *)malloc(n), *tmp = (uint8_t *)malloc(n), *t = (uint8_t *)malloc(n);
    memcpy(img, src, n);
    for (int p = 0; p < 3; p++) { gv3_box_lines(img, w, h, box, tmp); memcpy(img, tmp, n); }
    gv3_transpose8(img, w, h, t);
    for (int p = 0; p < 3; p++) { gv3_box_lines(t, h, w, box, tmp); memcpy(t, tmp, n); }
    gv3_transpose8(t, h, w, out);
    free(img); free(tmp); free(t);
}

// 到手点的最近距离。seeds 为 (x, y) 交替。
__attribute__((noinline)) void gv3_nearest(const int32_t *seeds, int count, int w, int h, double *best) {
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            double b = INFINITY;
            for (int s = 0; s < count; s++) {
                int dx = x - seeds[2 * s], dy = y - seeds[2 * s + 1];
                double d = (double)(dx * dx + dy * dy);
                if (d < b) b = d;
            }
            best[y * w + x] = b;
        }
    }
}

// 8 连通标记。返回连通块个数；counts 长度至少 w*h+1。
__attribute__((noinline)) int gv3_label(const uint8_t *on, int w, int h, int32_t *groups, int32_t *counts) {
    int n = w * h, id = 0;
    int32_t *stack = (int32_t *)malloc(sizeof(int32_t) * (size_t)n);
    memset(groups, 0, sizeof(int32_t) * (size_t)n);
    counts[0] = 0;
    for (int start = 0; start < n; start++) {
        if (!on[start] || groups[start] != 0) continue;
        id++;
        counts[id] = 0;
        groups[start] = id;
        int top = 0;
        stack[top++] = start;
        while (top > 0) {
            int i = stack[--top];
            counts[id] += 1;
            int x = i % w, y = i / w;
            for (int dy = -1; dy <= 1; dy++) {
                int yy = y + dy;
                if (yy < 0 || yy >= h) continue;
                for (int dx = -1; dx <= 1; dx++) {
                    int xx = x + dx;
                    if (xx < 0 || xx >= w) continue;
                    int j = yy * w + xx;
                    if (on[j] && groups[j] == 0) { groups[j] = id; stack[top++] = j; }
                }
            }
        }
    }
    free(stack);
    return id;
}

// ---- 逐元素热点（原 Swift 循环，Debug -Onone 下很慢）----
__attribute__((noinline)) void gv3_features(const uint8_t *small, const uint8_t *person, const uint8_t *fg, const uint8_t *axes,
                  const uint8_t *region, const float *heat, int n, float *x) {
    for (int i = 0; i < n; i++) {
        for (int c = 0; c < 3; c++) x[c * n + i] = (float)small[i * 4 + c] / 255;
        float p = (float)person[i] / 255;
        x[3 * n + i] = p;
        float t = fminf(fmaxf((p - 0.55f) / 0.35f, 0), 1);
        x[4 * n + i] = fmaxf((float)fg[i] / 255, p * t);
        x[5 * n + i] = (float)axes[i] / 255 * fmaxf(1 - 2 * heat[i], 0);
        x[6 * n + i] = (float)region[i] / 255;
        x[7 * n + i] = heat[i];
    }
}

__attribute__((noinline)) void gv3_field1(const float *sm, const float *peak, const float *wide, const float *hand, int n, float *field) {
    for (int i = 0; i < n; i++) {
        field[i] = sm[i] - 0.67f * peak[i] - 0.16f * wide[i] - 0.083f + 0.027f * hand[i];
    }
}

__attribute__((noinline)) void gv3_field2(const float *gy, const float *gx, const float *yy, const float *yx, const float *xy, const float *xx,
                const float *hand, int n, float *field) {
    for (int i = 0; i < n; i++) {
        float angle = 0.5f * atan2f(xy[i] + yx[i], xx[i] - yy[i]);
        float nx = -sinf(angle), ny = cosf(angle);
        float curvature = -(xx[i] * nx * nx + (xy[i] + yx[i]) * nx * ny + yy[i] * ny * ny);
        float distance = fabsf(nx * gx[i] + ny * gy[i]);
        field[i] = fminf(field[i], 1.23f * curvature - distance + 0.016f + 0.012f * hand[i]);
    }
}

__attribute__((noinline)) void gv3_threshold(const float *v, int n, float t, uint8_t *on) {
    for (int i = 0; i < n; i++) on[i] = v[i] > t;
}

__attribute__((noinline)) void gv3_keep(const int32_t *groups, const int32_t *counts, int n, int minCount, float *keep) {
    for (int i = 0; i < n; i++) keep[i] = (groups[i] > 0 && counts[groups[i]] >= minCount) ? 1 : 0;
}

__attribute__((noinline)) void gv3_drop(const float *keep, int n, float value, float *field) {
    for (int i = 0; i < n; i++) if (keep[i] == 0) field[i] = value;
}

__attribute__((noinline)) void gv3_alpha(const float *v, int n, uint8_t *out) {
    for (int i = 0; i < n; i++) {
        float t = fminf(fmaxf(0.5f + v[i] / 0.036f, 0), 1);
        out[i] = (uint8_t)(210 * t * t * (3 - 2 * t));
    }
}

__attribute__((noinline)) void gv3_grey(const float *x, int n, float *grey) {
    for (int i = 0; i < n; i++) grey[i] = (x[i] + x[n + i] + x[2 * n + i]) / 3;
}

// mode 0: a*a+b*b, 1: a*a-b*b, 2: 2*a*b, 3: abs(a-b)
__attribute__((noinline)) void gv3_pair(const float *a, const float *b, int n, int mode, float *out) {
    for (int i = 0; i < n; i++) {
        switch (mode) {
        case 0: out[i] = a[i] * a[i] + b[i] * b[i]; break;
        case 1: out[i] = a[i] * a[i] - b[i] * b[i]; break;
        case 2: out[i] = 2 * a[i] * b[i]; break;
        default: out[i] = fabsf(a[i] - b[i]); break;
        }
    }
}

__attribute__((noinline)) void gv3_copy(const float *src, int n, float *dst) { memcpy(dst, src, sizeof(float) * (size_t)n); }

__attribute__((noinline)) void gv3_attenuate(const float *p, const float *c1, const float *c2, const float *energy, const float *person,
                   const float *detail, const float *handMax, const float *axis, int n, float *out) {
    for (int i = 0; i < n; i++) {
        float coherence = sqrtf(c1[i] * c1[i] + c2[i] * c2[i]) / (energy[i] + 1e-6f);
        float interior = fminf(fmaxf((person[i] - 0.82f) / 0.16f, 0), 1);
        float texture = fminf(fmaxf((detail[i] - 0.025f) / 0.04f, 0), 1) * fminf(fmaxf((0.65f - coherence) / 0.4f, 0), 1);
        float gate = texture * interior * (1 - handMax[i]) * (1 - fminf(fmaxf(axis[i] * 10, 0), 1));
        out[i] = p[i] * (1 - 0.36f * gate);
    }
}

__attribute__((noinline)) void gv3_u8_to_f(const uint8_t *src, int n, float *out) {
    for (int i = 0; i < n; i++) out[i] = (float)src[i];
}

__attribute__((noinline)) void gv3_gt(const float *src, int n, float t, float value, float *out) {
    for (int i = 0; i < n; i++) out[i] = src[i] > t ? value : 0;
}

__attribute__((noinline)) void gv3_scale01_u8(const float *src, int n, uint8_t *out) {
    for (int i = 0; i < n; i++) out[i] = (uint8_t)(255 * fminf(fmaxf(src[i], 0), 1));
}

__attribute__((noinline)) void gv3_face_blend(const uint8_t *alpha, int w, const uint8_t *mask, const float *fade, const uint8_t *lines,
                    int x0, int y0, int cw, int ch, uint8_t *out) {
    (void)mask;
    for (int y = 0; y < ch; y++) {
        for (int x = 0; x < cw; x++) {
            int i = (y + y0) * w + x + x0, j = y * cw + x;
            float old = (float)alpha[i] * (1 - fade[j] / 255);
            out[i] = (uint8_t)fmaxf(old, (float)lines[j]);
        }
    }
}

__attribute__((noinline)) void gv3_hand_prior_post(const double *best, int n, double sigma, float *plane) {
    for (int i = 0; i < n; i++) {
        double d = sqrt(best[i]) / sigma;
        plane[i] = fmaxf(plane[i], (float)exp(-0.5 * d * d));
    }
}

__attribute__((noinline)) void gv3_region_post(const double *best, int n, double radius, float *weight) {
    for (int i = 0; i < n; i++) {
        double t = fmin(fmax(1.65 - sqrt(best[i]) / radius, 0), 1);
        weight[i] = fmaxf(weight[i], (float)(t * t * (3 - 2 * t)));
    }
}

__attribute__((noinline)) void gv3_composite(const uint8_t *a, const uint8_t *b, const uint8_t *mask, int n, uint8_t *out) {
    for (int i = 0; i < n; i++) {
        int m = mask[i];
        int tmp = (int)b[i] * (255 - m) + (int)a[i] * m + 128;
        out[i] = (uint8_t)(((tmp >> 8) + tmp) >> 8);
    }
}

__attribute__((noinline)) void gv3_rgba(const uint8_t *alpha, int n, uint8_t r, uint8_t g, uint8_t b, uint8_t *rgba) {
    for (int i = 0; i < n; i++) {
        rgba[4 * i] = r; rgba[4 * i + 1] = g; rgba[4 * i + 2] = b; rgba[4 * i + 3] = alpha[i];
    }
}

void gv3_pack(const float *x, int w, int h, int pw, int ph, float *input) {
    int n = w * h;
    for (int c = 0; c < 8; c++)
        for (int y = 0; y < h; y++)
            for (int xx = 0; xx < w; xx++) input[(c * ph + y) * pw + xx] = x[c * n + y * w + xx];
}

void gv3_unpack(const float *values, int s2, int s3, int w, int h, float *result) {
    for (int y = 0; y < h; y++)
        for (int xx = 0; xx < w; xx++) result[y * w + xx] = values[y * s2 + xx * s3];
}

void gv3_disks(const double *pts, int count, double radius, int w, int h, uint8_t *mask) {
    for (int p = 0; p < count; p++) {
        double px = pts[2 * p], py = pts[2 * p + 1];
        int x0 = (int)floor(px - radius), x1 = (int)ceil(px + radius);
        int y0 = (int)floor(py - radius), y1 = (int)ceil(py + radius);
        if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0;
        if (x1 > w - 1) x1 = w - 1; if (y1 > h - 1) y1 = h - 1;
        if (x0 > x1 || y0 > y1) continue;
        for (int y = y0; y <= y1; y++)
            for (int x = x0; x <= x1; x++)
                if (((double)x - px) * ((double)x - px) + ((double)y - py) * ((double)y - py) <= radius * radius)
                    mask[y * w + x] = 255;
    }
}

// ---- 脸部十字：两端逐渐变细、略变淡的笔画（2 倍画布上绘制，之后 Lanczos 缩回）----
// pts: count 个 (x, y)。沿弧长 s∈[0,1]，半宽 = halfWidth * (endRatio + (1-endRatio) * sin(pi*s)^0.8)，
// 不透明度系数 = endAlpha + (1-endAlpha) * sin(pi*s)^0.6。像素取到折线最近处的参数。
void gv3_taper_stroke(uint8_t *img, int w, int h, const double *pts, int count, double width,
                      double endRatio, double value, double endAlpha) {
    if (count < 2) return;
    double total = 0;
    for (int i = 0; i + 1 < count; i++) {
        double dx = pts[2*i+2] - pts[2*i], dy = pts[2*i+3] - pts[2*i+1];
        total += sqrt(dx*dx + dy*dy);
    }
    if (total <= 0) return;
    double acc = 0;
    for (int i = 0; i + 1 < count; i++) {
        double ax = pts[2*i], ay = pts[2*i+1], bx = pts[2*i+2], by = pts[2*i+3];
        double dx = bx - ax, dy = by - ay, len = sqrt(dx*dx + dy*dy);
        double reach = width / 2 + 2;
        int x0 = (int)floor(fmin(ax, bx) - reach), x1 = (int)ceil(fmax(ax, bx) + reach);
        int y0 = (int)floor(fmin(ay, by) - reach), y1 = (int)ceil(fmax(ay, by) + reach);
        if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0;
        if (x1 > w - 1) x1 = w - 1; if (y1 > h - 1) y1 = h - 1;
        for (int y = y0; y <= y1; y++) {
            for (int x = x0; x <= x1; x++) {
                double px = x + 0.5 - ax, py = y + 0.5 - ay;
                double t = len > 0 ? (px*dx + py*dy) / (len*len) : 0;
                if (t < 0) t = 0; if (t > 1) t = 1;
                double qx = px - t*dx, qy = py - t*dy;
                double dist = sqrt(qx*qx + qy*qy);
                double s = (acc + t*len) / total;
                double sn = sin(M_PI * s);
                double half = width / 2 * (endRatio + (1 - endRatio) * pow(sn, 0.8));
                double cover = half + 0.5 - dist;
                if (cover <= 0) continue;
                if (cover > 1) cover = 1;
                double a = endAlpha + (1 - endAlpha) * pow(sn, 0.6);
                int v = (int)floor(value * a * cover + 0.5);
                if (v > img[y*w + x]) img[y*w + x] = (uint8_t)v;
            }
        }
        acc += len;
    }
}


// 线条粗细变化（实验 F-STROKE）：只调制已有像素的粗细和不透明度，不重新生成线条。
// 与 Tools/LocalTraining/stroke_variation.py 的流程一致：
// 1) alpha>40 作为笔画掩膜，求欧氏距离变换 dt（到最近背景的距离）；
// 2) Zhang-Suen 细化只用来找骨架端点（1 个邻居）和分叉点（>=3 个邻居）；
// 3) 从端点沿笔画做 chamfer 测地距离，得到端点渐细系数；
// 4) 骨架上的 dt 用 15x15 最大值扩展为局部半径 R；分叉点高斯扩散作为略加粗的权重；
// 5) 按 dt - R*(1-scale) 收缩笔画，端点附近不透明度略降；细笔画不削到 min_half 以下。
#define GV3_INF 1e9

static void gv3_edt_1d(const double *f, double *d, int *v, double *z, int n) {
    int k = 0;
    v[0] = 0; z[0] = -GV3_INF; z[1] = GV3_INF;
    for (int q = 1; q < n; q++) {
        double s;
        for (;;) {
            s = ((f[q] + (double)q * q) - (f[v[k]] + (double)v[k] * v[k])) / (2.0 * q - 2.0 * v[k]);
            if (s <= z[k] && k > 0) k--; else break;
        }
        k++; v[k] = q; z[k] = s; z[k + 1] = GV3_INF;
    }
    k = 0;
    for (int q = 0; q < n; q++) {
        while (z[k + 1] < q) k++;
        d[q] = ((double)q - v[k]) * ((double)q - v[k]) + f[v[k]];
    }
}

// 到最近 0 像素的欧氏距离；边界外不算背景（与 scipy 默认一致）。
static void gv3_edt(const uint8_t *mask, int w, int h, double *dt) {
    int m = w > h ? w : h;
    double *f = malloc(sizeof(double) * m), *d = malloc(sizeof(double) * m), *z = malloc(sizeof(double) * (m + 1));
    int *v = malloc(sizeof(int) * m);
    double *sq = malloc(sizeof(double) * (size_t)w * h);
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) f[x] = mask[(size_t)y * w + x] ? GV3_INF : 0.0;
        gv3_edt_1d(f, d, v, z, w);
        for (int x = 0; x < w; x++) sq[(size_t)y * w + x] = d[x];
    }
    for (int x = 0; x < w; x++) {
        for (int y = 0; y < h; y++) f[y] = sq[(size_t)y * w + x];
        gv3_edt_1d(f, d, v, z, h);
        for (int y = 0; y < h; y++) dt[(size_t)y * w + x] = sqrt(d[y]);
    }
    free(f); free(d); free(z); free(v); free(sq);
}

static void gv3_skeletonize(const uint8_t *mask, int w, int h, uint8_t *skel) {
    int W = w + 2, H = h + 2;
    uint8_t *img = calloc((size_t)W * H, 1);
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) img[(size_t)(y + 1) * W + x + 1] = mask[(size_t)y * w + x] ? 1 : 0;
    int changed = 1;
    while (changed) {
        changed = 0;
        for (int step = 0; step < 2; step++) {
            // 收集待删除点后统一删除
            size_t cnt = 0;
            for (int y = 1; y < H - 1; y++) {
                for (int x = 1; x < W - 1; x++) {
                    size_t i = (size_t)y * W + x;
                    if (img[i] == 0) continue;
                    int p2 = img[i + W] != 0, p6 = img[i - W] != 0, p4 = img[i + 1] != 0, p8 = img[i - 1] != 0;
                    int p3 = img[i + W + 1] != 0, p9 = img[i + W - 1] != 0, p5 = img[i - W + 1] != 0, p7 = img[i - W - 1] != 0;
                    int B = p2 + p3 + p4 + p5 + p6 + p7 + p8 + p9;
                    if (B < 2 || B > 6) continue;
                    int seq[9] = {p2, p3, p4, p5, p6, p7, p8, p9, p2};
                    int A = 0;
                    for (int t = 0; t < 8; t++) if (seq[t] == 0 && seq[t + 1] == 1) A++;
                    if (A != 1) continue;
                    int c1, c2;
                    if (step == 0) { c1 = (p2 * p4 * p6 == 0); c2 = (p4 * p6 * p8 == 0); }
                    else { c1 = (p2 * p4 * p8 == 0); c2 = (p2 * p6 * p8 == 0); }
                    if (c1 && c2) { img[i] = 2; cnt++; }
                }
            }
            if (cnt) {
                changed = 1;
                for (size_t i = 0; i < (size_t)W * H; i++) if (img[i] == 2) img[i] = 0;
            }
        }
    }
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) skel[(size_t)y * w + x] = img[(size_t)(y + 1) * W + x + 1];
    free(img);
}

static int gv3_reflect_i(int i, int n) {
    if (n == 1) return 0;
    while (i < 0 || i >= n) {
        if (i < 0) i = -i - 1;
        if (i >= n) i = 2 * n - i - 1;
    }
    return i;
}

// 最大值滤波，方形窗口，边界 reflect（scipy grey_dilation 默认）
static void gv3_maxfilter(const double *src, int w, int h, int size, double *out) {
    int r = size / 2;
    double *tmp = malloc(sizeof(double) * (size_t)w * h);
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            double m = -GV3_INF;
            for (int k = -r; k <= r; k++) { double v = src[(size_t)y * w + gv3_reflect_i(x + k, w)]; if (v > m) m = v; }
            tmp[(size_t)y * w + x] = m;
        }
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            double m = -GV3_INF;
            for (int k = -r; k <= r; k++) { double v = tmp[(size_t)gv3_reflect_i(y + k, h) * w + x]; if (v > m) m = v; }
            out[(size_t)y * w + x] = m;
        }
    free(tmp);
}

// 高斯滤波 sigma，truncate=4，边界 reflect，double
static void gv3_gauss(const float *src, int w, int h, double sigma, float *out) {
    int r = (int)(4.0 * sigma + 0.5);
    double *k = malloc(sizeof(double) * (2 * r + 1));
    double sum = 0;
    for (int i = -r; i <= r; i++) { k[i + r] = exp(-0.5 * (i / sigma) * (i / sigma)); sum += k[i + r]; }
    for (int i = 0; i < 2 * r + 1; i++) k[i] /= sum;
    double *tmp = malloc(sizeof(double) * (size_t)w * h);
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            double s = 0;
            for (int i = -r; i <= r; i++) s += k[i + r] * src[(size_t)y * w + gv3_reflect_i(x + i, w)];
            tmp[(size_t)y * w + x] = s;
        }
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            double s = 0;
            for (int i = -r; i <= r; i++) s += k[i + r] * tmp[(size_t)gv3_reflect_i(y + i, h) * w + x];
            out[(size_t)y * w + x] = (float)s;
        }
    free(k); free(tmp);
}

void gv3_stroke_variation(const uint8_t *alpha, int w, int h, uint8_t *out) {
    const double base = 0.72, end_min = 0.40, end_len = 30.0, corner_gain = 0.22, alpha_floor = 0.72, min_half = 1.9;
    size_t n = (size_t)w * h;
    uint8_t *mask = malloc(n), *skel = malloc(n);
    double *dt = malloc(sizeof(double) * n);
    for (size_t i = 0; i < n; i++) mask[i] = alpha[i] > 40 ? 1 : 0;
    gv3_edt(mask, w, h, dt);
    gv3_skeletonize(mask, w, h, skel);
    uint8_t *ends = calloc(n, 1), *branch = calloc(n, 1);
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            size_t i = (size_t)y * w + x;
            if (!skel[i]) continue;
            int c = 0;
            for (int dy = -1; dy <= 1; dy++)
                for (int dx = -1; dx <= 1; dx++) {
                    int yy = y + dy, xx = x + dx;
                    if (yy < 0 || yy >= h || xx < 0 || xx >= w) continue;
                    c += skel[(size_t)yy * w + xx];
                }
            c -= 1;
            if (c == 1) ends[i] = 1;
            if (c >= 3) branch[i] = 1;
        }
    double *g = malloc(sizeof(double) * n);
    for (size_t i = 0; i < n; i++) g[i] = ends[i] ? 0.0 : GV3_INF;
    int iters = (int)(end_len * 2) + 4;
    const int dys[8] = {0, 0, 1, -1, 1, 1, -1, -1}, dxs[8] = {1, -1, 0, 0, 1, -1, 1, -1};
    const double ws[8] = {1, 1, 1, 1, 1.4142, 1.4142, 1.4142, 1.4142};
    double *c = malloc(sizeof(double) * n);
    for (int it = 0; it < iters; it++) {
        int same = 1;
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++) {
                size_t i = (size_t)y * w + x;
                double best = g[i];
                if (mask[i]) {
                    for (int t = 0; t < 8; t++) {
                        int yy = y + dys[t], xx = x + dxs[t];
                        if (yy < 0 || yy >= h || xx < 0 || xx >= w) continue;
                        double v = g[(size_t)yy * w + xx] + ws[t];
                        if (v < best) best = v;
                    }
                }
                c[i] = best;
            }
        for (size_t i = 0; i < n; i++) { if (c[i] != g[i]) same = 0; g[i] = c[i]; }
        if (same) break;
    }
    double *ridge = malloc(sizeof(double) * n), *R = malloc(sizeof(double) * n);
    for (size_t i = 0; i < n; i++) ridge[i] = skel[i] ? dt[i] : 0.0;
    gv3_maxfilter(ridge, w, h, 15, R);
    float *bf = malloc(sizeof(float) * n), *bj = malloc(sizeof(float) * n);
    for (size_t i = 0; i < n; i++) bf[i] = branch[i] ? 1.0f : 0.0f;
    gv3_gauss(bf, w, h, 6.0, bj);
    float bmax = 0;
    for (size_t i = 0; i < n; i++) if (bj[i] > bmax) bmax = bj[i];
    double bden = bmax > 1e-6f ? bmax : 1e-6;
    for (size_t i = 0; i < n; i++) {
        double a = alpha[i];
        double t = g[i] / end_len; if (t < 0) t = 0; if (t > 1) t = 1;
        t = t * t * (3 - 2 * t);
        double scale = base * (end_min / base + (1 - end_min / base) * t);
        double Rl = R[i] > 1.0 ? R[i] : 1.0;
        double bjn = bj[i] / bden;
        double bjc = bjn * 3; if (bjc > 1) bjc = 1; if (bjc < 0) bjc = 0;
        scale = scale * (1 + corner_gain * bjc);
        double floor_scale = min_half / Rl; if (floor_scale > 1.0) floor_scale = 1.0;
        if (floor_scale > scale) scale = floor_scale;
        double inside = dt[i] - Rl * (1 - scale);
        double cov = inside + 0.5; if (cov < 0) cov = 0; if (cov > 1) cov = 1;
        double fa = alpha_floor + (1 - alpha_floor) * t;
        double o = a * cov * fa;
        if (o > 255) o = 255; if (o < 0) o = 0;
        out[i] = (uint8_t)o;
    }
    free(mask); free(skel); free(dt); free(ends); free(branch); free(g); free(c);
    free(ridge); free(R); free(bf); free(bj);
}

