# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [3.0.0] - 21-12-2026

### Added

- Ubuntu 26.04 Desktop (GNOME) support as a dev box, with the `minimal`, `vr`, `cloud` and `code-review` profiles. The platform is detected from the target's facts (`target_platform`); unsupported distros or versions, and profiles a platform doesn't support, fail before any changes are made. `full` now means every profile the platform supports
- Ubuntu-specific tasks under `tasks/ubuntu/`:
  - `autologin`: GDM autologin
  - `gnome`: no idle blanking, sleep or screen lock; keyboard layout
  - `dock`: wallpaper, dock favourites reconciled like the XFCE panel, 20px dock icons, App Center and Help taken off the dock, and new desktop icons placed from the top-left corner
  - `shell`: zsh as the login shell with history, Kali-style completion, `ls` colours, syntax highlighting and autosuggestions, and a `~/.zprofile` that sources `~/.profile` so `~/.local/bin` is on PATH
  - `cloud_cli` (`cloud` profile): kubectl from pkgs.k8s.io and the AWS CLI v2 installer
  - `ghidra` and new `jadx` tags (`vr` profile): the latest Ghidra and jadx releases from GitHub under `/opt`, with a Ghidra desktop entry and dock launcher
  - goshs (`minimal` profile, `bash` tag) from its upstream installer script, through a new per-platform `tools_<platform>_install_scripts_by_profile` list merged into `tools_install_scripts`
- `wireshark` tag (`vr` profile): packet capture without root on both platforms, via wireshark-common's debconf answer and the `wireshark` group. Kali already set this up; Ubuntu didn't
- `ll` and `llah` shell aliases, and `ls --color=auto` on both platforms
- Platforms table in the README, and Platform columns for the system and tool tags
- Terminal tools on both platforms: eza, btop, tldr (tealdeer), hexyl, xh and glow
- `zsh` tag: 50k shared history without duplicates, Up/Down prefix history search, bat as the man pager, and `mkcd`, `extract` and `fcd` functions
- `fzf` tag: Ctrl+T and Alt+C list files with fd and preview them with bat and eza
- `tool_configs` tag: bat, fd, ripgrep and tealdeer configs, `bat`/`fd` links in `~/.local/bin`, and the tldr pages
- `clipman` tag (Kali): Clipman's clipboard history on Super+V
- **Container tests:** `tests/container/run.sh` runs the playbook twice in a Kali or Ubuntu container and fails if the first run errors or the second changes anything. A new Test workflow runs it for `minimal` and `full` on pull requests, pushes to `main` and every Monday
- `requirements.yml` pinning the collections
- GitHub API lookups send `GITHUB_TOKEN` when it is set, lifting the rate limit from 60 to 5,000 requests an hour

### Changed

- **Breaking:** the `ls`/`ll`/`lla` aliases use eza, and `cat` is bat in plain style without a pager. The `grep` → `rg` and `find` → `fd` aliases are gone, because those tools take different flags
- Ansible is pinned to `ansible>=15.1,<16` (and ansible-lint to `<27` in CI). Upstream installer scripts hosted in git (pwnellij, Opengrep, Trufflehog) are pinned to a tag or commit rather than a branch
- **Restructure for more platforms:** each role's `tasks/main.yaml` now only dispatches to `tasks/<platform>/main.yaml`, the platform's complete recipe. Recipes import their own files plus reusable ones from `tasks/shared/`. Defaults moved to `defaults/main/` (`shared.yaml` plus one file per platform, with `<role>_<platform>_*` variables). Each platform has its own complete package lists: Ubuntu's leaves out CyberChef, name-that-hash and xrdp (which needs an Xorg session). New `panel` and `qterminal` tags
- Platforms are detected by a `match` dict of facts in `platforms_supported`, ready for distributions whose names don't lowercase to the platform key (`Archlinux`) and for Windows (`os_family`)
- **Breaking:** the `windows` tag is now `sysinternals` (`kali/windows.yaml` is now `kali/sysinternals.yaml`), so it isn't mistaken for a Windows platform
- `kali/ghidra.yaml` is now `shared/ghidra.yaml`, reading Ghidra's install directory from `tools_<platform>_ghidra_install_dir`
- Docker's APT repository follows the platform: Debian `trixie` (the current stable, previously `bookworm`) on Kali, Ubuntu's own release on Ubuntu
- `display_skipped_hosts = False` in `ansible.cfg`, so a run doesn't list every other platform's tasks as skipped
- The nvm installer always adds its loader to `~/.zshrc`, rather than to the rc file of whichever shell ran the playbook
- `shared_folder` only runs on VMware guests
- The `git` and `repos` tags install git first, which Ubuntu Desktop lacks
- `.zshrc` blocks create the file if it is missing
- The inventory uses `/usr/bin/python3` as the interpreter, which exists on both platforms
- `zsh`, `vim`, `zsh-syntax-highlighting`, `zsh-autosuggestions` and `fonts-firacode` (the "Fira Code" family the Zellij config and Ghidra theme use, missing on Ubuntu) are installed explicitly, and on Ubuntu `dconf-cli` and `python3-psutil` (for the `dconf` module)

### Fixed

- Ubuntu `cloud` profile: the kubectl repository URL was missing a colon (`core:/stable:/vX.Y`), so the key download failed with 403
- Kali `inf` profile: rusthound-ce failed to build from source without the Kerberos and libclang headers, now installed
- The system locale is written through the `/etc/default/locale` → `/etc/locale.conf` symlink, instead of replacing the link and leaving the file systemd reads stale
- Reruns no longer redo work: Nessus and the Sysinternals Suite download only when not installed, Nuclei's templates only on the first run, bloodyAD and NetExec are no longer reinstalled by pipx every time, and Chrome's APT source is left to Chrome after the first install, rather than both rewriting it on every run
- The zellij desktop entry is skipped in containers, where zellij refuses to create it

## [2.0.0] - 10-12-2026

### Added

- Install profiles (`minimal`, `web`, `inf`, `vr`, `cloud`, `code-review`, `full`), chosen with `-e profiles=web,inf` or per host in the inventory. Tool lists in `defaults/` are grouped by profile, and profile-specific task files are skipped unless their profile is selected
- Profile column in the README tool tag table

### Changed

- **Breaking:** a bare `ansible-playbook site.yaml` now installs only the `minimal` profile. Use `-e profiles=full` to get the old install-everything behaviour
- The desktop role now reconciles the XFCE panel instead of editing it by position, so reruns with any mix of profiles converge. Default items are removed by ID, type and items; launchers have fixed plugin IDs (`id` in `desktop_taskbar_launchers_all`) and follow list order, after the menu and Firefox launcher. Leftover launchers from earlier runs are removed

- Crates are installed with `cargo-binstall` (installed right after rustup), which downloads prebuilt binaries where a crate publishes them and only compiles as a fallback (`rusthound-ce` has none). Crates already installed by an earlier `cargo install` are left alone

- Works on a Kali install without the tool collections (Xfce only): pip, pipx and the Python headers are installed before the Python tools, the Ruby headers before the gems, and `build-essential` and `nmap` are in `minimal` and `wireshark` in `vr`
- Taskbar launchers are only pinned when their app's desktop file exists, so skipped apps and `-t desktop` before the tools no longer fail; a pinned launcher whose app is gone is removed

### Removed

- Binary Ninja (the `binaryninja` tag, its task file, desktop entry template and logo). Existing installs are left in place

## [1.16.0] - 11-11-2026

### Added

- Install the FiraCode Nerd Font from the latest `ryanoasis/nerd-fonts` release into `~/.local/share/fonts` as part of the `terminal` role
- Install the Zellij desktop entry (`dev.zellij.Zellij.desktop`) and add Zellij to the desktop taskbar launchers
- Added `openjdk-25-jdk` to the apt packages

### Changed

- `legba` and `rustscan` are now installed via apt instead of being built with Cargo
- Zellij now uses the `catppuccin-mocha` theme and the Fira Code font for its terminal
- The VS Code taskbar launcher now points at `com.microsoft.VSCode.desktop`
- Updated the taskbar plugin slices to keep the extra launcher and remove the right default panel items

## [1.15.0] - 01-09-2026

### Added

- Add some Vim configuration in `/etc/vim` for all users
- Update Zellij configuration with newly added features

## [1.14.2] - 17-08-2026

### Fixed

- Burp Suite version detection now filters the PortSwigger release feed to stable `desktop` builds, instead of taking the newest entry overall — which had become a DAST release, so the download produced the wrong product
- Added `pkg-config` to the base apt packages, which pwntools requires to build its dependencies

## [1.14.1] - 14-08-2026

### Fixed

- Ghidra settings directory now includes the release name (`ghidra_<version>_PUBLIC`) and honours `XDG_CONFIG_HOME`, so the theme and tool configuration land in the directory Ghidra actually reads
- Ghidra theme selection now uses a `File:<path>` theme ID instead of a bare theme name, which silently fell back to the default theme
- The exported CodeBrowser tool configuration is now deployed as `_code_browser.tcd`, the filename Ghidra associates with the default tool for opening a program (a `.tool` file was imported as an unrelated extra tool and never used)

## [1.14.0] - 02-08-2026

### Added

- Added new `burpsuite` task to install the latest Burp Suite Professional (unattended) with a menu shortcut

### Changed

- Swapped the desktop taskbar launcher from Burp Suite Community (`kali-burpsuite.desktop`) to Burp Suite Professional

### Removed

- Removed the bundled `burpsuite` (Community) apt package in favour of the Professional install

## [1.13.0] - 26-07-2026

### Added

- Added Ghidra back to the desktop taskbar launchers
- Added new `ghidra` task to apply a custom theme (Flat Dark Theme (Mine)) and CodeBrowser tool configuration
- Added Remote - SSH (`ms-vscode-remote.remote-ssh`) to the VS Code extensions

### Removed

- Removed the custom "new context" separator hook from `~/.gdbinit`

## [1.12.0] - 24-07-2026

### Added

- Added pwnellij install (via upstream installer script) to the `bash` task

### Changed

- Reverted starship install from apt back to cargo, and moved its zshrc configuration block back from `apt.yaml` to `rust.yaml`

## [1.11.0] - 07-07-2026

### Added

- Added apt packages: gdbserver, goshs
- Added Trufflehog install (via upstream installer script) to the `bash` task
- Added dive install (via `.deb`) to the `git` task
- Added pipx packages: bloodyAD, git-dumper
- Added `rusthound-ce` to cargo installs
- Added tool repos cloned to `~/Documents/tools/`: PRET, adPEAS

### Changed

- Replaced `penelope` (installed from `git+https://github.com/brightio/penelope`) with the `penelope-shell-handler` pipx package

### Removed

- Removed `menulibre` from the desktop role apt packages

## [1.10.0] - 13-05-2026

### Added

- Added new `obsidian` task to install Obsidian and extract a base vault into `~/Documents/Obsidian Job Notes/`
- Added new `custom` task to deploy in-house scripts to `~/Documents/tools/custom/` (currently ships `nmap_to_md.py`)
- Added apt package: sippts
- Added pipx package: defaultcreds-cheat-sheet

## [1.9.1] - 08-05-2026

### Added

- Added small SSH config to assist in connecting to older hosts

### Fixed

- Fix nvm installer location by setting `NVM_DIR` to `~/.config/nvm`

## [1.9.0] - 30-04-2026

### Added

- Added apt packages: jadx, snmp-mibs-downloader
- Added `angr` to global pip packages
- Added pipx packages: clairvoyance, smbclientng

### Removed

- Removed pyenv install

## [1.8.0] - 07-04-2026

### Added

- Added apt packages: awscli, feroxbuster, sstimap, wpprobe, xsstrike
- Added cheatsheet repo cloned to `~/Documents/cheatsheets/`: WADComs
- Added retries (3 attempts, 3s delay) to git clone and file download tasks for improved reliability
- Set QTerminal transparency to 0 via qterminal.ini

## [1.7.0] - 13-03-2026

### Added

- Added apt packages: bettercap, bloodhound, cmake, cupp, cyberchef, enum4linux-ng, gowitness, ipcalc, ipmitool, kubectl, libreadline-dev, ltrace, lynis, mdns-scan, mongodb-clients, nbtscan-unixwiz, ntpsec, nuclei, odat, starship, tokei, xrdp
- Added `nmap` alias (`sudo nmap`) to shell aliases
- Added new cheatsheet repos cloned to `~/Documents/cheatsheets/`: InternalAllTheThings, HackTricks, reverse-shell-generator, GTFObins, LOLBAS, personal-pentesting-notes, endoflife.date
- Added new tool repos cloned to `~/Documents/tools/`: testssl.sh, PowerSharpPack
- Added exploit repo cloned to `~/Documents/exploits/`: mongobleed
- Added downloads to `~/Documents/tools/`: PrivescCheck.ps1, pspy (32/64-bit variants), linux-exploit-suggester (les.sh), ligolo-ng (agent + proxy, Linux and Windows), RustScan
- Added new `gem` task to install `evil-winrm` and `readline-ext` via gem
- Added new `nessus` task to download and install Nessus
- Added new `windows` task to download and extract Sysinternals Suite
- Added pipx packages: updog, ssh-audit, wesng (with chardet injected as a dependency)
- Added `~/Documents/cheatsheets/`, `~/Documents/exploits/`, `~/Documents/tools/`, and `~/Documents/tools/pspy/` directories
- Added Firefox as the default handler for http/https/html MIME types
- Added `rustscan` and `legba` to cargo installs
- Perform first-run of Nuclei after install to download templates
- Run `apt autoremove --purge` after package installation
- Remove compressed copies of rockyou.txt after extraction

### Changed

- Moved starship from cargo to apt
- Moved tokei from cargo to apt
- Starship zshrc configuration block moved from `rust.yaml` to `apt.yaml`
- Replaced single PayloadsAllTheThings clone with a loop-based approach covering multiple repos
- checksec download URL updated to use the `/latest/` redirect
- evil-winrm removed from apt and replaced with gem install
- rockyou.txt extraction now checks whether the archive exists before attempting to extract

### Fixed

- Desktop taskbar paths now use `ansible_facts['env']['HOME']` instead of `~` to support non-default usernames

## [1.6.0] - 19-02-2026

### Added

- Added `strace` to apt packages
- Added cloning of PayloadsAllTheThings to `~/Documents`
- Added `~/go/bin` to PATH in zshrc alongside Go itself

### Changed

- Removed Ghidra from taskbar launchers
- Removed Ghidra configuration from README TODO list
- Scoped `become: true` to only the unarchive task in the Go install block, rather than the whole block
- Remove conflicting pwntools `checksec` binary after installing the GitHub version

## [1.5.1] - 14-02-2026

### Changed

- Install `checksec` from GitHub instead of default apt reposiotry to ensure latest version

### Fixed

- Fix autologin and binaryninja taskbar icon for non-default usernames
- Fix rockyou.txt permissions

## [1.5.0] - 12-02-2026

### Added

- Added apt packages: jq, name-that-hash, seclists
- Added rockyou.txt extraction from seclists
- Added install for Penelope via pipx
- Added install for tokei via cargo
- Added sensible git configurations

### Changed

- Shortened Binary Ninja desktop entry comment
- Consolidated netexec install into the shared pipx loop
- Updated README to reflect Binary Ninja installation is done (configuration remains)

## [1.4.1] - 30-01-2026

### Changed

- Restructure the locale, timezone, and keyboard functionality into a single `regional` task file
- Housekeeping on README.md

## [1.4.0] - 30-01-2026

### Added

- Added support for adding xfce4 taskbar launcher icons
- Added support for shared folders in VMware
- Added install for Binary Ninja

## [1.3.1] - 28-01-2026

### Fixed

- Fix clipboard not working from guest -> host when using zellij

## [1.3.0] - 28-01-2026

### Added

- Added gdb configuration via `~/.gdbinit`


## [1.2.0] - 28-01-2026

### Added

- Added install for pwndbg

### Fixed

- Fix the desktop wallpaper not applying properly


## [1.1.0] - 26-01-2026

### Added

- Added install for Opengrep


## [1.0.0] - 24-01-2026

### Added

- Initial Ansible playbook structure for Kali Linux automation
- System configuration role (locale, keyboard, timezone, XFCE settings, autologin)
- SSH role for ed25519 keypair generation
- Tools role with modular sub-tasks:
  - APT packages (Trivy, Bruno, checksec, clangd, flameshot, gdb, ghidra, gitleaks, lldb, openjdk-21-jdk)
  - Rust toolchain with Starship prompt and Zellij terminal multiplexer
  - Go programming language
  - Google Chrome browser
  - VS Code with extensions and custom settings
  - Docker CE with compose and buildx plugins
  - Python tools (pwntools, netexec, bandit, uv, pyenv)
  - Node.js LTS via NVM
- Terminal role (bat, fd-find, ripgrep, fzf, shell aliases)
- Desktop role for environment configuration
- Tag-based execution for selective installation
