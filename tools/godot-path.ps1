$candidates = @(
  "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.6.3-stable_win64_console.exe",
  "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.6.3-stable_win64.exe",
  "godot_console",
  "godot"
)

foreach ($candidate in $candidates) {
  if (Test-Path $candidate) {
    Write-Output $candidate
    exit 0
  }

  $command = Get-Command $candidate -ErrorAction SilentlyContinue
  if ($command) {
    Write-Output $command.Source
    exit 0
  }
}

Write-Error "Godot 4 executable was not found. Install Godot or update tools/godot-path.ps1."
exit 1
