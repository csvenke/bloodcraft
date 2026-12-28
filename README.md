# bloodworks

Personal software factory monorepo — all software written in the [Blood](https://github.com/anomalyco/blood) programming language.

## Apps

| App | Description | Install / Run |
| --- | --- | --- |
| [`dev`](apps/dev/) | Effortless project navigation for the terminal | `nix run github:csvenke/bloodworks#dev` |

## Development

Enter the dev shell (via `direnv` or manually):

```bash
nix develop
```

Workspace commands (run across the whole repo by default, or pass an app name to scope):

```bash
nix run .#lint              # blood check + blood lint (or: nix run .#lint -- dev)
nix run .#test              # blood test (pass any blood test filter args)
nix run .#build             # build all apps into dist/ (or: nix run .#build -- dev)
nix run .#benchmark         # run Blood benchmarks
nix run .#clean             # remove dist/ and .blood/
nix run .#dev -- --version  # build (cached) and run an app directly
```

## Installing an app with Nix

```bash
nix profile add github:csvenke/bloodworks#dev
```
