# 在 Windows 上重新生成程序标识和托盘菜单图标。
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$dir = Join-Path $PSScriptRoot '..\assets'
[void][IO.Directory]::CreateDirectory($dir)
function Export-MengyanIcon($name, $glyph = 0, $color = '#1467BB') {
    $sizes = if ($glyph) { 16,20,24,32 } else {16,20,24,32,40,48,64,128,256}
    $out = [IO.BinaryWriter]::new([IO.File]::Create((Join-Path $dir "$name.ico")))
    $out.Write([uint16]0)
    $out.Write([uint16]1)
    $out.Write([uint16]$sizes.Length)
    $offset = 6 + 16*$sizes.Length
    $buffers = @()
    foreach ($size in $sizes) {
        $bmp = [Drawing.Bitmap]::new($size,$size)
        $g = [Drawing.Graphics]::FromImage($bmp)
        $g.SmoothingMode = 'AntiAlias'
        $g.TextRenderingHint = 'AntiAliasGridFit'
        $g.ScaleTransform($size/128, $size/128)
        $path = [Drawing.Drawing2D.GraphicsPath]::new()
        if ($glyph) {
            $font = [Drawing.FontFamily]::new('Segoe Fluent Icons')
            $path.AddString([string][char]$glyph,$font,0,108,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericTypographic)
            $bounds = $path.GetBounds()
            $g.TranslateTransform(64-$bounds.X-$bounds.Width/2,64-$bounds.Y-$bounds.Height/2)
            $brush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
            $g.FillPath($brush,$path)
            $font.Dispose()
        } else {
            $path.AddArc(2,2,60,60,180,90)
            $path.AddArc(66,2,60,60,270,90)
            $path.AddArc(66,66,60,60,0,90)
            $path.AddArc(2,66,60,60,90,90)
            $path.CloseFigure()
            $brush = [Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.Point]::new(18,0),[Drawing.Point]::new(96,128),[Drawing.Color]::FromArgb(64,180,253),[Drawing.Color]::FromArgb(52,53,189))
            $g.FillPath($brush,$path)
            $path.Reset()
            $path.AddBezier(57,22,7,32,12,107,66,106)
            $path.AddBezier(66,106,85,106,102,94,106,74)
            $path.AddBezier(106,74,67,92,37,56,57,22)
            $path.CloseFigure()
            $path.AddBezier(85,20,82,40,80,42,64,45)
            $path.AddBezier(64,45,80,48,82,50,85,68)
            $path.AddBezier(85,68,89,50,91,48,106,45)
            $path.AddBezier(106,45,91,42,89,40,85,20)
            $g.FillPath([Drawing.Brushes]::White,$path)
        }
        $ms = [IO.MemoryStream]::new()
        $bmp.Save($ms,[Drawing.Imaging.ImageFormat]::Png)
        $buffers += ,$ms.ToArray()
        $out.Write([byte]($size%256))
        $out.Write([byte]($size%256))
        $out.Write([uint16]0)
        $out.Write([uint16]1)
        $out.Write([uint16]32)
        $out.Write([uint32]$ms.Length)
        $out.Write([uint32]$offset)
        $offset += $ms.Length
        $ms.Dispose()
        $brush.Dispose()
        $path.Dispose()
        $g.Dispose()
        $bmp.Dispose()
    }
    foreach ($buffer in $buffers) { $out.Write($buffer) }
    $out.Dispose()
}
Export-MengyanIcon moon
Export-MengyanIcon settings 0xE713
Export-MengyanIcon reload 0xE72C
Export-MengyanIcon exit 0xE7E8 '#B33B42'
