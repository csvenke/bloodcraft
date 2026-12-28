{
  writeShellApplication,
  blood,
  clang,
  git,
  jq,
}:

writeShellApplication {
  name = "lint";
  runtimeInputs = [
    blood
    clang
    git
    jq
  ];
  text = ''
    blood pkg fetch
    blood check

    targets=()
    if [ "$#" -gt 0 ]; then
      for arg in "$@"; do
        if [ -d "apps/$arg/src" ]; then
          targets+=("apps/$arg/src")
        elif [ -d "apps/$arg" ]; then
          targets+=("apps/$arg")
        elif [ -d "pkg/$arg/src" ]; then
          targets+=("pkg/$arg/src")
        elif [ -d "pkg/$arg" ]; then
          targets+=("pkg/$arg")
        else
          targets+=("$arg")
        fi
      done
    else
      shopt -s nullglob
      for dir in apps/* pkg/*; do
        [ -f "$dir/package.blood" ] || continue
        if [ -d "$dir/src" ]; then
          targets+=("$dir/src")
        else
          targets+=("$dir")
        fi
      done
    fi

    if [ "''${#targets[@]}" -gt 0 ]; then
      blood lint "''${targets[@]}"
    fi

    # Ensure every app under apps/* is registered in release-please config & manifest.
    if [ -f release-please-config.json ] && [ -f .release-please-manifest.json ]; then
      shopt -s nullglob
      missing=0
      for dir in apps/*; do
        [ -f "$dir/package.blood" ] || continue
        if ! jq -e --arg p "$dir" '.packages | has($p)' release-please-config.json >/dev/null; then
          echo "error: $dir is missing from release-please-config.json" >&2
          missing=1
        fi
        if ! jq -e --arg p "$dir" 'has($p)' .release-please-manifest.json >/dev/null; then
          echo "error: $dir is missing from .release-please-manifest.json" >&2
          missing=1
        fi
      done
      [ "$missing" -eq 0 ] || exit 1
    fi
  '';
}
