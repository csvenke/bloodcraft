# bloodworks

Personal developer tools written in [Blood](https://github.com/anomalyco/blood).

## Apps

| App | Description |
| --- | --- |
| [`clot`](apps/clot/) | Interactive TCP port and process killer for the terminal |
| [`dev`](apps/dev/) | Effortless project navigation for the terminal |
| [`llm`](apps/llm/) | Effortless LLM-assisted developer workflows for the terminal |
| [`run`](apps/run/) | Interactive project script runner for the terminal |
| [`sap`](apps/sap/) | Git worktree manager for the terminal |

## Install

```bash
nix profile add github:csvenke/bloodworks       # all apps
nix profile add github:csvenke/bloodworks#dev   # single app
```

## Development

```bash
nix run .#lint
nix run .#test
nix run .#build
```
