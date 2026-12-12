#include "LabDSP.h"
#include <math.h>
#include <stdlib.h>

// One column retains 24 low-to-high Mel bands and an independent relative
// pitch coordinate. Frequency bins and pitch are never added together.
static float clamp01(float x) { return fmaxf(0, fminf(1, x)); }
static int ascending(const void *a, const void *b) {
    float x = *(const float *)a, y = *(const float *)b;
    return (x > y) - (x < y);
}

// Input frame: RMS, F0, 24 log-Mel powers, 12 cepstra and 3 optional LPC peaks.
// Output: normalized ink by band, pitch in 0...1 or -1 for an unknown pitch.
// A single level offset per utterance preserves internal dynamics. Equal gain
// changes affect the offset and the bins equally. Both lanes use a 48 dB span.
void vv_project(const float *rows, int n, float gate, float *ink) {
    if (n < 1 || n > 2400) return;
    float peaks[2400], voiced[2400];
    int active = 0, count = 0;
    for (int i = 0; i < n; ++i) {
        const float *r = rows + i * 41;
        if (r[0] <= gate) continue;
        float peak = -80;
        for (int b = 0; b < 24; ++b) peak = fmaxf(peak, r[2+b]);
        peaks[active++] = peak;
        if (r[1] >= 80 && r[1] <= 900 && r[0] > .003f) voiced[count++] = r[1];
    }
    qsort(peaks, active, sizeof(float), ascending);
    qsort(voiced, count, sizeof(float), ascending);
    float ceiling = active ? peaks[(active-1)*95/100] : 0;
    float center = count >= 6 ? voiced[count/2] : 0;
    for (int i = 0; i < n; ++i) {
        float *out = ink + 25*i;
        const float *row = rows + 41*i;
        out[24] = -1;
        for (int b = 0; b < 24; ++b) {
            float v = 0;
            if (row[0] > gate && row[2+b] > -79.9f)
                v = clamp01(1 + (row[2+b]-ceiling)/48);
            out[b] = v;
        }
        if (row[0] <= fmaxf(.003f,gate) || row[1] < 80 || row[1] > 900 || !center) continue;
        float local[5]; int used = 0;
        for (int j = i-2; j <= i+2; ++j) {
            if (j < 0 || j >= n) continue;
            const float *r = rows + 41*j;
            if (r[0] > fmaxf(gate,.003f) && r[1] >= 80 && r[1] <= 900 &&
                fabsf(12*log2f(r[1]/center)) < 10) local[used++] = r[1];
        }
        if (used >= 3) {
            qsort(local, used, sizeof(float), ascending);
            out[24] = clamp01(.5f + 12*log2f(local[used/2]/center)/16);
        }
    }
}

// Locate sustained local differences, not a pronunciation score. DTW has
// already paired reference frame i with attempt frame match[i]. Texture and
// relative pitch have separate decisions. A missing resonance has no weight.
// Return two optional spans in model time and the strength of each discrepancy.
void vv_regions(const float *a, const float *b, const float *da, const float *db,
                const int *match, int n, int m, float *summary) {
    for (int i = 0; i < 11; ++i) summary[i] = -1;
    if (n < 15 || m < 15 || n > 2400 || m > 2400) return;
    // Five overlapping windows; each covers one third of the utterance.
    float peak[2] = {0}, low[2] = {1,1}, stages[2][5] = {{0}};
    int best[2] = {0}, windows[2] = {0};
    for (int s = 0; s < 5; ++s) {
        int start = n*s/6, end = n*(s+2)/6;
        int support[2] = {0}, last = -1, distinct = 0;
        for (int i = start; i < end; ++i) {
            int j = match[i];
            if (j < 0 || j >= m) continue;
            const float *x = a + 41*i, *y = b + 41*j;
            const float *p = da + 25*i, *q = db + 25*j;
            float levelX = 0, levelY = 0, bands = 0, cep = 0;
            for (int k = 0; k < 24; ++k) {
                levelX = fmaxf(levelX, p[k]); levelY = fmaxf(levelY, q[k]);
                bands += fabsf(p[k]-q[k]);
            }
            if (levelX < .08f || levelY < .08f) continue;
            if (j != last) { ++distinct; last = j; }
            for (int k = 0; k < 12; ++k) cep += fabsf(x[26+k]-y[26+k]);
            float texture = .55f*clamp01(cep/(12*12)) + .45f*clamp01(bands/(24*.32f));
            if (p[24] >= 0 && q[24] >= 0) {
                stages[1][s] += fabsf(p[24]-q[24]); ++support[1];
                float drift = 0; int valid = 0;
                for (int k = 38; k <= 40; ++k) {
                    if (x[k] > 0 && y[k] > 0) {
                        drift += clamp01(fabsf(log2f(y[k]/x[k]))/.6f);
                        ++valid;
                    }
                }
                if (valid >= 2) texture = .9f*texture + .1f*drift/valid;
            }
            stages[0][s] += texture; ++support[0];
        }
        for (int k = 0; k < 2; ++k) {
            if (distinct < 4 || support[k] < 4 || support[k]*3 < end-start) continue;
            float value = stages[k][s] / support[k];
            if (!k) summary[6+s] = value;
            ++windows[k]; low[k] = fminf(low[k],value);
            if (value > peak[k]) { peak[k] = value; best[k] = s; }
        }
    }
    for (int k = 0; k < 2; ++k) {
        // A global speaker or microphone mismatch is not a localized error.
        if (windows[k] < 3 || peak[k] < (k ? .095f : .38f) ||
            peak[k]-low[k] < (k ? .05f : .145f)) continue;
        summary[3*k] = best[k]/6.f;
        summary[3*k+1] = (best[k]+2)/6.f;
        summary[3*k+2] = peak[k];
    }
}
