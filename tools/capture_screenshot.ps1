param(
  [string]$CaptureScript = "res://tools/capture_slice.gd"
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$godot = & "$PSScriptRoot\godot-path.ps1" | Select-Object -First 1

Push-Location $projectRoot
try {
  & $godot --path $projectRoot --script $CaptureScript
  if ($LASTEXITCODE -ne 0) { throw "Godot screenshot capture failed." }
}
finally {
  Pop-Location
}
