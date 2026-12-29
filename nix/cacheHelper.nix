{ pkgs }:

pkgs.stdenv.mkDerivation {
  name = "nimble-cache-helper";
  src = pkgs.nimble.src;
  nativeBuildInputs = [
    pkgs.nim
    pkgs.git
  ];

  buildPhase = ''
    cp ${./cache_helper.nim} ./cache_helper.nim
    nim c \
      --path:src \
      --path:${pkgs.nim.nim}/nim \
      --nimcache:$(mktemp -d) \
      -d:nimcore \
      -d:zippyNoSimd \
      -o:cache_helper \
      cache_helper.nim
  '';

  installPhase = ''
    mkdir -p $out/bin
    cp cache_helper $out/bin/nimble-cache-helper
  '';
}
