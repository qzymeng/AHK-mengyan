# 在 Windows 上重新生成托盘菜单图标。保留原始 assets\梦.ico。
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$dir = Join-Path $PSScriptRoot '..\assets'
[void][IO.Directory]::CreateDirectory($dir)
function Export-MengyanIcon($name, $glyph, $color = '#1467BB') {
    $sizes = 16,20,24,32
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
        $font = [Drawing.FontFamily]::new('Segoe Fluent Icons')
        $path.AddString([string][char]$glyph,$font,0,108,[Drawing.PointF]::new(0,0),[Drawing.StringFormat]::GenericTypographic)
        $bounds = $path.GetBounds()
        $g.TranslateTransform(64-$bounds.X-$bounds.Width/2,64-$bounds.Y-$bounds.Height/2)
        $brush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
        $g.FillPath($brush,$path)
        $font.Dispose()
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
Export-MengyanIcon settings 0xE713
Export-MengyanIcon reload 0xE72C
Export-MengyanIcon exit 0xE7E8 '#B33B42'
