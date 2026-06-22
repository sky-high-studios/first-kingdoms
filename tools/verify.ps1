$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$godot = & "$PSScriptRoot\godot-path.ps1" | Select-Object -First 1

function Invoke-GodotCheck {
  param(
    [string[]]$Arguments,
    [string]$FailureMessage
  )

  $output = & $godot @Arguments 2>&1
  $output | ForEach-Object { Write-Host $_ }
  if ($LASTEXITCODE -ne 0) { throw $FailureMessage }
  if ($output -match "SCRIPT ERROR|Parse Error|ERROR: Failed to load script") {
    throw "$FailureMessage Godot reported script errors."
  }
}

Push-Location $projectRoot
try {
  Write-Host "Godot:" $godot
  Invoke-GodotCheck -Arguments @("--version") -FailureMessage "Godot version check failed."
  Invoke-GodotCheck -Arguments @("--headless", "--path", $projectRoot, "--quit") -FailureMessage "Godot headless project load failed."

  if (Test-Path "$projectRoot\tools\smoke_test.gd") {
    Invoke-GodotCheck -Arguments @("--headless", "--path", $projectRoot, "--script", "res://tools/smoke_test.gd") -FailureMessage "Godot smoke test failed."
  }

  if (Test-Path "$projectRoot\tools\save_load_check.gd") {
    Invoke-GodotCheck -Arguments @("--headless", "--path", $projectRoot, "--script", "res://tools/save_load_check.gd") -FailureMessage "Godot save/load check failed."
  }

  if (Test-Path "$projectRoot\scripts\rules_check.gd") {
    Invoke-GodotCheck -Arguments @("--headless", "--path", $projectRoot, "--script", "res://scripts/rules_check.gd") -FailureMessage "Rules check failed."
  }

  $jsonFiles = @("GAME_MANIFEST.json", "TASK_GRAPH.json", "ASSET_MANIFEST.json") | Where-Object { Test-Path "$projectRoot\$_" }
  if ($jsonFiles.Count -gt 0) {
    $jsonList = ($jsonFiles | ForEach-Object { "'$_'" }) -join ","
    node -e "for (const f of [$jsonList]) JSON.parse(require('fs').readFileSync(f,'utf8')); console.log('json ok')"
    if ($LASTEXITCODE -ne 0) { throw "JSON validation failed." }
  }
}
finally {
  Pop-Location
}
