# 여권 커버 문장 만들기: 흰 바탕에 검은 선으로 그린 문장 이미지(사용자가 보낸 AI 생성 선화)를
# 선만 남긴 알파 마스크(흰색 + 투명도)로 바꿔 assets/covers/emblem.png로 저장한다.
# 앱은 이 마스크에 금박 그라데이션을 입혀 커버 오른쪽 위에 그린다(PassportCoverArt).
#   powershell -File tool/passport_emblem.ps1 -src <선화.png> -dst assets/covers/emblem.png -size 512
param([string]$src, [string]$dst, [int]$size = 512)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class Emblem {
  public static void Run(string src, string dst, int size) {
    var img = new Bitmap(src);
    int W = img.Width, H = img.Height;
    // 선(어두운 픽셀)이 있는 범위로 자르고, 정사각형으로 여백을 맞춘다
    int x0 = W, y0 = H, x1 = 0, y1 = 0;
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      var c = img.GetPixel(x, y);
      if (c.R + c.G + c.B < 300) { if (x < x0) x0 = x; if (y < y0) y0 = y; if (x > x1) x1 = x; if (y > y1) y1 = y; }
    }
    int side = Math.Max(x1 - x0, y1 - y0) + 8;
    int cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
    var crop = new Bitmap(side, side, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(crop)) {
      g.Clear(Color.White);
      g.DrawImage(img, new Rectangle(0, 0, side, side), new Rectangle(cx - side / 2, cy - side / 2, side, side), GraphicsUnit.Pixel);
    }
    var small = new Bitmap(size, size, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(small)) {
      g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
      g.Clear(Color.White);
      g.DrawImage(crop, 0, 0, size, size);
    }
    var outp = new Bitmap(size, size, PixelFormat.Format32bppArgb);
    for (int y = 0; y < size; y++) for (int x = 0; x < size; x++) {
      var c = small.GetPixel(x, y);
      double lum = 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B;
      // 종이 결의 옅은 회색은 버리고 선만 남긴다
      double a = Math.Max(0, Math.Min(1, (235 - lum) / 175.0));
      outp.SetPixel(x, y, Color.FromArgb((int)(a * 255), 255, 255, 255));
    }
    outp.Save(dst, ImageFormat.Png);
  }
}
'@
[Emblem]::Run((Resolve-Path $src).Path, [System.IO.Path]::GetFullPath($dst), $size)
