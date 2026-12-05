{ delib, inputs, ... }:
delib.overlayModule {
  name = "unstable";
  overlays = [
    (final: _prev: {
      unstable = import inputs.nixpkgs-unstable {
        inherit (final.stdenv.hostPlatform) system;
        config.allowUnfree = true;
      };
    })
    (_final: prev: {
      inherit (prev.unstable)
        vscodium
        claude-code
        kando
        llama-cpp
        colima
        docker-client
        lima
        handy
        _9router
        herdr
        himalaya
        opencode
        photocraft
        vectorcraft
        filmcraft
        soundcraft
        ;
    })
  ];
}
