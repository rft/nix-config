{ delib, ... }:
delib.module {
  name = "desktop.omniwm";

  options = delib.singleEnableOption false;

  # OmniWM is a macOS-only Swift tiling WM with a Niri-style scrolling column
  # layout (and an optional dwindle layout). No Nix package exists; the cask
  # lives in homebrew/cask core and the app updates itself.
  #
  # Settings are not managed here. Since 0.9 OmniWM owns
  # ~/.config/omniwm/settings.luau and its schema moves between releases; it
  # imports a legacy settings.toml on launch, and if that import fails it runs
  # on defaults and blocks all settings writes. Its defaults already use the
  # scrolling "niri" layout on every workspace.
  darwin.ifEnabled = {
    homebrew.casks = [ "omniwm" ];

    # Start at login. Only restart on a crash (non-zero exit), not on a clean
    # quit, so the in-app updater's quit-and-relaunch doesn't race launchd.
    # The path is Homebrew's /Applications install, not a Nix store path.
    launchd.user.agents.omniwm = {
      serviceConfig = {
        Label = "com.barut.omniwm";
        ProgramArguments = [ "/Applications/OmniWM.app/Contents/MacOS/OmniWM" ];
        RunAtLoad = true;
        KeepAlive.SuccessfulExit = false;
      };
    };
  };
}
