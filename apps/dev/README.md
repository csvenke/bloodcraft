# dev

Effortless project navigation for the terminal.

## Install

```bash
nix profile add github:csvenke/bloodworks#dev
```

## Usage

```bash
dev                     # search $DEV_PATHS or $HOME
dev ~/work ~/personal   # search specific paths
dev -p                  # print selected path instead of opening $EDITOR
```

## Shell integration

Add to `~/.bashrc` for a safe `dc` (`cd` to selected project) helper:

```bash
eval "$(dev --shell-init bash)"
```

## Configuration

- `VISUAL` / `EDITOR` — editor to launch in the selected project
- `DEV_PATHS` — space-separated directories to search (defaults to `$HOME`)
- Any [Nerd Font](https://www.nerdfonts.com/) for icons
