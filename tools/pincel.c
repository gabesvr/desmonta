// Lê uma pintura (PPM P6) e escreve o sentido das pinceladas, para o tema se mexer por elas.
//   cc -O2 -o build/pincel tools/pincel.c -lm; build/pincel < arte.ppm > fluxo.ppm
// R e G: direção vezes certeza (128 = parado). B: brilho das estrelas e luzes amarelas.
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#define FW 224
#define FH 256
static int w, h; static unsigned char *im; static float *lum;
static void blur(float *a, int n, int m, int r, int times) {
	float *b = malloc(sizeof(float) * n * m);
	while (times--) {
		for (int y = 0; y < m; y++) for (int x = 0; x < n; x++) { float s = 0; int c = 0; for (int k = -r; k <= r; k++) if (x + k >= 0 && x + k < n) { s += a[y * n + x + k]; c++; } b[y * n + x] = s / c; }
		for (int y = 0; y < m; y++) for (int x = 0; x < n; x++) { float s = 0; int c = 0; for (int k = -r; k <= r; k++) if (y + k >= 0 && y + k < m) { s += b[(y + k) * n + x]; c++; } a[y * n + x] = s / c; }
	}
	free(b);
}
int main(void) {
	int top; if (scanf("P6 %d %d %d", &w, &h, &top) != 3 || top != 255) return 1;
	getchar(); im = malloc(3L * w * h); if (fread(im, 3, (size_t)w * h, stdin) != (size_t)w * h) return 1;
	lum = malloc(sizeof(float) * w * h); for (long i = 0; i < (long)w * h; i++) lum[i] = (.3f * im[3 * i] + .59f * im[3 * i + 1] + .11f * im[3 * i + 2]) / 255;
	static float xx[FW * FH], yy[FW * FH], xy[FW * FH], glow[FW * FH], vx[FW * FH], vy[FW * FH], sure[FW * FH]; static int n[FW * FH];
	for (int y = 1; y < h - 1; y++) for (int x = 1; x < w - 1; x++) {
		long i = (long)y * w + x; float gx = lum[i + 1] - lum[i - 1], gy = lum[i + w] - lum[i - w]; int f = (y * FH / h) * FW + x * FW / w;
		xx[f] += gx * gx; yy[f] += gy * gy; xy[f] += gx * gy; n[f]++;
		float r = im[3 * i] / 255.f, g = im[3 * i + 1] / 255.f, b = im[3 * i + 2] / 255.f, v = (r + g) / 2 - b; glow[f] += fmaxf(0, fminf(1, (v - .10f) * 4)) * fmaxf(0, fminf(1, (lum[i] - .38f) * 3));
	}
	for (int f = 0; f < FW * FH; f++) if (n[f]) { xx[f] /= n[f]; yy[f] /= n[f]; xy[f] /= n[f]; glow[f] /= n[f]; }
	blur(xx, FW, FH, 2, 2); blur(yy, FW, FH, 2, 2); blur(xy, FW, FH, 2, 2); blur(glow, FW, FH, 1, 2);
	for (int f = 0; f < FW * FH; f++) {   // a pincelada corre onde a luz muda menos
		float t = xx[f] + yy[f], d = sqrtf((xx[f] - yy[f]) * (xx[f] - yy[f]) + 4 * xy[f] * xy[f]), a = .5f * atan2f(2 * xy[f], xx[f] - yy[f]) + (float)M_PI / 2;
		vx[f] = cosf(a); vy[f] = sinf(a); sure[f] = t > 1e-7f ? d / t : 0;
	}
	// direção não tem sentido: cresce a partir do ponto mais certo, cada vizinho combinando com quem já foi
	static char done[FW * FH]; static float best[FW * FH]; static int from[FW * FH]; for (int f = 0; f < FW * FH; f++) { best[f] = -1; from[f] = -1; }
	for (;;) {
		int f = -1; float m = -1; for (int i = 0; i < FW * FH; i++) if (!done[i] && best[i] > m) { m = best[i]; f = i; }
		if (f < 0) { for (int i = 0; i < FW * FH; i++) if (!done[i] && sure[i] > m) { m = sure[i]; f = i; } if (f < 0) break; if (vx[f] < 0) { vx[f] = -vx[f]; vy[f] = -vy[f]; } }
		else { int p = from[f]; if (vx[f] * vx[p] + vy[f] * vy[p] < 0) { vx[f] = -vx[f]; vy[f] = -vy[f]; } }
		done[f] = 1; int x = f % FW, y = f / FW;
		for (int k = 0; k < 4; k++) { int a = x + (k == 0) - (k == 1), b = y + (k == 2) - (k == 3), q = b * FW + a; if (a < 0 || b < 0 || a >= FW || b >= FH || done[q]) continue; float s = sure[q] * fabsf(vx[f] * vx[q] + vy[f] * vy[q]); if (s > best[q]) { best[q] = s; from[q] = f; } }
	}
	for (int f = 0; f < FW * FH; f++) { float s = fminf(1, sure[f] * 1.8f); vx[f] *= s; vy[f] *= s; }
	blur(vx, FW, FH, 2, 2); blur(vy, FW, FH, 2, 2);   // onde os sentidos brigam, a média para sozinha
	printf("P6\n%d %d\n255\n", FW, FH);
	for (int f = 0; f < FW * FH; f++) { putchar((int)(128 + 127 * fmaxf(-1, fminf(1, vx[f])))); putchar((int)(128 + 127 * fmaxf(-1, fminf(1, vy[f])))); putchar((int)(255 * fmaxf(0, fminf(1, glow[f] * 1.6f)))); }
	return 0;
}
