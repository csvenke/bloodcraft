# run

Auto-discover and run scripts across any project stack.

## Install

```bash
nix profile add github:csvenke/bloodcraft#run
```

## Usage

```bash
run              # discover scripts in the current directory and pick one to run
run ~/my-project # discover and run scripts in a specific directory
run -p           # print the selected command instead of running it
run -l           # list all discovered commands
```

## Supported runners

| Runner | Source | Commands |
| --- | --- | --- |
| Node | `package.json` (`bun`, `pnpm`, `yarn`, or `npm` via lockfile) | `<pm> run <script>` |
| .NET | `*.csproj` (recursive, skips `bin`/`obj`/`node_modules`/hidden) | `dotnet run --project <dir>`, `dotnet watch --project <dir>` |
| Make | `GNUmakefile` / `makefile` / `Makefile` | `make <target>` |
| Just | `justfile` / `Justfile` / `.justfile` | `just <recipe>` |
| Blood | `workspace.blood` / `package.blood` | `blood test`, `blood check`, `blood lint`, `blood build`, `blood bench`, `blood run` |
| Elixir | `mix.exs` | `mix <alias>`, `mix test`, `mix compile`, `mix format --check-formatted`, `mix phx.server` |
| Nix | `flake.nix` & `nix/scripts/*.nix` | `nix run .#<app>`, `nix flake check`, `nix build`, `nix develop` |

Each runner is automatically enabled when its corresponding tool is available on `PATH`.
