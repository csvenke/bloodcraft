# sap

Git worktree manager for the terminal, written in [Blood](https://github.com/anomalyco/blood).

## Install

```bash
nix profile add github:csvenke/bloodworks#sap
```

## Repository layout

`sap` manages bare-repository worktree containers:

```text
<repo>/
  .git/              # bare git repository
  .shared/           # files copied into every newly created worktree (e.g. .envrc)
  .hooks/            # executable repo hooks (after-worktree-add.sh)
  nix/               # optional locked orphan worktree with starter flake.nix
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
| `sap init <name> [-b BRANCH] [--no-nix] [-p]` | Initialize a new bare worktree repository (default branch: `master`) |
| `sap clone <url> [dir] [--no-nix] [-p]` | Clone a repository as a bare worktree container |
| `sap add [name] [-t TYPE] [-b BRANCH] [--from REF] [-e] [-d] [-m] [--fetch] [--no-hooks] [-p]` | Create a new worktree (branch, existing local/remote branch, or detached with random name; `-m` moves uncommitted changes), copy `.shared/`, run `direnv allow` and hooks |
| `sap branch <name>` | Create and switch to a new branch in the current worktree |
| `sap branches [--json] [--fetch]` | List available (unchecked-out) local and remote branches |
| `sap switch [name] [-p]` (`sw`) | Switch worktree (interactive TUI picker when omitted) |
| `sap list [--json]` (`ls`) | List worktrees in the current repository |
| `sap remove [name] [-f] [-D]` (`rm`) | Remove a worktree (interactive TUI picker when omitted) |
| `sap pr [number] [--no-hooks] [-p]` | Create or switch to a worktree for a GitHub pull request (requires `gh`) |
| `sap prune [--dry-run] [--keep-branches] [-f]` | Prune stale worktrees and delete their branches |
| `sap sync` | Fetch `origin`, fast-forward main worktree (if present), and rebase current branch (works in any Git repo) |
| `sap migrate [--no-nix]` | Repair and upgrade an existing worktree repository layout |
| `sap root [--name]` | Print the worktree repository root path (or basename) |
| `sap shell-init bash [--aliases]` | Emit bash shell integration |
