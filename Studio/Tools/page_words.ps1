# REAL OR FAKE - puts the big word on a picture for the Roblox page, in the letters of the game, with the white edge of a sticker.
#   powershell -NoProfile -ExecutionPolicy Bypass -File page_words.ps1 -In a.png -Out b.png -Text "SPOT IT!" [-Size 0.24] [-Y 0.14] [-X 0.5] [-Tilt -4] [-Color FFD23F]
# Size, Y and X count in heights and widths of the picture: 0.24 = a line is a quarter as high as the picture. -Text "" only copies.
# -In none:1080x400 : no picture, only the words on nothing (transparent, for videos), so big. For a second line take the result as -In once more
# "RED BLUE" in two colors: -Text "REAL|OR|FAKE?" -Color "4BD15B|FFFFFF|FF4B4B" - one color for every piece between the lines, with a space between the pieces
param([string]$In, [string]$Out, [string]$Text = "", [double]$Size = 0.24, [double]$Y = 0.14, [double]$X = 0.5, [double]$Tilt = 0, [string]$Color = "FFD23F", [string]$Ink = "1B1440")
Add-Type -AssemblyName System.Drawing
$font = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\content\fonts\Montserrat-Black.ttf" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $font) { throw "the font Montserrat-Black.ttf is not on this PC. It comes with Roblox Studio" }
$fonts = New-Object System.Drawing.Text.PrivateFontCollection
$fonts.AddFontFile($font.FullName)
$family = $fonts.Families[0]
$source = $null
if ($In -match '^none:(\d+)x(\d+)$') { $w, $h, $kind = [int]$Matches[1], [int]$Matches[2], "Format32bppArgb" }
else { $source = [System.Drawing.Image]::FromFile($In); $w, $h = $source.Width, $source.Height; $kind = $(if ([System.Drawing.Image]::IsAlphaPixelFormat($source.PixelFormat)) { "Format32bppArgb" } else { "Format24bppRgb" }) }
$pic = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::$kind)
$g = [System.Drawing.Graphics]::FromImage($pic)
$g.SmoothingMode = "AntiAlias"; $g.InterpolationMode = "HighQualityBicubic"; $g.PixelOffsetMode = "HighQuality"
if ($source) { $g.DrawImage($source, 0, 0, $w, $h); $source.Dispose() } else { $g.Clear([System.Drawing.Color]::Transparent) }
function Hex($s) { [System.Drawing.ColorTranslator]::FromHtml("#$s") }
if ($Text -ne "") {
	$em = $Size * $h / 1.22
	$format = [System.Drawing.StringFormat]::GenericTypographic
	$pieces = $Text.Split("|"); $colors = $Color.Split("|")
	$paths = @(); $at = 0.0
	foreach ($p in $pieces) {
		$path = New-Object System.Drawing.Drawing2D.GraphicsPath([System.Drawing.Drawing2D.FillMode]::Winding)
		$path.AddString($p, $family, 0, $em, (New-Object System.Drawing.PointF(0, 0)), $format)
		$b = $path.GetBounds()
		$m = New-Object System.Drawing.Drawing2D.Matrix
		$m.Translate($at - $b.X, 0)
		$path.Transform($m)
		$at += $b.Width + $em * 0.3
		$paths += $path
	}
	$all = New-Object System.Drawing.Drawing2D.GraphicsPath([System.Drawing.Drawing2D.FillMode]::Winding)
	foreach ($p in $paths) { $all.AddPath($p, $false) }
	$b = $all.GetBounds()
	$g.TranslateTransform($X * $w, $Y * $h); $g.RotateTransform($Tilt); $g.TranslateTransform(-($b.X + $b.Width / 2), -($b.Y + $b.Height / 2))
	function Edge($path, $color, $width, $down) {
		$pen = New-Object System.Drawing.Pen((Hex $color), [float]($width * 2 * $h)); $pen.LineJoin = "Round"
		$s = $g.Save(); $g.TranslateTransform(0, $down * $h)
		$g.DrawPath($pen, $path)
		$brush = New-Object System.Drawing.SolidBrush((Hex $color)); $g.FillPath($brush, $path)
		$g.Restore($s)
	}
	Edge $all "FFFFFF" 0.034 0.012
	Edge $all "FFFFFF" 0.034 0.0
	Edge $all $Ink 0.0235 0.012
	Edge $all $Ink 0.0235 0.006
	Edge $all $Ink 0.0235 0.0
	# the holes of O, A and R: ink, not the white of the sticker
	$walk = New-Object System.Drawing.Drawing2D.GraphicsPathIterator($all)
	$one = New-Object System.Drawing.Drawing2D.GraphicsPath([System.Drawing.Drawing2D.FillMode]::Winding)
	$closed = $false
	$dark = New-Object System.Drawing.SolidBrush((Hex $Ink))
	while ($walk.NextSubpath($one, [ref]$closed) -gt 0) { $g.FillPath($dark, $one) }
	for ($i = 0; $i -lt $paths.Count; $i++) {
		$c = Hex $colors[[Math]::Min($i, $colors.Count - 1)]
		$q = $paths[$i].GetBounds()
		$light = [System.Drawing.Color]::FromArgb([int]($c.R + (255 - $c.R) * 0.35), [int]($c.G + (255 - $c.G) * 0.35), [int]($c.B + (255 - $c.B) * 0.35))
		$box = New-Object System.Drawing.RectangleF($q.X, ($b.Y - 1), [Math]::Max($q.Width, 1), ($b.Height + 2))
		$brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($box, $light, $c, 90)
		$g.FillPath($brush, $paths[$i])
	}
}
$g.Dispose()
$pic.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$pic.Dispose()
"$Out  $w x $h  '$Text' with $($family.Name)"
