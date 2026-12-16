#requires -Version 7.5
$ErrorActionPreference = 'Stop'
$tmp = New-TemporaryFile
$root = "$($tmp.FullName).workbench"
New-Item -ItemType Directory $root | Out-Null
try {
    $options = @{Root=$root;ProfileFile="$root/profile.ps1";TerminalSettings="$root/wt.json";EditorSettings="$root/code.json";SkillSource="$root/import"}
    New-Item -ItemType Directory "$root/import/demo","$root/.claude" | Out-Null
    'sample' | Set-Content "$root/import/demo/SKILL.md"
    '{"profiles":{"list":[{"name":"Keep"}]}}' | Set-Content "$root/wt.json"
    '{"editor.fontSize":15}' | Set-Content "$root/code.json"
    '{"statusLine":{"command":"keep"}}' | Set-Content "$root/.claude/settings.json"
    1..2 | ForEach-Object { & "$PSScriptRoot/../.claude/skills/ai-workbench/windows/setup.ps1" @options }
    $wt = Get-Content "$root/wt.json" -Raw | ConvertFrom-Json
    if ($wt.profiles.list.Count -ne 2 -or $wt.profiles.list[0].name -ne 'Keep' -or $wt.schemes.Count -ne 1 -or $wt.schemes[0].green -ne '#39ff14') { throw 'Terminal merge failed' }
    if ((Get-Content "$root/code.json" -Raw | ConvertFrom-Json).'editor.fontSize' -ne 15) { throw 'Editor merge failed' }
    if ((Get-Content "$root/.claude/settings.json" -Raw | ConvertFrom-Json).statusLine.command -ne 'keep') { throw 'Status line overwritten' }
    if (@(Select-String -Path "$root/profile.ps1" -Pattern 'profile.ps1').Count -ne 1) { throw 'Duplicate profile' }
    foreach ($agent in 'codex','claude') {
        if (!(Test-Path "$root/.$agent/skills/demo/SKILL.md")) { throw 'Skill missing' }
    }
    'Windows smoke test passed'
} finally {
    if ((Resolve-Path $root).Path -eq "$($tmp.FullName).workbench") { Remove-Item -LiteralPath $root -Recurse -Force }
    Remove-Item -LiteralPath $tmp.FullName
}
