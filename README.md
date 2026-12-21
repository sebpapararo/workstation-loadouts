# workstation-loadouts

![License](https://img.shields.io/badge/license-MIT-blue)
![Kali](https://img.shields.io/badge/platform-Kali%20Linux-557C94?logo=kalilinux&logoColor=white)
![Ubuntu](https://img.shields.io/badge/platform-Ubuntu%2026.04-E95420?logo=ubuntu&logoColor=white)
![Lint](https://github.com/sebpapararo/workstation-loadouts/actions/workflows/lint.yaml/badge.svg)

Ansible playbook that configures a Kali Linux security workstation or an Ubuntu 26.04 dev box: system settings, terminal and desktop customisation, dev tools and security tooling. The platform is detected automatically; install profiles control how much of the tooling gets installed.

## Quickstart

Works on a Kali install with the Xfce desktop, with or without the installer's tool collections (top10/default/large), and on Ubuntu 26.04 Desktop (GNOME).

```bash
sudo apt install -y pipx   # Kali: not included when the tool collections are unticked; Ubuntu: never included
pipx ensurepath && exec "$SHELL"
pipx install --include-deps 'ansible>=15.1,<16'   # the version CI tests with

ansible-playbook site.yaml                       # minimal profile (prompts for sudo password)
ansible-playbook site.yaml -e profiles=web,inf   # minimal + web + inf
ansible-playbook site.yaml -e profiles=full      # every profile the platform supports
```

Reboot afterwards for all changes to take effect.

## Platforms

The platform comes from the target's facts; anything else fails before any changes are made.

| Platform | Desktop | Profiles | Notes |
|----------|---------|----------|-------|
| Kali Linux | Xfce | all | |
| Ubuntu 26.04 | GNOME | `minimal`, `vr`, `cloud`, `code-review` | Dev box, not a security workstation. zsh becomes the login shell. Kali-only packages (CyberChef, name-that-hash) and xrdp are left out; goshs, kubectl, the AWS CLI, Ghidra and jadx come from upstream. |

## Profiles

`minimal` is always installed; each profile passed with `-e profiles=...` adds to it. Rerunning with fewer profiles doesn't uninstall anything.

| Profile | Adds |
|---------|------|
| `minimal` | System, SSH, terminal and desktop customisation; Rust (Starship, Zellij), Go, Node.js, uv, Docker, VS Code, Obsidian, goshs; on Kali, CyberChef, name-that-hash and xrdp |
| `web` | SecLists, custom scripts, Burp Suite Pro, Chrome, Bruno, feroxbuster, nuclei, gowitness, sstimap, xsstrike, wpprobe, git-dumper, PayloadsAllTheThings, HackTricks, testssl.sh |
| `inf` | SecLists, custom scripts, BloodHound, NetExec, bloodyAD, evil-winrm, RustHound-CE, enum4linux-ng, ligolo-ng, pspy, PrivescCheck, Sysinternals, Nessus, penelope, InternalAllTheThings, LOLBAS, GTFOBins |
| `vr` | Ghidra (custom theme), gdb + pwndbg, lldb, pwntools, angr, checksec, jadx, pwnellij, Wireshark (capture without root) |
| `cloud` | awscli, kubectl, Trivy, dive |
| `code-review` | Trivy, gitleaks, Trufflehog, Opengrep, bandit, tokei |
| `full` | All of the above that the platform supports |

Full package lists are in `roles/*/defaults/main/` (`shared.yaml`, plus one file per platform). To give a host its own default, set `profiles: [web, inf]` on it in `inventory/hosts.yaml`; `-e` still overrides it.

## Tags

Tags pick which parts of the playbook run; profiles pick which tools those parts install. A tag tied to a profile is skipped unless that profile is selected:

```bash
ansible-playbook site.yaml -t rust,python                 # just these parts, minimal tools
ansible-playbook site.yaml -t burpsuite -e profiles=web   # without -e, burpsuite is skipped
```

| Tag | Description |
|-----|-------------|
| `system` | All system sub-tags below |
| `ssh` | Generate an ed25519 SSH keypair and SSH config |
| `tools` | All tool sub-tags below |
| `terminal` | bat, fd-find, ripgrep, fzf, eza, btop, tldr (tealdeer), hexyl, xh, glow, zsh, Fira Code and FiraCode Nerd Font, shell aliases (eza `ls`/`ll`/`lt`, plain-style bat `cat`; `grep` and `find` are left alone), vim config; `zsh` (bigger shared history, prefix search on Up/Down, bat as man pager, `mkcd`/`extract`/`fcd`), `fzf` (fd-backed Ctrl+T/Alt+C with bat and eza previews), `tool_configs` (bat, fd, ripgrep and tldr configs, `bat`/`fd` links in `~/.local/bin`, tldr pages), `qterminal` (Kali) and `shell` (Ubuntu: zsh as login shell with Kali-style completion, colours, syntax highlighting and autosuggestions) sub-tags |
| `desktop` | Clipman clipboard history on Super+V (`clipman`, Kali); wallpaper and taskbar launchers (`panel` on Kali; `dock` on Ubuntu, which also sets the dock icon size, takes App Center and Help off the dock and puts new desktop icons top-left) |

**System sub-tags**

| Tag | Platform | Description |
|-----|----------|-------------|
| `autologin` | all | Autologin for the current user (LightDM on Kali, GDM on Ubuntu) |
| `cleanup` | all | Remove unused home directories (Music, Pictures, etc.) |
| `git` | all | Install Git and set global Git defaults |
| `gnome` | ubuntu | Disable idle blanking, sleep and screen lock; set the keyboard layout |
| `regional` | all | Locale, keyboard, timezone |
| `shared_folder` | all | VMware shared folders via `/etc/fstab` (VMware guests only) |
| `upgrade` | all | Full upgrade; on Kali, also APT sources modernisation and HTTPS |
| `xfce` | kali | Disable power management, screensaver and screen lock |

**Tool sub-tags** (Profile "all" = runs for any profile, installing the selected profiles' share)

| Tag | Profile | Platform | Description |
|-----|---------|----------|-------------|
| `apt` | all | all | APT packages |
| `bash` | all | all | Upstream installer scripts (pwndbg, pwnellij, Opengrep, Trufflehog; goshs on Ubuntu) |
| `burpsuite` | web | kali | Latest Burp Suite Professional |
| `chrome` | web | kali | Google Chrome |
| `cloud_cli` | cloud | ubuntu | kubectl from pkgs.k8s.io and the AWS CLI v2 installer |
| `custom` | web, inf | kali | In-house scripts to `~/Documents/tools/custom/` |
| `docker` | minimal | all | Docker CE with compose and buildx plugins |
| `gem` | all | kali | Ruby gems (evil-winrm) |
| `ghidra` | vr | all | Ghidra theme and CodeBrowser config; on Ubuntu, also the latest Ghidra release under `/opt` with a desktop entry |
| `golang` | minimal | all | Go |
| `jadx` | vr | ubuntu | Latest jadx release under `/opt`, with `jadx` and `jadx-gui` on the PATH |
| `nessus` | inf | kali | Tenable Nessus |
| `node` | minimal | all | Node.js LTS via nvm |
| `obsidian` | minimal | all | Obsidian with a base vault in `~/Documents/Obsidian Job Notes/` |
| `python` | all | all | pip/pipx tools and uv |
| `releases` | all | all | GitHub release downloads (checksec, dive, pspy, PrivescCheck, les.sh, ligolo-ng, RustScan) into `~/Documents/tools/` |
| `repos` | all | all | Cheatsheet/tool/exploit repos cloned into `~/Documents/` |
| `rust` | all | all | Rust toolchain, cargo-binstall, and crates via prebuilt binaries where available (Starship, Zellij, RustHound-CE) |
| `sysinternals` | inf | kali | Sysinternals Suite to `~/Documents/tools/Sysinternals/` |
| `vscode` | minimal | all | VS Code with extensions |
| `wireshark` | vr | all | Packet capture without root: dumpcap capabilities and the `wireshark` group (applies from the next login) |

## Running Against a Remote Host

Add the host under the `remote` group in `inventory/hosts.yaml`:

```yaml
remote:
  hosts:
    kali-target:
      ansible_host: 192.168.1.100
      ansible_user: kali
```

Then limit the run to it. `-k` prompts for the SSH password; drop it if the host trusts your key:

```bash
ansible-playbook site.yaml --limit kali-target -k -e profiles=web
```

## Testing

CI lints every push, and runs the playbook in Kali and Ubuntu 26.04 containers, for the `minimal` and `full` profiles, on pull requests, pushes to `main` and every Monday. Each run goes twice: the first must succeed and the second must change nothing. Tags that need a desktop session, a display manager or VMware (`desktop`, `xfce`, `gnome`, `autologin`, `shared_folder`) are skipped.

Run the same test locally with Docker:

```bash
tests/container/run.sh ubuntu minimal   # or: kali, and any -e profiles value (default: full)
```

Set `GITHUB_TOKEN` (`GITHUB_TOKEN=$(gh auth token) tests/container/run.sh …`) to avoid GitHub's API rate limit for the latest-release lookups; the playbook sends it when set, on real runs too.

## Roadmap

- Chrome extensions
- Firefox extensions
- Offline tag (offline-only tasks)
- Ability to change password
