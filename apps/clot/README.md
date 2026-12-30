# clot

Interactive TCP port and process killer for the terminal.

## Install

```bash
nix profile add github:csvenke/bloodworks#clot
```

## Usage

```bash
clot                    # pick a listening TCP port and send SIGTERM
clot 3000               # clot port 3000 directly
clot 3000 5173          # clot multiple ports directly
clot -f [port...]       # force kill with SIGKILL instead of SIGTERM
clot -l                 # list listening TCP ports
clot -p                 # print selected PID instead of killing
clot -a                 # include other users' processes when readable (e.g. with sudo)
```

## How it works

`clot` reads `/proc/net/tcp`, `/proc/net/tcp6`, and `/proc/<pid>/` directly on Linux with zero external runtime dependencies.

- PID `1` and `clot` itself are always excluded.
- If multiple processes share a listening socket (e.g. master/worker servers), direct-port mode signals each matching PID once.
- Ports held by other users whose `/proc/<pid>/fd` is not readable are reported as hidden rather than missing.
