$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$logDir = Join-Path $root "logs"
$trace = Join-Path $logDir "startup_trace.txt"
$errorLog = Join-Path $logDir "last_error.txt"

if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

"[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')] host_started PID=$PID" |
    Set-Content -LiteralPath $trace -Encoding UTF8

if (Test-Path -LiteralPath $errorLog) {
    Remove-Item -LiteralPath $errorLog -Force -ErrorAction SilentlyContinue
}

try {
    "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')] invoke_main" |
        Add-Content -LiteralPath $trace -Encoding UTF8

    & (Join-Path $root "LuluPet.ps1")

    "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')] main_returned" |
        Add-Content -LiteralPath $trace -Encoding UTF8
}
catch {
    $detail = @(
        "噜噜桌宠 V2.8 启动/运行失败"
        "时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        "PID: $PID"
        ""
        $_.Exception.ToString()
        ""
        $_.ScriptStackTrace
    ) -join [Environment]::NewLine

    $detail | Set-Content -LiteralPath $errorLog -Encoding UTF8
    "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')] ERROR -> $errorLog" |
        Add-Content -LiteralPath $trace -Encoding UTF8

    try {
        Add-Type -AssemblyName PresentationFramework -ErrorAction SilentlyContinue
        [System.Windows.MessageBox]::Show(
            "噜噜运行失败。`n错误已写入：`n$errorLog",
            "噜噜桌宠 V2.8",
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Error
        ) | Out-Null
    } catch {}

    exit 1
}