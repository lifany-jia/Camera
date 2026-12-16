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
