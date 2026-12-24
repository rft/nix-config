{ delib, inputs, ... }:
delib.overlayModule {
  name = "hermes-agent";
  # Nous Research's Hermes Agent and its official Electron desktop app, from
  # numtide/llm-agents.nix (served by cache.numtide.com, like pkgs.oh-my-pi)
  # as pkgs.hermes-agent and pkgs.hermes-desktop.
  overlay = final: _prev: {
    inherit (inputs.llm-agents.packages.${final.stdenv.hostPlatform.system})
      hermes-agent
      hermes-desktop
      ;
  };
}
