/* Rasterizer kecil untuk alat pembuat sprite LAST GREEN.
 * Segitiga -> z-buffer (supersampling) -> satu keputusan material/part per piksel akhir. */
#include <math.h>
#include <stdlib.h>
#include <string.h>

/* v: n*3 posisi layar (x, y, kedalaman; besar = dekat). a: n*9 atribut (normal xyz, posisi dunia xyz, posisi objek xyz). */
void raster(const float *v, const float *a, const int *tri, const int *tmat, const int *tpart, int nt,
            int W, int H, float *zb, int *mb, int *pb, float *ab) {
  for (int t = 0; t < nt; t++) {
    const int i0 = tri[t * 3], i1 = tri[t * 3 + 1], i2 = tri[t * 3 + 2];
    const float *p0 = v + i0 * 3, *p1 = v + i1 * 3, *p2 = v + i2 * 3;
    float area = (p1[0] - p0[0]) * (p2[1] - p0[1]) - (p1[1] - p0[1]) * (p2[0] - p0[0]);
    if (fabsf(area) < 1e-9f) continue;
    float inv = 1.0f / area;
    float mnx = fminf(p0[0], fminf(p1[0], p2[0])), mxx = fmaxf(p0[0], fmaxf(p1[0], p2[0]));
    float mny = fminf(p0[1], fminf(p1[1], p2[1])), mxy = fmaxf(p0[1], fmaxf(p1[1], p2[1]));
    int x0 = (int)floorf(mnx), x1 = (int)ceilf(mxx), y0 = (int)floorf(mny), y1 = (int)ceilf(mxy);
    if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > W - 1) x1 = W - 1; if (y1 > H - 1) y1 = H - 1;
    for (int y = y0; y <= y1; y++) {
      float py = y + 0.5f;
      for (int x = x0; x <= x1; x++) {
        float px = x + 0.5f;
        float w0 = ((p1[0] - px) * (p2[1] - py) - (p1[1] - py) * (p2[0] - px)) * inv;
        float w1 = ((p2[0] - px) * (p0[1] - py) - (p2[1] - py) * (p0[0] - px)) * inv;
        float w2 = 1.0f - w0 - w1;
        if (w0 < -1e-5f || w1 < -1e-5f || w2 < -1e-5f) continue;
        float z = w0 * p0[2] + w1 * p1[2] + w2 * p2[2];
        int k = y * W + x;
        if (z <= zb[k]) continue;
        zb[k] = z; 
        if (!mb) continue;
        mb[k] = tmat[t]; pb[k] = tpart[t];
        const float *a0 = a + i0 * 9, *a1 = a + i1 * 9, *a2 = a + i2 * 9;
        for (int c = 0; c < 9; c++) ab[k * 9 + c] = w0 * a0[c] + w1 * a1[c] + w2 * a2[c];
      }
    }
  }
}

/* sh: fraksi cahaya per sampel (0 = bayangan). Keluaran per piksel akhir. */
void resolve(int W, int H, int S, const float *zb, const int *mb, const int *pb, const float *ab, const float *sh,
             int minCov, int *om, int *op, float *oz, float *oa, float *osh, int *ocov) {
  int w = W / S, h = H / S;
  for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
    int parts[64], cnt[64], np = 0, cov = 0;
    for (int j = 0; j < S; j++) for (int i = 0; i < S; i++) {
      int k = (y * S + j) * W + x * S + i;
      if (mb[k] <= 0) continue;
      cov++;
      int key = pb[k] * 1024 + mb[k], q = 0;
      for (; q < np; q++) if (parts[q] == key) { cnt[q]++; break; }
      if (q == np && np < 64) { parts[np] = key; cnt[np++] = 1; }
    }
    int o = y * w + x; ocov[o] = cov; om[o] = 0; op[o] = 0; oz[o] = -1e9f; osh[o] = 1;
    if (cov < minCov) continue;
    int best = 0; for (int q = 1; q < np; q++) if (cnt[q] > cnt[best]) best = q;
    float acc[9] = {0}, z = 0, s = 0; int n = 0;
    for (int j = 0; j < S; j++) for (int i = 0; i < S; i++) {
      int k = (y * S + j) * W + x * S + i;
      if (mb[k] <= 0 || pb[k] * 1024 + mb[k] != parts[best]) continue;
      for (int c = 0; c < 9; c++) acc[c] += ab[k * 9 + c];
      z += zb[k]; s += sh[k]; n++;
    }
    om[o] = parts[best] % 1024; op[o] = parts[best] / 1024; oz[o] = z / n; osh[o] = s / n;
    for (int c = 0; c < 9; c++) oa[o * 9 + c] = acc[c] / n;
  }
}
