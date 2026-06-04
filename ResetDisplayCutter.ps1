Add-Type @"
using System;
using System.Runtime.InteropServices;

public static class DisplayResetNative
{
    public const int ENUM_CURRENT_SETTINGS = -1;
    public const int CDS_UPDATEREGISTRY = 0x00000001;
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

    public static DEVMODE NewDevMode()
    {
        DEVMODE mode = new DEVMODE();
        mode.dmDeviceName = new string(new char[32]);
        mode.dmFormName = new string(new char[32]);
        mode.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        return mode;
    }
}
"@

$ErrorActionPreference = "Continue"
$configPath = Join-Path $env:APPDATA "DisplayCutter\config.json"

Write-Host "Display Cutter emergency reset"
Write-Host ""

if (Test-Path $configPath) {
    try {
        $config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
        if ($config.OriginalWidth -gt 0 -and $config.OriginalHeight -gt 0 -and $config.MonitorDeviceName) {
            Write-Host "Restoring saved resolution $($config.OriginalWidth)x$($config.OriginalHeight)..."
            $mode = [DisplayResetNative]::NewDevMode()
            if ([DisplayResetNative]::EnumDisplaySettings($config.MonitorDeviceName, [DisplayResetNative]::ENUM_CURRENT_SETTINGS, [ref]$mode)) {
                $mode.dmPelsWidth = [int]$config.OriginalWidth
                $mode.dmPelsHeight = [int]$config.OriginalHeight
                $mode.dmFields = $mode.dmFields -bor [DisplayResetNative]::DM_PELSWIDTH -bor [DisplayResetNative]::DM_PELSHEIGHT
                $result = [DisplayResetNative]::ChangeDisplaySettingsEx($config.MonitorDeviceName, [ref]$mode, [IntPtr]::Zero, [DisplayResetNative]::CDS_UPDATEREGISTRY, [IntPtr]::Zero)
                Write-Host "Resolution restore result: $result"
            }
        }

        $config.MaskEnabled = $false
        $config.ReserveEnabled = $false
        $config.ResolutionEnabled = $false
        $config.OriginalWidth = 0
        $config.OriginalHeight = 0
        $config.AutoStart = $false
        $config | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $configPath -Encoding UTF8
        Write-Host "Saved config disabled."
    } catch {
        Write-Host "Could not read or update config: $($_.Exception.Message)"
    }
}

Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "DisplayCutter" -ErrorAction SilentlyContinue
Write-Host "Startup entry removed."

$ownPid = $PID
$processes = Get-CimInstance Win32_Process |
    Where-Object {
        $_.ProcessId -ne $ownPid -and
        $_.CommandLine -and
        $_.CommandLine -match "DisplayCutter\.ps1|DisplayCutter\.vbs"
    }

foreach ($process in $processes) {
    Write-Host "Stopping PID $($process.ProcessId): $($process.Name)"
    Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
}

Write-Host "Restarting Explorer so Windows recalculates usable screen area..."
Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Start-Process explorer.exe

Write-Host ""
Write-Host "Done. If a screen area is still unavailable, sign out of Windows and sign back in, then set Display resolution to Recommended."
