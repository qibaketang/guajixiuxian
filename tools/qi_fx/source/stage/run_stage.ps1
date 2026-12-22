param(
    [Parameter(Mandatory=$true)][string]$Project,
    [Parameter(Mandatory=$true)][string]$Godot,
    [Parameter(Mandatory=$true)][string]$Output,
    [switch]$Sample
)
$ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot 'stage.gd'
$projectFile = Join-Path $Project 'project.godot'
if (!(Test-Path -LiteralPath $projectFile) -or !(Test-Path -LiteralPath $script) -or !(Test-Path -LiteralPath $Godot)) {
    throw 'Select the Yunhai project, Godot console executable and stage.gd.'
}
[void][System.IO.Directory]::CreateDirectory($Output)
$env:QI_STAGE = (Resolve-Path -LiteralPath $Output).ProviderPath
$save = Join-Path $env:QI_STAGE 'StageReview'
[void][System.IO.Directory]::CreateDirectory($save)
$env:LOCALAPPDATA = $env:APPDATA = $env:TMP = $env:TEMP = $save
$extra = @()
if ($Sample) { $extra = @('--','sample') }
$log = Join-Path $env:QI_STAGE 'stage.log'
& $Godot --path $Project --script $script --position -4600,-3400 --fixed-fps 30 --audio-driver Dummy --disable-vsync --rendering-method gl_compatibility --quit-after 2500 --log-file $log @extra
if ($LASTEXITCODE -ne 0 -or !(Select-String -LiteralPath $log -SimpleMatch 'STAGE PASS' -Quiet)) {
    throw 'Godot stage did not complete. See stage.log in the chosen output directory.'
}
if (!$Sample) {
    [long]$channelBytes = 1280*800*360
    if ((Get-Item -LiteralPath (Join-Path $env:QI_STAGE 'plate.rgb')).Length -ne 3*$channelBytes -or (Get-Item -LiteralPath (Join-Path $env:QI_STAGE 'matte.gray')).Length -ne $channelBytes) {
        throw 'Incomplete plate or matte.'
    }
}
