# bloodcraft

Personal developer tools written in [Blood](https://github.com/anomalyco/blood).

## Apps

| App | Description |
| --- | --- |
| [`clot`](apps/clot/) | Find and kill processes holding TCP ports |
| [`dev`](apps/dev/) | Fuzzy project switcher and editor launcher |
| [`llm`](apps/llm/) | Draft commits, open PRs, and ask LLMs from your shell |
| [`ops`](apps/ops/) | Deterministic, harness-agnostic autonomous coding mission CLI |
| [`run`](apps/run/) | Auto-discover and run scripts across any project stack |
| [`sap`](apps/sap/) | Opinionated bare-repo git worktree manager |

## Install

```bash
nix profile add github:csvenke/bloodcraft       # all apps
nix profile add github:csvenke/bloodcraft#dev   # single app
```

## Development

```bash
nix run .#lint
nix run .#test
nix run .#build
```
