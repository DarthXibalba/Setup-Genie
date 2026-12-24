# Setup-Genie
A script orchestrator used for bootstrapping my dev environment

## Developer Terminal Experience

Run the terminal setup as your development user from the repository root.

```bash
bash ubuntu/setup.sh terminal
bash fedora/setup.sh terminal
```

Choose the command for your distribution. The same setup runs automatically
in `devtools`. After installing or upgrading, exit your current Bash shell
and open a new terminal. Run `terminalhelp` for the local command reference,
also available in the repository.
[Terminal reference](docs/terminal-reference.md)

Ubuntu uses the Universe repository for several tools. Setup uses a pinned,
checksum-verified upstream Delta binary if APT has no `git-delta` candidate.
The fallback supports amd64, arm64, and armhf.

## Fedora desktop applications

Chrome and VS Code are optional installs in `bash fedora/setup.sh devtools`.
To install them individually, run these commands from the repository root:

```bash
bash fedora/scripts/install-google-chrome.sh
bash fedora/scripts/install-vs-code.sh
```

Chrome supports x86_64; VS Code supports x86_64 and aarch64. Both installers
reuse existing RPM installations and verify installed files. Chrome uses
Google's official RPM, verifies its signature, and lets DNF install dependencies.
The Google package configures its update repository; confirm `google-chrome`
appears in `dnf repolist --enabled`, enabling it in your desktop software manager
if needed. VS Code uses Microsoft's signed RPM repository. Apply updates with
`sudo dnf upgrade google-chrome-stable code` once both repositories are enabled.

See [AGENTS.md](AGENTS.md) for repository structure, script conventions, and
validation commands for coding agents and contributors.
