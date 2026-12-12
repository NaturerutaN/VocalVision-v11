#pragma once
// A frame contains 200 mono samples at 8 kHz. The spectrum contains 257 bins.
void sl_spectrum(const float *frame, float *db, float *pitch, float *rms, float *centroid);
// Resample one 25 ms window. Input includes the full source-rate window.
void sl_window(const float *input, int count, double rate, float *out);

// Mel power in dB, 24 channels. DCT-II omits the level term (C0).
void sl_mel(const float *db, float *mel, float *mfcc);
// Returns 0 for an uncertain resonance. Voiced 25 ms frames only.
void sl_formants(const float *frame, float *hz);
// MapFusion.c. Input width 41, projected frame width 25, summary width 11.
void vv_project(const float *rows, int n, float gate, float *ink);
void vv_regions(const float *a, const float *b, const float *da, const float *db,
                const int *match, int n, int m, float *summary);
