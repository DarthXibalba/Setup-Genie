Setup-Genie terminal reference
==============================

After terminal setup or an upgrade, exit your current Bash shell and open a
new terminal. Run terminalhelp from any directory to print this reference.
The first prompt line shows the working directory, Git branch when present,
and user and host. The second line starts with a green prompt after success
or a red prompt after a nonzero exit status.

Files and directories
---------------------

- la lists all entries in a long, human-readable format.
- cat prints raw file contents. bat adds syntax highlighting.
- cd - returns to the previous directory.
- rg searches text recursively from the current directory.

      rg 'assessment'                   Recursive text search
      rg -i 'assessment'                Case-insensitive search
      rg -g '*.go' 'Assessment'        Search Go files
      rg -g '*.tf' 'aws_iam_role'       Search Terraform files
      rg -l 'assessment'               List matching filenames

Git
---

- gitadd runs git add.
- gitapply applies a patch. gitapplycheck checks whether a patch can apply.
- gitbranch runs git branch. gitcheckout runs git checkout.
- gitcommit takes the commit message as its first argument, as in
  `gitcommit "Update assessment workflow"`.
- gitdiff accepts normal git diff arguments, for example `gitdiff`,
  `gitdiff --staged`, `gitdiff main`, and `gitdiff HEAD~1`. In an interactive
  terminal it uses Delta for a unified, syntax-highlighted diff with line
  numbers. Pipes and redirection receive the usual raw Git output.
  If Delta is unavailable, gitdiff uses standard git diff.
- gitfetch runs git fetch. gitfetchoriginprune fetches and prunes origin's
  stale remote-tracking branches.
- gitlog runs git log. gitpull runs git pull. gitpush runs git push.
- gitstatus runs git status.
- gitcleanupdate calls git_clean_update. It checks out main, fetches origin
  with pruning, pulls, then force-deletes every other local branch. **Warning**
  Branches containing unmerged work can be deleted.

Cloud and development
---------------------

- awscheckloginstatus calls AWS STS to identify the effective AWS IAM
  principal used by the AWS CLI. It returns the account, ARN, and user ID.
- ghcheckloginstatus shows the GitHub CLI authentication status.
- makelist lists Make targets in the current project.
- On Fedora, the optional VS Code installer provides `code .` to open the
  current directory and `code --version` to check the installed version.
- The optional Fedora Chrome installer provides `google-chrome-stable` to
  launch the browser and `google-chrome-stable --version` to check its version.
  Launch desktop apps as your normal user from a graphical session.
- runremoteviewer opens the local SPICE viewer on Ubuntu when the optional
  KVM/QEMU installer has configured the alias.

System monitoring
-----------------

- top is the standard live process and resource monitor.
- htop is an interactive process viewer with sorting and filtering.
- btop shows CPU, memory, disk, network, and process activity in one view.

Bash shortcuts
--------------

- Up / Down navigate command history.
- Ctrl+R reverse-searches command history.
- Ctrl+A / Ctrl+E moves to the beginning / end of the command.
- Ctrl+W deletes the preceding word.
- Ctrl+U / Ctrl+K deletes text before / after the cursor.
- Ctrl+L clears the terminal screen.
- Alt+B / Alt+F moves backward / forward one word.
- Alt+. inserts the last argument from the previous command.
- Tab autocompletes. Press Tab twice to see available candidates.

Tmux
----

Create, list, and reattach to sessions with these commands.

    tmux new -s job-hunter
    tmux ls
    tmux attach -t job-hunter

Default key bindings inside tmux use Ctrl+B followed by another key.

- d detaches.
- % splits into left and right panes.
- " splits into top and bottom panes.
- An arrow key moves to the pane in that direction.
- ? shows available key bindings.

Detaching leaves the session and its processes running.
`tmux kill-session -t job-hunter` terminates the session and closes its panes.
Closing a terminal window or disconnecting from SSH generally leaves an
independent tmux session running. Shutting down or rebooting the VM normally
ends the session.
