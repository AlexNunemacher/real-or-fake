# Draws the blocky floor arrow that shows the way to the auction when the bell rings.
# Run:  powershell -NoProfile -ExecutionPolicy Bypass -File make_bell_arrow.ps1
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging;
public static class Arrow {
  static readonly string[] G = {
    "..........",
    "....##....",
    "...####...",
    "..######..",
    ".###..###.",
    ".##....##.",
    ".#......#.",
    "..........",
    "..........",
    ".........." };
  public static void Make(string path) {
    int n = 10, k = 32, size = n * k; // 10 x 10 blocks
    using (var bmp = new Bitmap(size, size, PixelFormat.Format32bppArgb))
    using (var g = Graphics.FromImage(bmp)) {
      g.Clear(Color.FromArgb(0, 255, 255, 255));
      g.SmoothingMode = SmoothingMode.None;
      int e = 11; // white rim
      using (var rim = new SolidBrush(Color.FromArgb(255, 255, 250, 238)))
        for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) if (G[y][x] == '#') g.FillRectangle(rim, x * k - e, y * k - e, k + 2 * e, k + 2 * e);
      for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) if (G[y][x] == '#') {
        using (var b = new SolidBrush(Color.FromArgb(255, 132, 62, 236))) g.FillRectangle(b, x * k, y * k, k, k);
        using (var lo = new SolidBrush(Color.FromArgb(255, 92, 34, 186))) g.FillRectangle(lo, x * k + 9, y * k + 9, 17, 17);
        using (var hi = new SolidBrush(Color.FromArgb(255, 176, 122, 255))) g.FillRectangle(hi, x * k + 7, y * k + 7, 16, 16);
      }
      bmp.Save(path, ImageFormat.Png);
    }
  }
}
'@
$out = Join-Path $PSScriptRoot 'Bell Arrow.png'
[Arrow]::Make($out)
Write-Output $out
