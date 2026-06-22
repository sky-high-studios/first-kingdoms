$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot

$manifestPath = "$projectRoot\GAME_MANIFEST.json"
$taskPath = "$projectRoot\TASK_GRAPH.json"

if (Test-Path $manifestPath) {
  $manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
  Write-Host "Game:" $manifest.title
  Write-Host "Engine:" $manifest.target_engine
  Write-Host "Stage:" $manifest.production_stage
} else {
  Write-Host "Game:" (Split-Path -Leaf $projectRoot)
  Write-Host "Engine: Godot"
}

Write-Host "Project:" $projectRoot

if (Test-Path $taskPath) {
  $tasks = Get-Content $taskPath -Raw | ConvertFrom-Json
  Write-Host ""
  Write-Host "Tasks:"
  $tasks.tasks | Group-Object status | Sort-Object Name | ForEach-Object {
    Write-Host ("  {0}: {1}" -f $_.Name, $_.Count)
  }

  $next = $tasks.tasks | Where-Object { $_.status -eq "pending" -or $_.status -eq "in_progress" } | Select-Object -First 1
  if ($next) {
    Write-Host ""
    Write-Host "Next:" $next.id "-" $next.title
  }
}
