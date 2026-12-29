{
  delib,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  yamlFormat = pkgs.formats.yaml { };

  # Models are discovered from the gateway's /v1/models. The key is a 9router
  # API key; omp runs the "!" command when it first needs it, so it never
  # lands in the store.
  models = yamlFormat.generate "omp-models.yml" {
    providers."9router" = {
      baseUrl = "http://bristlecone.netbird.cloud:20128/v1";
      api = "openai-responses";
      apiKey = "!${lib.getExe pkgs.passage} show ai/9router";
      authHeader = true;
      discovery.type = "openai-models-list";
    };
  };

  initialConfig = yamlFormat.generate "omp-config.yml" {
    modelRoles.default = "9router/cx/gpt-6.1-sol:high";
    symbolPreset = "nerd";
    composer.shape = "box";
    theme.dark = "titanium";
    # Marks omp's first-run setup as done.
    setupVersion = 3;
  };
in
delib.module {
  name = "terminal.oh-my-pi";

  options = delib.singleEnableOption false;

  # The package itself is in modules/core, on every host. This only points it
  # at the shared 9router gateway (services.ai-gateway, NetBird only).
  myconfig.always =
    { myconfig, ... }:
    {
      terminal.oh-my-pi.enable = lib.mkDefault myconfig.core.workstation.enable;
    };

  home.ifEnabled = {
    home.file.".omp/agent/models.yml".source = models;

    # omp writes model and theme choices back to config.yml, so it can't be a
    # store symlink: create it once, then leave it alone.
    home.activation.ompConfig = inputs.home-manager.lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ ! -e "$HOME/.omp/agent/config.yml" ]; then
        run install -m 600 ${initialConfig} "$HOME/.omp/agent/config.yml"
      fi
    '';
  };
}
