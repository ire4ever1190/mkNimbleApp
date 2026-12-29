# mkNimbleApp

Nix flake utility for wrapping nimble binary projects. Can get most of the information needed from your nimble
files and produce a derivation containing all the binaries.

This also supports creating a working dev environment for a project, run `nix develop` to have all the Nim dependencies configured

## Usage

Make sure your app has a `nimble.lock` file, this ensures you always get the same dependencies and ensures the nix hash is stable

### Template 

You can use the basic template to get you started via `nix flake init -t github:ire4ever1190/mkNimbleApp`

### Manual

Add this into your flake inputs
```nix
nimbleUtils = {
  url = "github:ire4ever1190/mkNimbleApp";
  inputs.nixpkgs.follows = "nixpkgs";
}
```
and then call it inside your flake
```nix
let
  pkgs = import nixpkgs {
    inherit system;
    overlays = [ nimbleUtils.overlays.default ];
  };
in
  pkgs.mkNimbleApp {
    src = ./.;
  
    # The first run WILL fail, just paste the given hash in after aftwards.
    # This stores the hash of your dependencies.
    # You can also remove this and use the experimental downloader that fetches everything via nix,
    # saves needing to maintain the hash
    nimbleHash = ""; 
  
    meta = {
      description = "Some nimble app";
      homepage = "https://github.com/foo/bar";
      license = pkgs.lib.licenses.mit;
      mainProgram = "someBinary";
    };
  }
```
