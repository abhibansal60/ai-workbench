# AI Workbench for Windows

Use Windows Terminal and PowerShell 7.5 or newer. Run these once from a normal Windows PowerShell window if needed.

```powershell
winget install -e --id Microsoft.WindowsTerminal
winget install -e --id Microsoft.PowerShell
winget install -e --id Git.Git
```

Open PowerShell 7 in Windows Terminal. Clone the repo and run the installer.

```powershell
git clone https://github.com/abhibansal60/ai-workbench.git "$HOME/source/ai-workbench"
Set-Location "$HOME/source/ai-workbench"
$setup = './.claude/skills/ai-workbench/windows/setup.ps1'
& $setup -InstallTools
uv python install 3.13 --default
```

WinGet installs the CLI tools, Node LTS and VS Code. Some installers prompt for elevation. Check that the uv bin directory precedes the Microsoft Store Python alias if Python opens the Store. For an existing checkout use `git pull --ff-only`. Omit `-InstallTools` to apply just the configuration.

## Bring your own fonts and skills

For matching icons, extract the [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip). Pass the folder containing JetBrainsMonoNerdFont-Regular.ttf and the Bold, Italic and BoldItalic variants. Fonts register for the current user. Sign out and back in if apps cache their font list.

```powershell
& $setup -FontDirectory "$HOME/Downloads/JetBrainsMono" -SkillSource "$HOME/source/skills/skills","$HOME/import/skills"
```

Only pass reviewed folders containing direct child directories with SKILL.md. The installer copies entire skill directories to both Claude and Codex, skips links and existing names, and prefers the first source for duplicates. Keep secrets outside these folders. Review platform-specific shell commands before running a Linux skill. Restart your clients to refresh discovery. To update a copied skill, back up and move its existing directory first.

## What changes

The script adds a default AI Workbench tab in Windows Terminal, loads Starship and zoxide in your PowerShell 7 all-hosts profile, includes delta in Git, colors VS Code and adds a Node Claude status line when none exists. The shared assets live under ~/.ai-workbench. The Terminal and Code settings files are serialized as JSON, so JSONC comments and formatting can change. Check ~/.ai-workbench/backups for timestamped manifests and original files. To undo, restore the originals listed there and remove only newly created files or entries. Packages, fonts and imported skills have separate lifecycles.

Open a fresh tab. Run `dh` for shortcuts, `doctor` for tools, and `fleet` for Tailscale. Run `gh auth login` for local GitHub CLI access. Install and sign into Claude Code, Codex, T3 Code and Tailscale separately. Pair T3 with the environment hosting your phone conversations to see those threads. A Tailscale connection alone does not pair T3. Never copy login tokens or live SQLite databases between machines.

Run `pwsh -NoProfile -File tests/windows.ps1` from the repo root for an isolated two-pass smoke test.
