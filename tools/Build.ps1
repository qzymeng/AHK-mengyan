#requires -Version 7.0
[CmdletBinding()]
param([string]$AhkDir, [string]$Iscc, [string]$Proxy, [switch]$Bootstrap)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$cache = Join-Path $root '.test'
$out = Join-Path $root 'dist'
$work = Join-Path $cache 'package'
foreach ($folder in $cache,$work,$out) { [void][IO.Directory]::CreateDirectory($folder) }

function Get-VerifiedTool($Path,$Url,$Sha256) {
    if (!(Test-Path -LiteralPath $Path)) {
        if (!$Bootstrap) { throw "缺少 $Path ，请使用 -Bootstrap 下载打包依赖。" }
        $opts = @{ Uri=$Url; OutFile=$Path; TimeoutSec=120 }
        if ($Proxy) { $opts.Proxy = $Proxy }
        Invoke-WebRequest @opts
    }
    if ((Get-FileHash -LiteralPath $Path).Hash -ne $Sha256) { throw "校验失败 $Path" }
}
if (!$AhkDir) {
    $AhkDir = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\AutoHotkey' -ErrorAction SilentlyContinue).InstallLocation
    if (!$AhkDir) { $AhkDir = Join-Path $env:ProgramFiles 'AutoHotkey' }
}
$base = Join-Path $AhkDir 'v2\AutoHotkey64.exe'
$compiler = Join-Path $AhkDir 'Compiler\Ahk2Exe.exe'
foreach ($path in $base,$compiler) {
    if (!(Test-Path -LiteralPath $path)) { throw "未找到 $path ，请安装 AutoHotkey v2 和 Ahk2Exe，或指定 -AhkDir。" }
}
if ((Get-Item $base).VersionInfo.FileMajorPart -ne 2) { throw '需要 AutoHotkey v2 x64。' }
if (!$Iscc) {
    $x86 = [Environment]::GetFolderPath('ProgramFilesX86')
    $Iscc = @("$cache\inno\ISCC.exe","$x86\Inno Setup 6\ISCC.exe",
        "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe") | Where-Object {Test-Path -LiteralPath $_} | Select-Object -First 1
}
if (!$Iscc) {
    $inno = Join-Path $cache 'inno-setup.exe'
    Get-VerifiedTool $inno 'https://github.com/jrsoftware/issrc/releases/download/is-6_7_4/innosetup-6.7.4.exe' 'A549929319F9120716677C685535CA4671E4B937B5FDC87E2585F32D8EB30E8C'
    $sig = Get-AuthenticodeSignature -LiteralPath $inno
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notlike 'CN=Pyrsys B.V.,*') {throw 'Inno Setup 签名无效'}
    $params = "/PORTABLE=1 /CURRENTUSER /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /NOICONS /DIR=`"$cache\inno`""
    $p = Start-Process -FilePath $inno -ArgumentList $params -WindowStyle Hidden -PassThru -Wait
    if ($p.ExitCode) { throw "便携编译工具解压失败 $($p.ExitCode)" }
    $Iscc = "$cache\inno\ISCC.exe"
}
Get-VerifiedTool "$cache\ChineseSimplified.isl" 'https://raw.githubusercontent.com/jrsoftware/issrc/is-6_7_4/Files/Languages/Unofficial/ChineseSimplified.isl' '7D544B9BB1D142CFA11F2E5D3CC8ABE2E55F8E066C5124E3772675AA236E1278'
$settings = [IO.File]::ReadAllText("$root\lib\Settings.ahk")
if ($settings -cnotmatch '(?m)^AppVersion := "V(\d+\.\d+\.\d+)"') {throw '版本格式必须为 V主版本.次版本.修订号'}
$ver = $Matches[1]
if (($ver.Split('.') | Where-Object {[int]$_ -gt 65535})) {throw '版本段超出范围'}
$exe = "$work\梦魇.exe"
$entry = "$root\.package-$([guid]::NewGuid().ToString('N')).ahk"
Push-Location $root
try {
    & $base '/ErrorStdOut=UTF-8' '/validate' "$root\梦魇.ahk" 2>&1 | Out-Host
    if ($LASTEXITCODE) {throw 'AHK 语法校验失败'}
    $directives = ";@Ahk2Exe-SetVersion $ver.0`n;@Ahk2Exe-SetProductName 梦魇`n;@Ahk2Exe-SetCompanyName 轻舟逸梦`n;@Ahk2Exe-SetDescription 梦魇快捷键管理`n"
    [IO.File]::WriteAllText($entry,$directives+[IO.File]::ReadAllText("$root\梦魇.ahk"),[Text.UTF8Encoding]::new($true))
    $params = "/in `"$entry`" /out `"$exe`" /base `"$base`" /cp 65001 /compress 0 /silent"
    $p = Start-Process -FilePath $compiler -ArgumentList $params -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput "$work\compiler.log" -RedirectStandardError "$work\compiler.err"
    if ($p.ExitCode) { throw "编译失败。请查看 $work\compiler.err 与 compiler.log。" }
    $info = (Get-Item -LiteralPath $exe).VersionInfo
    if ($info.FileVersion -ne "$ver.0" -or $info.ProductName -ne '梦魇') {throw "EXE 版本信息不匹配 $($info.FileVersion) $($info.ProductName)"}
    & $Iscc '/Qp' "/DReleaseVersion=$ver" "$PSScriptRoot\Mengyan.iss"
    if ($LASTEXITCODE) {throw '安装包编译失败'}
    $file = Get-Item -LiteralPath "$out\Mengyan-Setup-$ver-x64.exe"
    $hash = (Get-FileHash -LiteralPath $file.FullName).Hash
    [IO.File]::WriteAllText($file.FullName+'.sha256',"$hash  $($file.Name)`n")
    # 本地生成预留接口文件，构建时不连接服务器。
    $manifest = [ordered]@{
        version = $ver
        downloadUrl = "https://mengyan.qzym.top/download/$($file.Name)"
        sha256 = $hash
    } | ConvertTo-Json
    [IO.File]::WriteAllText("$out\update.json", $manifest)
    Write-Output "$($file.FullName)`nSHA256 $hash"
} finally {
    if (Test-Path -LiteralPath $entry) {Remove-Item -LiteralPath $entry}
    Pop-Location
}
