#requires -Version 7.0
# 为每次测试分配独立 AppId、临时安装目录及当前用户卸载项。
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$id = [guid]::NewGuid().ToString().ToUpperInvariant()
$testDir = Join-Path $root ".test\upgrade-$id"
$app = Join-Path $testDir 'app'
$source = Join-Path $PSScriptRoot "$id.tmp.iss"
$key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{$id}_is1"
$exe = "$root\.test\package\梦魇.exe"
$ver = [version](Get-Item -LiteralPath $exe).VersionInfo.FileVersion
$current = $ver.ToString(3)
$next = "$($ver.Major).$($ver.Minor).$($ver.Build+1)"
$marker = Join-Path $app '数据.ini'
if (Test-Path -LiteralPath $key) { throw '测试 ID 冲突' }
[void][IO.Directory]::CreateDirectory($testDir)
$iss = [IO.File]::ReadAllText("$PSScriptRoot\Mengyan.iss")
$iss = $iss.Replace('D62B94D5-0822-4830-B8E5-03C1A198F4D2',$id)
$iss = $iss.Replace('AppName=梦魇',"AppName=Smoke-$id").Replace('AppVerName=梦魇',"AppVerName=Smoke-$id")
$iss = $iss.Replace('DefaultDirName={autopf64}\梦魇',"DefaultDirName=$app")
$iss = $iss -replace '(?ms)^\[Icons\].*?^\[Code\]','[Code]'
if ($iss -match '(?m)^\[(Icons|Run)\]' -or !$iss.Contains($id)) {throw '测试隔离失败'}
function Invoke-TestInstall($Version,$Phase,$ExpectError=$false) {
    $setup = "$testDir\Mengyan-Setup-$Version-x64.exe"
    if (!(Test-Path -LiteralPath $setup)) {
        & "$root\.test\inno\ISCC.exe" /Q "/O$testDir" "/DReleaseVersion=$Version" "$source"
        if ($LASTEXITCODE) {throw '测试包编译失败'}
    }
    $log = "$testDir\$Phase.log"
    $params = "/CURRENTUSER /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /NOICONS /LOG=`"$log`""
    $p = Start-Process -FilePath $setup -ArgumentList $params -WindowStyle Hidden -PassThru -Wait
    if (($p.ExitCode -ne 0) -ne $ExpectError) {throw "安装结果不符 $Phase $($p.ExitCode) $log"}
    $entry = Get-ItemProperty -LiteralPath $key
    if ($entry.DisplayVersion -ne $(if($ExpectError){$next}else{$Version})) {throw '版本记录错误'}
    if ($entry.InstallLocation.TrimEnd('\') -ne $app) {throw '安装位置错误'}
    if ($Phase -ne 'fresh' -and !(Select-String -LiteralPath $log -SimpleMatch 'Mengyan detected' -Quiet)) {throw '没有识别旧版本'}
    if ($Phase -ne 'fresh' -and [IO.File]::ReadAllText($marker) -ne $id) {throw '配置未保留'}
    if ((Get-FileHash -LiteralPath "$app\梦魇.exe").Hash -ne (Get-FileHash -LiteralPath $exe).Hash) {throw '主程序内容不符'}
    if ($Phase -eq 'fresh') {
        $check = Start-Process -FilePath "$app\梦魇.exe" -ArgumentList '--verify-package' -WindowStyle Hidden -PassThru
        if (!$check.WaitForExit(12000)) { $check.Kill(); throw '编译后的程序自检超时' }
        if ($check.ExitCode) {throw "编译后的程序自检失败 $($check.ExitCode)"}
        Write-Output 'PASS standalone runtime'
    }
    Write-Output "PASS $Phase ($($entry.DisplayVersion))"
}
try {
    [IO.File]::WriteAllText($source,$iss,[Text.UTF8Encoding]::new($true))
    Invoke-TestInstall $current 'fresh'
    [IO.File]::WriteAllText($marker,$id)
    Invoke-TestInstall $current 'repair'
    Invoke-TestInstall $next 'upgrade'
    Invoke-TestInstall $current 'downgrade' $true
} finally {
    if (Test-Path -LiteralPath $source) {Remove-Item -LiteralPath $source}
    $uninstall = Join-Path $app 'unins000.exe'
    if (Test-Path -LiteralPath $uninstall) {
        $u = Start-Process -FilePath $uninstall -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -WindowStyle Hidden -PassThru -Wait
        if ($u.ExitCode -or (Test-Path -LiteralPath $key) -or (Test-Path -LiteralPath "$app\梦魇.exe")) {throw '卸载测试失败'}
        Write-Output 'PASS uninstall'
    }
}
