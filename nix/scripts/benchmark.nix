{
  writeShellApplication,
  blood,
  clang,
  git,
}:

writeShellApplication {
  name = "benchmark";
  runtimeInputs = [
    blood
    clang
    git
  ];
  text = ''
    blood pkg fetch

    args=()
    for arg in "$@"; do
      if [ -f "apps/$arg/package.blood" ]; then
        args+=("apps/$arg")
      elif [ -f "pkg/$arg/package.blood" ]; then
        args+=("pkg/$arg")
      else
        args+=("$arg")
      fi
    done

    blood bench "''${args[@]}"
  '';
}
