# 여권 커버 가죽 바탕 만들기: 참고 사진(AI 생성 이미지)에서 커버만 잘라 내고,
# 금박(문장·글자·아이콘)을 주변 가죽으로 덮어 지운 뒤 assets/covers/leather.jpg로 저장한다.
# 금박은 앱이 PassportCoverArt에서 따로 그린다.
#   powershell -File tool/passport_leather.ps1 -src <사진.png> -dst assets/covers/leather.jpg
param([string]$src, [string]$dst)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class Leather {
  static int[] px; static int W, H;
  static int Get(int x, int y) { return px[y * W + x]; }
  static double Lum(int c) { return 0.2126 * ((c >> 16) & 255) + 0.7152 * ((c >> 8) & 255) + 0.0722 * (c & 255); }
  static bool Gold(int c) { int r = (c >> 16) & 255, b = c & 255; return r - b > 18; }
  // Cover the dst rect with leather from (dx,dy) away. Only the fine grain (source minus its blur) is
  // taken from the source; the base colour comes from the dst surroundings (median of a band outside
  // each side, blended bilinearly) so the photo's lighting carries across. The edge is feathered.
  static double[][] sum;
  static void Integral() {
    sum = new double[3][];
    for (int k = 0; k < 3; k++) {
      var s = new double[(W + 1) * (H + 1)];
      for (int y = 0; y < H; y++) { double row = 0; for (int x = 0; x < W; x++) { row += (px[y * W + x] >> (16 - 8 * k)) & 255; s[(y + 1) * (W + 1) + x + 1] = s[y * (W + 1) + x + 1] + row; } }
      sum[k] = s;
    }
  }
  static double Blur(int k, int x, int y, int r) {
    int x0 = Math.Max(0, x - r), y0 = Math.Max(0, y - r), x1 = Math.Min(W, x + r + 1), y1 = Math.Min(H, y + r + 1);
    var s = sum[k]; int w = W + 1;
    return (s[y1 * w + x1] - s[y0 * w + x1] - s[y1 * w + x0] + s[y0 * w + x0]) / ((x1 - x0) * (y1 - y0));
  }
  static double[] Side(int x0, int y0, int x1, int y1) {
    var o = new double[3];
    for (int k = 0; k < 3; k++) {
      var v = new System.Collections.Generic.List<int>();
      for (int y = y0; y < y1; y++) for (int x = x0; x < x1; x++) { int c = Get(x, y); if (!Gold(c)) v.Add((c >> (16 - 8 * k)) & 255); }
      v.Sort(); o[k] = v.Count == 0 ? 0 : v[v.Count / 2];
    }
    return o;
  }
  static void Patch(int x0, int y0, int w, int h, int dx, int dy, int feather) {
    int f = feather, b = 10;
    // border colour along each side, sampled locally (a short run of the band around each row or column)
    int n = 10;
    var cL = new double[h + 2 * f][]; var cR = new double[h + 2 * f][]; var cT = new double[w + 2 * f][]; var cB = new double[w + 2 * f][];
    for (int i = 0; i < h + 2 * f; i++) { int y = y0 - f + i; cL[i] = Side(x0 - f - b, y - n, x0 - f, y + n); cR[i] = Side(x0 + w + f, y - n, x0 + w + f + b, y + n); }
    for (int i = 0; i < w + 2 * f; i++) { int x = x0 - f + i; cT[i] = Side(x - n, y0 - f - b, x + n, y0 - f); cB[i] = Side(x - n, y0 + h + f, x + n, y0 + h + f + b); }
    Integral();
    var outp = (int[])px.Clone();
    for (int y = y0 - f; y < y0 + h + f; y++) for (int x = x0 - f; x < x0 + w + f; x++) {
      double ex = Math.Min(x - (x0 - f), (x0 + w + f - 1) - x);
      double ey = Math.Min(y - (y0 - f), (y0 + h + f - 1) - y);
      double a = Math.Min(1, Math.Min(ex, ey) / (double)f);
      a = a * a * (3 - 2 * a);
      double u = (x - (x0 - f)) / (double)(w + 2 * f), v = (y - (y0 - f)) / (double)(h + 2 * f);
      int d = Get(x, y), s = Get(x + dx, y + dy);
      int[] ch = new int[3];
      for (int k = 0; k < 3; k++) {
        double wl = 1 / (u + .02), wr = 1 / (1 - u + .02), wt = 1 / (v + .02), wb = 1 / (1 - v + .02);
        int iy = y - (y0 - f), ix = x - (x0 - f);
        double low = (cL[iy][k] * wl + cR[iy][k] * wr + cT[ix][k] * wt + cB[ix][k] * wb) / (wl + wr + wt + wb);
        double grain = 0.85 * (((s >> (16 - 8 * k)) & 255) - Blur(k, x + dx, y + dy, 14));
        ch[k] = Mix((d >> (16 - 8 * k)) & 255, low + grain, a);
      }
      outp[y * W + x] = (255 << 24) | (ch[0] << 16) | (ch[1] << 8) | ch[2];
    }
    px = outp;
  }
  static int Mix(double d, double s, double a) { return (int)Math.Max(0, Math.Min(255, Math.Round(d * (1 - a) + s * a))); }
  public static string Run(string src, string dst) {
    var bmp = new Bitmap(src);
    W = bmp.Width; H = bmp.Height; px = new int[W * H];
    var bd = bmp.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    System.Runtime.InteropServices.Marshal.Copy(bd.Scan0, px, 0, px.Length); bmp.UnlockBits(bd);
    // Cover edges: where dark pixels start/end on the middle row and column
    int L = 0, R = W - 1, T = 0, B = H - 1, cy = H / 2, cx = W / 2;
    while (Lum(Get(L, cy)) > 120) L++; while (Lum(Get(R, cy)) > 120) R--;
    while (Lum(Get(cx, T)) > 120) T++; while (Lum(Get(cx, B)) > 120) B--;
    // Erase the gold foil (photo coords): emblem from the left at the same height, text rows from plain leather above
    Patch(634, 104, 182, 188, -272, 0, 24);  // emblem
    Patch(536, 318, 286, 56, 0, -160, 16);     // Korean title
    Patch(506, 392, 318, 36, 0, -200, 14);     // REPUBLIC OF KOREA
    Patch(662, 430, 160, 30, 0, -230, 14);     // PASSPORT
    Patch(756, 738, 76, 66, 0, -112, 14);     // chest icon
    int inset = 5;
    var crop = new Rectangle(L + inset, T + inset, R - L - 2 * inset, B - T - 2 * inset);
    var outBmp = new Bitmap(W, H, PixelFormat.Format32bppArgb);
    var od = outBmp.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
    System.Runtime.InteropServices.Marshal.Copy(px, 0, od.Scan0, px.Length); outBmp.UnlockBits(od);
    var c = outBmp.Clone(crop, PixelFormat.Format24bppRgb);
    var enc = Array.Find(ImageCodecInfo.GetImageEncoders(), e => e.MimeType == "image/jpeg");
    var ps = new EncoderParameters(1); ps.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, 92L);
    c.Save(dst, enc, ps);
    return string.Format("cover {0},{1} {2}x{3}", crop.X, crop.Y, crop.Width, crop.Height);
  }
}
'@
[Leather]::Run((Resolve-Path $src).Path, [IO.Path]::GetFullPath($dst))
