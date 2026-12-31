# Adding a New App

1. Create `apps/<name>/package.blood` with:
   - `name: "<name>"`
   - `version: "0.1.0" // x-release-please-version`
   - `src: "src"`
   - `entry: "<name>.main"`
2. Add `apps/<name>/src/main.blood` (annotate any `VERSION` constant with `// x-release-please-version`), colocated `*_tests.blood` (following [`docs/testing.md`](testing.md)), and `apps/<name>/README.md`.
3. Register `apps/<name>` in:
   - `release-please-config.json` (with `component: "<name>"` and `extra-files` for `package.blood` and `src/main.blood`)
   - `.release-please-manifest.json` (`"apps/<name>": "0.1.0"`)
4. Stage the new files with `git add` — `workspace.blood` and `flake.nix` auto-discover `apps/*` automatically (no edits to `flake.nix` needed).
5. Add an entry to the apps table in the root `README.md`.
6. Run the finish gate (`nix run .#lint`, `nix run .#test`, `nix run .#build`, and smoke-test `nix run .#<name> -- --help` / `--version`).
