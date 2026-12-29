{
  delib,
  lib,
  pkgs,
  ...
}:
let
  # opencode can't run a command to get an API key, so the wrapper reads the
  # 9router key from passage at each launch. If that fails the variable stays
  # unset and only the 9router provider is unavailable.
  opencode = pkgs.symlinkJoin {
    name = "opencode-${pkgs.opencode.version}";
    paths = [ pkgs.opencode ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/opencode \
        --run 'if [ -z "''${NINEROUTER_API_KEY-}" ] && key=$(${lib.getExe pkgs.passage} show ai/9router 2>/dev/null </dev/null); then export NINEROUTER_API_KEY="$key"; fi; unset key'
    '';
  };

  mkModel = name: context: {
    inherit name;
    capabilities = {
      tools = true;
      input = [
        "text"
        "image"
      ];
      output = [ "text" ];
      reasoning = {
        supported = true;
        effort = [
          "low"
          "medium"
          "high"
          "xhigh"
          "max"
        ];
      };
    };
    limit = {
      inherit context;
      output = 128000;
    };
  };
in
delib.module {
  name = "editors.opencode";

  options = delib.singleEnableOption true;

  myconfig.always = { myconfig, ... }: {
    editors.opencode.enable = lib.mkDefault (myconfig.editors.enable or false);
  };

  home.ifEnabled = {
    home.packages = [ opencode ];

    xdg.configFile."opencode/opencode.json".text = builtins.toJSON {
      "$schema" = "https://opencode.ai/config.json";
      policies = [
        {
          action = "provider.use";
          resource = "opencode";
          effect = "deny";
        }
      ];
      model = "9router/cx/gpt-6.1-sol";
      # Shared gateway on bristlecone (services.ai-gateway, NetBird only).
      # Models are listed by hand: opencode 2.5.1 ignores `discovery`. Limits
      # come from the gateway's /v1/models.
      providers."9router" = {
        name = "9router";
        env = [ "NINEROUTER_API_KEY" ];
        package = "@opencode/ai/providers/openai-compatible/responses";
        settings.baseURL = "http://bristlecone.netbird.cloud:20128/v1";
        models = {
          # Codex window; the gateway reports the 1.05M API one for this model.
          "cx/gpt-6.3-astra" = mkModel "GPT-6.3 Astra" 272000;
          "cx/gpt-6.1-sol" = mkModel "GPT-6.1 Sol" 272000 // {
            settings.reasoningEffort = "high";
          };
          "cx/gpt-6.1-terra" = mkModel "GPT-6.1 Terra" 500000;
          "cx/gpt-6-luna" = mkModel "GPT-6 Luna" 272000;
          "cc/claude-opus-5-5" = mkModel "Claude Opus 5.5" 1000000;
          "cc/claude-sonnet-5-5" = mkModel "Claude Sonnet 5.5" 1000000;
          "cc/claude-haiku-5-5" = mkModel "Claude Haiku 5.5" 1000000;
        };
      };
    };
  };
}
