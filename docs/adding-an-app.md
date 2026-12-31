# Adding a New App

1. Read [`docs/architecture.md`](architecture.md), [`docs/coding-style.md`](coding-style.md), and [`docs/testing.md`](testing.md).
2. Create `apps/<name>/package.blood` with:
   - `name: "<name>"`
   - `version: "0.1.0" // x-release-please-version`
   - `src: "src"`
   - `entry: "<name>.main"`
3. Scaffold the standard Hexagonal layout under `apps/<name>/src/` (all files in `namespace <name>`):
   - `src/main.blood` — composition root with `VERSION` (`// x-release-please-version`) and `main()` wiring `*.Live` layers
   - `src/domain/` — pure entities, value types, and `error.blood`
   - `src/ports/` — outbound `service` interfaces (one file per port)
   - `src/use_cases/` — user-facing workflows + colocated `*_tests.blood`
   - `src/adapters/` — `cli.blood` + driven `*.Live` adapters + colocated `*_tests.blood`
   - `apps/<name>/README.md`
4. Register `apps/<name>` in:
   - `release-please-config.json` (with `component: "<name>"` and `extra-files` for `package.blood` and `src/main.blood`)
   - `.release-please-manifest.json` (`"apps/<name>": "0.1.0"`)
5. Stage the new files with `git add` — `workspace.blood` and `flake.nix` auto-discover `apps/*` automatically (no edits to `flake.nix` needed).
6. Add an entry to the apps table in the root `README.md`.
7. Run the finish gate (`nix run .#lint`, `nix run .#test`, `nix run .#build`, and smoke-test `nix run .#<name> -- --help` / `--version`).
