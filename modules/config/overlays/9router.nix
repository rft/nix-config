{ delib, ... }:
delib.overlayModule {
  name = "9router";
  # TEMPORARY: 9router 0.6.5, ahead of nixpkgs. Codex GPT-6.3 Astra
  # (cx/gpt-6.3-astra) needs 9router >= 0.6.2, and nixpkgs-unstable and master
  # were both on 0.5.119 as of 2026-12-29.
  #
  # AGENTS: remove this once nixpkgs-unstable has _9router >= 0.6.5. Check with
  #   nix eval --raw .#nixosConfigurations.bristlecone.pkgs.unstable._9router.version
  # From that version on this overlay already passes the nixpkgs package through
  # and prints an evaluation warning. To remove it:
  #   1. delete this file and packages/9router/
  #   2. add `_9router` back to the inherit list in ./unstable.nix
  overlay =
    final: prev:
    let
      version = "0.6.5";
      nixpkgs9router = final.unstable._9router;
    in
    {
      _9router =
        if prev.lib.versionAtLeast nixpkgs9router.version version then
          prev.lib.warn "nixpkgs-unstable has 9router ${nixpkgs9router.version}; remove modules/config/overlays/9router.nix (steps in the file)" nixpkgs9router
        else
          nixpkgs9router.overrideAttrs (
            finalAttrs: old: {
              inherit version;
              src = final.unstable.fetchzip {
                url = "https://registry.npmjs.org/9router/-/9router-${version}.tgz";
                hash = "sha256-qzV3dTK2Et6Rd4KrWjH1BErqv46ZoNd/yrzemjo9DGc=";
              };
              # nixpkgs' postPatch copies in its own 0.5.x lock file; replace it.
              postPatch = old.postPatch + ''
                cp -f ${../../../packages/9router/package-lock.json} package-lock.json
              '';
              # Set directly: overriding npmDepsHash doesn't rebuild npmDeps.
              npmDeps = final.unstable.fetchNpmDeps {
                name = "9router-${version}-npm-deps";
                inherit (finalAttrs) src postPatch;
                hash = "sha256-ciAXgn8qIrqFl9OC2k7gD9KJcW43C3idaUyD4U7vV/Y=";
              };
            }
          );
    };
}
