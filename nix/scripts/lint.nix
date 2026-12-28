{
  writeShellApplication,
  blood,
  clang,
  git,
}:

writeShellApplication {
  name = "lint";
  runtimeInputs = [
    blood
    clang
    git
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
  '';
}
