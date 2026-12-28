# Prebuilt Verus release (nixpkgs doesn't package Verus).
#
# To update, change these together:
#   - `version` and the hashes below (from the GitHub release)
#   - `languages.rust.version` in devenv.nix (toolchain in the release's version.json)
#   - `vstd` in Cargo.toml (listed by `cargo verus toolchain list`)
{
  lib,
  stdenv,
  fetchzip,
  autoPatchelfHook,
  makeWrapper,
  # Must be the exact Rust version Verus was built with, including rustc-dev:
  # rust_verify links against its librustc_driver.
  rustToolchain,
}:
let
  version = "0.2026.12.27.fb52791";
  sources = {
    x86_64-linux = {
      platform = "x86-linux";
      hash = "sha256-ny2CoCtQwYgzfdlY8w7LhJrmwcUgWrlG11GVO98aF6M=";
    };
    aarch64-linux = {
      platform = "arm64-linux";
      hash = "sha256-mwcruPWVUnqPCNxTdvDrPCMSoHpZ2PJ+f8R2FnC8nBA=";
    };
    aarch64-darwin = {
      platform = "arm64-macos";
      hash = "sha256-WMftmNraZpmnYUT44WNb83dR0EhnvIyj2ZWRapd5H58=";
    };
  };
  source = sources.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation {
  pname = "verus";
  inherit version;

  src = fetchzip {
    url = "https://github.com/verus-lang/verus/releases/download/release/${version}/verus-${version}-${source.platform}.zip";
    inherit (source) hash;
  };

  nativeBuildInputs = [ makeWrapper ] ++ lib.optional stdenv.hostPlatform.isLinux autoPatchelfHook;
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    stdenv.cc.cc.lib
    rustToolchain
  ];

  # Stripping would drop the crate metadata from the bundled proc macros.
  dontStrip = true;

  # Verus finds its other files next to the running binary, so keep the release
  # directory intact and expose wrappers. VERUS_USE_RUSTUP=0 makes it use the
  # toolchain from Nix instead of calling rustup.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    cp -r . $out/libexec/verus
    chmod +x $out/libexec/verus/{verus,cargo-verus,rust_verify,z3}
    for bin in verus cargo-verus; do
      makeWrapper $out/libexec/verus/$bin $out/bin/$bin \
        --set VERUS_USE_RUSTUP 0 \
        --prefix PATH : ${rustToolchain}/bin
    done
    runHook postInstall
  '';

  postFixup = lib.optionalString stdenv.hostPlatform.isDarwin ''
    install_name_tool -add_rpath ${rustToolchain}/lib $out/libexec/verus/rust_verify
  '';

  meta = {
    description = "Verified Rust for low-level systems code";
    homepage = "https://github.com/verus-lang/verus";
    license = lib.licenses.mit;
    platforms = lib.attrNames sources;
    mainProgram = "verus";
  };
}
