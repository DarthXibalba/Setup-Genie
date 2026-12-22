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

See [AGENTS.md](AGENTS.md) for repository structure, script conventions, and
validation commands for coding agents and contributors.
