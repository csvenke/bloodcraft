# Upgrading Blood

1. Update `version`, platform SHA-256 hashes, and `bloodSrc` (`rev` + `hash`) in `nix/blood.nix`, and update the pinned version note in `AGENTS.md`.
2. Run `blood pkg update` to refresh `package.lock`, then fix any breaking changes across `pkg/*` and `apps/*` (`nix develop` / `direnv` automatically updates `.agents/skills/blood` to the new toolchain's bundled skill).
3. Verify with:
   - `nix run .#lint`
   - `nix run .#test`
   - `nix run .#build`
   - `nix build .#default`
   - `nix flake check`
