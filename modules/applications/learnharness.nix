{
  delib,
  lib,
  pkgs,
  ...
}:
let
  # LearnHarness has no env var or config file for the custom endpoint's URL:
  # it is stored with a binding to the key in its own settings.json/auth.json,
  # so it is entered once in the app (Settings → Providers → + Add a provider →
  # Custom endpoint → this URL, "API key" mode, key field left blank).
  # The key does come from the environment: CUSTOM_OPENAI_API_KEY wins over a
  # saved one, so the wrapper reads the 9router API key from passage at each
  # launch. A missing entry or a locked identity just leaves it unset, and the
  # app falls back to any key saved in its UI.
  ninerouterKeyEntry = "ai/9router";

  learnharness = pkgs.symlinkJoin {
    name = "learnharness-${pkgs.learnharness.version}";
    paths = [ pkgs.learnharness ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/learnharness \
        --run 'if [ -z "''${CUSTOM_OPENAI_API_KEY-}" ] && key=$(${lib.getExe pkgs.passage} show ${ninerouterKeyEntry} 2>/dev/null </dev/null); then export CUSTOM_OPENAI_API_KEY="$key"; fi; unset key'
    '';
  };
in
delib.module {
  name = "applications.learnharness";

  options = delib.singleEnableOption false;

  myconfig.always =
    { myconfig, ... }:
    {
      applications.learnharness.enable = lib.mkDefault (myconfig.applications.enable or false);
    };

  # Endpoint: http://bristlecone.netbird.cloud:20128/v1 (services.ai-gateway,
  # NetBird only). Darwin installs the plain .app: symlinkJoin would rebuild
  # the signed bundle out of per-file symlinks, and a Dock/Finder launch never
  # runs a wrapper anyway, so there the key is pasted into the app once.
  nixos.ifEnabled = {
    environment.systemPackages = [ learnharness ];
  };

  darwin.ifEnabled = {
    environment.systemPackages = [ pkgs.learnharness ];
  };
}
