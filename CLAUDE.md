# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository purpose

Ansible playbook that provisions a Kali Linux (Xfce) security workstation or an Ubuntu 26.04 (GNOME) dev box, locally or over SSH, with system tweaks, dev tools, terminal/desktop customisation, and security testing tooling. Designed to be run repeatedly — tasks should be idempotent.

## Common commands

```bash
# Run the full playbook against localhost (default inventory target)
ansible-playbook site.yaml

# Run a specific role or task by tag (see README.md for the full tag list)
ansible-playbook site.yaml -t tools
ansible-playbook site.yaml -t rust,python

# Run against a remote host defined in inventory/hosts.yaml
ansible-playbook site.yaml --limit kali-target -t tools

# Lint (same command CI runs in .github/workflows/lint.yaml)
ansible-lint

# Run the playbook twice in a container: first run must pass, second must change
# nothing (what .github/workflows/test.yaml runs; needs Docker)
tests/container/run.sh ubuntu minimal
```

`ansible.cfg` sets `become_ask_pass = True`, so every run prompts for the sudo password. SSH passwords are not prompted for by default — the usual target is `localhost` over the `local` connection, where there is no SSH login; remote runs pass `-k`. Output is appended to `ansible.log` (gitignored).

## Architecture

`site.yaml` runs five roles in order against `hosts: all`, each gated by a tag matching the role name: **system → ssh → tools → terminal → desktop**. The default inventory targets `localhost` via `ansible_connection: local`; a commented `remote` group in `inventory/hosts.yaml` is the template for SSH targets.

Each role follows the same shape:

- `roles/<role>/tasks/main.yaml` is only a dispatcher: one `import_tasks` of `<platform>/main.yaml` per platform, gated `when: target_platform == '<platform>'`.
- `roles/<role>/tasks/<platform>/main.yaml` is that platform's complete recipe for the role: it imports one sub-task file per logical chunk, each with its own tag. For example, `roles/tools/tasks/kali/main.yaml` imports `shared/apt.yaml`, `shared/rust.yaml`, `kali/burpsuite.yaml`, … each tagged (`apt`, `rust`, `burpsuite`, …). This is what lets `-t rust,python` work without running the rest of the role.
- `roles/<role>/tasks/shared/` holds the reusable building blocks the recipes import; `roles/<role>/tasks/<platform>/` holds the files only that platform uses. See Platforms below for the rules.
- `roles/<role>/files/` holds static assets copied to the target (configs, scripts, the bundled Obsidian vault, etc.). `roles/<role>/templates/` would hold Jinja-rendered files (no role currently has any).
- `roles/<role>/defaults/main/` holds the *what*: package lists, the repo clone list, the taskbar launcher list, regional settings. `shared.yaml` has the cross-platform data and `<platform>.yaml` the platform's own (Ansible loads every file in the directory). Task files hold the *how*. When adding a tool to an existing list, edit `defaults/`, not the task. Values only knowable at runtime (a latest release tag, a panel's current plugin IDs) are still computed inline with `set_fact` in the task file that uses them. There are no `vars/` directories.

Conventions to preserve when editing:

- **Variable namespacing**: registered vars and facts are prefixed with the role name (`tools_obsidian_version`, `desktop_panel_plugin_ids`, `tools_rockyou_gz`). Keep this pattern when adding new vars so cross-role collisions stay impossible. Platform data in `defaults/main/<platform>.yaml` is further prefixed with the platform (`tools_kali_apt_packages_by_profile`, `desktop_ubuntu_wallpaper`), since every platform's file is loaded on every run.
- **Per-task `become`**: `become: true` is set on individual tasks that need root, not on the role or play. Don't blanket-elevate.
- **Home directory references**: use `{{ ansible_facts['env']['HOME'] }}` (not `~` or `lookup('env', 'HOME')`) — this is what every existing task uses and it resolves correctly under `become`.
- **APT third-party repos**: `get_url` the armoured (`.asc`) key straight into `/etc/apt/keyrings/` → register the repo with `ansible.builtin.deb822_repository`, pointing `signed_by` at that `.asc` path. `deb822_repository` accepts armoured keys, so there is no `gpg --dearmor` step. See `roles/tools/tasks/shared/vscode.yaml` or `shared/apt.yaml`. Don't use `apt_key` (deprecated) or inline `apt-key add`.
- **Idempotent shell-outs**: when a task can't be expressed with a module, guard it with `creates:` or a preceding `stat` + `when:` so re-runs are no-ops.
- **Upstream installer scripts**: don't hand-roll the download → run → delete sequence. `roles/tools/tasks/shared/_install_script.yaml` implements it (including the stat guard and cleanup); include it as `shared/_install_script.yaml` and pass a `tools_install_script` dict — see the schema comment at the top of that file. Tools with no surrounding logic go in the `tools_install_scripts` list in `roles/tools/defaults/main/shared.yaml`; ones that need neighbouring tasks pass the dict via `vars:` on the include (`shared/rust.yaml`, `python.yaml`, `node.yaml`).
- **Task paths** are role-relative everywhere (`shared/x.yaml`, `kali/x.yaml`), including from inside a subfolder: Ansible resolves them against the role's `tasks/` directory.
- **`.zshrc` edits** use `blockinfile` with a unique `marker` per block (`# {mark} ANSIBLE MANAGED BLOCK - <name>`) so each managed block can be updated/removed independently.

## Platforms

The platform is detected, not chosen. Each `platforms_supported` entry in `inventory/group_vars/all.yaml` has a `match` dict of facts (`distribution: Kali`; Windows would use `os_family: Windows`), the `profiles` it allows and, optionally, the supported `versions`. A `tags: always` pre_task in `site.yaml` sets `target_platform` to the first entry whose `match` facts all equal the target's, then asserts the platform and version are supported. Kali is Xfce/LightDM; Ubuntu is GNOME/GDM.

- **Folders**: every role has a `tasks/<platform>/main.yaml` recipe per platform. A file lives in `tasks/<platform>/` while only that platform uses it; when a second platform needs it, move it to `tasks/shared/` (parameterising it through defaults if the platforms differ slightly). Shared files must not test `target_platform`: differences belong in data or in the recipes. Shared files that assume a Debian-family system (apt, debconf, `batcat`) say so in a header comment.
- **Imports**: always static `import_tasks` with role-relative paths, never `include_tasks: "{{ target_platform }}/..."` — dynamic includes drop tags and hide tasks from `--list-tasks`. `ansible.cfg` sets `display_skipped_hosts = False`, so the other platforms' (skipped) tasks don't clutter the output.
- **Data**: platform files read their own `<role>_<platform>_*` variables directly (`desktop_kali_wallpaper` in `kali/panel.yaml`). A shared file that needs platform data reads a plain variable that `defaults/main/shared.yaml` selects with `lookup('vars', '<role>_' ~ target_platform ~ '_<name>', default=...)` (see `tools_apt_packages`, `tools_docker_repo`, `system_apt_packages`). Each platform's package lists are complete for that platform, even where names repeat.
- **Shell**: zsh on Linux platforms (`terminal/tasks/ubuntu/shell.yaml` makes it the login shell and sources `~/.profile` from `~/.zprofile` on Ubuntu). `.zshrc` blocks need `create: true`, as Ubuntu starts without one.
- **Adding a platform**: add a `platforms_supported` entry; add `tasks/<platform>/main.yaml` to every role and its line to each role's dispatcher; add `defaults/main/<platform>.yaml` wherever a shared file looks up platform data; add it to the README "Platforms" table.

## Install profiles

Profiles (`minimal`, `web`, `inf`, `vr`, `cloud`, `code-review`, plus `full` = all) control *what* gets installed; tags control *which parts* run. `profiles` defaults to `[minimal]` in `inventory/group_vars/all.yaml`, along with `profiles_available`. Callers pass `-e profiles=web,inf`. A `tags: always` pre_task in `site.yaml` validates the input against both `profiles_available` and the platform's `platforms_supported[...].profiles`, and sets `selected_profiles`: always `minimal` plus whatever was requested, or every profile the platform supports for `full`. Everything downstream reads `selected_profiles`, never `profiles`.

- **Lists**: in `defaults/main/`, each install list is a `<name>_by_profile` dict keyed by profile. The plain `<name>` variable below it merges the selected profiles' entries, so task files consume `tools_apt_packages` etc. unchanged. When adding a tool, put it under the right profile key, or under several keys to share it between profiles; the merge ends in `| unique`, so it is installed once. `desktop_taskbar_launchers_all` is the exception: a flat list with a `profiles:` list on each entry, because panel order matters and the profiles interleave. An entry is kept when any of its profiles is selected. Each launcher also has a fixed panel plugin `id` (≥ 1000, unique) so reruns reuse it; the desktop role reconciles the panel by ID/type/items, never by position.
- **Whole task files** that belong to one profile get `when: "'<profile>' in selected_profiles"` (or, for several, `when: "['cloud', 'code-review'] | intersect(selected_profiles) | length > 0"`) on their `import_tasks` in the platform recipe, next to `tags:`. Files that serve several profiles run unconditionally and gate their single-profile tasks or blocks the same way (see `shared/releases.yaml`, the Trivy/Bruno repos in `shared/apt.yaml`; the Trivy repo is the multi-profile example).
- Adding a profile means adding it to `profiles_available` and to the README "Profiles" table.

## Tags

Tags are the primary UX. The top-level role tag (`system`, `tools`, …) runs the whole role; each imported sub-task file adds a finer-grained tag. When adding a new sub-task file, add it to every platform recipe (`tasks/<platform>/main.yaml`) that should run it, with both `import_tasks:` and `tags:` so it's reachable individually. The README tag tables, including their Profile and Platform columns, should be kept in sync.

## Pinning

Ansible is pinned to a major version (`ansible>=15.1,<16`) in the README, `.github/workflows/lint.yaml` and `tests/container/provision.sh` (which the test workflow runs); `requirements.yml` pins the collections. Bump them together. Upstream installer scripts hosted in git are pinned to a tag or commit in `tools_install_scripts_by_profile`, never a branch. Tools themselves still install their latest release. GitHub API lookups pass `headers: "{{ tools_github_api_headers }}"`, which adds `GITHUB_TOKEN` when set; new lookups must do the same.

## Linting

`ansible-lint` runs in CI with `profile: production` and skips only `package-latest` (intentional, system upgrades) and `no-handler` (one-shot setup, no handlers). New code is expected to pass at production profile without adding to the skip list.
