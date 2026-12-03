<#
	Generates the Mustaqbal Browser icons and images from the school logo (Branding\logo-mustaqbal.png) and writes them
	over the upstream assets. Run on Windows (System.Drawing, Segoe UI and Segoe Fluent Icons/MDL2 fonts):

		pwsh -File Branding\make-assets.ps1

	Colors follow the Mustaqbal brand tokens: ink #15261f, lime #ccff00, lime-soft #eef7d6.
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$ink = [System.Drawing.Color]::FromArgb(0x15, 0x26, 0x1f)
$lime = [System.Drawing.Color]::FromArgb(0xcc, 0xff, 0x00)
$grey = [System.Drawing.Color]::FromArgb(0x5a, 0x63, 0x5f)

function Get-TrimmedLogo([string] $path) {
	$source = [System.Drawing.Bitmap]::FromFile($path)
	$minX = $source.Width; $minY = $source.Height; $maxX = 0; $maxY = 0
	for ($y = 0; $y -lt $source.Height; $y += 2) {
		for ($x = 0; $x -lt $source.Width; $x += 2) {
			if ($source.GetPixel($x, $y).A -gt 16) {
				if ($x -lt $minX) { $minX = $x }; if ($x -gt $maxX) { $maxX = $x }
				if ($y -lt $minY) { $minY = $y }; if ($y -gt $maxY) { $maxY = $y }
			}
		}
	}
	$rect = New-Object System.Drawing.Rectangle ([Math]::Max(0, $minX - 2)), ([Math]::Max(0, $minY - 2)), ([Math]::Min($source.Width - $minX + 2, $maxX - $minX + 5)), ([Math]::Min($source.Height - $minY + 2, $maxY - $minY + 5))
	$trimmed = $source.Clone($rect, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
	$source.Dispose()
	return $trimmed
}

function New-Canvas([int] $width, [int] $height, [System.Drawing.Color] $background) {
	$bitmap = New-Object System.Drawing.Bitmap $width, $height, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
	$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
	$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
	$graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
	$graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
	$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
	$graphics.Clear($background)
	return @($bitmap, $graphics)
}

# Draws the logo into the given box, keeping its aspect ratio and centering it.
function Add-Logo($graphics, $logo, [float] $x, [float] $y, [float] $width, [float] $height) {
	$scale = [Math]::Min($width / $logo.Width, $height / $logo.Height)
	$w = $logo.Width * $scale; $h = $logo.Height * $scale
	$graphics.DrawImage($logo, [float]($x + ($width - $w) / 2), [float]($y + ($height - $h) / 2), [float]$w, [float]$h)
}

function Get-IconFont([float] $size) {
	foreach ($name in 'Segoe Fluent Icons', 'Segoe MDL2 Assets') {
		$font = New-Object System.Drawing.Font $name, $size, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
		if ($font.Name -eq $name) { return $font }
	}
	throw 'Segoe Fluent Icons / Segoe MDL2 Assets not installed.'
}

# Square icon image: logo, optionally with a round badge (ink circle, white glyph) in the lower right corner.
function New-IconImage($logo, [int] $size, [string] $glyph) {
	$bitmap, $graphics = New-Canvas $size $size ([System.Drawing.Color]::Transparent)
	$padding = [Math]::Max(0, [int]($size * 0.02))
	Add-Logo $graphics $logo $padding $padding ($size - 2 * $padding) ($size - 2 * $padding)
	if ($glyph -and $size -ge 24) {
		$badge = [float]($size * 0.5)
		$bx = $size - $badge; $by = $size - $badge
		$graphics.FillEllipse((New-Object System.Drawing.SolidBrush $ink), $bx, $by, $badge - 1, $badge - 1)
		$graphics.DrawEllipse((New-Object System.Drawing.Pen ([System.Drawing.Color]::White), ([float][Math]::Max(1, $size / 48))), $bx, $by, $badge - 1, $badge - 1)
		$font = Get-IconFont ($badge * 0.58)
		$format = New-Object System.Drawing.StringFormat
		$format.Alignment = [System.Drawing.StringAlignment]::Center
		$format.LineAlignment = [System.Drawing.StringAlignment]::Center
		$graphics.DrawString($glyph, $font, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF $bx, $by, $badge, $badge), $format)
	}
	$graphics.Dispose()
	return $bitmap
}

# Document page with a folded corner and the logo, used for the .seb file type.
function New-FileIconImage($logo, [int] $size) {
	$bitmap, $graphics = New-Canvas $size $size ([System.Drawing.Color]::Transparent)
	$left = $size * 0.16; $top = $size * 0.04; $right = $size * 0.84; $bottom = $size * 0.96; $fold = $size * 0.2
	$page = New-Object System.Drawing.Drawing2D.GraphicsPath
	$page.AddPolygon([System.Drawing.PointF[]]@(
		(New-Object System.Drawing.PointF $left, $top), (New-Object System.Drawing.PointF ($right - $fold), $top),
		(New-Object System.Drawing.PointF $right, ($top + $fold)), (New-Object System.Drawing.PointF $right, $bottom),
		(New-Object System.Drawing.PointF $left, $bottom)))
	$graphics.FillPath([System.Drawing.Brushes]::White, $page)
	$graphics.DrawPath((New-Object System.Drawing.Pen $grey, ([float][Math]::Max(1, $size / 64))), $page)
	Add-Logo $graphics $logo ($left + $size * 0.08) ($top + $fold) ($right - $left - $size * 0.16) ($bottom - $top - $fold - $size * 0.08)
	$graphics.Dispose()
	return $bitmap
}

# Writes a multi-size .ico with 32-bit DIB frames only (as upstream), since some .NET Framework icon APIs cannot read
# PNG-compressed frames.
function Save-Icon([System.Drawing.Bitmap[]] $images, [string] $path) {
	$frames = foreach ($image in $images) {
		$size = $image.Width
		$stream = New-Object System.IO.MemoryStream
		$writer = New-Object System.IO.BinaryWriter $stream
		$maskStride = [int]([Math]::Ceiling($size / 32.0) * 4)
		$writer.Write([int]40); $writer.Write([int]$size); $writer.Write([int]($size * 2)); $writer.Write([int16]1); $writer.Write([int16]32)
		$writer.Write([int]0); $writer.Write([int]($size * $size * 4 + $maskStride * $size)); $writer.Write([int]0); $writer.Write([int]0); $writer.Write([int]0); $writer.Write([int]0)
		for ($y = $size - 1; $y -ge 0; $y--) {
			for ($x = 0; $x -lt $size; $x++) { $c = $image.GetPixel($x, $y); $writer.Write([byte]$c.B); $writer.Write([byte]$c.G); $writer.Write([byte]$c.R); $writer.Write([byte]$c.A) }
		}
		for ($y = $size - 1; $y -ge 0; $y--) {
			$row = New-Object byte[] $maskStride
			for ($x = 0; $x -lt $size; $x++) { if ($image.GetPixel($x, $y).A -eq 0) { $row[[int][Math]::Floor($x / 8)] = $row[[int][Math]::Floor($x / 8)] -bor (0x80 -shr ($x % 8)) } }
			$writer.Write($row)
		}
		$writer.Flush()
		, $stream.ToArray()
	}
	$file = New-Object System.IO.MemoryStream
	$writer = New-Object System.IO.BinaryWriter $file
	$writer.Write([int16]0); $writer.Write([int16]1); $writer.Write([int16]$images.Count)
	$offset = 6 + 16 * $images.Count
	for ($i = 0; $i -lt $images.Count; $i++) {
		$size = $images[$i].Width
		$writer.Write([byte]($(if ($size -ge 256) { 0 } else { $size }))); $writer.Write([byte]($(if ($size -ge 256) { 0 } else { $size })))
		$writer.Write([byte]0); $writer.Write([byte]0); $writer.Write([int16]1); $writer.Write([int16]32)
		$writer.Write([int]$frames[$i].Length); $writer.Write([int]$offset)
		$offset += $frames[$i].Length
	}
	foreach ($frame in $frames) { $writer.Write([byte[]]$frame) }
	$writer.Flush()
	[System.IO.File]::WriteAllBytes($path, $file.ToArray())
}

function Save-Bitmap([System.Drawing.Bitmap] $bitmap, [string] $path, [System.Drawing.Imaging.ImageFormat] $format) {
	if ($format -eq [System.Drawing.Imaging.ImageFormat]::Bmp) {
		$rgb = $bitmap.Clone((New-Object System.Drawing.Rectangle 0, 0, $bitmap.Width, $bitmap.Height), [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
		$rgb.Save($path, $format); $rgb.Dispose()
	} else {
		$bitmap.Save($path, $format)
	}
}

$logo = Get-TrimmedLogo (Join-Path $PSScriptRoot 'logo-mustaqbal.png')
$sizes = 256, 128, 64, 48, 32, 24, 16

# Icons
$application = $sizes | ForEach-Object { New-IconImage $logo $_ $null }
$configurationTool = $sizes | ForEach-Object { New-IconImage $logo $_ ([string][char]0xE713) }
$resetUtility = $sizes | ForEach-Object { New-IconImage $logo $_ ([string][char]0xE72C) }
$configurationFile = $sizes | ForEach-Object { New-FileIconImage $logo $_ }

$applicationTargets = 'SafeExamBrowser.Client\SafeExamBrowser.ico', 'SafeExamBrowser.Runtime\SafeExamBrowser.ico', 'SafeExamBrowser.Service\SafeExamBrowser.ico',
	'SafeExamBrowser.UserInterface.Desktop\Images\SafeExamBrowser.ico', 'SafeExamBrowser.UserInterface.Mobile\Images\SafeExamBrowser.ico', 'Setup\Resources\Application.ico'
$applicationTargets | ForEach-Object { Save-Icon $application (Join-Path $root $_) }
'SebWindowsConfig\ConfigurationTool.ico', 'Setup\Resources\ConfigurationTool.ico' | ForEach-Object { Save-Icon $configurationTool (Join-Path $root $_) }
'SafeExamBrowser.ResetUtility\ResetUtility.ico', 'Setup\Resources\ResetUtility.ico' | ForEach-Object { Save-Icon $resetUtility (Join-Path $root $_) }
Save-Icon $configurationFile (Join-Path $root 'Setup\Resources\ConfigurationFile.ico')

# Splash screen (550x300, also used by the About and runtime windows). The right column below y=125 stays empty,
# because the windows print the version information there.
$bitmap, $graphics = New-Canvas 550 300 ([System.Drawing.Color]::Transparent)
Add-Logo $graphics $logo 20 18 260 264
$title = New-Object System.Drawing.Font 'Segoe UI Semibold', 40, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$subtitle = New-Object System.Drawing.Font 'Segoe UI', 34, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$graphics.DrawString('Mustaqbal', $title, (New-Object System.Drawing.SolidBrush $ink), 300, 22)
$graphics.DrawString('Browser', $subtitle, (New-Object System.Drawing.SolidBrush $ink), 302, 70)
$graphics.FillRectangle((New-Object System.Drawing.SolidBrush $lime), 308, 116, 120, 6)
$graphics.Dispose()
'SafeExamBrowser.UserInterface.Desktop\Images\SplashScreen.png', 'SafeExamBrowser.UserInterface.Mobile\Images\SplashScreen.png' | ForEach-Object { Save-Bitmap $bitmap (Join-Path $root $_) ([System.Drawing.Imaging.ImageFormat]::Png) }
$bitmap.Dispose()

# MSI dialog (493x312): WixUI shows the left 164 px next to the welcome text.
$bitmap, $graphics = New-Canvas 493 312 ([System.Drawing.Color]::White)
$graphics.FillRectangle((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(0xee, 0xf7, 0xd6))), 0, 0, 164, 312)
Add-Logo $graphics $logo 22 70 120 172
$graphics.Dispose()
Save-Bitmap $bitmap (Join-Path $root 'Setup\Resources\Dialog.bmp') ([System.Drawing.Imaging.ImageFormat]::Bmp)
$bitmap.Dispose()

# MSI banner (493x58): logo on the right, as upstream.
$bitmap, $graphics = New-Canvas 493 58 ([System.Drawing.Color]::White)
Add-Logo $graphics $logo 438 5 48 48
$graphics.Dispose()
Save-Bitmap $bitmap (Join-Path $root 'Setup\Resources\Banner.bmp') ([System.Drawing.Imaging.ImageFormat]::Bmp)
$bitmap.Dispose()

# Setup bundle logo (64x64)
$bitmap, $graphics = New-Canvas 64 64 ([System.Drawing.Color]::Transparent)
Add-Logo $graphics $logo 2 2 60 60
$graphics.Dispose()
Save-Bitmap $bitmap (Join-Path $root 'SetupBundle\Resources\Logo.png') ([System.Drawing.Imaging.ImageFormat]::Png)
$bitmap.Dispose()

$logo.Dispose()
Write-Host 'Assets written.'
