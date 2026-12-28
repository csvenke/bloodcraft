{
  lib,
  writeShellApplication,
  blood,
  clang,
  git,
  discoveredApps,
}:

let
  appList = lib.attrValues discoveredApps;

  entryCases = lib.concatMapStringsSep "\n" (app: ''
    "${app.name}") echo "${app.entry}" ;;'') appList;

  allNames = lib.concatMapStringsSep " " (app: ''"${app.name}"'') appList;
in
writeShellApplication {
  name = "build";
  runtimeInputs = [
    blood
    clang
    git
  ];
  text = ''
    entry_for() {
      case "$1" in
        ${entryCases}
        *) return 1 ;;
      esac
    }

    blood pkg fetch
    mkdir -p dist

    if [ "$#" -gt 0 ] && [[ "$1" != -* ]]; then
      app="$1"
      shift
      if ! entry="$(entry_for "$app")"; then
        echo "Unknown app: $app (available: ${lib.concatMapStringsSep ", " (a: a.name) appList})" >&2
        exit 1
      fi
      blood build "$entry" -o "dist/$app" "$@"
    else
      apps=(${allNames})
      for app in "''${apps[@]}"; do
        entry="$(entry_for "$app")"
        blood build "$entry" -o "dist/$app" "$@"
      done
    fi
  '';
}
