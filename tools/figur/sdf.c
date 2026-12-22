// Formen als Abstandsfelder: 0 Soldat, 1 Sturmgewehr, 2 Schrotflinte, 3 Spitzhacke, 4 Sandsack, 5 Helm-LKW-Rad
// sdf ansicht <form> <aus.ppm> <blickwinkel> <b> <h> <cx cy cz> <ausschnitt> | sdf gitter <form> <voxel> <aus.raw> | sdf backen <form> <netz.txt> <gr> <praefix>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef struct { float x, y, z; } V; typedef struct { float d; int m; } H;
#define F static inline float
static inline V v(float x, float y, float z) { V a = {x, y, z}; return a; }
static inline V add(V a, V b) { return v(a.x+b.x, a.y+b.y, a.z+b.z); } static inline V sub(V a, V b) { return v(a.x-b.x, a.y-b.y, a.z-b.z); } static inline V mul(V a, float s) { return v(a.x*s, a.y*s, a.z*s); }
F dot(V a, V b) { return a.x*b.x+a.y*b.y+a.z*b.z; } F len(V a) { return sqrtf(dot(a, a)); } static inline V nrm(V a) { return mul(a, 1/(len(a)+1e-9f)); } static inline V cross(V a, V b) { return v(a.y*b.z-a.z*b.y, a.z*b.x-a.x*b.z, a.x*b.y-a.y*b.x); }
F cl(float x, float a, float b) { return x < a ? a : x > b ? b : x; } F mx(float a, float b) { return a > b ? a : b; } F mn(float a, float b) { return a < b ? a : b; } F ss(float a, float b, float x) { x = cl((x-a)/(b-a), 0, 1); return x*x*(3-2*x); }
F smin(float a, float b, float k) { float h = mx(k-fabsf(a-b), 0)/k; return mn(a, b)-h*h*k*.25f; } F smax(float a, float b, float k) { return -smin(-a, -b, k); }
static inline V ry(V p, float a) { float c = cosf(a), s = sinf(a); return v(c*p.x+s*p.z, p.y, -s*p.x+c*p.z); } static inline V rx(V p, float a) { float c = cosf(a), s = sinf(a); return v(p.x, c*p.y-s*p.z, s*p.y+c*p.z); } static inline V rz(V p, float a) { float c = cosf(a), s = sinf(a); return v(c*p.x-s*p.y, s*p.x+c*p.y, p.z); }
F ell(V p, V c, V r) { p = sub(p, c); float a = len(v(p.x/r.x, p.y/r.y, p.z/r.z)), b = len(v(p.x/r.x/r.x, p.y/r.y/r.y, p.z/r.z/r.z)); return a*(a-1)/(b+1e-6f); }
F box(V p, V c, V h, float r) { V q = v(fabsf(p.x-c.x)-h.x+r, fabsf(p.y-c.y)-h.y+r, fabsf(p.z-c.z)-h.z+r); return len(v(mx(q.x, 0), mx(q.y, 0), mx(q.z, 0)))+mn(mx(q.x, mx(q.y, q.z)), 0)-r; }
F cap(V p, V a, V b, float r1, float r2) { V pa = sub(p, a), ba = sub(b, a); float h = cl(dot(pa, ba)/dot(ba, ba), 0, 1); return len(sub(pa, mul(ba, h)))-(r1+(r2-r1)*h); }
F cylz(V p, V c, float r, float h, float e) { float a = sqrtf((p.x-c.x)*(p.x-c.x)+(p.y-c.y)*(p.y-c.y))-r+e, b = fabsf(p.z-c.z)-h+e; return mn(mx(a, b), 0)+sqrtf(mx(a, 0)*mx(a, 0)+mx(b, 0)*mx(b, 0))-e; }
F cylx(V p, V c, float r, float h, float e) { return cylz(v(p.z, p.y, p.x), v(c.z, c.y, c.x), r, h, e); } F cyly(V p, V c, float r, float h, float e) { return cylz(v(p.x, p.z, p.y), v(c.x, c.z, c.y), r, h, e); }
F hsh(int x, int y, int z) { unsigned n = x*374761393u+y*668265263u+z*2147483647u*3u+z*1274126177u; n = (n^(n>>13))*1274126177u; return ((n^(n>>16))&0xffff)/65535.f; }
static float noi(V p) { int x = floorf(p.x), y = floorf(p.y), z = floorf(p.z); float a = p.x-x, b = p.y-y, c = p.z-z; a = a*a*(3-2*a); b = b*b*(3-2*b); c = c*c*(3-2*c);
#define L(i, j) ((1-a)*hsh(x, y+i, z+j)+a*hsh(x+1, y+i, z+j))
  return (1-c)*((1-b)*L(0, 0)+b*L(1, 0))+c*((1-b)*L(0, 1)+b*L(1, 1)); }
static float fbm(V p) { return noi(p)*.5f+noi(mul(p, 2.03f))*.27f+noi(mul(p, 4.1f))*.15f+noi(mul(p, 8.3f))*.08f; }
static H U(H a, float d, int m) { if (d < a.d) { a.d = d; a.m = m; } return a; }
// Falten: verzerrte Grate quer zur Laufrichtung
static float FA=.62f;
F fold(float along, float around, float f, float s) { V q = v(along*f*.6f, around*1.4f, s); float n = noi(q)*2.2f+noi(mul(q, 2.1f))*.9f; float w = 1-fabsf(sinf(along*f+n*2.6f+around*.8f)); return FA*w*w*(.35f+.65f*noi(v(along*7, around*2, s+9))); }
#define SW(p) v(fabsf((p).x), (p).y, (p).z)
enum { TUCH, WESTE, HAUT, HELM, SCHWARZ, STIEFEL, HANDSCHUH, HAUBE, METALL, HOLZ, POLYMER, SACK, GLAS, KANTE };
F molle(V p, float y0, float x) { float a = fmodf(p.y-y0+10, .038f)-.019f; float s = ss(.0135f, .0115f, fabsf(a)); float b = fmodf(fabsf(p.x-x)+10, .038f); return s*(.0032f-.0022f*ss(.003f, .0015f, mn(b, .038f-b))); }
static H soldat(V p) {
  H h = {1e9, 0}; V q = SW(p); int R = p.x > 0; float sd = R ? 3.f : 17.f;
  float bb;
  // Rumpf (Feldbluse)
  float t = ell(p, v(0, 1.36f, .035f), v(.185f, .19f, .118f)); t = smin(t, ell(p, v(0, 1.16f, .02f), v(.158f, .17f, .108f)), .1f); t = smin(t, ell(p, v(0, 1.03f, .018f), v(.168f, .12f, .122f)), .09f); t = smin(t, cap(q, v(.05f, 1.51f, .06f), v(.185f, 1.485f, .066f), .062f, .075f), .07f);
  // Ärmel in T-Haltung
  float fa = fold(q.x, atan2f(p.y-1.491f, p.z-.069f), 46, sd), ar = smin(cap(q, v(.19f, 1.488f, .068f), v(.43f, 1.489f, .069f), .076f, .058f), cap(q, v(.42f, 1.489f, .069f), v(.655f, 1.49f, .069f), .059f, .043f), .03f);
  ar -= fa*(.012f+.006f*ss(.1f, .0f, fabsf(q.x-.43f))); t = smin(t, ar, .055f); t += .004f-.007f*fold(p.y, p.x*6, 38, 5);
  // Beine
  float lz = atan2f(q.x-.098f, p.z), fl = fold(p.y, lz, 36, sd+4), le = smin(cap(q, v(.098f, .97f, .016f), v(.1f, .60f, -.006f), .098f, .071f), cap(q, v(.1f, .60f, -.006f), v(.098f, .2f, .036f), .07f, .062f), .035f); le = smin(le, ell(q, v(.075f, .99f, .05f), v(.095f, .1f, .09f)), .06f);
  le -= fl*(.013f+.010f*ss(.1f, 0, fabsf(p.y-.58f))+.012f*ss(.32f, .2f, p.y)); t = smin(t, le, .045f);
  // Beintaschen mit Patte
  float po = box(ry(sub(q, v(.186f, .765f, .012f)), .1f), v(0, 0, 0), v(.022f, .088f, .068f), .014f); po = smin(po, box(ry(sub(q, v(.196f, .838f, .012f)), .1f), v(0, 0, 0), v(.02f, .024f, .073f), .008f), .008f); t = smin(t, po-.003f*noi(mul(p, 30)), .012f);
  h = U(h, t, TUCH);
  // Kragen, Ärmelabzeichenfläche
  h = U(h, mx(cap(p, v(0, 1.52f, .06f), v(0, 1.575f, .05f), .079f, .070f), -(cap(p, v(0, 1.5f, .06f), v(0, 1.68f, .04f), .062f, .058f))), TUCH);
  h = U(h, box(q, v(.29f, 1.5f, .005f), v(.05f, .034f, .009f), .006f), WESTE);
  // Knieschützer
  float kp = smax(cap(q, v(.1f, .635f, -.018f), v(.1f, .545f, -.018f), .078f, .072f), p.z+.035f, .02f); kp = smin(kp, box(q, v(.1f, .59f, -.092f), v(.036f, .05f, .012f), .011f), .015f); h = U(h, kp, SCHWARZ); h = U(h, mx(cap(q, v(.1f, .6f, -.004f), v(.1f, .57f, -.004f), .083f, .082f), fabsf(fabsf(p.y-.59f)-.033f)-.011f), WESTE);
  // Stiefel
  float st = cap(q, v(.098f, .26f, .04f), v(.098f, .11f, .042f), .062f, .055f); st = smin(st, cap(q, v(.1f, .068f, .055f), v(.124f, .055f, -.125f), .053f, .047f), .05f); st = smin(st, ell(q, v(.127f, .052f, -.165f), v(.05f, .044f, .062f)), .03f); st = mx(st, .012f-p.y);
  st -= .003f*ss(.014f, .006f, fabsf(q.x-.105f-(p.z<0?-.13f*p.z:0)*.8f))*(p.z < .0f && p.y > .08f ? .5f+.5f*sinf(p.z*260-p.y*180) : 0); h = U(h, st, STIEFEL);
  float so = box(ry(sub(q, v(.113f, .022f, -.05f)), .13f), v(0, 0, 0), v(.05f, .021f, .172f), .018f); so = mx(so, len(v(q.x-.113f, 0, (p.z+.05f)*.33f))-.062f); h = U(h, so-.002f*(sinf(p.z*220) > 0), SCHWARZ);
  h = U(h, mx(cap(q, v(.098f, .3f, .035f), v(.098f, .24f, .038f), .082f, .070f), fabsf(p.y-.272f)-.022f)-.004f*fl, TUCH);
  // Hände: Handfläche, gekrümmte Finger, Daumen
  if (q.x > .6f) { V g = sub(q, v(.735f, 1.488f, .068f)); float hd = box(g, v(0, 0, 0), v(.05f, .019f, .043f), .017f); hd = smin(hd, cap(g, v(-.1f, .002f, 0), v(-.04f, 0, 0), .041f, .034f), .025f);
    for (int i = 0; i < 4; i++) { float z = -.033f+i*.0215f, l = i == 0 || i == 3 ? .9f : 1; V a = v(.045f, .006f, z), b = v(.045f+.034f*l, -.004f, z), c = v(.045f+.036f*l, -.034f, z*1.0f), e = v(.045f+.012f, -.047f, z); float f = mn(cap(g, a, b, .0125f, .0115f), mn(cap(g, b, c, .0115f, .0108f), cap(g, c, e, .0108f, .0095f))); hd = smin(hd, f, .008f); }
    hd = smin(hd, smin(cap(g, v(-.02f, -.006f, -.035f), v(.018f, -.02f, -.062f), .0155f, .0135f), cap(g, v(.018f, -.02f, -.062f), v(.048f, -.036f, -.052f), .013f, .011f), .008f), .012f); h = U(h, hd, HANDSCHUH); h = U(h, box(g, v(.043f, .02f, 0), v(.011f, .007f, .04f), .006f), SCHWARZ); h = U(h, mx(cap(g, v(-.1f, .002f, 0), v(-.05f, 0, 0), .047f, .042f), fabsf(g.x+.07f)-.014f), SCHWARZ); }
  // Kopf mit Sturmhaube, Gesicht frei um die Augen
  V hk = v(0, 1.685f, .035f); float ko = ell(p, v(0, 1.70f, .045f), v(.077f, .1f, .094f)); ko = smin(ko, ell(p, v(0, 1.635f, .005f), v(.056f, .062f, .072f)), .05f); ko = smin(ko, cap(p, v(0, 1.52f, .062f), v(0, 1.62f, .055f), .062f, .056f), .03f); ko = smin(ko, cap(p, v(0, 1.675f, -.052f), v(0, 1.648f, -.075f), .010f, .014f), .02f); ko -= .003f*fold(p.y, atan2f(p.x, p.z), 60, 2)*ss(1.64f, 1.58f, p.y);
  int face = p.z < -.02f && fabsf(p.y-1.688f) < .022f && fabsf(p.x) < .06f; h = U(h, ko-(face ? 0 : .004f), face ? HAUT : HAUBE);
  // Helm: hohe Schale mit Rand, Schienen, Montageplatte, Klett, Gehörschutz
  V e = sub(p, v(0, 1.722f, .042f)); float hs = ell(e, v(0, 0, 0), v(.108f, .118f, .132f)); float rim = e.z < 0 ? -.012f+.03f*ss(-.03f, -.12f, e.z) : -.012f-.055f*ss(.02f, .1f, e.z)+.02f*ss(.05f, .0f, fabsf(e.z-.0f)); hs = smax(hs, rim-e.y, .012f); hs = mx(hs, -ell(e, v(0, -.004f, 0), v(.096f, .106f, .12f))); hs -= .0018f*fbm(mul(p, 40))+.002f*ss(.004f, .001f, fabsf(fabsf(e.x)-.045f)); h = U(h, hs, HELM);
  h = U(h, mx(fabsf(ell(e, v(0, 0, 0), v(.112f, .122f, .136f)))-.003f, mx(fabsf(e.y-rim-.007f)-.006f, -1)), KANTE);
  h = U(h, box(rx(sub(q, v(.110f, 1.748f, .045f)), .12f), v(0, 0, 0), v(.007f, .012f, .055f), .003f)-.0015f*(sinf(p.z*300) > 0), SCHWARZ);
  h = U(h, box(rx(e, -.35f), v(0, .058f, -.117f), v(.021f, .026f, .012f), .005f), SCHWARZ); h = U(h, box(e, v(0, .076f, -.128f), v(.012f, .012f, .012f), .003f), METALL);
  h = U(h, box(rx(e, .55f), v(0, .075f, .098f), v(.035f, .024f, .014f), .008f), WESTE);
  float ea = ell(q, v(.096f, 1.668f, .045f), v(.032f, .043f, .036f)); ea = smin(ea, cylx(q, v(.105f, 1.668f, .045f), .031f, .017f, .01f), .008f); h = U(h, ea, POLYMER); h = U(h, cap(p, v(-.105f, 1.65f, .03f), v(-.06f, 1.612f, -.075f), .0045f, .0045f), SCHWARZ);
  h = U(h, mx(fabsf(ell(p, v(0, 1.665f, .012f), v(.082f, .088f, .082f)))-.003f, fabsf(p.z-.004f+(p.y-1.62f)*.35f)-.009f), SCHWARZ);
  // Schutzbrille auf dem Helm
  V go = rx(sub(p, v(0, 1.764f, -.075f)), -.35f); h = U(h, mx(ell(go, v(0, 0, .03f), v(.088f, .03f, .062f)), go.z+.012f), GLAS); h = U(h, mx(mx(ell(go, v(0, 0, .03f), v(.094f, .036f, .06f)), fabsf(go.z+.0f)-.014f), -box(go, v(0, 0, -.02f), v(.07f, .022f, .02f), .01f)), SCHWARZ);
  // Plattenträger
  float bz = p.z-.035f; float pl = box(p, v(0, 1.335f, -.103f+.35f*p.x*p.x*8), v(.135f, .155f, .026f), .024f); pl = smin(pl, box(p, v(0, 1.35f, .178f-.35f*p.x*p.x*6), v(.142f, .165f, .026f), .024f), .01f); pl -= .0025f*fbm(mul(p, 26)); int fr = p.z < 0; pl -= molle(p, 1.21f, 0)*ss(.14f, .13f, q.x)*(fr ? ss(1.44f, 1.43f, p.y) : 1); h = U(h, pl, WESTE);
  float cu = mx(ell(v(p.x, 0, p.z), v(0, 0, .036f), v(.2f, 1, .142f)), fabsf(p.y-1.235f)-.062f); cu = mx(cu, -(ell(v(p.x, 0, p.z), v(0, 0, .036f), v(.18f, 1, .12f)))); h = U(h, cu-.002f-molle(v(p.z, p.y, p.x), 1.195f, 0), WESTE);
  float sg = cap(q, v(.098f, 1.48f, -.09f), v(.108f, 1.572f, .02f), .001f, .001f); sg = mn(sg, cap(q, v(.108f, 1.572f, .02f), v(.105f, 1.565f, .09f), .001f, .001f)); sg = mn(sg, cap(q, v(.105f, 1.565f, .09f), v(.098f, 1.48f, .18f), .001f, .001f)); h = U(h, box(v(q.x-.102f, 0, 0), v(0, 0, 0), v(.032f, 1, 1), .01f) > sg-.018f ? mx(sg-.032f, fabsf(q.x-.102f)-.032f)*.8f : sg-.017f, WESTE);
  // Magazintaschen vorn
  for (int i = -1; i <= 1; i++) { V c = v(i*.083f, 1.262f, -.152f+.018f*abs(i)); float m = box(p, c, v(.038f, .07f, .023f), .009f); m = smin(m, box(p, add(c, v(0, .058f, -.002f)), v(.039f, .024f, .026f), .007f), .004f); m -= .0025f*fbm(mul(p, 45))+.002f*ss(.013f, .011f, fabsf(p.x-c.x)); h = U(h, m, WESTE); h = U(h, box(p, add(c, v(0, .035f, -.027f)), v(.009f, .012f, .005f), .003f), SCHWARZ); }
  h = U(h, box(p, v(-.075f, 1.42f, -.145f), v(.034f, .035f, .017f), .008f), WESTE); h = U(h, box(p, v(-.125f, 1.43f, -.12f), v(.02f, .052f, .02f), .006f), SCHWARZ); h = U(h, cap(p, v(-.137f, 1.48f, -.12f), v(-.142f, 1.62f, -.09f), .004f, .003f), SCHWARZ);
  h = U(h, box(p, v(.06f, 1.425f, -.139f), v(.05f, .022f, .007f), .004f), KANTE);
  // Koppel mit Taschen
  float be = mx(fabsf(ell(v(p.x, 0, p.z), v(0, 0, .02f), v(.186f, 1, .142f)))-.008f, fabsf(p.y-1.068f)-.026f); h = U(h, be, WESTE); h = U(h, box(p, v(0, 1.068f, -.13f), v(.03f, .02f, .01f), .004f), SCHWARZ);
  V tk[7] = {{.2f, 1.045f, -.01f}, {-.2f, 1.045f, -.02f}, {-.185f, 1.04f, .085f}, {.18f, 1.04f, .095f}, {.09f, 1.035f, .16f}, {-.09f, 1.035f, .16f}, {-.13f, 1.04f, -.1f}}; V tg[7] = {{.024f, .062f, .045f}, {.026f, .055f, .04f}, {.034f, .058f, .036f}, {.03f, .055f, .034f}, {.05f, .055f, .03f}, {.045f, .058f, .032f}, {.032f, .05f, .024f}};
  for (int i = 0; i < 7; i++) { V c = tk[i]; float a = i < 2 ? 0 : i < 4 ? (i == 2 ? .7f : -.7f) : i == 6 ? .75f : 0; V l = ry(sub(p, c), a); float m = box(l, v(0, 0, 0), tg[i], .014f); m = smin(m, box(l, v(0, tg[i].y-.018f, 0), v(tg[i].x+.003f, .022f, tg[i].z+.003f), .008f), .004f); h = U(h, m-.0035f*fbm(mul(p, 38)), WESTE); }
  // Holster rechts am Oberschenkel
  V o = sub(p, v(.205f, .86f, -.035f)); h = U(h, box(o, v(-.008f, .005f, .0f), v(.012f, .085f, .05f), .008f), WESTE); h = U(h, box(rx(o, .12f), v(.012f, -.01f, 0), v(.018f, .07f, .03f), .01f), SCHWARZ); h = U(h, box(rx(o, .35f), v(.012f, .078f, .018f), v(.014f, .045f, .019f), .007f), POLYMER);
  h = U(h, mx(fabsf(cap(q, v(.1f, .92f, .01f), v(.1f, .8f, .004f), .108f, .1f))-.005f, fabsf(fabsf(p.y-.855f)-.045f)-.012f)+(R ? 0 : 1), WESTE);
  // Rucksack: Hauptfach, Deckel, Vortasche, Seitentaschen, Riemen
  float dr = .0055f*fold(p.y, p.x*7, 30, 8)+.004f*fbm(mul(p, 16)); V r = sub(p, v(0, 1.33f, .285f)); float ta = 1-.12f*ss(.05f, .25f, r.y);
  float ru = box(v(r.x/ta, r.y, r.z), v(0, 0, 0), v(.17f, .222f, .092f), .055f)*.9f; ru -= dr; h = U(h, ru, WESTE);
  float dk = box(rx(r, .12f), v(0, .195f, .006f), v(.146f, .05f, .092f), .042f)-dr*.8f; h = U(h, dk, WESTE);
  float vt = box(r, v(0, -.085f, .1f), v(.118f, .105f, .043f), .026f)-dr*.7f; float vm = molle(r, -.17f, 0)*ss(.1f, .09f, q.x)*ss(-.02f, -.03f, r.y); h = U(h, vt-vm*1.3f, WESTE); float ob = box(r, v(0, .075f, .09f), v(.108f, .062f, .03f), .02f)-dr*.6f; h = U(h, ob-molle(r, .03f, 0)*ss(.095f, .085f, q.x)*1.2f, WESTE);
  V rs = SW(r); h = U(h, box(rs, v(.168f, -.07f, .01f), v(.034f, .1f, .056f), .024f)-dr*.7f, WESTE); h = U(h, box(rs, v(.17f, .015f, .01f), v(.036f, .02f, .058f), .01f), WESTE); h = U(h, box(rs, v(.152f, .115f, .01f), v(.012f, .06f, .05f), .01f), WESTE);
  h = U(h, mx(box(v(r.x/ta, r.y, r.z), v(0, .0f, .0f), v(.175f, .25f, .148f), .055f), fabsf(rs.x-.082f)-.011f)+(r.z < .02f ? .05f : 0), KANTE); h = U(h, box(rs, v(.082f, .118f, .138f), v(.016f, .017f, .011f), .004f), SCHWARZ); h = U(h, box(rs, v(.082f, -.12f, .148f), v(.016f, .015f, .009f), .004f), SCHWARZ);
  h = U(h, cylx(sub(r, v(0, -.262f, .03f)), v(0, 0, 0), .06f, .17f, .02f)-.005f*fold(p.x, atan2f(r.y+.262f, r.z-.03f), 40, 3), TUCH); h = U(h, mx(cylx(sub(r, v(0, -.262f, .03f)), v(0, 0, 0), .067f, .2f, .02f), fabsf(rs.x-.1f)-.012f), SCHWARZ);
  float gu = cap(q, v(.118f, 1.545f, .16f), v(.122f, 1.575f, .05f), .012f, .012f); gu = mn(gu, cap(q, v(.122f, 1.575f, .05f), v(.135f, 1.47f, -.085f), .012f, .012f)); gu = mn(gu, cap(q, v(.135f, 1.47f, -.085f), v(.172f, 1.3f, -.02f), .01f, .009f)); gu = mn(gu, cap(q, v(.172f, 1.3f, -.02f), v(.165f, 1.2f, .19f), .009f, .009f)); h = U(h, gu-.004f, KANTE);
  return h;
}
// Lauf nach -Z, Schulterstütze +Z, Ursprung am Pistolengriff
static H gewehr(V p) { H h = {1e9, 0}; V q = SW(p);
  float re = box(p, v(0, .058f, -.02f), v(.0155f, .026f, .105f), .006f); re = smin(re, box(p, v(0, .03f, -.03f), v(.0135f, .022f, .07f), .005f), .006f); re = mn(re, box(p, v(0, .028f, -.075f), v(.0165f, .026f, .034f), .004f)); re = mx(re, -box(p, v(.017f, .062f, -.03f), v(.004f, .009f, .032f), .002f)); h = U(h, re, METALL); h = U(h, box(p, v(.0145f, .062f, -.03f), v(.002f, .007f, .03f), .001f), KANTE);
  h = U(h, cylx(p, v(0, .024f, -.003f), .0035f, .0165f, .001f), KANTE); h = U(h, cylx(p, v(0, .036f, -.055f), .003f, .0175f, .001f), KANTE); h = U(h, box(p, v(0, .078f, .088f), v(.012f, .004f, .012f), .002f), METALL);
  float gr = box(rx(sub(p, v(0, .008f, .022f)), -.32f), v(0, -.045f, 0), v(.0145f, .052f, .021f), .012f); h = U(h, gr-.0007f*(sinf(p.y*700) > 0), POLYMER);
  h = U(h, mx(box(p, v(0, .001f, -.022f), v(.006f, .018f, .03f), .008f), -box(p, v(0, .003f, -.022f), v(.02f, .0145f, .0265f), .008f)), METALL); h = U(h, box(rx(sub(p, v(0, .004f, -.018f)), .25f), v(0, 0, 0), v(.003f, .012f, .003f), .002f), KANTE);
  V m = sub(p, v(0, .01f, -.078f)); float my = -m.y; m.z += my*my*.9f; h = U(h, box(m, v(0, -.075f, 0), v(.0115f, .085f, .03f), .005f)-.0012f*(sinf(m.z*420) > .2f && my > .04f), POLYMER); h = U(h, box(m, v(0, -.158f, 0), v(.0145f, .008f, .034f), .004f), POLYMER);
  float hg = box(rz(p, 0), v(0, .058f, -.245f), v(.021f, .024f, .12f), .010f); float sl = fmodf(-p.z+1, .032f)-.016f; hg = mx(hg, -mx(mx(fabsf(p.y-.058f)-.006f, fabsf(sl)-.0115f), mx(.015f-q.x, fabsf(p.z+.245f)-.105f))); hg = mx(hg, -mx(mx(fabsf(p.x)-.005f, fabsf(sl)-.0115f), mx(p.y-.045f, fabsf(p.z+.245f)-.105f))); h = U(h, hg, POLYMER);
  float ra = box(p, v(0, .088f, -.13f), v(.0105f, .0045f, .235f), .0015f); ra = mx(ra, -mx(fabsf(fmodf(p.z+2, .01f)-.005f)-.0024f, .0885f-p.y)); h = U(h, ra, METALL);
  h = U(h, cylz(p, v(0, .06f, -.40f), .0085f, .1f, .001f), METALL); h = U(h, mx(cylz(p, v(0, .06f, -.515f), .0125f, .03f, .003f), -mx(fabsf(fmodf(p.z+2, .014f)-.007f)-.003f, .008f-q.x)), KANTE); h = U(h, box(p, v(0, .068f, -.375f), v(.009f, .016f, .012f), .003f), METALL);
  h = U(h, cylz(p, v(0, .056f, .16f), .0135f, .085f, .003f), METALL); float sk = box(p, v(0, .058f, .2f), v(.016f, .022f, .058f), .009f); sk = smin(sk, box(rx(sub(p, v(0, .03f, .225f)), .28f), v(0, 0, 0), v(.011f, .028f, .05f), .008f), .012f); h = U(h, sk, POLYMER); h = U(h, box(p, v(0, .03f, .264f), v(.017f, .058f, .009f), .006f), KANTE);
  // Rotpunkt, Klappvisiere, Vordergriff, Lampe
  float op = cylz(p, v(0, .131f, -.03f), .0215f, .036f, .003f); op = mx(op, -cylz(p, v(0, .131f, -.03f), .0165f, .05f, .001f)); h = U(h, op, METALL); h = U(h, cylz(p, v(0, .131f, -.05f), .017f, .0015f, .0005f), GLAS); h = U(h, box(p, v(0, .101f, -.03f), v(.014f, .011f, .026f), .003f), METALL); h = U(h, cylx(p, v(.02f, .131f, -.03f), .009f, .009f, .002f), KANTE);
  h = U(h, box(p, v(0, .103f, .055f), v(.010f, .012f, .006f), .002f), METALL); h = U(h, mx(box(p, v(0, .106f, -.345f), v(.010f, .016f, .006f), .002f), -box(p, v(0, .114f, -.345f), v(.006f, .008f, .02f), .001f)), METALL);
  h = U(h, box(rx(sub(p, v(0, .03f, -.235f)), .12f), v(0, -.032f, 0), v(.0125f, .038f, .0145f), .009f), POLYMER); h = U(h, cylz(p, v(.034f, .062f, -.33f), .0125f, .036f, .003f), SCHWARZ); h = U(h, cylz(p, v(.034f, .062f, -.367f), .0105f, .002f, .001f), GLAS);
  return h; }
static H flinte(V p) { H h = {1e9, 0};
  h = U(h, box(p, v(0, .048f, -.05f), v(.0165f, .03f, .1f), .008f), METALL); h = U(h, box(p, v(.0165f, .055f, -.05f), v(.002f, .011f, .035f), .001f), KANTE);
  h = U(h, cylz(p, v(0, .068f, -.38f), .0115f, .25f, .001f), METALL); h = U(h, cylz(p, v(0, .037f, -.345f), .0125f, .2f, .003f), METALL); h = U(h, cylz(p, v(0, .083f, -.62f), .003f, .004f, .001f), KANTE); h = U(h, box(p, v(0, .052f, -.535f), v(.008f, .026f, .008f), .003f), METALL);
  h = U(h, cylz(p, v(0, .040f, -.31f), .0225f, .078f, .008f)-.0012f*(sinf(p.z*380) > 0), HOLZ);
  V s = sub(p, v(0, .02f, .05f)); float k = smin(cap(p, v(0, .042f, .04f), v(0, .0f, .11f), .02f, .018f), box(rx(sub(p, v(0, -.018f, .235f)), .13f), v(0, 0, 0), v(.0165f, .05f+.10f*(p.z-.235f), .115f), .015f), .04f); h = U(h, k, HOLZ); h = U(h, box(rx(sub(p, v(0, -.03f, .352f)), .13f), v(0, 0, 0), v(.0175f, .064f, .008f), .005f), SCHWARZ);
  h = U(h, mx(box(p, v(0, .006f, -.01f), v(.006f, .02f, .034f), .008f), -box(p, v(0, .008f, -.01f), v(.02f, .0165f, .03f), .008f)), METALL); h = U(h, box(p, v(0, .01f, -.005f), v(.003f, .012f, .003f), .002f), KANTE); return h; }
static H hacke(V p) { H h = {1e9, 0}; h = U(h, cap(p, v(0, -.3f, 0), v(0, .36f, 0), .0165f, .015f)-.0015f*noi(v(p.x*60, p.y*8, p.z*60)), HOLZ); h = U(h, mx(cap(p, v(0, -.3f, 0), v(0, -.12f, 0), .02f, .019f), p.y+.12f)-.0015f*(sinf(p.y*260+atan2f(p.x, p.z)) > 0), SCHWARZ);
  V q = p; q.y += p.z*p.z*.95f; float w = fabsf(p.z); float k = box(q, v(0, .345f, 0), v(.02f-.045f*w, .023f-.045f*w, .29f), .004f); if (p.z > 0) k = box(q, v(0, .345f, .13f), v(.016f+.12f*mx(p.z-.1f, 0), .022f-.075f*w, .13f), .003f); h = U(h, k-.0012f*fbm(mul(p, 50)), METALL); h = U(h, cyly(p, v(0, .345f, 0), .029f, .034f, .006f), METALL); return h; }
static H sacks(V p) { H h = {1e9, 0}; float e = powf(powf(fabsf(p.x)/.30f, 3.2f)+powf(fabsf(p.z)/.165f, 3.2f), 1/3.2f), t = .078f*sqrtf(mx(0, 1-e*e*.96f)); float d = (fabsf(p.y-.0f)-t)*.55f; d = smax(d, (e-1)*.16f, .03f); d -= .009f*fold(p.x, p.z*9, 26, 4)+.006f*fbm(mul(p, 14)); d = smin(d, box(p, v(.305f, 0, 0), v(.02f, .01f, .1f), .008f)-.004f*sinf(p.z*70), .02f); h.d = d; h.m = SACK; return h; }
static H rad(V p) { H h = {1e9, 0}; float r = sqrtf(p.y*p.y+p.z*p.z), a = atan2f(p.y, p.z); float g = cylx(p, v(0, 0, 0), .5f, .14f, .05f); float st = (sinf(a*34+(p.x > 0 ? 1.5f : 0)) > .1f) && fabsf(p.x) > .015f ? .016f : 0; g = mx(g, -(r-.29f)); g -= st*ss(.44f, .47f, r); h = U(h, g, SCHWARZ); float f = mx(r-.3f, fabsf(p.x)-.1f); f = mx(f, -mx(r-.25f, .04f-fabsf(p.x))); h = U(h, f, METALL); h = U(h, cylx(p, v(0, 0, 0), .085f, .12f, .02f), METALL); for (int i = 0; i < 8; i++) { float t = i*.7854f; h = U(h, cylx(p, v(0, sinf(t)*.155f, cosf(t)*.155f), .016f, .055f, .004f), KANTE); } return h; }
#define TAU_ 6.2831853f
static V hx(unsigned c) { return v(powf(((c>>16)&255)/255.f, 2.2f), powf(((c>>8)&255)/255.f, 2.2f), powf((c&255)/255.f, 2.2f)); } static V mix(V a, V b, float t) { return add(mul(a, 1-t), mul(b, t)); }
#include "neu.h"
#ifdef TEILE
#include "teile.h"
#endif
static _Thread_local float EM = 0;
static H map(int f, V p) { if (f >= 100 && f < 200) return skin(f-100, p);
#ifdef TEILE
 if (f >= 200) return teil(f, p);
#endif
 return f == 0 ? soldat(p) : f == 1 ? gewehr(p) : f == 2 ? flinte(p) : f == 3 ? hacke(p) : f == 4 ? sacks(p) : rad(p); }
static V grad(int f, V p, float e) { return nrm(v(map(f, v(p.x+e, p.y, p.z)).d-map(f, v(p.x-e, p.y, p.z)).d, map(f, v(p.x, p.y+e, p.z)).d-map(f, v(p.x, p.y-e, p.z)).d, map(f, v(p.x, p.y, p.z+e)).d-map(f, v(p.x, p.y, p.z-e)).d)); }
// Flecktarn ähnlich dem Zielbild: Khaki-Grund, weiche Oliv-/Braunverläufe, kleine dunkle und helle Zweige
static V camo(V p, float s) { V q = mul(p, s); V c = mix(hx(0x8f8463), hx(0x7b7a56), ss(.42f, .58f, fbm(add(mul(q, 5), v(3, 1, 7))))); c = mix(c, hx(0x5f6844), ss(.53f, .56f, fbm(v(q.x*8+9, q.y*14, q.z*8)))); c = mix(c, hx(0x6b563c), ss(.565f, .59f, fbm(v(q.x*9, q.y*15+40, q.z*9+5)))); c = mix(c, hx(0x3a3325), ss(.63f, .645f, fbm(v(q.x*16+20, q.y*30, q.z*16)))); c = mix(c, hx(0xb3a88a), ss(.645f, .66f, fbm(v(q.x*18, q.y*30+70, q.z*18+30)))); return c; }
static V farbe(int f, V p, int m, V n, float ao, float *ro, float *me) { EM = 0; if (f >= 100 && f < 200) return skinfarbe(f-100, p, m, n, ao, ro, me, &EM);
#ifdef TEILE
 if (f >= 200) return teilfarbe(f, p, m, n, ro, me, &EM);
#endif
 *me = 0; V c = hx(0x808080); float g = fbm(mul(p, 60)), dreck = fbm(mul(p, 9)); V s = f ? p : p;
  switch (m) { case TUCH: c = camo(p, 1); *ro = .92f; break; case WESTE: c = mix(camo(add(p, v(4, 2, 1)), 1.15f), hx(0x857a58), .35f); *ro = .88f; break; case HELM: c = mix(camo(add(p, v(8, 0, 3)), 1.3f), hx(0x8a7f5e), .2f); *ro = .85f; break; case HAUT: { c = hx(0xa87c62); *ro = .6f; float qx = fabsf(p.x), ex = (qx-.030f)/.0150f, ey = (p.y-1.6895f-.08f*(qx-.030f))/.0074f, ea = ex*ex+ey*ey; if (ea < 1.4f) { V w = hx(0xe4e0da); float ir = hypotf(qx-.0292f, p.y-1.6898f); if (ir < .0066f) w = hx(0x4a6f86); if (ir < .0031f) w = hx(0x080808); if (hypotf(p.x-(p.x > 0 ? .0270f : -.0314f), p.y-1.6920f) < .0014f) w = v(1, 1, 1); c = mix(mul(c, .30f), w, ss(1.0f, .8f, ea)); if (ey > .5f) c = mul(c, .4f); *ro = .25f; } float bx = (qx-.031f)/.021f, by = (p.y-1.7070f+.004f*bx*bx)/.0036f; if (bx*bx < 1.1f && by*by < 1.1f) c = mix(c, hx(0x2c1c12), .85f); break; } case SCHWARZ: c = f >= 5 ? hx(0x2a2927) : hx(0x2b2b28); *ro = f >= 5 ? .9f : .62f; break; case STIEFEL: c = mix(hx(0x7a6244), hx(0x5d4a34), dreck); *ro = .75f; break; case HANDSCHUH: c = mix(hx(0x57513e), hx(0x443f31), dreck); *ro = .85f; break; case HAUBE: c = hx(0x4b4a3a); *ro = .95f; break;
    case METALL: c = f == 5 ? hx(0x4c5138) : f == 3 ? mix(hx(0x55524c), hx(0x5a3a26), ss(.5f, .65f, dreck)) : hx(0x25262a); *ro = .42f+.2f*g; *me = f == 5 ? .1f : .85f; break; case HOLZ: { float w = fbm(f == 3 ? v(p.x*90, p.y*7, p.z*90) : v(p.x*90, p.y*90, p.z*7)); c = mix(hx(0x6d4526), hx(0x3e2513), ss(.3f, .7f, w)); *ro = .55f; break; } case POLYMER: c = hx(f ? 0x1f1f1f : 0x33332e); *ro = .68f; break; case SACK: { float w = .5f+.25f*sinf(p.x*900)+.25f*sinf(p.z*900); c = mul(mix(hx(0xa39372), hx(0x857556), dreck), .85f+.2f*w); *ro = .96f; break; } case GLAS: c = hx(0x14181c); *ro = .08f; *me = .4f; break; case KANTE: c = f ? hx(0x35363a) : hx(0x5d573f); *ro = f ? .35f : .9f; *me = f ? .9f : 0; break; }
  float kante = 0; if (*me > .3f && m != GLAS) { float d1 = map(f, add(p, mul(n, -.004f))).d; kante = ss(-.0036f, -.0024f, d1)*ss(.45f, .6f, fbm(mul(p, 90))); c = mix(c, hx(0x8a8a88), kante*.5f); *ro += .1f*kante; }
  c = mul(c, .82f+.32f*g); if (!f) { c = mix(c, hx(0x6e5b40), .35f*ss(.55f, .05f, p.y)*ss(.35f, .6f, dreck)); } else if (f != 4) c = mix(c, hx(0x5a5040), .12f*ss(.45f, .7f, dreck)); return c; }
static float ao(int f, V p, V n, float r) { float a = 0; int N = 14; V t = nrm(fabsf(n.y) < .9f ? cross(n, v(0, 1, 0)) : cross(n, v(1, 0, 0))), b = cross(n, t); for (int i = 0; i < N; i++) { float z = 1-(i+.5f)/N*.9f, k = sqrtf(1-z*z), ph = i*2.39996f; V d = add(mul(n, z), add(mul(t, k*cosf(ph)), mul(b, k*sinf(ph)))); float o = 1; for (int j = 1; j <= 4; j++) { float s = r*j/4; o = mn(o, cl(map(f, add(p, mul(d, s))).d/(s*.55f), 0, 1)); } a += o; } return a/N; }
static unsigned char g8(float x) { x = cl(x, 0, 1); return (unsigned char)(255*powf(x, 1/2.2f)+.5f); }
int main(int c, char **a) { int f = atoi(a[2]);
  if (!strcmp(a[1], "ansicht")) { float yaw = atof(a[4])*M_PI/180; int W = atoi(a[5]), Hh = atoi(a[6]); V ct = v(atof(a[7]), atof(a[8]), atof(a[9])); float S = atof(a[10]), pi = c > 11 ? atof(a[11])*M_PI/180 : .08f; unsigned char *im = malloc(W*Hh*3), *al_ = calloc(W*Hh, 1); V fw = nrm(v(-sinf(yaw)*cosf(pi), -sinf(pi), -cosf(yaw)*cosf(pi))), rt = nrm(cross(fw, v(0, 1, 0))), up = cross(rt, fw), L = nrm(add(add(mul(rt, -.5f), mul(up, .8f)), mul(fw, -.6f)));
    #pragma omp parallel for schedule(dynamic, 4)
    for (int y = 0; y < Hh; y++) for (int x = 0; x < W; x++) { V o = add(add(ct, mul(rt, ((x+.5f)/W-.5f)*S*W/Hh)), add(mul(up, (.5f-(y+.5f)/Hh)*S), mul(fw, -2.5f))); float t = 0; int hit = 0; H h; for (int i = 0; i < 260 && t < 5; i++) { h = map(f, add(o, mul(fw, t))); if (h.d < .0004f) { hit = 1; break; } t += mx(h.d*.65f, .0004f); }
      V col = v(.32f, .34f, .36f); if (hit) { al_[y*W+x] = 255; V p = add(o, mul(fw, t)), n = grad(f, p, .0008f); float ro = .8f, me = 0, A = ao(f, p, n, .05f*(f ? .5f : 1)); V al = farbe(f, p, h.m, n, A, &ro, &me); float sh = 1; for (float s = .01f; s < .5f; s += .02f) sh = mn(sh, cl(map(f, add(p, mul(L, s))).d*14/s*.2f+.0f, 0, 1)); float df = mx(dot(n, L), 0)*sh; V hv = nrm(sub(L, fw)); float sp = powf(mx(dot(n, hv), 0), 2/(ro*ro*ro*ro+.002f))*(1-ro)*2*sh; float am = (.45f+.35f*n.y)*A; col = add(mul(al, (df*1.9f+am)*(1-me*.5f)+EM*1.4f), mul(me > .5f ? al : v(1, 1, 1), sp)); if (me > .3f) { V rf = sub(fw, mul(n, 2*dot(fw, n))); float hz = .35f+.5f*ss(-.1f, .5f, rf.y)+.25f*ss(.55f, .9f, noi(add(mul(rf, 2.2f), v(5, 5, 5)))); col = add(col, mul(al, hz*me*A)); } }
      im[(y*W+x)*3] = g8(col.x); im[(y*W+x)*3+1] = g8(col.y); im[(y*W+x)*3+2] = g8(col.z); }
    FILE *o = fopen(a[3], "wb"); fprintf(o, "P6 %d %d 255\n", W, Hh); fwrite(im, 1, W*Hh*3, o); fclose(o); char nm[300]; sprintf(nm, "%s.a", a[3]); o = fopen(nm, "wb"); fprintf(o, "P5 %d %d 255\n", W, Hh); fwrite(al_, 1, W*Hh, o); fclose(o); }
  else if (!strcmp(a[1], "gitter")) { float s = atof(a[3]); FA = .15f; static const float B[6][6] = {{-.92f, -.03f, -.32f, .92f, 1.9f, .5f}, {-.05f, -.18f, -.56f, .06f, .18f, .3f}, {-.05f, -.12f, -.66f, .05f, .11f, .39f}, {-.06f, -.34f, -.32f, .06f, .42f, .32f}, {-.37f, -.12f, -.22f, .37f, .12f, .22f}, {-.2f, -.56f, -.56f, .2f, .56f, .56f}}; static const float N1[6] = {-.90f, -.02f, -.33f, .90f, 2.02f, .42f}, N2[6] = {-.13f, -.42f, -.33f, .13f, .64f, .33f}, N3[6] = {-2.2f, 2.3f, -1.75f, 2.2f, 4.62f, 1.75f}, N4[6] = {-.06f, -.20f, -.86f, .06f, .18f, .34f}; static const float N5[6] = {-2.15f, -.42f, -1.86f, 2.15f, 1.10f, 2.20f}; static const float N6[6] = {-.36f, -.02f, -.56f, .36f, .62f, .58f}, N7[6] = {-.075f, -.16f, -.16f, .075f, .16f, .16f}, N8[6] = {-.20f, -.02f, -.34f, .20f, .43f, .97f}; const float *b = f == 413 ? N6 : f == 414 ? N7 : f == 415 ? N8 : f == 412 ? N5 : f >= 400 ? N4 : f >= 300 ? N3 : f >= 200 ? N2 : f >= 100 ? N1 : B[f]; int n[3]; for (int i = 0; i < 3; i++) n[i] = (int)((b[i+3]-b[i])/s)+2; float *g = malloc(sizeof(float)*n[0]*n[1]*n[2]);
    #pragma omp parallel for schedule(dynamic, 2)
    for (int i = 0; i < n[0]; i++) for (int j = 0; j < n[1]; j++) for (int k = 0; k < n[2]; k++) g[(i*n[1]+j)*n[2]+k] = map(f, v(b[0]+i*s, b[1]+j*s, b[2]+k*s)).d; FILE *o = fopen(a[4], "wb"); fwrite(g, 4, (size_t)n[0]*n[1]*n[2], o); fclose(o); printf("%d %d %d %f %f %f\n", n[0], n[1], n[2], b[0], b[1], b[2]); }
  else { // backen: Zeilen je Dreieck: 3x (x y z nx ny nz u v)
    int T = atoi(a[4]); FILE *i = fopen(a[3], "r"); float *C = calloc(T*T*3, 4), *N = calloc(T*T*3, 4), *O = calloc(T*T*3, 4), *E_ = calloc(T*T, 4), *B_ = calloc(T*T, 4); unsigned char *K = calloc(T*T, 1); int nt; fscanf(i, "%d", &nt); float (*t)[24] = malloc(nt*96); for (int q = 0; q < nt; q++) for (int j = 0; j < 24; j++) fscanf(i, "%f", &t[q][j]); int fig = f == 0 || f >= 100 && f < 200, gl_ = f >= 300 && f < 400 || f == 412; float ex = f >= 413 && f <= 415 ? .008f : gl_ ? .035f : fig ? .016f : f == 4 ? .012f : f == 5 ? .02f : .006f;
    #pragma omp parallel for schedule(dynamic, 16)
    for (int q = 0; q < nt; q++) { float *d = t[q]; float x0 = d[6]*T, y0 = (1-d[7])*T, x1 = d[14]*T, y1 = (1-d[15])*T, x2 = d[22]*T, y2 = (1-d[23])*T, A = (x1-x0)*(y2-y0)-(x2-x0)*(y1-y0); if (fabsf(A) < 1e-9f) continue; V P[3], M[3]; for (int j = 0; j < 3; j++) { P[j] = v(d[j*8], d[j*8+1], d[j*8+2]); M[j] = v(d[j*8+3], d[j*8+4], d[j*8+5]); }
      // Tangente aus UV (v nach oben)
      V e1 = sub(P[1], P[0]), e2 = sub(P[2], P[0]); float du1 = d[14]-d[6], dv1 = d[15]-d[7], du2 = d[22]-d[6], dv2 = d[23]-d[7], r = du1*dv2-du2*dv1; V tg = mul(sub(mul(e1, dv2), mul(e2, dv1)), r < 0 ? -1 : 1); float hd = r < 0 ? -1 : 1;
      int ax = floorf(mn(x0, mn(x1, x2)))-1, bx = ceilf(mx(x0, mx(x1, x2)))+1, ay = floorf(mn(y0, mn(y1, y2)))-1, by = ceilf(mx(y0, mx(y1, y2)))+1; for (int y = ay < 0 ? 0 : ay; y < by && y < T; y++) for (int x = ax < 0 ? 0 : ax; x < bx && x < T; x++) { float px = x+.5f, py = y+.5f, w1 = ((px-x0)*(y2-y0)-(x2-x0)*(py-y0))/A, w2 = ((x1-x0)*(py-y0)-(px-x0)*(y1-y0))/A, w0 = 1-w1-w2; int in = w0 >= 0 && w1 >= 0 && w2 >= 0; float tol = 1.2f/sqrtf(fabsf(A)+1); if (!in && (w0 < -tol || w1 < -tol || w2 < -tol)) continue; if (K[y*T+x] == 2 || (K[y*T+x] == 1 && !in)) continue;
        V p = add(mul(P[0], w0), add(mul(P[1], w1), mul(P[2], w2))), n = nrm(add(mul(M[0], w0), add(mul(M[1], w1), mul(M[2], w2)))); V s = add(p, mul(n, ex)); float z = 0; for (int j = 0; j < 60 && z < ex*2.6f; j++) { float dd = map(f, add(s, mul(n, -z))).d; if (dd < .0002f) break; z += mx(dd*.7f, .0002f); } if (z >= ex*2.6f) z = ex; V h = add(s, mul(n, -z)), gn = grad(f, h, gl_ ? .003f : fig ? .0011f : .0005f); H id = map(f, h); if (dot(gn, n) < .05f) gn = nrm(add(gn, mul(n, .6f)));
        V tt = nrm(sub(tg, mul(n, dot(tg, n)))), bt = mul(cross(n, tt), hd); EM = 0; float ro = .8f, me = 0, AO = ao(f, h, gn, gl_ ? .16f : fig ? .055f : f >= 4 && f < 200 ? .06f : .022f); V al = farbe(f, h, id.m, gn, AO, &ro, &me); int k = y*T+x; K[k] = in ? 2 : 1; C[k*3] = al.x; C[k*3+1] = al.y; C[k*3+2] = al.z; N[k*3] = dot(gn, tt); N[k*3+1] = dot(gn, bt); N[k*3+2] = dot(gn, n); O[k*3] = AO; O[k*3+1] = ro; O[k*3+2] = me; E_[k] = EM; B_[k] = f >= 100 && f < 200 ? EK : 0; } }
    for (int it = 0; it < 6; it++) { unsigned char *Z = malloc(T*T); memcpy(Z, K, T*T); for (int y = 1; y < T-1; y++) for (int x = 1; x < T-1; x++) { int k = y*T+x; if (K[k]) continue; int nb[4] = {k-1, k+1, k-T, k+T}; for (int j = 0; j < 4; j++) if (K[nb[j]]) { for (int e = 0; e < 3; e++) { C[k*3+e] = C[nb[j]*3+e]; N[k*3+e] = N[nb[j]*3+e]; O[k*3+e] = O[nb[j]*3+e]; } E_[k] = E_[nb[j]]; B_[k] = B_[nb[j]]; Z[k] = 1; break; } } memcpy(K, Z, T*T); free(Z); }
    char nm[300]; for (int w = 0; w < 3; w++) { sprintf(nm, "%s_%c.ppm", a[5], "cnr"[w]); FILE *o = fopen(nm, "wb"); fprintf(o, "P6 %d %d 255\n", T, T); for (int k = 0; k < T*T; k++) { unsigned char q[3]; for (int e = 0; e < 3; e++) q[e] = w == 0 ? g8(C[k*3+e]) : w == 1 ? (K[k] ? (unsigned char)(127.5f+127.5f*cl(N[k*3+e], -1, 1)) : (e == 2 ? 255 : 128)) : (unsigned char)(255*cl(K[k] ? O[k*3+e] : (e == 0), 0, 1)); fwrite(q, 1, 3, o); } fclose(o); } sprintf(nm, "%s_e.pgm", a[5]); FILE *o = fopen(nm, "wb"); fprintf(o, "P5 %d %d 255\n", T, T); for (int k = 0; k < T*T; k++) fputc((int)(255*cl(E_[k], 0, 1)), o); fclose(o); sprintf(nm, "%s_b.pgm", a[5]); o = fopen(nm, "wb"); fprintf(o, "P5 %d %d 255\n", T, T); for (int k = 0; k < T*T; k++) fputc((int)(255*cl(B_[k], 0, 1)), o); fclose(o); }
  return 0; }
