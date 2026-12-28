# CLAUDE.md — chezmoi dotfiles

This is a personal dotfiles repository managed by [chezmoi](https://www.chezmoi.io/).

## Target environments

Four named locations, auto-detected in `.chezmoi.toml.tmpl`:

| Location | Description | Detection |
|---|---|---|
| `desktop` | personal machines: macOS and Fedora 45 Silverblue (default) | fallback |
| `lxplus` | CERN lxplus cluster | hostname matches `lxplus\d+\.cern\.ch` |
| `clip` | Vienna VBC cluster CBE next (`ssh cbe.next`) | hostname ends in `.clip.vbc.ac.at` |
| `cmsconnect` | CMS Connect submit node (`ssh cmsconnect`, `login.uscms.org`) | hostname is `cmscon.hep.wisc.edu` |

The detected location is stored as `.location` and used throughout templates.

## Chezmoi naming conventions

| Prefix/suffix | Meaning |
|---|---|
| `private_dot_*` | maps to `~/.*` with mode 0600 |
| `dot_*` | maps to `~/.*` (world-readable) |
| `executable_*` | applied file gets executable bit |
| `*.tmpl` | rendered as a Go template before applying |
| `run_once_after_*.sh` | script run once after `chezmoi apply` |

## Template patterns

Templates use Go template syntax. Common idioms in this repo:

```
{{ if eq .chezmoi.os "darwin" }} ... {{ end }}        # macOS vs Linux
{{ if eq .location "desktop" }} ... {{ end }}          # per-environment blocks
{{ if hasPrefix "/afs" .chezmoi.homeDir }} ... {{ end }} # AFS home detection (prefix first!)
```

The `.location` variable comes from `.chezmoi.toml.tmpl` and must be one of the four values above.
`desktop` does not imply macOS — check `.chezmoi.os` separately.

## External binaries

`.chezmoiexternal.toml.tmpl` manages binaries downloaded to `~/.local/bin/`:

- All platforms: uv, uvx, bat, bat-extras, fd, rg, dust, hyperfine, sd, git-cliff, zoxide, btm, procs, tldr, gping, glow
- Linux only (macOS uses MacPorts): fzf, direnv, starship, gh, eza, glab
- iTerm2 shell integration scripts (`~/.iterm2_shell_integration.{zsh,bash}`) and the
  utilities (`imgcat`, `it2copy`, ...) in `~/.iterm2/` (an `exact` archive of the
  repo's `utilities/` dir, added to `PATH` inside iTerm2 by `shellrc`)
- `$target` is the Rust triple; Linux always uses the static `musl` builds
- Asset names are matched with globs (`bat-*-%s.tar.gz`) and versioned archive
  directories are removed with `stripComponents = 1`, so no version lookups are needed
- Rust tools with the standard layout are a single `range list (list name repo pattern)` entry
- All entries have a weekly refresh period; `gitHub.refreshPeriod` in `.chezmoi.toml.tmpl`
  caches API results to stay under GitHub's anonymous rate limit
  (or run with `GITHUB_TOKEN=$(gh auth token)`)

## Key files

| File | Purpose |
|---|---|
| `.chezmoi.toml.tmpl` | chezmoi config; defines `.location` and other variables |
| `.chezmoiexternal.toml.tmpl` | external binary downloads |
| `.chezmoiignore.tmpl` | files excluded per location |
| `.chezmoitemplates/shellrc` | interactive setup shared by zsh and bash (hooks, fzf, conda, AFS caches) |
| `private_dot_zshrc.tmpl` / `private_dot_bashrc.tmpl` | shell-specific options, then include `shellrc` |
| `private_dot_config/shell/funcs.sh` | shell functions for zsh and bash (`showpath`, CVMFS setups) |
| `.chezmoiremove` | formerly managed files to delete on apply |
| `.chezmoitemplates/claude-settings.json` | merges shared Claude Code settings (theme, tui, status line) into `settings.json` of `~/.claude` and `~/.claude-personal` (via their `modify_private_settings.json`); hooks, permissions, model and `autoMode` stay per machine |
| `private_dot_claude-personal/` | config folder of the personal Claude account, used by the `claude-personal` alias (`CLAUDE_CONFIG_DIR`) |
| `private_dot_config/starship.toml` | starship prompt (gruvbox dark) |
| `private_dot_config/direnv/` | direnv config + CERN-specific layouts |
| `private_dot_ssh/` | SSH config (private) |
| `private_dot_local/bin/`, `libexec/` | helper scripts: grid certs; ssh hooks `cbe-login` (step-ca certificate) and `lxplus-login` (shared connection, password + 2FA from Bitwarden) |
| `.chezmoiscripts/` | post-apply hooks: `10-uv-tools` installs/upgrades ssh-crypt and voms-agent (Linux) weekly via `uv tool`; `15-claude` installs Claude Code if missing (not on `clip`, which has a shared installation), updates are left to Claude; `20-globus` installs `~/.globus` |
| `.secrets/globus/` | grid certificate encrypted with `ssh-crypt` (ed25519 key in the ssh-agent); ignored by chezmoi as a dot-directory |

## AFS caching

When `$HOME` is on AFS (`/afs/...`), `shellrc` redirects caches to `/tmp` to avoid AFS quota exhaustion. This affects: pip, uv, cargo, go, npm, starship, and XDG runtime/cache/state dirs.

## SSH agent on cbe.next

The VBC step-ca certificates (`cbe-login`) have no `permit-agent-forwarding`, and cbe.next
accepts only these certificates, so no agent is forwarded there. Instead `~/.ssh/id_ed25519`
(copied by hand, passphrase-protected) is loaded into a local agent; git over SSH, `ssh-crypt`
(`20-globus`) and `voms-agent` need it. All of this is for location `clip` only:

- `private_dot_bash_profile.tmpl`: one `ssh-agent` per login node on `~/.ssh/agent.<node>.sock`
  (cbe.next = `cbe-login-0` and `cbe-login-1`; a socket in the shared home only works on its own
  node). It survives logout and is reused; `ssh-add` asks for the passphrase on a login with a
  terminal. Must run before the `voms-agent` call. A forwarded agent that has the key is kept.
- `shellrc`: non-login shells (VS Code terminals) use the same socket.
- `private_config.tmpl`: `AddKeysToAgent yes`, for agents started without a terminal.

A VBC ticket asking for `permit-agent-forwarding` is open. If granted, forwarding works without
changes; then remove the key from cbe.next and drop these blocks.

## CMS Connect

`ssh cmsconnect` forwards the agent, which `20-globus` needs to decrypt the grid certificate
and `voms-agent` to renew the proxy. Login keys are managed centrally by the service, so
`~/.ssh/authorized_keys` is not deployed there.

## Applying changes

```sh
chezmoi apply          # apply all managed files
chezmoi diff           # preview what would change
chezmoi re-add <file>  # pull changes from home dir back into the source
```
