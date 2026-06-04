param(
    [switch]$Minimized
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
using System;
using System.Runtime.InteropServices;

public static class DisplayCutterNative
{
    [DllImport("user32.dll")]
    public static extern bool SetProcessDpiAwarenessContext(IntPtr dpiContext);

    [DllImport("user32.dll")]
    public static extern bool SetProcessDPIAware();

    [DllImport("user32.dll")]
    public static extern int GetWindowLong(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll")]
    public static extern int SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong);

    public static readonly IntPtr DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = new IntPtr(-4);
    public const int GWL_EXSTYLE = -20;
    public const int WS_EX_TRANSPARENT = 0x00000020;
    public const int WS_EX_TOOLWINDOW = 0x00000080;
    public const int WS_EX_NOACTIVATE = 0x08000000;

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT
    {
        public int left;
        public int top;
        public int right;
        public int bottom;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct APPBARDATA
    {
        public int cbSize;
        public IntPtr hWnd;
        public int uCallbackMessage;
        public int uEdge;
        public RECT rc;
        public IntPtr lParam;
    }

    [DllImport("shell32.dll")]
    public static extern UIntPtr SHAppBarMessage(int dwMessage, ref APPBARDATA pData);

    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern int RegisterWindowMessage(string lpString);

    public const int ABM_NEW = 0;
    public const int ABM_REMOVE = 1;
    public const int ABM_QUERYPOS = 2;
    public const int ABM_SETPOS = 3;

    public const int ABE_LEFT = 0;
    public const int ABE_TOP = 1;
    public const int ABE_RIGHT = 2;
    public const int ABE_BOTTOM = 3;

    public const int ENUM_CURRENT_SETTINGS = -1;
    public const int CDS_UPDATEREGISTRY = 0x00000001;
    public const int CDS_TEST = 0x00000002;
    public const int DISP_CHANGE_SUCCESSFUL = 0;
    public const int DM_PELSWIDTH = 0x00080000;
    public const int DM_PELSHEIGHT = 0x00100000;

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
    public struct DEVMODE
    {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string dmDeviceName;
        public short dmSpecVersion;
        public short dmDriverVersion;
        public short dmSize;
        public short dmDriverExtra;
        public int dmFields;
        public int dmPositionX;
        public int dmPositionY;
        public int dmDisplayOrientation;
        public int dmDisplayFixedOutput;
        public short dmColor;
        public short dmDuplex;
        public short dmYResolution;
        public short dmTTOption;
        public short dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel;
        public int dmPelsWidth;
        public int dmPelsHeight;
        public int dmDisplayFlags;
        public int dmDisplayFrequency;
        public int dmICMMethod;
        public int dmICMIntent;
        public int dmMediaType;
        public int dmDitherType;
        public int dmReserved1;
        public int dmReserved2;
        public int dmPanningWidth;
        public int dmPanningHeight;
    }

    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    public static extern bool EnumDisplaySettings(string deviceName, int modeNum, ref DEVMODE devMode);

    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    public static extern int ChangeDisplaySettingsEx(string deviceName, ref DEVMODE devMode, IntPtr hwnd, int flags, IntPtr lParam);

    public static bool Register(IntPtr hWnd)
    {
        APPBARDATA data = NewData(hWnd);
        data.uCallbackMessage = RegisterWindowMessage("DisplayCutterAppBarMessage");
        return SHAppBarMessage(ABM_NEW, ref data) != UIntPtr.Zero;
    }

    public static void Remove(IntPtr hWnd)
    {
        APPBARDATA data = NewData(hWnd);
        SHAppBarMessage(ABM_REMOVE, ref data);
    }

    public static RECT SetPosition(IntPtr hWnd, int edge, int left, int top, int right, int bottom, int thickness)
    {
        APPBARDATA data = NewData(hWnd);
        data.uEdge = edge;
        data.rc.left = left;
        data.rc.top = top;
        data.rc.right = right;
        data.rc.bottom = bottom;

        SHAppBarMessage(ABM_QUERYPOS, ref data);

        switch (edge)
        {
            case ABE_LEFT:
                data.rc.right = data.rc.left + thickness;
                break;
            case ABE_RIGHT:
                data.rc.left = data.rc.right - thickness;
                break;
            case ABE_TOP:
                data.rc.bottom = data.rc.top + thickness;
                break;
            case ABE_BOTTOM:
                data.rc.top = data.rc.bottom - thickness;
                break;
        }

        SHAppBarMessage(ABM_SETPOS, ref data);
        return data.rc;
    }

    private static APPBARDATA NewData(IntPtr hWnd)
    {
        APPBARDATA data = new APPBARDATA();
        data.cbSize = Marshal.SizeOf(typeof(APPBARDATA));
        data.hWnd = hWnd;
        return data;
    }

    public static DEVMODE NewDevMode()
    {
        DEVMODE mode = new DEVMODE();
        mode.dmDeviceName = new string(new char[32]);
        mode.dmFormName = new string(new char[32]);
        mode.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        return mode;
    }

    public static void EnableDpiAwareness()
    {
        if (!SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2))
        {
            SetProcessDPIAware();
        }
    }

    public static void MakeClickThrough(IntPtr hWnd)
    {
        int style = GetWindowLong(hWnd, GWL_EXSTYLE);
        SetWindowLong(hWnd, GWL_EXSTYLE, style | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE);
    }
}
"@

[DisplayCutterNative]::EnableDpiAwareness()
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

$script:AppName = "Display Cutter"
$script:ScriptPath = if ($PSCommandPath) { $PSCommandPath } else { $MyInvocation.MyCommand.Path }
$script:ConfigDir = Join-Path $env:APPDATA "DisplayCutter"
$script:ConfigPath = Join-Path $script:ConfigDir "config.json"
$script:MainForm = $null
$script:MaskForm = $null
$script:MaskTimer = $null
$script:TrayIcon = $null
$script:AppBarRegistered = $false
$script:StatusLabel = $null
$script:Controls = @{}
$script:Screens = @([System.Windows.Forms.Screen]::AllScreens)
$script:SavedConfig = $null

function Get-DefaultConfig {
    [pscustomobject]@{
        MonitorDeviceName = ""
        X = 0
        Y = 0
        Width = 320
        Height = 200
        MaskEnabled = $true
        ReserveEnabled = $false
        ResolutionEnabled = $false
        OriginalWidth = 0
        OriginalHeight = 0
        Edge = "Auto"
        AutoStart = $false
    }
}

function Read-Config {
    $config = Get-DefaultConfig
    if (Test-Path $script:ConfigPath) {
        try {
            $loaded = Get-Content -LiteralPath $script:ConfigPath -Raw | ConvertFrom-Json
            foreach ($property in $loaded.PSObject.Properties) {
                if ($config.PSObject.Properties.Name -contains $property.Name) {
                    $config.PSObject.Properties[$property.Name].Value = $property.Value
                }
            }
        } catch {
            [System.Windows.Forms.MessageBox]::Show("설정 파일을 읽지 못해 기본값으로 시작합니다.`r`n$($_.Exception.Message)", $script:AppName, "OK", "Warning") | Out-Null
        }
    }

    $config.AutoStart = Test-AutoStart
    return $config
}

function Write-Config {
    param([pscustomobject]$Config)

    if (-not (Test-Path $script:ConfigDir)) {
        New-Item -ItemType Directory -Path $script:ConfigDir -Force | Out-Null
    }

    $Config | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $script:ConfigPath -Encoding UTF8
}

function Get-StartupCommand {
    $quotedScript = '"' + $script:ScriptPath + '"'
    "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $quotedScript -Minimized"
}

function Test-AutoStart {
    $runPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
    try {
        $value = (Get-ItemProperty -Path $runPath -Name "DisplayCutter" -ErrorAction Stop).DisplayCutter
        return [bool]($value -and $value.Contains($script:ScriptPath))
    } catch {
        return $false
    }
}

function Set-AutoStart {
    param([bool]$Enabled)

    $runPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
    if ($Enabled) {
        New-Item -Path $runPath -Force | Out-Null
        Set-ItemProperty -Path $runPath -Name "DisplayCutter" -Value (Get-StartupCommand)
    } else {
        Remove-ItemProperty -Path $runPath -Name "DisplayCutter" -ErrorAction SilentlyContinue
    }
}

function Set-Status {
    param([string]$Text)

    if ($script:StatusLabel) {
        $script:StatusLabel.Text = $Text
    }
}

function Get-ScreenLabel {
    param(
        [System.Windows.Forms.Screen]$Screen,
        [int]$Index
    )

    $bounds = $Screen.Bounds
    $primary = if ($Screen.Primary) { " / 기본" } else { "" }
    "{0}: {1}x{2} @ {3},{4}{5}" -f ($Index + 1), $bounds.Width, $bounds.Height, $bounds.Left, $bounds.Top, $primary
}

function Get-SelectedScreen {
    $index = [int]$script:Controls.Monitor.SelectedIndex
    if ($index -lt 0 -or $index -ge $script:Screens.Count) {
        return [System.Windows.Forms.Screen]::PrimaryScreen
    }

    return $script:Screens[$index]
}

function Get-DamageRect {
    [System.Drawing.Rectangle]::new(
        [int]$script:Controls.X.Value,
        [int]$script:Controls.Y.Value,
        [int]$script:Controls.Width.Value,
        [int]$script:Controls.Height.Value
    )
}

function Get-ConfigFromUi {
    $screen = Get-SelectedScreen
    [pscustomobject]@{
        MonitorDeviceName = $screen.DeviceName
        X = [int]$script:Controls.X.Value
        Y = [int]$script:Controls.Y.Value
        Width = [int]$script:Controls.Width.Value
        Height = [int]$script:Controls.Height.Value
        MaskEnabled = [bool]$script:Controls.MaskEnabled.Checked
        ReserveEnabled = $false
        ResolutionEnabled = $false
        OriginalWidth = if ($script:SavedConfig) { [int]$script:SavedConfig.OriginalWidth } else { 0 }
        OriginalHeight = if ($script:SavedConfig) { [int]$script:SavedConfig.OriginalHeight } else { 0 }
        Edge = [string]$script:Controls.Edge.SelectedItem
        AutoStart = [bool]$script:Controls.AutoStart.Checked
    }
}

function Set-UiFromConfig {
    param([pscustomobject]$Config)

    $selectedIndex = 0
    for ($i = 0; $i -lt $script:Screens.Count; $i++) {
        if ($script:Screens[$i].DeviceName -eq $Config.MonitorDeviceName) {
            $selectedIndex = $i
            break
        }
    }

    $script:Controls.Monitor.SelectedIndex = $selectedIndex
    $script:Controls.X.Value = [decimal]$Config.X
    $script:Controls.Y.Value = [decimal]$Config.Y
    $script:Controls.Width.Value = [decimal][Math]::Max(1, $Config.Width)
    $script:Controls.Height.Value = [decimal][Math]::Max(1, $Config.Height)
    $script:Controls.MaskEnabled.Checked = [bool]$Config.MaskEnabled
    $script:Controls.ReserveEnabled.Checked = $false
    $script:Controls.ResolutionEnabled.Checked = $false
    $script:Controls.AutoStart.Checked = [bool]$Config.AutoStart

    $edgeIndex = $script:Controls.Edge.Items.IndexOf([string]$Config.Edge)
    $script:Controls.Edge.SelectedIndex = if ($edgeIndex -ge 0) { $edgeIndex } else { 0 }
}

function Remove-CurrentMask {
    if ($script:MaskTimer) {
        $script:MaskTimer.Stop()
        $script:MaskTimer.Dispose()
        $script:MaskTimer = $null
    }

    if ($script:MaskForm -and -not $script:MaskForm.IsDisposed) {
        $script:MaskForm.Close()
        $script:MaskForm.Dispose()
    }

    $script:MaskForm = $null
}

function Remove-CurrentAppBar {
    if ($script:AppBarRegistered -and $script:MainForm) {
        [DisplayCutterNative]::Remove($script:MainForm.Handle)
        $script:AppBarRegistered = $false
    }
}

function New-Mask {
    param([System.Drawing.Rectangle]$Rect)

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Display Cutter Mask"
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $form.Bounds = $Rect
    $form.BackColor = [System.Drawing.Color]::Black
    $form.ShowInTaskbar = $false
    $form.TopMost = $true
    $form.ControlBox = $false
    $form.MinimizeBox = $false
    $form.MaximizeBox = $false
    $form.Cursor = [System.Windows.Forms.Cursors]::No
    $form.Add_Shown({
        [DisplayCutterNative]::MakeClickThrough($this.Handle)
        $this.BringToFront()
    })

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 1000
    $timer.Add_Tick({
        if ($script:MaskForm -and -not $script:MaskForm.IsDisposed) {
            $script:MaskForm.TopMost = $true
            $script:MaskForm.BringToFront()
        }
    })

    $script:MaskForm = $form
    $script:MaskTimer = $timer
    $form.Show()
    $timer.Start()
}

function Get-AutoEdge {
    param(
        [System.Windows.Forms.Screen]$Screen,
        [System.Drawing.Rectangle]$Rect
    )

    $bounds = $Screen.Bounds
    $threshold = 8
    $candidates = @()

    if ($Rect.Left -le $bounds.Left + $threshold) {
        $thickness = [Math]::Max(1, $Rect.Right - $bounds.Left)
        $candidates += [pscustomobject]@{ Name = "Left"; Cost = $thickness * $bounds.Height }
    }
    if ($Rect.Top -le $bounds.Top + $threshold) {
        $thickness = [Math]::Max(1, $Rect.Bottom - $bounds.Top)
        $candidates += [pscustomobject]@{ Name = "Top"; Cost = $thickness * $bounds.Width }
    }
    if ($Rect.Right -ge $bounds.Right - $threshold) {
        $thickness = [Math]::Max(1, $bounds.Right - $Rect.Left)
        $candidates += [pscustomobject]@{ Name = "Right"; Cost = $thickness * $bounds.Height }
    }
    if ($Rect.Bottom -ge $bounds.Bottom - $threshold) {
        $thickness = [Math]::Max(1, $bounds.Bottom - $Rect.Top)
        $candidates += [pscustomobject]@{ Name = "Bottom"; Cost = $thickness * $bounds.Width }
    }

    if ($candidates.Count -eq 0) {
        return $null
    }

    return ($candidates | Sort-Object Cost | Select-Object -First 1).Name
}

function Resolve-Edge {
    param(
        [System.Windows.Forms.Screen]$Screen,
        [System.Drawing.Rectangle]$Rect,
        [string]$Setting
    )

    switch ($Setting) {
        "왼쪽" { return "Left" }
        "위" { return "Top" }
        "오른쪽" { return "Right" }
        "아래" { return "Bottom" }
        "안 함" { return $null }
        default { return Get-AutoEdge -Screen $Screen -Rect $Rect }
    }
}

function Set-AppBarForDamage {
    param(
        [System.Windows.Forms.Screen]$Screen,
        [System.Drawing.Rectangle]$Rect,
        [string]$Edge
    )

    $bounds = $Screen.Bounds
    $edgeCode = 0
    $left = $bounds.Left
    $top = $bounds.Top
    $right = $bounds.Right
    $bottom = $bounds.Bottom
    $thickness = 0

    switch ($Edge) {
        "Left" {
            $edgeCode = [DisplayCutterNative]::ABE_LEFT
            $thickness = [Math]::Min($bounds.Width - 1, [Math]::Max(1, $Rect.Right - $bounds.Left))
            $right = $bounds.Left + $thickness
        }
        "Top" {
            $edgeCode = [DisplayCutterNative]::ABE_TOP
            $thickness = [Math]::Min($bounds.Height - 1, [Math]::Max(1, $Rect.Bottom - $bounds.Top))
            $bottom = $bounds.Top + $thickness
        }
        "Right" {
            $edgeCode = [DisplayCutterNative]::ABE_RIGHT
            $thickness = [Math]::Min($bounds.Width - 1, [Math]::Max(1, $bounds.Right - $Rect.Left))
            $left = $bounds.Right - $thickness
        }
        "Bottom" {
            $edgeCode = [DisplayCutterNative]::ABE_BOTTOM
            $thickness = [Math]::Min($bounds.Height - 1, [Math]::Max(1, $bounds.Bottom - $Rect.Top))
            $top = $bounds.Bottom - $thickness
        }
        default {
            return $false
        }
    }

    if ([DisplayCutterNative]::Register($script:MainForm.Handle)) {
        $script:AppBarRegistered = $true
        [DisplayCutterNative]::SetPosition($script:MainForm.Handle, $edgeCode, $left, $top, $right, $bottom, $thickness) | Out-Null
        return $true
    }

    return $false
}

function Get-CurrentDisplayMode {
    param([string]$DeviceName)

    $mode = [DisplayCutterNative]::NewDevMode()
    if ([DisplayCutterNative]::EnumDisplaySettings($DeviceName, [DisplayCutterNative]::ENUM_CURRENT_SETTINGS, [ref]$mode)) {
        return $mode
    }

    return $null
}

function Set-DisplayResolution {
    param(
        [string]$DeviceName,
        [int]$Width,
        [int]$Height
    )

    $mode = Get-CurrentDisplayMode -DeviceName $DeviceName
    if (-not $mode) {
        return [pscustomobject]@{ Success = $false; Message = "현재 디스플레이 모드를 읽지 못했습니다." }
    }

    $mode.dmPelsWidth = $Width
    $mode.dmPelsHeight = $Height
    $mode.dmFields = $mode.dmFields -bor [DisplayCutterNative]::DM_PELSWIDTH -bor [DisplayCutterNative]::DM_PELSHEIGHT

    $testResult = [DisplayCutterNative]::ChangeDisplaySettingsEx($DeviceName, [ref]$mode, [IntPtr]::Zero, [DisplayCutterNative]::CDS_TEST, [IntPtr]::Zero)
    if ($testResult -ne [DisplayCutterNative]::DISP_CHANGE_SUCCESSFUL) {
        return [pscustomobject]@{ Success = $false; Message = "이 해상도는 디스플레이 드라이버가 거부했습니다. 코드: $testResult" }
    }

    $result = [DisplayCutterNative]::ChangeDisplaySettingsEx($DeviceName, [ref]$mode, [IntPtr]::Zero, [DisplayCutterNative]::CDS_UPDATEREGISTRY, [IntPtr]::Zero)
    if ($result -ne [DisplayCutterNative]::DISP_CHANGE_SUCCESSFUL) {
        return [pscustomobject]@{ Success = $false; Message = "해상도 변경에 실패했습니다. 코드: $result" }
    }

    return [pscustomobject]@{ Success = $true; Message = "${Width}x${Height} 해상도를 적용했습니다." }
}

function Get-ResolutionForDamage {
    param(
        [System.Windows.Forms.Screen]$Screen,
        [System.Drawing.Rectangle]$Rect,
        [string]$Edge
    )

    $bounds = $Screen.Bounds
    $width = $bounds.Width
    $height = $bounds.Height

    switch ($Edge) {
        "Left" {
            $width = $bounds.Right - $Rect.Right
        }
        "Right" {
            $width = $Rect.Left - $bounds.Left
        }
        "Top" {
            $height = $bounds.Bottom - $Rect.Bottom
        }
        "Bottom" {
            $height = $Rect.Top - $bounds.Top
        }
        default {
            return $null
        }
    }

    if ($width -lt 320 -or $height -lt 240) {
        return $null
    }

    return [pscustomobject]@{ Width = [int]$width; Height = [int]$height }
}

function Restore-Resolution {
    param([switch]$Silent)

    $config = Get-ConfigFromUi
    if ($config.OriginalWidth -le 0 -or $config.OriginalHeight -le 0) {
        if (-not $Silent) {
            Set-Status "복원할 원래 해상도 기록이 없습니다."
        }
        return
    }

    $screen = Get-SelectedScreen
    $result = Set-DisplayResolution -DeviceName $screen.DeviceName -Width $config.OriginalWidth -Height $config.OriginalHeight
    if ($result.Success) {
        $script:SavedConfig.OriginalWidth = 0
        $script:SavedConfig.OriginalHeight = 0
        $updated = Get-ConfigFromUi
        $updated.OriginalWidth = 0
        $updated.OriginalHeight = 0
        Write-Config -Config $updated
        if (-not $Silent) {
            Set-Status "원래 해상도로 복원했습니다."
        }
    } elseif (-not $Silent) {
        Set-Status $result.Message
    }
}

function Apply-DisplayCut {
    Remove-CurrentMask
    Remove-CurrentAppBar

    $config = Get-ConfigFromUi
    Set-AutoStart -Enabled $config.AutoStart
    Write-Config -Config $config

    $screen = Get-SelectedScreen
    $rect = Get-DamageRect

    if ($rect.Width -lt 1 -or $rect.Height -lt 1) {
        Set-Status "손상 영역 크기가 올바르지 않습니다."
        return
    }

    if (-not $rect.IntersectsWith($screen.Bounds)) {
        Set-Status "손상 영역이 선택한 모니터 밖에 있습니다."
        return
    }

    if ($config.ReserveEnabled -or $config.ResolutionEnabled) {
        $warning = "선택한 사각형은 '깨진 부분'으로 처리됩니다.`r`n`r`nX=$($rect.X), Y=$($rect.Y), 너비=$($rect.Width), 높이=$($rect.Height)`r`n`r`n작업 영역 예약/해상도 조정은 이 영역을 쓰지 않도록 만들 수 있습니다. 멀쩡한 영역을 선택했다면 취소하세요."
        $choice = [System.Windows.Forms.MessageBox]::Show($warning, "Display Cutter 적용 확인", "OKCancel", "Warning")
        if ($choice -ne [System.Windows.Forms.DialogResult]::OK) {
            Set-Status "적용을 취소했습니다."
            return
        }
    }

    if ($config.MaskEnabled) {
        New-Mask -Rect $rect
    }

    $reserved = $false
    $edge = Resolve-Edge -Screen $screen -Rect $rect -Setting $config.Edge

    $resolutionMessage = ""
    if ($config.ResolutionEnabled -and $edge) {
        $target = Get-ResolutionForDamage -Screen $screen -Rect $rect -Edge $edge
        if ($target) {
            if ($config.OriginalWidth -le 0 -or $config.OriginalHeight -le 0) {
                $currentMode = Get-CurrentDisplayMode -DeviceName $screen.DeviceName
                if ($currentMode) {
                    $config.OriginalWidth = [int]$currentMode.dmPelsWidth
                    $config.OriginalHeight = [int]$currentMode.dmPelsHeight
                    $script:SavedConfig.OriginalWidth = $config.OriginalWidth
                    $script:SavedConfig.OriginalHeight = $config.OriginalHeight
                }
            }

            $resolutionResult = Set-DisplayResolution -DeviceName $screen.DeviceName -Width $target.Width -Height $target.Height
            $resolutionMessage = $resolutionResult.Message
        } else {
            $resolutionMessage = "남는 영역이 너무 작아 해상도를 바꾸지 않았습니다."
        }
    } elseif ($config.ResolutionEnabled) {
        $resolutionMessage = "해상도 조정은 가장자리에 붙은 손상 영역에서만 적용됩니다."
    }

    if ($config.ReserveEnabled -and $edge) {
        $reserved = Set-AppBarForDamage -Screen $screen -Rect $rect -Edge $edge
    }

    Write-Config -Config $config

    if ($reserved) {
        $message = "적용됨: 마스크와 작업 영역 예약이 켜졌습니다."
    } elseif ($config.MaskEnabled) {
        $message = "적용됨: 마스크가 켜졌습니다. 내부 손상은 작업 영역 예약 없이 가립니다."
    } else {
        $message = "마스크가 꺼져 있습니다. 설정만 저장했습니다."
    }

    if ($resolutionMessage) {
        $message = "$message $resolutionMessage"
    }

    Set-Status $message
}

function Select-DamageArea {
    $screen = Get-SelectedScreen
    $bounds = $screen.Bounds
    $script:SelectionRect = [System.Drawing.Rectangle]::Empty
    $script:SelectionAbsoluteRect = [System.Drawing.Rectangle]::Empty
    $script:SelectionStart = [System.Drawing.Point]::Empty
    $script:SelectionDragging = $false
    $script:SelectionAccepted = $false

    $overlay = New-Object System.Windows.Forms.Form
    $overlay.Text = "Display Cutter 영역 선택"
    $overlay.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $overlay.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $overlay.Bounds = $bounds
    $overlay.BackColor = [System.Drawing.Color]::Black
    $overlay.Opacity = 0.55
    $overlay.TopMost = $true
    $overlay.ShowInTaskbar = $false
    $overlay.Cursor = [System.Windows.Forms.Cursors]::Cross
    $overlay.KeyPreview = $true

    $overlay.Add_KeyDown({
        if ($_.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
            $overlay.Close()
        }
    })

    $overlay.Add_MouseDown({
        $script:SelectionDragging = $true
        $script:SelectionStart = $overlay.PointToScreen([System.Drawing.Point]::new($_.X, $_.Y))
        $localStart = $overlay.PointToClient($script:SelectionStart)
        $script:SelectionRect = [System.Drawing.Rectangle]::new($localStart.X, $localStart.Y, 1, 1)
        $overlay.Invalidate()
    })

    $overlay.Add_MouseMove({
        if ($script:SelectionDragging) {
            $currentScreenPoint = $overlay.PointToScreen([System.Drawing.Point]::new($_.X, $_.Y))
            $startLocal = $overlay.PointToClient($script:SelectionStart)
            $currentLocal = $overlay.PointToClient($currentScreenPoint)
            $x = [Math]::Min($startLocal.X, $currentLocal.X)
            $y = [Math]::Min($startLocal.Y, $currentLocal.Y)
            $w = [Math]::Abs($currentLocal.X - $startLocal.X)
            $h = [Math]::Abs($currentLocal.Y - $startLocal.Y)
            $script:SelectionRect = [System.Drawing.Rectangle]::new($x, $y, [Math]::Max(1, $w), [Math]::Max(1, $h))
            $overlay.Invalidate()
        }
    })

    $overlay.Add_MouseUp({
        if ($script:SelectionDragging) {
            $script:SelectionDragging = $false
            if ($script:SelectionRect.Width -gt 3 -and $script:SelectionRect.Height -gt 3) {
                $topLeft = $overlay.PointToScreen([System.Drawing.Point]::new($script:SelectionRect.Left, $script:SelectionRect.Top))
                $bottomRight = $overlay.PointToScreen([System.Drawing.Point]::new($script:SelectionRect.Right, $script:SelectionRect.Bottom))
                $script:SelectionAbsoluteRect = [System.Drawing.Rectangle]::new(
                    [Math]::Min($topLeft.X, $bottomRight.X),
                    [Math]::Min($topLeft.Y, $bottomRight.Y),
                    [Math]::Abs($bottomRight.X - $topLeft.X),
                    [Math]::Abs($bottomRight.Y - $topLeft.Y)
                )
                $script:SelectionAccepted = $true
                $overlay.Close()
            }
        }
    })

    $overlay.Add_Paint({
        $graphics = $_.Graphics
        $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(255, 70, 180, 255), 3)
        $brush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(80, 70, 180, 255))
        $textBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::White)
        $font = [System.Drawing.Font]::new("Segoe UI", 18, [System.Drawing.FontStyle]::Bold)

        $graphics.DrawString("드래그해서 깨진 영역을 선택하세요. Esc: 취소", $font, $textBrush, 32, 32)

        if (-not $script:SelectionRect.IsEmpty) {
            $graphics.FillRectangle($brush, $script:SelectionRect)
            $graphics.DrawRectangle($pen, $script:SelectionRect)
        }

        $font.Dispose()
        $textBrush.Dispose()
        $brush.Dispose()
        $pen.Dispose()
    })

    $overlay.ShowDialog($script:MainForm) | Out-Null

    if ($script:SelectionAccepted) {
        $absolute = $script:SelectionAbsoluteRect

        $script:Controls.X.Value = [decimal]$absolute.Left
        $script:Controls.Y.Value = [decimal]$absolute.Top
        $script:Controls.Width.Value = [decimal]$absolute.Width
        $script:Controls.Height.Value = [decimal]$absolute.Height
        Set-Status "영역을 선택했습니다. 적용을 누르면 화면에 반영됩니다."
    }

    $overlay.Dispose()
}

function New-Label {
    param(
        [string]$Text,
        [int]$X,
        [int]$Y,
        [int]$Width = 120
    )

    $label = New-Object System.Windows.Forms.Label
    $label.Text = $Text
    $label.Location = [System.Drawing.Point]::new($X, $Y)
    $label.Size = [System.Drawing.Size]::new($Width, 24)
    $label.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
    return $label
}

function New-NumberBox {
    param(
        [int]$X,
        [int]$Y,
        [int]$Minimum,
        [int]$Maximum,
        [int]$Value
    )

    $number = New-Object System.Windows.Forms.NumericUpDown
    $number.Location = [System.Drawing.Point]::new($X, $Y)
    $number.Size = [System.Drawing.Size]::new(110, 24)
    $number.Minimum = [decimal]$Minimum
    $number.Maximum = [decimal]$Maximum
    $number.Value = [decimal]$Value
    $number.DecimalPlaces = 0
    $number.ThousandsSeparator = $true
    return $number
}

function New-MainForm {
    $config = Read-Config
    $script:SavedConfig = $config

    $form = New-Object System.Windows.Forms.Form
    $form.Text = $script:AppName
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.ClientSize = [System.Drawing.Size]::new(520, 430)
    $form.MinimumSize = [System.Drawing.Size]::new(520, 470)
    $form.Font = [System.Drawing.Font]::new("Segoe UI", 9)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = "Display Cutter"
    $title.Font = [System.Drawing.Font]::new("Segoe UI", 18, [System.Drawing.FontStyle]::Bold)
    $title.Location = [System.Drawing.Point]::new(20, 16)
    $title.Size = [System.Drawing.Size]::new(260, 36)
    $form.Controls.Add($title)

    $subtitle = New-Object System.Windows.Forms.Label
    $subtitle.Text = "깨진 화면 영역을 가리고, 가장자리 손상은 Windows 작업 영역에서 제외합니다."
    $subtitle.Location = [System.Drawing.Point]::new(22, 55)
    $subtitle.Size = [System.Drawing.Size]::new(470, 22)
    $form.Controls.Add($subtitle)

    $groupArea = New-Object System.Windows.Forms.GroupBox
    $groupArea.Text = "손상 영역"
    $groupArea.Location = [System.Drawing.Point]::new(20, 90)
    $groupArea.Size = [System.Drawing.Size]::new(475, 145)
    $form.Controls.Add($groupArea)

    $groupArea.Controls.Add((New-Label "모니터" 18 30 80))
    $monitor = New-Object System.Windows.Forms.ComboBox
    $monitor.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
    $monitor.Location = [System.Drawing.Point]::new(105, 29)
    $monitor.Size = [System.Drawing.Size]::new(345, 24)
    for ($i = 0; $i -lt $script:Screens.Count; $i++) {
        $monitor.Items.Add((Get-ScreenLabel -Screen $script:Screens[$i] -Index $i)) | Out-Null
    }
    $groupArea.Controls.Add($monitor)

    $groupArea.Controls.Add((New-Label "X" 18 65 25))
    $xBox = New-NumberBox 45 64 -50000 50000 0
    $groupArea.Controls.Add($xBox)

    $groupArea.Controls.Add((New-Label "Y" 170 65 25))
    $yBox = New-NumberBox 197 64 -50000 50000 0
    $groupArea.Controls.Add($yBox)

    $groupArea.Controls.Add((New-Label "너비" 18 100 45))
    $wBox = New-NumberBox 65 99 1 50000 320
    $groupArea.Controls.Add($wBox)

    $groupArea.Controls.Add((New-Label "높이" 190 100 45))
    $hBox = New-NumberBox 237 99 1 50000 200
    $groupArea.Controls.Add($hBox)

    $selectButton = New-Object System.Windows.Forms.Button
    $selectButton.Text = "화면에서 선택"
    $selectButton.Location = [System.Drawing.Point]::new(335, 97)
    $selectButton.Size = [System.Drawing.Size]::new(115, 28)
    $selectButton.Add_Click({ Select-DamageArea })
    $groupArea.Controls.Add($selectButton)

    $groupOptions = New-Object System.Windows.Forms.GroupBox
    $groupOptions.Text = "동작"
    $groupOptions.Location = [System.Drawing.Point]::new(20, 250)
    $groupOptions.Size = [System.Drawing.Size]::new(475, 125)
    $form.Controls.Add($groupOptions)

    $maskEnabled = New-Object System.Windows.Forms.CheckBox
    $maskEnabled.Text = "깨진 부분을 검은색으로 덮기"
    $maskEnabled.Location = [System.Drawing.Point]::new(18, 27)
    $maskEnabled.Size = [System.Drawing.Size]::new(160, 24)
    $groupOptions.Controls.Add($maskEnabled)

    $reserveEnabled = New-Object System.Windows.Forms.CheckBox
    $reserveEnabled.Text = "비활성화됨: 작업 영역 제외"
    $reserveEnabled.Location = [System.Drawing.Point]::new(185, 27)
    $reserveEnabled.Size = [System.Drawing.Size]::new(135, 24)
    $reserveEnabled.Enabled = $false
    $groupOptions.Controls.Add($reserveEnabled)

    $autoStart = New-Object System.Windows.Forms.CheckBox
    $autoStart.Text = "Windows 시작 시 실행"
    $autoStart.Location = [System.Drawing.Point]::new(18, 55)
    $autoStart.Size = [System.Drawing.Size]::new(165, 24)
    $groupOptions.Controls.Add($autoStart)

    $resolutionEnabled = New-Object System.Windows.Forms.CheckBox
    $resolutionEnabled.Text = "비활성화됨: 해상도 변경"
    $resolutionEnabled.Location = [System.Drawing.Point]::new(18, 83)
    $resolutionEnabled.Size = [System.Drawing.Size]::new(230, 24)
    $resolutionEnabled.Enabled = $false
    $groupOptions.Controls.Add($resolutionEnabled)

    $restoreResolutionButton = New-Object System.Windows.Forms.Button
    $restoreResolutionButton.Text = "해상도 복원"
    $restoreResolutionButton.Location = [System.Drawing.Point]::new(335, 82)
    $restoreResolutionButton.Size = [System.Drawing.Size]::new(115, 28)
    $restoreResolutionButton.Add_Click({ Restore-Resolution })
    $groupOptions.Controls.Add($restoreResolutionButton)

    $groupOptions.Controls.Add((New-Label "예약 방향" 250 55 70))
    $edge = New-Object System.Windows.Forms.ComboBox
    $edge.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
    $edge.Items.AddRange(@("Auto", "왼쪽", "위", "오른쪽", "아래", "안 함"))
    $edge.Location = [System.Drawing.Point]::new(325, 54)
    $edge.Size = [System.Drawing.Size]::new(125, 24)
    $groupOptions.Controls.Add($edge)

    $applyButton = New-Object System.Windows.Forms.Button
    $applyButton.Text = "적용"
    $applyButton.Location = [System.Drawing.Point]::new(235, 390)
    $applyButton.Size = [System.Drawing.Size]::new(80, 30)
    $applyButton.Add_Click({ Apply-DisplayCut })
    $form.Controls.Add($applyButton)

    $hideButton = New-Object System.Windows.Forms.Button
    $hideButton.Text = "트레이로 숨김"
    $hideButton.Location = [System.Drawing.Point]::new(323, 390)
    $hideButton.Size = [System.Drawing.Size]::new(95, 30)
    $hideButton.Add_Click({ $script:MainForm.Hide() })
    $form.Controls.Add($hideButton)

    $exitButton = New-Object System.Windows.Forms.Button
    $exitButton.Text = "종료"
    $exitButton.Location = [System.Drawing.Point]::new(425, 390)
    $exitButton.Size = [System.Drawing.Size]::new(70, 30)
    $exitButton.Add_Click({ Close-App })
    $form.Controls.Add($exitButton)

    $status = New-Object System.Windows.Forms.Label
    $status.Text = "준비됨"
    $status.Location = [System.Drawing.Point]::new(22, 392)
    $status.Size = [System.Drawing.Size]::new(205, 26)
    $status.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
    $form.Controls.Add($status)

    $script:Controls = @{
        Monitor = $monitor
        X = $xBox
        Y = $yBox
        Width = $wBox
        Height = $hBox
        MaskEnabled = $maskEnabled
        ReserveEnabled = $reserveEnabled
        ResolutionEnabled = $resolutionEnabled
        Edge = $edge
        AutoStart = $autoStart
    }
    $script:StatusLabel = $status
    $script:MainForm = $form

    Set-UiFromConfig -Config $config

    $form.Add_FormClosing({
        if ($_.CloseReason -eq [System.Windows.Forms.CloseReason]::UserClosing) {
            $_.Cancel = $true
            $script:MainForm.Hide()
            Set-Status "트레이에 숨겨졌습니다."
        }
    })

    $form.Add_FormClosed({
        Remove-CurrentMask
        Remove-CurrentAppBar
        if ($script:TrayIcon) {
            $script:TrayIcon.Visible = $false
            $script:TrayIcon.Dispose()
        }
    })

    return $form
}

function New-TrayIcon {
    $menu = New-Object System.Windows.Forms.ContextMenuStrip

    $showItem = $menu.Items.Add("열기")
    $showItem.Add_Click({
        $script:MainForm.Show()
        $script:MainForm.WindowState = [System.Windows.Forms.FormWindowState]::Normal
        $script:MainForm.Activate()
    })

    $applyItem = $menu.Items.Add("적용")
    $applyItem.Add_Click({ Apply-DisplayCut })

    $menu.Items.Add("-") | Out-Null

    $exitItem = $menu.Items.Add("종료")
    $exitItem.Add_Click({ Close-App })

    $tray = New-Object System.Windows.Forms.NotifyIcon
    $tray.Text = $script:AppName
    $tray.Icon = [System.Drawing.SystemIcons]::Application
    $tray.ContextMenuStrip = $menu
    $tray.Visible = $true
    $tray.Add_DoubleClick({
        $script:MainForm.Show()
        $script:MainForm.WindowState = [System.Windows.Forms.FormWindowState]::Normal
        $script:MainForm.Activate()
    })

    $script:TrayIcon = $tray
}

function Close-App {
    Remove-CurrentMask
    Remove-CurrentAppBar
    Restore-Resolution -Silent

    if ($script:TrayIcon) {
        $script:TrayIcon.Visible = $false
    }

    [System.Windows.Forms.Application]::Exit()
}

$main = New-MainForm
New-TrayIcon

if ($Minimized) {
    $main.ShowInTaskbar = $false
    $main.Add_Shown({
        Apply-DisplayCut
        $script:MainForm.Hide()
    })
} else {
    $main.ShowInTaskbar = $true
}

[System.Windows.Forms.Application]::Run($main)
