# Dotfiles

Personal dotfiles for a Debian 13 VPS dev environment.

## Quick Start

```bash
git clone https://github.com/Chibdanam/dotfiles.git ~/dev/dotfiles
cd ~/dev/dotfiles
git switch personal       # or professional: the machine's layer, see Branches
./install.sh all
```

Requires `sudo` access (used by the `apt` and `nvim` modules) and an
internet connection.

## Modular Installation

Install specific components:

```bash
./install.sh apt        # System dependencies (build-essential, curl, etc.)
./install.sh docker     # Docker Engine + compose + buildx (not on WSL)
./install.sh zsh        # Zsh + oh-my-posh
./install.sh herdr      # Herdr terminal workspace manager
./install.sh nvim       # Neovim
./install.sh mise       # mise runtime manager
./install.sh node       # Node.js LTS + bun + pnpm + npm packages
./install.sh rust       # Rust toolchain (rustup)
./install.sh tools      # zoxide, delta, lazygit, gh, macchina, ...
./install.sh claude     # Claude Code global config + skills
./install.sh ssh        # SSH keys (GitHub, commit signing) and ~/.ssh/config
./install.sh git        # Git configuration
./install.sh dotfiles   # Copy all config files
```

Or combine:

```bash
./install.sh apt zsh nvim
```

oh-my-posh intentionally inherits colors from the SSH client terminal.

`init-vscode` (from `bin/`, on PATH after the `dotfiles` module), run anywhere inside a .NET git repository, sets that repository up for attach-debugging from VS Code, at its root: the apps keep starting from a terminal (`dotnet run`, mise) and VS Code only attaches. It writes `.vscode/running-apps.sh` and merges two "Attach" entries into `.vscode/launch.json`: a picker of the repo's running apps not yet debugged, labelled by project and naming the session after it, plus the C# extension's own process picker as a fallback. It only reports until it is given `--apply`; re-running it is a no-op, it only refreshes what it marked as its own. It ends by checking what attaching depends on: `kernel.yama.ptrace_scope` must be 0 (Ubuntu ships 1, which makes every attach bind nothing) and the C# and Tasks Shell Input extensions must be installed on the WSL side.

Herdr is the terminal workspace manager (shell shortcut `f`). The `herdr` module installs the binary from herdr.dev, and its config plus space sessionizer live in `config/herdr/` (copied by the `dotfiles` module). Runtime state (sockets, logs, `session.json`, worktrees) is intentionally not versioned.

Every module looks at what is in place before acting, so the install can be run again at any time: what is there is kept, what is missing is added, and the run ends with the "Action items" still open (a key to register, an account to log in). `./install.sh --yes all` (or `DOTFILES_UNATTENDED=1`) asks nothing: defaults everywhere and keys without passphrase, for a machine nobody sits at.

The `docker` module installs Docker Engine from Docker's apt repository and puts the user in the `docker` group, which amounts to root on the machine. On WSL it does nothing: Docker comes from Docker Desktop there.

The `ssh` module creates a key for GitHub, with its `~/.ssh/config` entry, unless that file already names the host, and one for signing commits, unless git already names one. Keys are named `id_<type>_<service>_<machine>[_<usage>]`, words joined by `-` inside a part: `id_ed25519_github_vps-cogo` and `id_ed25519_github_vps-cogo_signing` on the machine `vps-cogo`. `<machine>` is `DOTFILES_MACHINE`, or the short hostname in lower case. Public bootstrap downloads use HTTPS, so a fresh shell works before the GitHub key is registered.

The `git` module keeps the identity already in place; a machine without one takes `DOTFILES_GIT_NAME` and `DOTFILES_GIT_EMAIL`, or asks. It turns on signed commits and tags with the signing key, unless `~/.gitconfig.local` already names one.

The `claude` module installs user-scoped Claude Code configuration into `~/.claude/`. The default settings disable Claude attribution in commits and pull requests, run in auto mode, ask for approval only on a short list of destructive or remote commands (`rm -rf`, `sudo`, force push, `git reset --hard`, `ssh`…), and block reading secrets outright. `settings.json` and `CLAUDE.md` are copied as-is (or merged with their `.local` layer, see [Branches](#branches)) and overwritten on every install: settings saved by `/effort`, `/model` or `/config` must be reported into the tracked file to survive.

After generating `settings.json` and copying `CLAUDE.md`, the module re-runs the Claude integrations of herdr (`herdr integration install claude`) and rtk (`rtk init -g`) when those tools are installed, so their hooks and `CLAUDE.md` blocks survive every install. Their output is owned by each tool and not versioned here.

## Machine-local configuration

Tracked config files are overwritten on each install. What differs per machine and must stay out of git (identity, secrets, pins, roots) lives in an untracked local file that is seeded once from a template and never overwritten afterwards; what differs per machine and is worth versioning goes in a layer branch (see [Branches](#branches)).

| Live file | Purpose | Template | Seeded by |
|-----------|---------|----------|-----------|
| `~/.gitconfig.local` | git identity, gh credential helpers, `[personal]` identity for `gsp` | `config/git/gitconfig.local.example` | `git` module (seed-once) |
| `~/.config/zsh/fuzzy-dir.local.txt` | extra sessionizer roots (herdr `f` and its `prefix + j` bind) | `config/zsh/fuzzy-dir.example.txt` | `dotfiles` module (seed-once) |
| `~/.config/zsh/.secrets.zsh` | tokens / API keys | `config/zsh/secrets.zsh.example` | manual (`cp` + `chmod 600`) |
| `~/.config/mise/config.toml` | mise tool pins, incl. extra work-only dotnet tools | — | `mise use --global` (manual) |
| `~/.config/zsh/*.zsh` (any extra file) | free-form machine-local zsh — auto-sourced by the `.zshrc` glob, never deleted by installs | — | manual |

## Branches

| Branch | Content | Installed on |
|--------|---------|--------------|
| `develop` | the shared baseline (default branch) | nothing as is |
| `personal` | `develop` + the personal layer | personal machines |
| `professional` | `develop` + the work layer | work machines |

A layer branch only adds files on top of `develop` and never edits a shared file, so it always rebases without conflicts. Every change that is not specific to one kind of machine is made on `develop`, then each layer is rebased onto it:

```bash
git switch develop
git pull --ff-only
# edit, commit
git push origin develop
git switch professional   # the machine's layer
git rebase develop
git push --force-with-lease origin professional
```

`develop` is protected on GitHub: no force push, no deletion. Each rebase rewrites the layer branch, so another clone on that layer resyncs with `git fetch` then `git reset --hard origin/<layer>`.

Where a layer needs to change a shared file, it ships a tracked `.local` variant next to it: what the variant redefines wins, the rest is appended. `develop` has none of them, and installs behave as if the mechanism did not exist.

| Layer file | Applied by | Rule |
|------------|------------|------|
| `config/claude/settings.local.json` | `claude` module | deep merge into `settings.json`: a key it sets wins, objects merge key by key, arrays gain its entries; `${HOME}` in the result becomes the installing account's home |
| `config/claude/CLAUDE.local.md` | `claude` module | merged by `## ` section: a repeated heading replaces the shared section, new headings are appended; text above its first `## ` is not merged |
| `scripts/modules/<module>.local.sh` | `install.sh`, right after `<module>` | extra install steps |
| `config/zsh/*.local.zsh` | `.zshrc`, after every other `*.zsh` | redefinitions win |

New files need no mechanism: skills, commands and `config/zsh/*.zsh` are picked up by the existing copy steps. The global gitignore ignores `CLAUDE.local.md`, so the first commit of `config/claude/CLAUDE.local.md` takes `git add -f`.


## What's Included

### Tools Installed

#### Shell & Terminal

| Tool | Installation | Description |
|------|--------------|-------------|
| zsh | apt | Shell with zinit plugin manager |
| oh-my-posh | curl | Prompt that inherits terminal colors |
| herdr | curl | Terminal workspace manager |

#### Editor

| Tool | Installation | Description |
|------|--------------|-------------|
| neovim | GitHub release | Text editor (0.11+) |

#### Runtime Managers / Toolchains

| Tool | Installation | Description |
|------|--------------|-------------|
| mise | curl | Polyglot runtime manager |
| rustup | curl | Rust toolchain installer (provides cargo, rustc, rustfmt, clippy) |

#### JavaScript

| Tool | Installation | Description |
|------|--------------|-------------|
| Node.js LTS | mise | JavaScript runtime |
| bun | mise | JavaScript runtime/bundler |
| pnpm | mise | Fast package manager |
| tree-sitter-cli | npm | Parser builder for nvim-treesitter v1 |

#### CLI Tools

| Tool | Installation | Description |
|------|--------------|-------------|
| claude code | curl | AI coding assistant |
| rtk | mise (github) | Compresses command output for Claude Code |
| opencode | curl | AI coding assistant (OpenCode 2) |
| zoxide | mise | Smart cd |
| delta | mise | Git diff viewer |
| lazygit | mise | Git TUI |
| bottom | mise | System monitor (`btm`) |
| lazydocker | mise | Docker TUI |
| bruno | mise (npm) | API collection runner (`bru`) |
| uv | mise | Python package manager; backs mise's `pipx:` tools |
| claude-swap | mise (pipx) | Switch between Claude accounts |
| gh | mise | GitHub CLI |
| colorscript | git/make | shell-color-scripts; decorative blocks in snacks dashboard |
| macchina | cargo | Rust-based system info fetch (aliased to `fetch`) |
| fzf | apt | Fuzzy finder |
| eza | apt | Modern ls |
| bat | apt | Cat with syntax highlighting |
| ripgrep | apt | Fast grep |
| fd | apt | Fast find |

### Neovim Plugins

| Plugin | Role |
|--------|------|
| vim.pack (built in, Neovim 0.12+) | Plugin manager |
| blink.cmp | Completion (Rust-backed) |
| supermaven-nvim | Inline AI completions (ghost text) |
| snacks.nvim | picker, explorer, dashboard, bigfile, quickfile |
| mini.nvim | pairs, surround, statusline, tabline, icons |
| nvim-treesitter (v1 main) | Syntax highlighting + indent |
| nvim-lspconfig + mason + mason-lspconfig | LSP wiring |
| mason-tool-installer | Auto-installs stylua / prettier / shfmt |
| conform.nvim | Format-on-save |
| which-key.nvim | Keybinding hints |

**LSP servers** (auto-installed via mason): `ts_ls`, `rust_analyzer`, `lua_ls`, `bashls`.
**Formatters** (auto-installed via mason-tool-installer): `stylua`, `prettier`, `shfmt`. `rustfmt` comes from the Rust toolchain.

**Supermaven** needs a one-time activation: run `:SupermavenUseFree` in nvim (or `:SupermavenUsePro` with a Pro account) and follow the link. Inline suggestions: `<Tab>` accept, `<S-Tab>` accept word, `<C-]>` dismiss.

### Key Bindings

#### Herdr (prefix: Ctrl+A)
| Key | Action |
|-----|--------|
| `prefix + j` | Space sessionizer in a pane (select `~/dev` project, focus/create space) |
| `prefix + \|` | Split vertical |
| `prefix + -` | Split horizontal |
| `Ctrl + h/j/k/l` | Focus pane left/down/up/right |
| `prefix + r` | Resize mode (then arrows/hjkl, esc to exit) |
| `prefix + c / n / p` | New / next / previous tab |
| `prefix + 1..9` or `Alt + 1..9` | Switch to tab N |
| `prefix + Shift + g` | New git worktree |
| `prefix + Shift + o` | Open git worktree |
| `Ctrl + b` | Toggle sidebar |

#### Neovim (leader: Space)
| Key | Action |
|-----|--------|
| `Space + Space` | Find files (snacks.picker) |
| `Space + sg` | Live grep (snacks.picker) |
| `Space + e` | Toggle file explorer (snacks.explorer, right-side) |
| `Space + bd` | Close buffer |
| `Space + o` | Toggle statusline visibility |
| `Shift + h/l` | Previous/next buffer (also switches tab in mini.tabline) |
| `gd` | Go to definition (LSP) |
| `gr` | Find references (LSP) |
| `K` | Hover docs (LSP) |
| `Space + ca` | Code action (LSP) |
| `Space + rn` | Rename symbol (LSP) |

#### Zsh
| Key | Action |
|-----|--------|
| `f` | Herdr space sessionizer (select `~/dev` project, focus/create space with Claude/run/vim tabs) |
| `ff` | Fuzzy find files, open in nvim |
| `z <dir>` | Smart cd with zoxide |
| `update-all` | Run every updater (apt, mise, Claude Code, herdr, opencode, rustup, snap, zinit, nvim plugins); a failing step doesn't stop the rest, the summary lists ok / skipped / failed |

### WSL Integration

Installed by the `dotfiles` module only when `/proc/version` reports WSL.

| Helper | Description |
|--------|-------------|
| `ii [path ...]` | PowerShell's `Invoke-Item` from inside WSL: reveals the path in Windows Explorer. A directory opens itself, a file opens its parent folder with the file selected. `-o`/`--open` hands the path to its default Windows app instead. Defaults to `.` |

`ii` translates WSL paths with `wslpath -w`, so both `/mnt/c/...` and paths on
the distro filesystem (`\\wsl.localhost\...`) work. URLs and shell handlers
(`ii shell:Downloads`) are passed through untouched.

`winbrowser url|path ...` opens links in the Windows default browser. It is
`$BROWSER` (`.zshenv`) and the xdg handler of `http`, `https` and `text/html`
(`~/.local/share/applications/winbrowser.desktop`, set with `xdg-mime default`),
so `xdg-open`, `gh`, `az login`, Python's `webbrowser`... never start the Linux
Chrome under WSLg. URLs reach the browser untouched through
`rundll32 url.dll,FileProtocolHandler`; local files become `file://wsl.localhost/...`
URLs. `localhost` dev servers are reachable from Windows with `networkingMode=mirrored`
or the default localhost forwarding.

`config/vscode/machine-settings.json` goes to `~/.vscode-server/data/Machine/settings.json`:
the yellow title bar and side bar that set WSL windows apart, with a light and a dark
variant (`[*Light*]` / `[*Dark*]`) so it follows the Windows color scheme. On a native
Linux box, reached from VS Code over SSH, `config/vscode/machine-settings-ssh.json` goes
there instead: the same tint in orange.

On that SSH box, the `dotfiles` module also puts `bin/code` in `~/.local/bin`: `code <path>`
from any terminal there (`az ssh`, herdr), not only VS Code's integrated one, opens the path
in a new window of the laptop's VS Code. It goes through a Remote-SSH window already
connected to the machine: it finds the newest `vscode-ipc-*.sock` a server of
`~/.vscode-server` listens on and hands it to that server's `bin/remote-cli/code`. With no
window connected, it falls back to another `code` on PATH if any, else prints the
`code --remote ssh-remote+<host> <path>` command to run from the laptop.

## Directory Structure

```
dotfiles/
├── install.sh              # Main install script
├── bin/                    # Helper executables, copied to ~/.local/bin
├── config/
│   ├── git/.gitconfig
│   ├── claude/             # Claude Code global config and skills
│   ├── lazygit/config.yml
│   ├── nvim/               # Neovim config
│   ├── ohmyposh/zen.toml   # Prompt theme
│   ├── herdr/              # Herdr config + space sessionizer
│   ├── vscode/             # VS Code machine settings of the WSL and SSH remotes
│   └── zsh/                # Zsh configs
├── scripts/
│   └── modules/            # Install modules
```

## Troubleshooting

A module that fails (network blip, transient apt failure, a package missing
upstream) does not stop the install: the modules after it still run, and the
end of the run lists the failed ones with the command that re-runs them. It's
safe to just re-run:

```bash
./install.sh all          # picks up where it left off
./install.sh <module>     # or re-run a single module
```

Every module is idempotent — already-installed tools are detected via
`command -v` and skipped, and `./install.sh dotfiles` sweeps stale
configs before copying so removing a plugin upstream actually
removes it from `~/.config/nvim`.

`gh auth login` is interactive and must be run manually.

## Requirements

- Debian 13
- sudo access
- Internet connection

## License

MIT
