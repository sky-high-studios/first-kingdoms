$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$godot = & "$PSScriptRoot\godot-path.ps1" | Select-Object -First 1
Start-Process -FilePath $godot -ArgumentList @("--path", $projectRoot) -WorkingDirectory $projectRoot
