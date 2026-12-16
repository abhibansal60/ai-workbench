#requires -Version 7.5
[CmdletBinding()]
param([switch]$InstallTools, [string[]]$SkillSource = @(), [string]$FontDirectory,
      [string]$Root = $HOME, [string]$TerminalSettings = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
      [string]$ProfileFile = $PROFILE.CurrentUserAllHosts, [string]$EditorSettings = "$env:APPDATA\Code\User\settings.json")
$ErrorActionPreference = 'Stop'
$skill = (Resolve-Path "$PSScriptRoot/..").Path
$assets = "$skill/assets"
$base = "$Root/.ai-workbench"
$backup = "$base/backups/$(Get-Date -Format yyyyMMdd-HHmmssfff)"
function Save-Text($path, $text) {
    $path = [IO.Path]::GetFullPath($path)
    if (Test-Path -LiteralPath $path) {
        if ([IO.File]::ReadAllText($path) -ceq $text) { return }
        [IO.Directory]::CreateDirectory($backup) | Out-Null
        $copy = Join-Path $backup ([IO.Path]::GetFileName($path) + '-' + [guid]::NewGuid())
        Copy-Item -LiteralPath $path -Destination $copy
        "$path <= $copy" | Add-Content "$backup/manifest.txt"
    }
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path)) | Out-Null
    [IO.File]::WriteAllText($path,$text)
}
function Read-Settings($path) {
    if (Test-Path -LiteralPath $path) {
        return (Get-Content -Raw -LiteralPath $path | ConvertFrom-Json -AsHashtable -DateKind String)
    }
    return @{}
}
if ($InstallTools) {
    foreach ($id in @('Git.Git','GitHub.cli','Starship.Starship','BurntSushi.ripgrep.MSVC','sharkdp.fd',
        'junegunn.fzf','jqlang.jq','dandavison.delta','astral-sh.uv','OpenJS.NodeJS.LTS',
        'Microsoft.VisualStudioCode','eza-community.eza','sharkdp.bat','ajeetdsouza.zoxide')) {
        winget install --id $id -e --source winget --silent --no-upgrade --accept-source-agreements --accept-package-agreements
        if ($LASTEXITCODE) { Write-Warning "Check $id with doctor (winget $LASTEXITCODE)" }
    }
    $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
}
if ($FontDirectory) {
    $fonts = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
    $key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    [IO.Directory]::CreateDirectory($fonts) | Out-Null
    if (!(Test-Path $key)) { New-Item $key -Force | Out-Null }
    foreach ($style in 'Regular','Bold','Italic','BoldItalic') {
        $name = "JetBrainsMonoNerdFont-$style.ttf"
        if (!(Test-Path "$fonts/$name")) { Copy-Item "$FontDirectory/$name" $fonts }
        New-ItemProperty $key -Name "JetBrainsMono Nerd Font $style (TrueType)" -Value "$fonts\$name" -Force | Out-Null
    }
}
foreach ($src in "$assets/starship.toml","$assets/gitconfig-delta.txt","$PSScriptRoot/profile.ps1","$PSScriptRoot/statusline.cjs") {
    Save-Text "$base/$(Split-Path $src -Leaf)" ([IO.File]::ReadAllText($src))
}
$line = '. "$HOME/.ai-workbench/profile.ps1"'
$old = if (Test-Path $ProfileFile) { [IO.File]::ReadAllText($ProfileFile) } else { '' }
if (!$old.Contains($line)) { Save-Text $ProfileFile ($old + [Environment]::NewLine + $line + [Environment]::NewLine) }
if ((Get-Command delta -ErrorAction Ignore) -and (Get-Command git -ErrorAction Ignore)) {
    $gitfile = "$Root/.gitconfig"
    $inc = '~/.ai-workbench/gitconfig-delta.txt'
    $old = if (Test-Path $gitfile) { [IO.File]::ReadAllText($gitfile) } else { '' }
    if (!$old.Contains($inc)) { Save-Text $gitfile ("[include]" + [Environment]::NewLine + "    path = $inc" + [Environment]::NewLine + $old) }
}
$palette = Get-Content "$assets/AI-Workbench.palette" | Where-Object { $_ -match '=' } | ConvertFrom-StringData
$colors = @{}
foreach ($entry in $palette) { $colors += $entry }
if (Test-Path $TerminalSettings) {
    $wt = Read-Settings $TerminalSettings
    $scheme = @{name='AI Workbench';background=$colors.Background;foreground=$colors.Foreground;cursorColor=$colors.Cursor;selectionBackground='#50357a'}
    $i = 0
    foreach ($name in 'black','red','green','yellow','blue','purple','cyan','white','brightBlack','brightRed','brightGreen','brightYellow','brightBlue','brightPurple','brightCyan','brightWhite') {
        $scheme[$name] = $colors["Color$i"]
        $i++
    }
    $guid = '{a33fc059-956a-4075-9a31-927af1aba281}'
    $tab = @{guid=$guid;name='AI Workbench';commandline='pwsh.exe -NoLogo';colorScheme=$scheme.name;startingDirectory='%USERPROFILE%';cursorShape='bar';padding='12, 10'}
    if ($FontDirectory -or (Test-Path "$env:LOCALAPPDATA/Microsoft/Windows/Fonts/JetBrainsMonoNerdFont-Regular.ttf")) {
        $tab.font = @{face='JetBrainsMono Nerd Font';size=12}
    }
    $wt.schemes = @($wt.schemes | Where-Object { $_ -and $_.name -ne $scheme.name }) + @($scheme)
    $wt.profiles ??= @{}
    $wt.profiles.list = @($wt.profiles.list | Where-Object { $_ -and $_.guid -ne $guid }) + @($tab)
    $wt.defaultProfile = $guid
    Save-Text $TerminalSettings ($wt | ConvertTo-Json -Depth 100)
}
$editor = Read-Settings $EditorSettings
$editor['workbench.colorCustomizations'] ??= @{}
$ui = $editor['workbench.colorCustomizations']
foreach ($key in 'editor.background','terminal.background','sideBar.background') { $ui[$key] = $colors.Background }
$ui['editorCursor.foreground'] = $colors.Cursor
$ui['statusBar.background'] = '#321460'
$ui['activityBar.activeBorder'] = $colors.Color6
$ui['terminal.foreground'] = $colors.Foreground
$editor['terminal.integrated.defaultProfile.windows'] = 'PowerShell'
if ($FontDirectory) { $editor['editor.fontFamily'] = "'JetBrainsMono Nerd Font', Consolas, monospace" }
Save-Text $EditorSettings ($editor | ConvertTo-Json -Depth 100)
$cfg = "$Root/.claude/settings.json"
$claude = Read-Settings $cfg
if (!$claude.statusLine -and (Get-Command node -ErrorAction Ignore)) {
    $claude.statusLine = @{type='command';command=('node "' + $base.Replace('\','/') + '/statusline.cjs"')}
    Save-Text $cfg ($claude | ConvertTo-Json -Depth 100)
}
foreach ($agent in 'codex','claude') {
    $dest = "$Root/.$agent/skills"
    [IO.Directory]::CreateDirectory($dest) | Out-Null
    $dirs = @(Get-Item $skill)
    foreach ($source in $SkillSource) { $dirs += @(Get-ChildItem -LiteralPath $source -Directory) }
    foreach ($dir in $dirs) {
        if (!(Test-Path "$($dir.FullName)/SKILL.md") -or (Test-Path -LiteralPath "$dest/$($dir.Name)")) { continue }
        if (($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            (Get-ChildItem $dir.FullName -Recurse -Force -Attributes ReparsePoint | Select-Object -First 1)) { Write-Warning "Skipped linked skill $dir"; continue }
        Copy-Item -LiteralPath $dir.FullName -Destination $dest -Recurse
    }
}
if (Test-Path $backup) { "Backups: $backup" }
'Open a new PowerShell 7 tab and run doctor and dh.'
