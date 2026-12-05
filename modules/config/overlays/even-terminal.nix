{ delib, ... }:
delib.overlayModule {
  name = "even-terminal";
  # Not in nixpkgs — Even Realities G2 Terminal Mode host, packaged from npm.
  overlay = _final: prev: {
    even-terminal = prev.callPackage ../../../packages/even-terminal { };
  };
}
