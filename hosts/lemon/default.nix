{
  delib,
  pkgs,
  inputs,
  ...
}:
let
  karabinerConfig = pkgs.writeText "karabiner.json" (
    builtins.toJSON {
      profiles = [
        {
          name = "Default profile";
          selected = true;
          virtual_hid_keyboard = {
            keyboard_type_v2 = "ansi";
          };
          complex_modifications = {
            rules = [
              {
                description = "Caps Lock: tap for Escape, hold for Control";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "caps_lock";
                      modifiers.optional = [ "any" ];
                    };
                    to = [
                      {
                        key_code = "left_control";
                        lazy = true;
                      }
                    ];
                    to_if_alone = [
                      { key_code = "escape"; }
                    ];
                  }
                ];
              }
            ];
          };
        }
      ];
    }
  );
in
delib.host {
  name = "lemon";
  type = "darwin";
  system = "aarch64-darwin";

  home.home.stateVersion = "24.05";

  home.home.activation.karabinerConfig =
    inputs.home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ]
      ''
        DEST="$HOME/.config/karabiner"
        mkdir -p "$DEST"
        cp -f ${karabinerConfig} "$DEST/karabiner.json"
        chmod 600 "$DEST/karabiner.json"
      '';

  darwin = {
    # trusted: Homebrew 6 refuses to load casks from untrusted third-party taps,
    # which aborts the brew bundle phase of activation (and the zap cleanup).
    homebrew.taps = [
      {
        name = "fujacob/cotabby";
        trusted = true;
      }
    ];
    homebrew.casks = [
      "topnotch"
      "handy"
      "fujacob/cotabby/cotabby"
    ];
    system.defaults.dock.autohide = true;

    # Symbolic hotkeys (System Settings → Keyboard → Keyboard Shortcuts).
    # Take effect after a logout. Key params are (ASCII, keycode, modifiers);
    # Space is (32, 49), Control+Option is 262144 + 524288.
    system.defaults.CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
      # Spotlight moves from ⌘Space to ⌃⌥Space, swapping with OmniWM's
      # command palette (rebound to ⌘Space in OmniWM's own settings.luau).
      "64" = {
        enabled = true;
        value = {
          parameters = [
            32
            49
            786432
          ];
          type = "standard";
        };
      };
      # "Show Finder search window" (⌥⌘Space): off, keeps the chord free.
      "65".enabled = false;
      # "Select next source in Input menu" defaults to ⌃⌥Space and would
      # fire alongside Spotlight; lemon only has the U.S. layout anyway.
      "61".enabled = false;
    };
  };

  myconfig = {
    constants.username = "astro";

    applications.enable = true;
    applications.gaming.enable = true;
    desktop.omniwm.enable = true;
    programs.programming.enable = true;
    programs.programming.cloud.enable = true;
    fonts.enable = true;
  };
}
