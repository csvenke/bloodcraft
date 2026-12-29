# sap

Git worktree manager for the terminal, written in [Blood](https://github.com/anomalyco/blood).

## Repository layout

`sap` manages bare-repository worktree containers:

```text
<repo>/
  .git/              # bare git repository
  .shared/           # files copied into every newly created worktree (e.g. .envrc)
  .hooks/            # executable repo hooks (after-worktree-add.sh)
  nix/               # optional locked orphan worktree (github:csvenke/devkit)
  <main-branch>/     # locked worktree for default branch
  <worktree-name>/   # feature/fix/... worktrees
```

## Shell integration

Add to `~/.bashrc`:

```bash
eval "$(sap shell-init bash)"
# or with gwi/gwc/gwa/gws/gwr/gwp/gwm/gsm aliases:
eval "$(sap shell-init bash --aliases)"
```

## Commands

| Command | Description |
| --- | --- |
| `sap init <name> [-b BRANCH] [--no-nix]` | Initialize a new bare worktree repository (default branch: `master`) |
| `sap clone <url> [dir] [--no-nix]` | Clone a repository as a bare worktree container |
| `sap add <name> [-t TYPE] [-b BRANCH] [--from REF] [-e] [--no-hooks]` | Create a new worktree, copy `.shared/`, run `direnv allow` and hooks |
| `sap switch [name]` (`sw`) | Switch worktree (interactive TUI picker when omitted) |
| `sap list [--json]` (`ls`) | List worktrees in the current repository |
| `sap remove [name] [-f] [-D]` (`rm`) | Remove a worktree (interactive TUI picker when omitted) |
| `sap prune [--dry-run] [--keep-branches]` | Prune stale worktrees and delete their branches |
| `sap sync` | Fetch `origin`, fast-forward main worktree (if present), and rebase current branch (works in any Git repo) |
| `sap migrate [--no-nix]` | Repair and upgrade an existing worktree repository layout |
| `sap root [--name]` | Print the worktree repository root path (or basename) |
| `sap shell-init bash [--aliases]` | Emit bash shell integration |
