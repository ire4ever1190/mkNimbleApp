{ pkgs }:

# Experimental proof of concept: seed Nimble's download cache from Git revisions
# fetched during evaluation, then let Nimble install everything offline.
{ src, lockFile }:
let
  cacheHelper = pkgs.callPackage ./cacheHelper.nix { };
  lock = builtins.fromJSON (builtins.readFile lockFile);
  packages = pkgs.lib.filterAttrs (name: _: name != "nim") lock.packages;

  packageDir = name: dep: "${name}-${dep.version}-${dep.checksums.sha1}";

  fetched = pkgs.lib.mapAttrs (
    name: dep:
    if dep.downloadMethod == "git" then
      builtins.fetchGit {
        url = dep.url;
        rev = dep.vcsRevision;
        submodules = true;
        exportIgnore = false;
      }
    else
      throw "lockfile-driven dependencies currently only support git (${name} uses ${dep.downloadMethod})"
  ) packages;

  metadataFiles = pkgs.lib.mapAttrs (
    name: dep:
    pkgs.writeText "${name}-nimblemeta.json" (
      builtins.toJSON {
        version = 1;
        metaData = {
          url = dep.url;
          downloadMethod = dep.downloadMethod;
          vcsRevision = dep.vcsRevision;
          files = [ ];
          binaries = [ ];
          specialVersions = [ dep.version ];
        };
      }
    )
  ) packages;

  packageListFile = pkgs.writeText "nimble-packages.json" (
    builtins.toJSON (
      pkgs.lib.mapAttrsToList (name: dep: {
        inherit name;
        url = dep.url;
        method = dep.downloadMethod;
        tags = [ ];
        description = "";
        license = "unknown";
      }) packages
    )
  );

  # fetchGit exports no .git directory. Rebuild just the index so Nimble uses
  # git ls-files (excluding the seed metadata from checksums). A detached HEAD
  # reports the locked revision without requiring the original Git objects.
  cacheCommands = pkgs.lib.mapAttrsToList (name: dep: ''
    cache=$(nimble-cache-helper cache-path "$HOME/.nimble/pkgcache" ${pkgs.lib.escapeShellArg dep.url} ${pkgs.lib.escapeShellArg dep.version} ${pkgs.lib.escapeShellArg dep.vcsRevision})
    mkdir -p "$cache"
    cp -r ${builtins.getAttr name fetched}/. "$cache/"
    chmod -R u+w "$cache"
    cd "$cache"
    git init -q
    git add .
    printf '%s\n' ${pkgs.lib.escapeShellArg dep.vcsRevision} > .git/HEAD
    git config remote.origin.url ${pkgs.lib.escapeShellArg dep.url}
    cp ${builtins.getAttr name metadataFiles} "$cache/nimblemeta.json"
    chmod +w "$cache/nimblemeta.json"
    cd "$projectDir"
  '') packages;

  verifyCommands = pkgs.lib.mapAttrsToList (
    name: dep:
    let
      expectedDir = packageDir name dep;
    in
    ''
      test -d "nimbledeps/pkgs2"/${pkgs.lib.escapeShellArg expectedDir}
      jq -e \
        --arg rev ${pkgs.lib.escapeShellArg dep.vcsRevision} \
        --arg url ${pkgs.lib.escapeShellArg dep.url} \
        '.metaData.vcsRevision == $rev and .metaData.url == $url' \
        "nimbledeps/pkgs2"/${pkgs.lib.escapeShellArg expectedDir}/nimblemeta.json > /dev/null
    ''
  ) packages;
in
pkgs.stdenv.mkDerivation {
  name = "deps";
  inherit src;
  nativeBuildInputs = with pkgs; [
    nimble
    nim
    git
    jq
    cacheHelper
  ];

  buildPhase = ''
    export HOME=$(mktemp -d)
    projectDir=$(pwd)
    mkdir -p "$HOME/.nimble" nimbledeps

    cp ${packageListFile} "$HOME/.nimble/packages_official.json"
    cp ${packageListFile} nimbledeps/packages_official.json
    printf '[]\n' > "$HOME/.nimble/packages_temp.json"
    printf '[]\n' > "$HOME/.nimble/official-nim-releases.json"
    printf '[]\n' > nimbledeps/packages_temp.json
    printf '[]\n' > nimbledeps/official-nim-releases.json

    ${pkgs.lib.concatStringsSep "\n" cacheCommands}

    cd "$projectDir"
    nimble --useSystemNim --offline setup

    ${pkgs.lib.concatStringsSep "\n" verifyCommands}

    # Keep the generated output deterministic, as in the fixed-output build.
    nimble-cache-helper clean-metadata nimbledeps "$projectDir"

    cd nimbledeps
    for link in bin/*; do
      [ -e "$link" ] && rm -f "$(readlink -f "$link")"
    done
    rm -rf bin
    rm -f official-nim-releases.json packages_temp.json packages_official.json
    cd ..
  '';

  installPhase = ''
    cp -r nimbledeps $out
  '';

  dontPatchShebangs = true;
}
