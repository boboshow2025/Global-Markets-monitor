# 修復「Python was not found」：把 Python 的資料夾放回「使用者 PATH」最前面
# 只改目前使用者的 PATH（HKCU\Environment），不動系統 PATH，其他項目照原樣保留。
$ErrorActionPreference = 'Stop'
$core = Join-Path $env:LOCALAPPDATA 'Python\pythoncore-3.14-64'
if (-not (Test-Path (Join-Path $core 'python.exe'))) { Write-Host "找不到 $core\python.exe" -ForegroundColor Red; exit 1 }

Write-Host "修改前，命令列的 python 會用到：" -ForegroundColor Cyan
Get-Command python -All -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  $($_.Source)" }

$key = Get-Item 'HKCU:\Environment'
$raw = $key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
$parts = @($raw -split ';' | Where-Object { $_ -ne '' })
$want = @('%LOCALAPPDATA%\Python\bin', '%LOCALAPPDATA%\Python\pythoncore-3.14-64', '%LOCALAPPDATA%\Python\pythoncore-3.14-64\Scripts')
$norm = { param($p) [Environment]::ExpandEnvironmentVariables($p).TrimEnd('\').ToLower() }
$wantN = $want | ForEach-Object { & $norm $_ }
$keep = $parts | Where-Object { $wantN -notcontains (& $norm $_) }
$new = (@($want) + @($keep)) -join ';'
if ($new -ne $raw) {
    Set-ItemProperty -Path 'HKCU:\Environment' -Name Path -Value $new -Type ExpandString
    Add-Type -Namespace W -Name N -MemberDefinition '[DllImport("user32.dll", SetLastError=true, CharSet=CharSet.Auto)] public static extern IntPtr SendMessageTimeout(IntPtr h, uint m, UIntPtr w, string l, uint f, uint t, out UIntPtr r);'
    $r = [UIntPtr]::Zero; [void][W.N]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'Environment', 2, 5000, [ref]$r)
    Write-Host "已把 Python 放到使用者 PATH 最前面。" -ForegroundColor Green
} else {
    Write-Host "使用者 PATH 已經正確，不用改。" -ForegroundColor Green
}
Write-Host ""
Write-Host "測試：" -ForegroundColor Cyan
& (Join-Path $core 'python.exe') -c "import sys; print('  Python', sys.version.split()[0], sys.executable)"
Write-Host ""
Write-Host "完成。建議登出再登入（或重新開機一次），讓所有排程都吃到新的 PATH。"
