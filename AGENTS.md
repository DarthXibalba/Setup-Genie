# Repository guidance for coding agents

This is the central repository guide for Codex, ChatGPT, and other coding
agents working on Setup-Genie. Keep it accurate when entry points, script
conventions, or validation commands change. Codex discovers repository
instructions in `AGENTS.md`; see the
[official documentation](https://learn.chatgpt.com/docs/agent-configuration/agents-md).

## Project layout

Setup-Genie bootstraps development environments with platform-specific scripts
and JSON configuration. There is no application build step or repository-wide
automated test suite or CI pipeline.

| Path | Purpose |
| --- | --- |
| `fedora/` | Bash installers, DNF helpers, and Fedora setup configuration |
| `ubuntu/` | Bash installers, APT/Snap helpers, and Ubuntu/WSL setup configuration |
| `common/terminal/` | Shared Bash prompt, aliases, and startup loader for Ubuntu and Fedora |
| `windows/` | PowerShell scripts and Winget package configuration |
| `ansible/` | Ansible migration scaffold for Ubuntu/WSL; see `ansible/README.md` |
| `bootstrap/bootstrap.sh` | Prepare a Debian/Ubuntu Ansible control node using pipx |
| `docs/`, `ubuntu/notes/` | Manual setup and troubleshooting notes |
| `golden-image-change-log.md` | Record of actual VM snapshot changes |

## Entry points and configuration

Run commands from the repository root unless noted otherwise. These commands
install software or change machine configuration; they are not validation steps.

```bash
# Fedora: devtools, terminal, personal
bash fedora/setup.sh devtools

# Ubuntu: devtools, terminal, containers, media, ubuntu, wsl, personal
bash ubuntu/setup.sh devtools

# Run a single installer on its target distribution
bash fedora/scripts/install-postman.sh
```

```powershell
.\windows\InstallWindowsStack.ps1
```

- Each Linux `setup.sh` reads its own `config/env_setup.json` using `jq`.
  The config is the source of truth for available sections and script order.
  Entries are paths relative to the platform directory; `@` becomes a space
  at runtime, including before arguments (`scripts/init-git.sh@personal`).
- `REQUIRED` scripts run unconditionally. `OPTIONAL` scripts prompt the user.
  A failed script aborts setup. Setup currently skips sections with no required
  scripts, so an optional-only section will not run.
- `windows/InstallWindowsStack.ps1` reads `windows/config/windows_stack.json`
  and uses `windows/helper-scripts/InstallWingetPkg.ps1`.
- For Ansible setup, execution, and linting, follow `ansible/README.md`.
  Run Ansible commands from `ansible/` so its `ansible.cfg` is picked up.

## Bash installer conventions

Match the target platform and nearby maintained scripts. Do not copy Ubuntu
package names or package-manager commands into Fedora installers.

- Name installers `scripts/install-<tool>.sh` using lowercase and hyphens.
- Use `#!/bin/bash`, LF line endings, four-space indentation, and quoted path
  variables. Make new scripts executable (`chmod +x`); setup executes the
  configured paths directly through `bash -c`.
- For Fedora, use `set -euo pipefail` and start from
  `fedora/scripts/install-aws-cli-v2.sh` or `install-terraform.sh`.
- For Ubuntu, copy `ubuntu/scripts/install-TEMPLATE.sh`, remove the unused
  scaffolding, and retain its `set -e` baseline. Some newer Ubuntu installers
  use stricter settings; preserve those when editing them.
- Resolve helpers relative to
  `script_dir="$(dirname "$(realpath "$0")")"`, not the caller's working directory.
- Validate `logging.sh` first with plain `echo`, then source it. Use `log_error`
  for subsequent failures and `log_step`, `log_info`, `log_warn`, and
  `log_success` for progress. Add `# shellcheck source=/dev/null` before dynamic
  `source` lines. Check that directly executed helpers are executable.
- Install Fedora packages with `"$dnf_install"` from
  `fedora/helper-scripts/dnf-install.sh`; install Ubuntu packages with
  `"$apt_get_install"` from `ubuntu/helper-scripts/apt-get-install.sh`.
  Use the platform's Snap helper when appropriate. Avoid raw package install
  commands in new installers.
- Use the existing section delimiter style:

  ```bash
  # =========================
  # Section title
  # =========================
  ```

- Validate the target OS, required commands, and supported architecture before
  modifying the system. Add practical idempotency guards so reruns reuse valid
  installations and avoid duplicate config entries. Report incomplete or
  conflicting installations rather than silently overwriting unrelated files.
- Prefer official HTTPS download sources. Use a unique `mktemp` directory and
  an `EXIT` trap for cleanup. Verify published checksums when available; extract
  archives without root privileges before copying into system directories.
- Keep `sudo` limited to operations needing system access. Verify installed
  commands or files before reporting success; do not launch a GUI as a check.
- End with a **Post-install notes** section containing a `log_success` message,
  `log_info` verification/launch commands, and a `##` comment block for manual
  first-run steps. Explain any manual configuration or update limitations.

## Integrating changes

- Register new installers in the relevant platform's `config/env_setup.json`.
  Follow nearby entries when deciding whether a tool is required or optional;
  desktop development tools such as Postman belong in `devtools.OPTIONAL`.
- Keep Fedora, Ubuntu, and Windows changes scoped to the requested platforms.
  Share conventions without coupling platform-specific helpers.
- When a Setup-Genie change introduces, removes, or modifies a terminal
  utility, alias, or documented terminal behavior, update
  [the terminal reference](docs/terminal-reference.md). Ubuntu and Fedora
  install that file as the local reference printed by `terminalhelp`.
- Git profile setup and repository cloning live in each Linux platform's
  `scripts/init-git.sh` and `scripts/clone-git-repos.sh`. They read that platform's
  `config/gitconfig.json` and create profile-specific SSH keys and host aliases.
  The tracked example is `ubuntu/config/gitconfig_template.json`.
- `gitconfig.json`, secrets, and downloaded installer binaries are gitignored.
  Use templates when documenting config; do not commit personal config or keys.
- Move deprecated Ubuntu scripts to `ubuntu/legacy/` and update their config
  references when retiring them.
- Update `golden-image-change-log.md` when an actual snapshot changes. Adding
  an installer alone does not mean it has been run or a snapshot created.

## Validation and handoff

For installer edits, use static checks or mocked commands by default. Exercise
real installs on the target distribution when the task calls for installation,
or in a disposable VM. Setup scripts modify packages, dotfiles, and services.

Run these checks for the files you changed (Postman examples shown):

```bash
bash -n fedora/scripts/install-postman.sh
shellcheck fedora/scripts/install-postman.sh  # when installed
python3 -m json.tool fedora/config/env_setup.json > /dev/null
test -x fedora/scripts/install-postman.sh
git diff --check
```

Check that new config entries resolve to existing executable scripts. For
installer behavior, cover a fresh install, rerun, unsupported OS/architecture,
and download/extraction failures as applicable. Mocks must not invoke real
`sudo` or package managers. Distinguish static checks and mocked runs from an
actual installation in the final report, and state any checks unavailable in
the environment. Review the diff for unrelated changes before finishing.
