// Sintetiza os sons dos kits de efeito (assets/sfx/kits) e as músicas de vitória (build/songs).
// g++ -O2 -std=c++20 tools/kits.cpp -o build/kits && build/kits && tools/songs.sh
#include <bits/stdc++.h>
using namespace std; typedef vector<double> V; const int SR = 44100; const double TAU = 6.283185307; mt19937 R(11);
double rnd() { return uniform_real_distribution<>(-1, 1)(R); }
double hz(double midi) { return 440 * pow(2, (midi - 69) / 12); }
void need(V& v, int n) { if ((int)v.size() < n) v.resize(n); }
// voz genérica: f(t) dá a frequência, w(fase) a forma de onda, d é o decaimento
void tone(V& v, double at, double len, double a, function<double(double)> f, function<double(double)> w, double d, double att = .003, double rel = .02) {
	int s = at * SR, n = (len + rel) * SR; need(v, s + n); double ph = 0;
	for (int i = 0; i < n; i++) { double t = i / (double)SR; ph += f(t) / SR; double e = min(1., t / att) * exp(-t / d) * (t > len ? max(0., 1 - (t - len) / rel) : 1); v[s + i] += a * e * w(ph); }
}
double sine(double p) { return sin(TAU * p); }
double sq(double p) { return fmod(p, 1) < .5 ? 1 : -1; }
double pulse(double p) { return fmod(p, 1) < .25 ? 1 : -1; }
double tri(double p) { double x = fmod(p, 1); return 4 * fabs(x - .5) - 1; }
double soft(double p) { double s = 0; for (int k = 1; k < 9; k++) s += sin(TAU * p * k) / (k * 1.25); return s; }
auto K(double f) { return [f](double) { return f; }; }
void noise(V& v, double at, double d, double a, double fc, double q = .7, bool high = false) {
	int s = at * SR, n = d * 6 * SR; need(v, s + n); double lo = 0, b = 0, k = 2 * sin(M_PI * min(fc, 9000.) / SR);
	for (int i = 0; i < n; i++) { double x = i / (double)SR; lo += k * b; double hi = rnd() - lo - q * b; b += k * hi; v[s + i] += a * (high ? hi * .4 : b) * exp(-x / d) * min(1., x / .001); }
}
void write(string path, V v, double peak, int hold = 1) {
	double m = 1e-9; for (auto x : v) m = max(m, fabs(x));
	int L = v.size(); while (L > 1000 && fabs(v[L - 1]) < m * .002) L--;
	for (int i = 0; i < 400; i++) v[L - 1 - i] *= i / 400.;
	if (hold > 1) for (int i = 0; i < L; i++) v[i] = v[i - i % hold];
	ofstream f(path, ios::binary); auto w = [&](unsigned x, int b) { f.write((char*)&x, b); };
	f << "RIFF"; w(36 + L * 2, 4); f << "WAVEfmt "; w(16, 4); w(1, 2); w(1, 2); w(SR, 4); w(SR * 2, 4); w(2, 2); w(16, 2); f << "data"; w(L * 2, 4);
	for (int i = 0; i < L; i++) { short s = v[i] / m * peak * 32000; f.write((char*)&s, 2); }
}
void echo(V& v, double t, double g, int n) { int d = t * SR, L = v.size(); v.resize(L + d * n); for (size_t i = d; i < v.size(); i++) v[i] += v[i - d] * g; }

void bubble(V& v, double at, double f, double a, double d = .05) { tone(v, at, d * 3, a, [=](double t) { return f * (1 + 1.1 * t / (d * 3)); }, sine, d, .004); }
void bell(V& v, double at, double f, double a, double d) { tone(v, at, d * 4, a, K(f), sine, d); tone(v, at, d * 2, a * .35, K(f * 2.76), sine, d * .4); tone(v, at, d, a * .18, K(f * 5.4), sine, d * .15); }
void crunch(V& v, double at, double a) { noise(v, at, .010, a, 2600 + rnd() * 900, .4); noise(v, at + .012, .007, a * .7, 4300 + rnd() * 900, .4); }

void kits() {
	V v; auto go = [&](string n, double p, int hold = 1) { write("assets/sfx/kits/" + n + ".wav", v, p, hold); v.clear(); };
	// bolhas
	bubble(v, 0, 520, 1, .035); go("bubble_pick", .55);
	bubble(v, 0, 300, 1, .045); bubble(v, .03, 460, .5, .03); go("bubble_drop", .5);
	for (int i = 0; i < 22; i++) bubble(v, i * .021 + fabs(rnd()) * .012, 380 + fabs(rnd()) * 1100, .9 - i * .03, .022 + fabs(rnd()) * .02); noise(v, 0, .08, .25, 900); go("bubble_shred", .62);
	bubble(v, 0, 587.33, .5, .03); tone(v, .02, .5, .8, K(739.99), sine, .16); go("bubble_note", .5);
	// doce
	crunch(v, 0, .8); tone(v, 0, .06, .5, K(880), sine, .03); go("candy_pick", .5);
	crunch(v, 0, 1); tone(v, 0, .08, .6, K(330), sine, .04); go("candy_drop", .55);
	for (int i = 0; i < 20; i++) crunch(v, i * .022 + fabs(rnd()) * .012, 1 - i * .035); tone(v, 0, .2, .35, K(196), sine, .07); go("candy_shred", .6);
	bell(v, 0, 739.99, .8, .1); bell(v, .045, 1108.7, .4, .09); go("candy_note", .5);
	// estrelas
	bell(v, 0, 1318.5, .8, .08); go("star_pick", .4);
	bell(v, 0, 880, .8, .1); tone(v, 0, .06, .5, K(220), sine, .04); go("star_drop", .42);
	{ double s[] = {0, 4, 7, 11, 12, 16, 19, 23, 24}; for (int i = 0; i < 9; i++) bell(v, i * .038, hz(76 + s[i]), .8 - i * .05, .11); } noise(v, 0, .12, .18, 7000, .7, true); go("star_shred", .5);
	bell(v, 0, 739.99, .8, .22); bell(v, .03, 1479.98, .35, .3); echo(v, .11, .3, 2); go("star_note", .5);
	// arcade
	tone(v, 0, .05, 1, [](double t) { return t < .025 ? 440. : 660.; }, sq, .2); go("arcade_pick", .28, 3);
	tone(v, 0, .07, 1, [](double t) { return 330 - 2200 * t; }, sq, .2); go("arcade_drop", .3, 3);
	tone(v, 0, .3, .5, [](double t) { return max(60., 700 - 2300 * t); }, sq, .2); noise(v, 0, .09, 1.6, 2500, .5); go("arcade_shred", .42, 6);
	tone(v, 0, .06, 1, K(739.99), pulse, .3); tone(v, .06, .2, 1, K(1479.98), pulse, .09); go("arcade_note", .3, 2);
}

void kick(V& v, double t, double a) { tone(v, t, .22, a, [](double x) { return 48 + 110 * exp(-x / .028); }, sine, .11, .002); }
void snare(V& v, double t, double a) { noise(v, t, .05, a, 2100, .8); tone(v, t, .08, a * .5, K(185), sine, .04); }
void hat(V& v, double t, double a, double d = .014) { noise(v, t, d, a, 9000, 1, true); }
void clap(V& v, double t, double a) { for (double o : {0., .011, .022}) noise(v, t + o, .012, a * .7, 1700, .6); noise(v, t + .03, .05, a, 1700, .7); }
void keys(V& v, double t, double len, double midi, double a) { double f = hz(midi); tone(v, t, len, a, K(f), sine, .9, .006, .15); tone(v, t, len, a * .22, K(f * 2.003), sine, .5, .006, .15); tone(v, t, .3, a * .10, K(f * 7), sine, .05); }

void songs() {
	V v; auto go = [&](string n) { write("build/songs/" + n + ".wav", v, .85); v.clear(); };
	{   // lofi: 82 bpm, com balanço
		double b = 60 / 82., sw = b * .58; vector<vector<int>> ch = {{50, 60, 64, 65, 69}, {43, 59, 62, 65, 69}, {48, 59, 62, 64, 67}};
		double at[] = {0, 2 * b, 4 * b}, ln[] = {1.9 * b, 1.9 * b, 3.6 * b};
		for (int c = 0; c < 3; c++) for (size_t i = 0; i < ch[c].size(); i++) keys(v, at[c] + i * .014, ln[c], ch[c][i], i ? .30 : .55);
		for (auto [t, m] : vector<pair<double, int>>{{0, 76}, {sw, 77}, {b, 81}, {2 * b, 79}, {2 * b + sw, 77}, {3 * b, 74}, {3 * b + sw, 76}, {4 * b, 79}, {5 * b, 84}}) keys(v, t, b * .9, m, .42);
		for (int k = 0; k < 6; k++) { if (k % 2 == 0) kick(v, k * b, 1); else snare(v, k * b, .5); hat(v, k * b, .12); hat(v, k * b + sw, .08); } kick(v, b + sw, .7); kick(v, 5 * b + sw, .6);
		for (auto& x : v) x += rnd() * .004; go("lofi");
	}
	{   // caixinha de música: valsa em sol
		double b = .27; int mel[] = {74, 79, 83, 86, 83, 79, 81, 84, 88, 86, 84, 81, 83, 86, 91}, low[] = {55, 60, 62, 55, 43};
		for (int i = 0; i < 15; i++) bell(v, i * b, hz(mel[i] + 5), .6, i == 14 ? .7 : .34);
		for (int i = 0; i < 5; i++) { bell(v, i * 3 * b, hz(low[i] + 17), .5, .6); if (i < 4) for (int k = 1; k < 3; k++) bell(v, (i * 3 + k) * b, hz(low[i] + 24), .2, .3); }
		bell(v, 15 * b, hz(91 + 5), .3, .6); bell(v, 15.5 * b, hz(95 + 5), .25, .7); echo(v, .19, .22, 3); go("caixinha");
	}
	{   // 8-bit: fanfarra de fim de fase
		double b = 60 / 150. / 2; vector<pair<int, int>> mel = {{67, 1}, {72, 1}, {76, 1}, {79, 2}, {76, 1}, {79, 4}, {68, 1}, {72, 1}, {75, 1}, {80, 2}, {75, 1}, {80, 4}, {70, 1}, {74, 1}, {77, 1}, {82, 1}, {82, 1}, {82, 1}, {84, 7}};
		double t = 0; for (auto [m, l] : mel) { tone(v, t, l * b * .85, .34, K(hz(m)), pulse, 1.2, .002, .01); t += l * b; }
		int root[] = {48, 48, 48, 48, 48, 44, 44, 44, 44, 44, 46, 46, 46, 48, 48, 48}; for (int i = 0; i < 16; i++) { tone(v, i * 2 * b, b * 1.7, .5, K(hz(root[i])), tri, 1, .002, .01); if (i < 13) for (int k = 0; k < 4; k++) tone(v, i * 2 * b + k * b / 2, b * .4, .10, K(hz(root[i] + 24 + vector<int>{0, 4, 7, 12}[k])), sq, .2, .002, .01); }
		for (int i = 0; i < 26; i++) { if (i % 4 == 2) noise(v, i * b, .03, .5, 4000, .8); else hat(v, i * b, .16, .010); if (i % 4 == 0) kick(v, i * b, .7); } go("8bit");
	}
	{   // festa: 126 bpm
		double b = 60 / 126.; int root[] = {45, 41, 48, 43}; vector<vector<int>> tr = {{69, 72, 76}, {69, 72, 77}, {67, 72, 76}, {67, 71, 74}};
		for (int k = 0; k < 14; k++) { kick(v, k * b, 1.1); hat(v, k * b + b / 2, .30, .03); if (k % 2) clap(v, k * b, .55); }
		for (int k = 0; k < 28; k++) { int c = min(3, k / 7); if (k % 2) tone(v, k * b / 2, b * .4, .42, K(hz(root[c])), soft, .4, .004); }
		for (int c = 0; c < 4; c++) for (double o : {0., 1.5, 2.5}) for (int m : tr[c]) for (double dt : {-.06, .06}) tone(v, (c * 3.5 + o) * b, b * .45, .13, K(hz(m + dt)), soft, .5, .005, .05);
		for (auto [t, m] : vector<pair<double, int>>{{0, 76}, {.5, 76}, {1.5, 81}, {2.5, 84}, {3.5, 81}, {4, 81}, {5, 84}, {6, 88}, {7, 91}, {7.5, 88}, {8.5, 84}, {9.5, 88}, {10.5, 86}, {11, 86}, {12, 91}, {13, 95}}) tone(v, t * b, b * .42, .30, K(hz(m)), sq, .35, .003, .05);
		kick(v, 14 * b, 1.2); clap(v, 14 * b, .6); for (int m : {57, 69, 72, 76, 81, 93}) tone(v, 14 * b, 1.3, .18, K(hz(m)), soft, .5, .004, .2); noise(v, 14 * b, .35, .35, 8000, 1, true); go("festa");
	}
}
int main() { kits(); songs(); }
