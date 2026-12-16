$env:STARSHIP_CONFIG = "$PSScriptRoot/starship.toml"
if (Get-Command starship -ErrorAction Ignore) { Invoke-Expression (& starship init powershell) }
if (Get-Command zoxide -ErrorAction Ignore) { Invoke-Expression (& zoxide init powershell | Out-String) }
function cc { claude @args }
function ccc { claude --continue @args }
function ccr { claude --resume @args }
function cx { codex @args }
function cxc { codex resume --last @args }
function cxr { codex resume @args }
function gs { git status -sb @args }
function gd { git diff @args }
function glog { git log --oneline --graph --decorate -20 @args }
function ll { eza -la --icons=auto --git @args }
function pbcopy { $input | Set-Clipboard }
function pbpaste { Get-Clipboard }
function fleet { tailscale status }
function doctor {
    foreach ($tool in 'git','gh','starship','delta','zoxide','bat','eza','fzf','rg','fd','jq','uv','python','node','code','claude','codex','tailscale') {
        $path = (Get-Command $tool -ErrorAction Ignore | Select-Object -First 1).Source
        '{0,-12} {1}' -f $tool, ($path ?? 'missing')
    }
    foreach ($agent in 'claude','codex') {
        $skills = Get-ChildItem "$HOME/.$agent/skills/*/SKILL.md" -ErrorAction Ignore
        "$agent skills: $(@($skills).Count)"
    }
    if (Get-Command gh -ErrorAction Ignore) {
        gh auth status *> $null
        if ($LASTEXITCODE) { 'GitHub CLI needs gh auth login' }
    }
}
function dh {
    'Claude  cc / ccc continue / ccr resume'
    'Codex   cx / cxc continue / cxr resume'
    'Git     gs status / gd diff / glog history'
    'Files   ll list / z jump / zi fuzzy jump / bat preview / rg search'
    'Host    fleet Tailscale / doctor tools / pbcopy / pbpaste'
}
