{ pkgs, config, ... }:

{
  languages.rust = {
    enable = true;
    channel = "stable";
    # Verus only works with the exact Rust version it was built with; see verus.nix.
    version = "1.100.1";
    components = [
      "rustc"
      "cargo"
      "clippy"
      "rustfmt"
      "rust-analyzer"
      "rust-src"
      "rustc-dev"
      "llvm-tools"
    ];
  };

  packages = [
    (pkgs.callPackage ./verus.nix {
      rustToolchain = config.languages.rust.toolchainPackage;
    })
  ];
}
