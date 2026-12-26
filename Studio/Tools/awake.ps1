# REAL OR FAKE - keeps the monitor on for so many seconds, and lays the Studio window on top. Without a picture on the monitor Studio draws nothing: tests with animations fail, and nobody can take pictures.
#   powershell -NoProfile -ExecutionPolicy Bypass -File Studio/Tools/awake.ps1 -Seconds 1800
# Changes no setting. Ends by itself, or as soon as the file awake.stop is there.
param([int]$Seconds = 600)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class Stay {
	[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);
	[DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
	[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint f);
}
"@
$stop = Join-Path $PSScriptRoot "awake.stop"
if (Test-Path $stop) { Remove-Item $stop }
[Stay]::mouse_event(1, 1, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 60; [Stay]::mouse_event(1, -1, 0, 0, [UIntPtr]::Zero) # one pixel to the right and back wakes the monitor
$studio = Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if ($studio) { foreach ($z in -1, -2) { [void][Stay]::SetWindowPos($studio.MainWindowHandle, [IntPtr]$z, 0, 0, 0, 0, 0x13) } }
$till = (Get-Date).AddSeconds($Seconds)
while ((Get-Date) -lt $till -and -not (Test-Path $stop)) { [void][Stay]::SetThreadExecutionState([uint32]"0x80000003"); Start-Sleep -Milliseconds 1000 }
[void][Stay]::SetThreadExecutionState([uint32]"0x80000000")
