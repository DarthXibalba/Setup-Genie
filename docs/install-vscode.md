# VS Code Installation
## Windows
*   [Download VS Code](https://code.visualstudio.com/sha/download?build=stable&os=win32-x64-user) 
*   Install VS Code

## Linux
Run the appropriate Setup-Genie installer from the repository root:

```bash
# Ubuntu
bash ubuntu/scripts/install-vscode.sh

# Fedora (x86_64 or aarch64)
bash fedora/scripts/install-vs-code.sh
```

Fedora also offers VS Code in `bash fedora/setup.sh devtools`. The Fedora
installer uses Microsoft's stable RPM repository with package signature
checking enabled. Reruns reuse an installed `code` RPM and check its executable
and desktop launcher; updates are handled with `sudo dnf upgrade code` when
the repository is enabled. A pre-existing, different `vscode.repo` is preserved
and reported for review when installing a missing package.

[Official Linux installation instructions](https://code.visualstudio.com/docs/setup/linux)


# Extensions
In VS Code, hit `Ctrl+P` and run the following command:
```
ext install @id:ms-vscode.cpptools-extension-pack
@id:waderyan.gitblame
@id:donjayamanne.git-extension-pack
@id:golang.Go
@id:ms-python.python
@id:timonwong.shellcheck
@id:bierner.github-markdown-preview
@id:bierner.markdown-preview-github-styles
@id:mechatroner.rainbow-csv
@id:mathematic.vscode-pdf
```

This will take you to the extension tab. Hit `Install` on the following packages:
- C/C++ Extension Pack
  - Includes `C/C++` & `CMake Tools` extensions
- Git Blame
- Git Extension Pack
  - Includes `Git History` extension
- Go
- Python
  - Includes `Pylance` extension
- Shellcheck
- Markdown Viewer
- Rainbow CSV
- PDF Viewer
