# Local Windows export — same preset/path as CI (build/ToTheMoon.exe).
# Requires Godot 4.6.2 editor + export templates (downloads if missing).
param(
	[string]$GodotVersion = "4.6.2",
	[string]$GodotRelease = "stable",
	[string]$ProjectPath = (Split-Path -Parent $PSScriptRoot),
	[string]$ExportPreset = "Windows Desktop",
	[string]$ExportPath = "build/ToTheMoon.exe"
)

$ErrorActionPreference = "Stop"
$tag = "$GodotVersion-$GodotRelease"
$installDir = Join-Path $env:TEMP "godot-$tag"
New-Item -ItemType Directory -Force -Path $installDir, (Join-Path $ProjectPath "build") | Out-Null

$editorZip = "Godot_v${GodotVersion}-${GodotRelease}_win64.exe.zip"
$editorPath = Join-Path $installDir $editorZip
if (-not (Test-Path $editorPath)) {
	Write-Host "Downloading Godot $tag editor..."
	Invoke-WebRequest -Uri "https://github.com/godotengine/godot/releases/download/$tag/$editorZip" -OutFile $editorPath
}
Expand-Archive -Path $editorPath -DestinationPath $installDir -Force
$godotExe = Get-ChildItem -Path $installDir -Filter "Godot_v*.exe" | Select-Object -First 1
if (-not $godotExe) {
	throw "Godot editor binary not found in $installDir"
}

$templatesTpz = "Godot_v${GodotVersion}-${GodotRelease}_export_templates.tpz"
$tpzPath = Join-Path $installDir $templatesTpz
if (-not (Test-Path $tpzPath)) {
	Write-Host "Downloading export templates..."
	Invoke-WebRequest -Uri "https://github.com/godotengine/godot/releases/download/$tag/$templatesTpz" -OutFile $tpzPath
}
$templatesDir = Join-Path $env:APPDATA "Godot/export_templates/$GodotVersion.$GodotRelease"
New-Item -ItemType Directory -Force -Path $templatesDir | Out-Null
$tpzZip = "$tpzPath.zip"
Copy-Item -Path $tpzPath -Destination $tpzZip -Force
Expand-Archive -Path $tpzZip -DestinationPath $templatesDir -Force

Write-Host "Exporting $ExportPreset -> $ExportPath"
& $godotExe.FullName --headless --path $ProjectPath --export-release $ExportPreset $ExportPath
$out = Join-Path $ProjectPath $ExportPath
if (-not (Test-Path $out)) {
	throw "Export failed: $out was not created."
}
Get-Item $out | Format-List FullName, Length, LastWriteTime
