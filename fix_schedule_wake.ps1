# 替所有會執行 run_market_corr.bat 的排程（早上 06:30、晚上 21:30、傍晚 18:30）補上：
#   1. 錯過排定時間（關機）→ 開機後盡快補跑
#   2. 睡眠中到點 → 自動喚醒電腦執行
#   3. 用電池時也照跑
# 只改這三個設定，執行時間、星期幾、要跑的程式都不動。
$ErrorActionPreference = 'Continue'
$tasks = Get-ScheduledTask | Where-Object {
    ($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments) $($_.WorkingDirectory)" }) -match 'run_market_corr|run_panic'
}
if (-not $tasks) {
    Write-Host "找不到會執行 run_market_corr.bat 的排程。" -ForegroundColor Yellow
    exit 1
}
$fail = 0
foreach ($t in $tasks) {
    $s = $t.Settings
    $s.StartWhenAvailable = $true
    $s.WakeToRun = $true
    $s.DisallowStartIfOnBatteries = $false
    $s.StopIfGoingOnBatteries = $false
    try {
        Set-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -Settings $s -ErrorAction Stop | Out-Null
        $n = Get-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath
        $times = ($n.Triggers | ForEach-Object { if ($_.StartBoundary) { ([datetime]$_.StartBoundary).ToString('HH:mm') } }) -join ', '
        Write-Host ("[OK] {0,-28} {1,-14} 補跑={2}  喚醒={3}" -f $t.TaskName, $times, $n.Settings.StartWhenAvailable, $n.Settings.WakeToRun) -ForegroundColor Green
    } catch {
        $fail++
        Write-Host ("[失敗] {0}：{1}" -f $t.TaskName, $_.Exception.Message) -ForegroundColor Red
    }
}
Write-Host ""
if ($fail) {
    Write-Host "有排程改不了：請在 fix_schedule_wake.bat 上按右鍵 →「以系統管理員身分執行」再試一次。" -ForegroundColor Yellow
} else {
    Write-Host "完成。若電腦睡眠時仍不會被喚醒，請到「控制台 → 電源選項 → 變更計劃設定 → 變更進階電源設定 → 睡眠 → 允許喚醒計時器」設為「啟用」。"
}
