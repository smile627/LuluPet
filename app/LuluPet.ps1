# 噜噜桌宠 V2.8 - crisp recomposed actions and livelier random roaming
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Local\LuluDesktopPetV25", [ref]$createdNew)
if (-not $createdNew) { exit 0 }

$script:root = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:assets = Join-Path $script:root "assets"
$script:props = Join-Path $script:root "props"
$script:logDir = Join-Path $script:root "logs"
$script:trace = Join-Path $script:logDir "startup_trace.txt"

function Trace-Lulu {
    param([string]$Message)
    try {
        "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')] $Message" |
            Add-Content -LiteralPath $script:trace -Encoding UTF8
    } catch {}
}

Trace-Lulu "runtime_started"

function Load-Bitmap {
    param([string]$Path)
    $b = New-Object System.Windows.Media.Imaging.BitmapImage
    $b.BeginInit()
    $b.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
    $b.CreateOptions = [System.Windows.Media.Imaging.BitmapCreateOptions]::IgnoreImageCache
    $b.UriSource = New-Object System.Uri($Path)
    $b.EndInit()
    $b.Freeze()
    return $b
}

function Load-State {
    param([string]$Name)
    $dir = Join-Path $script:assets $Name
    $rx = "^" + [Regex]::Escape($Name) + "_\d{2}\.png$"
    $arr = @()
    if (Test-Path -LiteralPath $dir) {
        Get-ChildItem -LiteralPath $dir -Filter "*.png" -File |
            Where-Object { $_.Name -match $rx } |
            Sort-Object Name |
            ForEach-Object { $arr += (Load-Bitmap $_.FullName) }
    }
    return @($arr)
}

$script:states = @{}
$names = @(
    "idle","run_left","run_right","follow_mouse","wave","jump",
    "sleep","wake","drag","peek","waiting","review","failed","work",
    "salute","shy","think","happy","sit","eat","sleepy"
)
foreach ($n in $names) {
    $script:states[$n] = @(Load-State $n)
}

if ($script:states["idle"].Count -eq 0) { throw "idle 素材缺失" }
if ($script:states["run_left"].Count -eq 0) { throw "run_left 素材缺失" }
if ($script:states["run_right"].Count -eq 0) { throw "run_right 素材缺失" }
if ($script:states["follow_mouse"].Count -ne 16) { throw "follow_mouse 必须恰好16帧" }

Trace-Lulu "assets_loaded idle=$($script:states['idle'].Count) look=$($script:states['follow_mouse'].Count)"

# ---------- window ----------
$app = New-Object System.Windows.Application
$window = New-Object System.Windows.Window
$image = New-Object System.Windows.Controls.Image

$script:app = $app
$script:window = $window
$script:image = $image

$app.Add_DispatcherUnhandledException({
    param($sender, $e)
    try { Trace-Lulu ("dispatcher_error=" + $e.Exception.ToString()) } catch {}
    $e.Handled = $true
})

$script:baseSize = 240.0
$script:scale = 1.0

$window.Title = "噜噜桌宠 V2.8"
$window.WindowStyle = [System.Windows.WindowStyle]::None
$window.ResizeMode = [System.Windows.ResizeMode]::NoResize
$window.AllowsTransparency = $true
$window.Background = [System.Windows.Media.Brushes]::Transparent
$window.ShowInTaskbar = $false
$window.Topmost = $true
$window.Width = $script:baseSize
$window.Height = $script:baseSize
$window.SnapsToDevicePixels = $true
$window.UseLayoutRounding = $true

$image.Stretch = [System.Windows.Media.Stretch]::Uniform
$image.SnapsToDevicePixels = $true
[System.Windows.Media.RenderOptions]::SetBitmapScalingMode(
    $image,
    [System.Windows.Media.BitmapScalingMode]::HighQuality
)
$image.ToolTip = "左键拖动｜右键菜单｜托盘可退出"
$window.Content = $image

# ---------- state ----------
$script:state = "idle"
$script:frame = 0
$script:mode = "loop"
$script:nextFrame = Get-Date
$script:fps = @{
    "idle"=4.0; "run_left"=10.0; "run_right"=10.0;
    "wave"=7.0; "jump"=8.0; "sleep"=3.0; "wake"=6.0;
    "drag"=6.0; "peek"=5.0; "waiting"=6.0; "review"=6.0;
    "failed"=7.0; "work"=7.0; "salute"=4.2; "shy"=4.2;
    "think"=4.5; "happy"=5.5; "sit"=3.2; "eat"=4.3;
    "sleepy"=3.8
}

# Animation-only playback multiplier. Walking distance/speed is not changed.
# Default is deliberately calmer than V2.6.
$script:animSpeed = 0.75

$script:moveDir = 0
$script:moveUntil = [DateTime]::MinValue
$script:moveSpeed = 90.0
$script:nextMoveVariation = [DateTime]::MinValue
$script:activityLevel = "lively"
$script:lastRandomAction = ""
$script:previousRandomAction = ""
$script:nextRandom = (Get-Date).AddSeconds(2)
$script:lastTick = Get-Date
$script:lastActivity = Get-Date
$script:lastCursor = [System.Windows.Forms.Cursor]::Position
$script:lastCursorMove = [DateTime]::MinValue
$script:isDragging = $false
$script:sleeping = $false
$script:exiting = $false
$script:autoMode = $true
$script:lookEnabled = $true
$script:autoSleep = $true
$script:paused = $false

function Set-State {
    param([string]$Name, [string]$Mode = "loop")
    if (-not $script:states.ContainsKey($Name)) { return }
    if ($script:states[$Name].Count -eq 0) { return }
    $script:state = $Name
    $script:mode = $Mode
    $script:frame = 0
    $script:nextFrame = Get-Date
    $script:image.Source = $script:states[$Name][0]
}

function Touch {
    $script:lastActivity = Get-Date
}

function Schedule-Random {
    switch ($script:activityLevel) {
        "calm" {
            $minMs = 2800
            $maxMs = 6800
        }
        "normal" {
            $minMs = 1400
            $maxMs = 4400
        }
        default {
            # lively: the default V2.8 behavior
            $minMs = 650
            $maxMs = 2700
        }
    }
    $script:nextRandom = (Get-Date).AddMilliseconds((Get-Random -Minimum $minMs -Maximum $maxMs))
}

function Schedule-RandomSoon {
    $script:nextRandom = (Get-Date).AddMilliseconds((Get-Random -Minimum 280 -Maximum 950))
}

function Schedule-AfterBehavior {
    if ($script:activityLevel -eq "lively" -and (Get-Random -Minimum 0 -Maximum 100) -lt 42) {
        Schedule-RandomSoon
    } else {
        Schedule-Random
    }
}

function Home-Lulu {
    $work = [System.Windows.SystemParameters]::WorkArea
    $script:window.Left = $work.Right - $script:window.Width - 28
    $script:window.Top = $work.Bottom - $script:window.Height - 8
}

function Set-Scale {
    param([double]$s)

    # ContextMenu click handlers run on the WPF dispatcher. Keep resize work
    # self-contained so a bad coordinate/value can never terminate the pet.
    try {
        if ([double]::IsNaN($s) -or [double]::IsInfinity($s)) { return }
        if ($s -lt 0.65) { $s = 0.65 }
        if ($s -gt 1.50) { $s = 1.50 }

        $work = [System.Windows.SystemParameters]::WorkArea
        $oldW = if ($script:window.ActualWidth -gt 0) { [double]$script:window.ActualWidth } else { [double]$script:window.Width }
        $oldH = if ($script:window.ActualHeight -gt 0) { [double]$script:window.ActualHeight } else { [double]$script:window.Height }
        $oldLeft = [double]$script:window.Left
        $oldTop = [double]$script:window.Top

        if ([double]::IsNaN($oldLeft) -or [double]::IsInfinity($oldLeft)) { $oldLeft = $work.Right - $oldW - 28 }
        if ([double]::IsNaN($oldTop) -or [double]::IsInfinity($oldTop)) { $oldTop = $work.Bottom - $oldH - 8 }

        $centerX = $oldLeft + ($oldW / 2.0)
        $bottom = $oldTop + $oldH
        $newW = $script:baseSize * $s
        $newH = $script:baseSize * $s
        $newLeft = $centerX - ($newW / 2.0)
        $newTop = $bottom - $newH

        if ($newW -le $work.Width) {
            if ($newLeft -lt $work.Left) { $newLeft = $work.Left }
            if (($newLeft + $newW) -gt $work.Right) { $newLeft = $work.Right - $newW }
        } else {
            $newLeft = $work.Left
        }

        if ($newH -le $work.Height) {
            if ($newTop -lt $work.Top) { $newTop = $work.Top }
            if (($newTop + $newH) -gt $work.Bottom) { $newTop = $work.Bottom - $newH }
        } else {
            $newTop = $work.Top
        }

        $script:scale = $s
        $script:window.Width = $newW
        $script:window.Height = $newH
        $script:window.Left = $newLeft
        $script:window.Top = $newTop

        Trace-Lulu ("scale_changed=" + $s.ToString("0.00"))
    } catch {
        Trace-Lulu ("scale_error=" + $_.Exception.ToString())
    }
}

function Play-Once {
    param([string]$Name)
    if (-not $script:states.ContainsKey($Name)) { return }
    if ($script:states[$Name].Count -le 0) { return }

    $script:moveDir = 0
    Set-State $Name "once"
    Trace-Lulu ("play_once=" + $Name)
}

function Sleep-Lulu {
    if ($script:states["sleep"].Count -eq 0) { return }
    $script:moveDir = 0
    $script:sleeping = $true
    Set-State "sleep" "loop"
}

function Wake-Lulu {
    if (-not $script:sleeping) { return }
    $script:sleeping = $false
    Touch
    if ($script:states["wake"].Count -gt 0) {
        Set-State "wake" "once"
    } else {
        Set-State "idle" "loop"
    }
}

function Exit-Lulu {
    if ($script:exiting) { return }
    $script:exiting = $true
    try { $script:timer.Stop() } catch {}
    try {
        if ($script:tray) {
            $script:tray.Visible = $false
            $script:tray.Dispose()
        }
    } catch {}
    try { $script:window.Close() } catch {}
}

# ---------- tray ----------
$tray = New-Object System.Windows.Forms.NotifyIcon
$script:tray = $tray
$trayIconPath = Join-Path $PSScriptRoot "assets\lulu_tray.ico"
if (Test-Path $trayIconPath) {
    try {
        $script:trayIconObj = New-Object System.Drawing.Icon($trayIconPath)
        $tray.Icon = $script:trayIconObj
    } catch {
        $tray.Icon = [System.Drawing.SystemIcons]::Application
        Trace-Lulu ("tray_icon_load_error=" + $_.Exception.ToString())
    }
} else {
    $tray.Icon = [System.Drawing.SystemIcons]::Application
}
$tray.Text = "噜噜桌宠 V2.8"
$trayMenu = New-Object System.Windows.Forms.ContextMenuStrip

$miShow = New-Object System.Windows.Forms.ToolStripMenuItem("显示 / 隐藏噜噜")
$miShow.Add_Click({
    if ($script:window.IsVisible) { $script:window.Hide() }
    else { $script:window.Show(); $script:window.Topmost = $true }
})
[void]$trayMenu.Items.Add($miShow)

$miHome = New-Object System.Windows.Forms.ToolStripMenuItem("回到屏幕右下角")
$miHome.Add_Click({ if (-not $script:window.IsVisible) { $script:window.Show() }; Home-Lulu })
[void]$trayMenu.Items.Add($miHome)

$miSleep = New-Object System.Windows.Forms.ToolStripMenuItem("睡觉 / 叫醒")
$miSleep.Add_Click({ if ($script:sleeping) { Wake-Lulu } else { Sleep-Lulu } })
[void]$trayMenu.Items.Add($miSleep)

[void]$trayMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))

$miExit = New-Object System.Windows.Forms.ToolStripMenuItem("退出噜噜")
$miExit.Add_Click({ Exit-Lulu })
[void]$trayMenu.Items.Add($miExit)

$tray.ContextMenuStrip = $trayMenu
$tray.Add_DoubleClick({ if (-not $script:window.IsVisible) { $script:window.Show() }; Home-Lulu })
$tray.Visible = $true
Trace-Lulu "tray_visible"

# ---------- pet right-click ----------
$menu = New-Object System.Windows.Controls.ContextMenu

# Force a readable theme. Some Windows/WPF themes turn highlighted text white
# while leaving the highlight background nearly transparent.
$brushConverter = New-Object System.Windows.Media.BrushConverter
$script:menuBgBrush = $brushConverter.ConvertFromString("#FFF8EC")
$script:menuHoverBrush = $brushConverter.ConvertFromString("#FFFFD98A")
$script:menuTextBrush = $brushConverter.ConvertFromString("#FF2A2A2A")
$script:menuBorderBrush = $brushConverter.ConvertFromString("#FFE6C270")

$menu.Background = $script:menuBgBrush
$menu.Foreground = $script:menuTextBrush
$menu.BorderBrush = $script:menuBorderBrush
$menu.BorderThickness = New-Object System.Windows.Thickness -ArgumentList 1
$menu.Opacity = 1.0

try {
    $menu.Resources.Add([System.Windows.SystemColors]::HighlightBrushKey, $script:menuHoverBrush)
    $menu.Resources.Add([System.Windows.SystemColors]::HighlightTextBrushKey, $script:menuTextBrush)
} catch {}

function Style-WpfMenuItem {
    param([System.Windows.Controls.MenuItem]$Item)

    $Item.Foreground = $script:menuTextBrush
    $Item.Background = $script:menuBgBrush
    $Item.Padding = New-Object System.Windows.Thickness -ArgumentList 10,4,10,4

    $Item.Add_MouseEnter({
        param($sender, $e)
        $sender.Foreground = $script:menuTextBrush
        $sender.Background = $script:menuHoverBrush
    })
    $Item.Add_MouseLeave({
        param($sender, $e)
        $sender.Foreground = $script:menuTextBrush
        if (-not $sender.IsSubmenuOpen) {
            $sender.Background = $script:menuBgBrush
        }
    })
}

function Add-WpfMenuItem {
    param([string]$Text, [scriptblock]$Handler)
    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $Text
    Style-WpfMenuItem $m
    $m.Add_Click($Handler)
    [void]$menu.Items.Add($m)
    return $m
}

[void](Add-WpfMenuItem "挥挥手" { if ($script:sleeping) { Wake-Lulu } else { Play-Once "wave" }; Touch })
[void](Add-WpfMenuItem "开心跳一下" { if ($script:sleeping) { Wake-Lulu } else { Play-Once "jump" }; Touch })

$moreMenu = New-Object System.Windows.Controls.MenuItem
$moreMenu.Header = "更多动作"
Style-WpfMenuItem $moreMenu

function Add-ActionSubItem {
    param(
        [System.Windows.Controls.MenuItem]$Parent,
        [string]$Text,
        [string]$StateName
    )

    if (-not $script:states.ContainsKey($StateName)) { return }
    if ($script:states[$StateName].Count -le 0) { return }

    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $Text
    $m.Tag = $StateName
    Style-WpfMenuItem $m
    $m.Add_Click({
        param($sender, $e)
        $name = [string]$sender.Tag
        if ($script:sleeping) { Wake-Lulu } else { Play-Once $name }
        Touch
    })
    [void]$Parent.Items.Add($m)
}

# Existing actions.
Add-ActionSubItem $moreMenu "探头看看" "peek"
Add-ActionSubItem $moreMenu "等一会儿" "waiting"
Add-ActionSubItem $moreMenu "认真一下" "work"
Add-ActionSubItem $moreMenu "想一想" "review"
Add-ActionSubItem $moreMenu "委屈一下" "failed"

# Newly populated V2.7 action folders.
Add-ActionSubItem $moreMenu "敬礼" "salute"
Add-ActionSubItem $moreMenu "害羞" "shy"
Add-ActionSubItem $moreMenu "思考" "think"
Add-ActionSubItem $moreMenu "开心" "happy"
Add-ActionSubItem $moreMenu "坐下" "sit"
Add-ActionSubItem $moreMenu "吃东西" "eat"
Add-ActionSubItem $moreMenu "犯困" "sleepy"

if ($moreMenu.Items.Count -gt 0) {
    [void]$menu.Items.Add($moreMenu)
}

[void](Add-WpfMenuItem "睡觉 / 叫醒" { if ($script:sleeping) { Wake-Lulu } else { Sleep-Lulu } })
[void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))

# Checkable switches: reopening the menu now shows the selected state.
$lookItem = Add-WpfMenuItem "跟随鼠标看" {
    param($sender, $e)
    $script:lookEnabled = [bool]$sender.IsChecked
    Touch
}
$lookItem.IsCheckable = $true
$lookItem.IsChecked = $script:lookEnabled

$autoItem = Add-WpfMenuItem "自动活动" {
    param($sender, $e)
    $script:autoMode = [bool]$sender.IsChecked
    Touch
}
$autoItem.IsCheckable = $true
$autoItem.IsChecked = $script:autoMode

$activityMenu = New-Object System.Windows.Controls.MenuItem
$activityMenu.Header = "自由活动频率（活跃）"
Style-WpfMenuItem $activityMenu
$script:activityItems = @()

function Add-ActivityChoice {
    param([string]$Text, [string]$Value)
    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $Text
    $m.Tag = $Value
    $m.IsCheckable = $true
    Style-WpfMenuItem $m
    $m.Add_Click({
        param($sender, $e)
        $script:activityLevel = [string]$sender.Tag
        switch ($script:activityLevel) {
            "calm"   { $activityMenu.Header = "自由活动频率（安静）" }
            "normal" { $activityMenu.Header = "自由活动频率（普通）" }
            default  { $activityMenu.Header = "自由活动频率（活跃）" }
        }
        foreach ($candidate in $script:activityItems) {
            $candidate.IsChecked = ([string]$candidate.Tag -eq $script:activityLevel)
        }
        Schedule-RandomSoon
        Touch
    })
    $script:activityItems += $m
    [void]$activityMenu.Items.Add($m)
}

Add-ActivityChoice "安静（偶尔动一动）" "calm"
Add-ActivityChoice "普通" "normal"
Add-ActivityChoice "活跃（默认）" "lively"
[void]$menu.Items.Add($activityMenu)

$sleepItem = Add-WpfMenuItem "自动睡觉" {
    param($sender, $e)
    $script:autoSleep = [bool]$sender.IsChecked
    Touch
}
$sleepItem.IsCheckable = $true
$sleepItem.IsChecked = $script:autoSleep

# ---------- size ----------
$sizeMenu = New-Object System.Windows.Controls.MenuItem
$sizeMenu.Header = "大小"
Style-WpfMenuItem $sizeMenu
$script:sizeItems = @()

function Add-SizeChoice {
    param([string]$Text, [double]$Value)
    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $Text
    $m.Tag = $Value
    $m.IsCheckable = $true
    Style-WpfMenuItem $m
    $m.Add_Click({
        param($sender, $e)
        Set-Scale ([double]$sender.Tag)
        foreach ($candidate in $script:sizeItems) {
            $candidate.IsChecked = ([Math]::Abs(([double]$candidate.Tag) - $script:scale) -lt 0.01)
        }
        Touch
    })
    $script:sizeItems += $m
    [void]$sizeMenu.Items.Add($m)
}

Add-SizeChoice "小（78%）" 0.78
Add-SizeChoice "中（100%）" 1.00
Add-SizeChoice "大（130%）" 1.30
[void]$menu.Items.Add($sizeMenu)

# ---------- animation speed ----------
$speedMenu = New-Object System.Windows.Controls.MenuItem
$speedMenu.Header = "动作速度（0.75x）"
Style-WpfMenuItem $speedMenu
$script:speedItems = @()

function Add-SpeedChoice {
    param([string]$Text, [double]$Value)
    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $Text
    $m.Tag = $Value
    $m.IsCheckable = $true
    Style-WpfMenuItem $m
    $m.Add_Click({
        param($sender, $e)
        $script:animSpeed = [double]$sender.Tag
        $speedMenu.Header = "动作速度（" + $script:animSpeed.ToString("0.00") + "x）"
        foreach ($candidate in $script:speedItems) {
            $candidate.IsChecked = ([Math]::Abs(([double]$candidate.Tag) - $script:animSpeed) -lt 0.001)
        }
        Trace-Lulu ("animation_speed=" + $script:animSpeed.ToString("0.00"))
        Touch
    })
    $script:speedItems += $m
    [void]$speedMenu.Items.Add($m)
}

Add-SpeedChoice "很慢（0.55x）" 0.55
Add-SpeedChoice "舒缓（0.75x，默认）" 0.75
Add-SpeedChoice "正常（1.00x）" 1.00
Add-SpeedChoice "较快（1.25x）" 1.25
[void]$menu.Items.Add($speedMenu)

[void](Add-WpfMenuItem "回到屏幕右下角" { Home-Lulu })
[void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))
[void](Add-WpfMenuItem "退出噜噜" { Exit-Lulu })

# Synchronize visible check marks every time the menu opens.
$menu.Add_Opened({
    $lookItem.IsChecked = $script:lookEnabled
    $autoItem.IsChecked = $script:autoMode
    $sleepItem.IsChecked = $script:autoSleep

    switch ($script:activityLevel) {
        "calm"   { $activityMenu.Header = "自由活动频率（安静）" }
        "normal" { $activityMenu.Header = "自由活动频率（普通）" }
        default  { $activityMenu.Header = "自由活动频率（活跃）" }
    }
    foreach ($candidate in $script:activityItems) {
        $candidate.IsChecked = ([string]$candidate.Tag -eq $script:activityLevel)
    }

    $speedMenu.Header = "动作速度（" + $script:animSpeed.ToString("0.00") + "x）"

    foreach ($candidate in $script:sizeItems) {
        $candidate.IsChecked = ([Math]::Abs(([double]$candidate.Tag) - $script:scale) -lt 0.01)
    }
    foreach ($candidate in $script:speedItems) {
        $candidate.IsChecked = ([Math]::Abs(([double]$candidate.Tag) - $script:animSpeed) -lt 0.001)
    }
})

$image.ContextMenu = $menu

# ---------- dragging ----------
$image.Add_MouseLeftButtonDown({
    param($sender, $e)
    if ($e.ChangedButton -ne [System.Windows.Input.MouseButton]::Left) { return }

    Touch
    if ($script:sleeping) {
        Wake-Lulu
        $e.Handled = $true
        return
    }

    $script:isDragging = $true
    $script:moveDir = 0
    if ($script:states["drag"].Count -gt 0) { Set-State "drag" "loop" }

    try { $script:window.DragMove() } catch {}

    $script:isDragging = $false
    Set-State "idle" "loop"
    Schedule-Random
    $e.Handled = $true
})

# ---------- exact 16-direction look ----------
function Show-Look {
    if (-not $script:lookEnabled) { return }
    if ($script:sleeping -or $script:isDragging -or $script:moveDir -ne 0) { return }

    # Gaze is only a visual override for idle. Never paint over a one-shot
    # interaction such as wave/jump/wake/peek.
    if ($script:state -ne "idle" -or $script:mode -ne "loop") { return }

    $ageMs = ((Get-Date) - $script:lastCursorMove).TotalMilliseconds
    if ($ageMs -gt 1800) { return }

    try {
        $cursor = [System.Windows.Forms.Cursor]::Position
        $w = if ($script:window.ActualWidth -gt 0) { $script:window.ActualWidth } else { $script:window.Width }
        $h = if ($script:window.ActualHeight -gt 0) { $script:window.ActualHeight } else { $script:window.Height }
        $localCenter = New-Object -TypeName System.Windows.Point -ArgumentList @([double]($w/2.0), [double]($h/2.0))
        $screenCenter = $script:window.PointToScreen($localCenter)

        $dx = [double]$cursor.X - [double]$screenCenter.X
        $dy = [double]$cursor.Y - [double]$screenCenter.Y

        if ([Math]::Abs($dx) -lt 4.0 -and [Math]::Abs($dy) -lt 4.0) { return }

        # 0°=正上, 90°=正右, 180°=正下, 270°=正左
        $angle = [Math]::Atan2($dx, -$dy) * 180.0 / [Math]::PI
        if ($angle -lt 0) { $angle += 360.0 }

        # Exact original order:
        # 0,22.5,45,67.5,90,112.5,135,157.5,180,202.5,225,247.5,270,292.5,315,337.5
        $idx = [int][Math]::Floor((($angle + 11.25) % 360.0) / 22.5)
        $script:image.Source = $script:states["follow_mouse"][$idx]
    } catch {
        Trace-Lulu ("look_error=" + $_.Exception.Message)
    }
}

# ---------- timer ----------
$timer = New-Object System.Windows.Threading.DispatcherTimer
$script:timer = $timer
$timer.Interval = [TimeSpan]::FromMilliseconds(33)

$timer.Add_Tick({
    if ($script:exiting -or $script:paused) { return }

    $now = Get-Date
    $dt = ($now - $script:lastTick).TotalSeconds
    if ($dt -lt 0) { $dt = 0 }
    if ($dt -gt 0.20) { $dt = 0.20 }
    $script:lastTick = $now

    # Mouse movement has highest passive priority.
    $cursor = [System.Windows.Forms.Cursor]::Position
    $delta = [Math]::Abs($cursor.X - $script:lastCursor.X) + [Math]::Abs($cursor.Y - $script:lastCursor.Y)
    if ($delta -ge 2) {
        $script:lastCursor = $cursor
        $script:lastCursorMove = $now
        Touch

        # Cursor movement updates gaze timing, but it no longer cancels an
        # in-progress one-shot action. The action is allowed to finish first.
    }

    # Move horizontally. V2.8 varies pace and can occasionally turn around
    # mid-walk so free roaming feels less mechanical.
    if (-not $script:isDragging -and -not $script:sleeping -and $script:moveDir -ne 0) {
        $work = [System.Windows.SystemParameters]::WorkArea

        if ($now -ge $script:nextMoveVariation) {
            $script:moveSpeed = [double](Get-Random -Minimum 58 -Maximum 145)
            if ((Get-Random -Minimum 0 -Maximum 100) -lt 16) {
                $script:moveDir = -1 * $script:moveDir
                if ($script:moveDir -lt 0) {
                    Set-State "run_left" "loop"
                } else {
                    Set-State "run_right" "loop"
                }
            }
            $script:nextMoveVariation = $now.AddMilliseconds((Get-Random -Minimum 850 -Maximum 2200))
        }

        $speed = $script:moveSpeed * $script:scale
        $newLeft = $script:window.Left + ($script:moveDir * $speed * $dt)

        if ($newLeft -le $work.Left) {
            $newLeft = $work.Left
            $script:moveDir = 1
            Set-State "run_right" "loop"
        } elseif (($newLeft + $script:window.Width) -ge $work.Right) {
            $newLeft = $work.Right - $script:window.Width
            $script:moveDir = -1
            Set-State "run_left" "loop"
        }

        $script:window.Left = $newLeft

        if ($now -ge $script:moveUntil) {
            $script:moveDir = 0
            Set-State "idle" "loop"
            Schedule-AfterBehavior
        }
    }

    # Auto sleep after 120s genuine user inactivity.
    if (
        $script:autoSleep -and
        -not $script:sleeping -and
        -not $script:isDragging -and
        $script:moveDir -eq 0 -and
        (($now - $script:lastActivity).TotalSeconds -ge 120)
    ) {
        Sleep-Lulu
    }

    # Random behavior only if mouse hasn't just moved.
    if (
        $script:autoMode -and
        -not $script:sleeping -and
        -not $script:isDragging -and
        $script:moveDir -eq 0 -and
        (($now - $script:lastCursorMove).TotalMilliseconds -gt 1200) -and
        $now -ge $script:nextRandom
    ) {
        $roll = Get-Random -Minimum 0 -Maximum 100

        # About 40% walking, 60% gestures/actions. Walking length and pace vary.
        if ($roll -lt 41) {
            $script:moveDir = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { -1 } else { 1 }
            $script:moveSpeed = [double](Get-Random -Minimum 58 -Maximum 145)

            $walkMs = Get-Random -Minimum 850 -Maximum 5200
            if ((Get-Random -Minimum 0 -Maximum 100) -lt 17) {
                $walkMs = Get-Random -Minimum 5200 -Maximum 9000
            }

            $script:moveUntil = $now.AddMilliseconds($walkMs)
            $script:nextMoveVariation = $now.AddMilliseconds((Get-Random -Minimum 700 -Maximum 1800))

            if ($script:moveDir -lt 0) {
                Set-State "run_left" "loop"
            } else {
                Set-State "run_right" "loop"
            }
        } else {
            # A larger pool + a small energetic bias in lively mode.
            $pool = @(
                "wave","jump","peek","happy","shy","think","salute",
                "waiting","work","review","eat","sleepy","sit","failed"
            )

            if ($script:activityLevel -eq "lively") {
                $pool += @("jump","happy","wave","peek","eat")
            }

            $candidates = @($pool | Where-Object {
                $script:states.ContainsKey($_) -and
                $script:states[$_].Count -gt 0 -and
                $_ -ne $script:lastRandomAction -and
                $_ -ne $script:previousRandomAction
            })

            if ($candidates.Count -eq 0) {
                $candidates = @($pool | Where-Object {
                    $script:states.ContainsKey($_) -and $script:states[$_].Count -gt 0
                })
            }

            if ($candidates.Count -gt 0) {
                $choice = $candidates | Get-Random
                $script:previousRandomAction = $script:lastRandomAction
                $script:lastRandomAction = $choice
                Play-Once $choice
            } else {
                Set-State "idle" "loop"
                Schedule-Random
            }
        }
    }

    # Animation clock.
    if ($now -ge $script:nextFrame) {
        $frames = $script:states[$script:state]
        if ($frames.Count -gt 0) {
            $script:image.Source = $frames[$script:frame]
            $script:frame += 1

            if ($script:frame -ge $frames.Count) {
                if ($script:mode -eq "loop") {
                    $script:frame = 0
                } else {
                    $script:frame = 0
                    Set-State "idle" "loop"
                    Schedule-AfterBehavior
                }
            }

            $rate = if ($script:fps.ContainsKey($script:state)) { [double]$script:fps[$script:state] } else { 6.0 }
            $rate = [Math]::Max(0.5, ($rate * $script:animSpeed))
            $script:nextFrame = $now.AddMilliseconds(1000.0 / $rate)
        }
    }

    # Cursor direction is the final visual override.
    Show-Look
})

$window.Add_Loaded({
    Trace-Lulu "window_loaded"
    Home-Lulu
    Set-State "idle" "loop"
    Schedule-Random
    Touch
    $script:lastTick = Get-Date
    $script:timer.Start()
})

$window.Add_Closed({
    try { $script:timer.Stop() } catch {}
    try {
        if ($script:tray) {
            $script:tray.Visible = $false
            $script:tray.Dispose()
        }
    } catch {}
    try { $mutex.ReleaseMutex() } catch {}
    try { $mutex.Dispose() } catch {}
    Trace-Lulu "window_closed"
})

try {
    Trace-Lulu "app_run"
    $app.Run($window) | Out-Null
}
finally {
    try { $script:timer.Stop() } catch {}
    try {
        if ($script:tray) {
            $script:tray.Visible = $false
            $script:tray.Dispose()
        }
    } catch {}
    try { $mutex.ReleaseMutex() } catch {}
    try { $mutex.Dispose() } catch {}
    Trace-Lulu "runtime_exit"
}

[Environment]::Exit(0)
