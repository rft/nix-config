{
  description = "rft's flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    denix = {
      url = "github:yunfachi/denix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
      inputs.nix-darwin.follows = "nix-darwin";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcats-nvim = {
      url = "github:rft/nixcat-nvim";
      # nixcat-nvim is developed against unstable (its plugins may not exist
      # in the stable channel yet), so don't pin it to the stable nixpkgs.
      inputs.nixpkgs.follows = "nixpkgs-nvim";
    };
    # Unstable as of 5619638 (neovim 0.12.7). Neovim 0.13 renamed nvim.desktop
    # to org.neovim.nvim.desktop, which breaks nixCats' wrapper. Switch the
    # follows above back to nixpkgs-unstable and drop this input once
    # BirdeeHub/nixCats-nvim#417 is merged and nixcat-nvim picks it up.
    nixpkgs-nvim.url = "github:nixos/nixpkgs/a349d4b3ce421fa2a68b233bf13609665ebf0884";

    # Source of pkgs.oh-my-pi, pkgs.hermes-agent and pkgs.hermes-desktop
    # (modules/config/overlays/). Keeps its own nixpkgs pin so
    # cache.numtide.com hits — do not add a follows.
    llm-agents.url = "github:numtide/llm-agents.nix";

    # NixOS module for the always-on Hermes gateway (modules/services/hermes-agent.nix).
    # The module needs upstream's own package (it reads its hermesVenv), whose
    # uv2nix Python set is locked against upstream's nixpkgs — do not follow ours.
    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
      # Only upstream's checks use it.
      inputs.home-manager.follows = "home-manager";
    };

    # Nous Research's official Hermes plugins (the catalog's `homeassistant` entry points
    # here). Pinned through the lock so the weekly update bumps it alongside hermes-agent.
    hermes-official-plugins = {
      url = "github:NousResearch/hermes-official-plugins";
      flake = false;
    };

    # Matt Pocock's agent skills, linked into ~/.agents/skills and ~/.claude/skills by
    # modules/programming/agent-skills.nix. Pinned so the weekly lock PR bumps them.
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };

    # More agent skills linked by modules/programming/agent-skills.nix.
    ponytail-skills = {
      url = "github:dietrichgebert/ponytail";
      flake = false;
    };
    pstack-skills = {
      url = "github:backnotprop/pstack";
      flake = false;
    };
    sem-skills = {
      url = "github:SemyonSinchenko/sem-skills";
      flake = false;
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    paneru = {
      url = "github:karinushka/paneru";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Prebuilt weekly nix-index database + wrapped comma (modules/core/default.nix).
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-mineral = {
      url = "github:cynicsketch/nix-mineral";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { denix, ... }@inputs:
    let
      mkConfigurations =
        moduleSystem:
        denix.lib.configurations {
          inherit moduleSystem;
          homeManagerUser = "nano";
          paths = [
            ./hosts
            ./modules
          ];
          extensions = with denix.lib.extensions; [
            args
            (overlays.withConfig {
              defaultTargets = [
                "nixos"
                "home"
                "darwin"
              ];
            })
            (base.withConfig {
              args.enable = true;
              rices.enable = false;
              hosts.type = {
                types = [
                  "desktop"
                  "server"
                  "wsl"
                  "installer"
                  "darwin"
                ];
              };
            })
          ];
          specialArgs = {
            inherit inputs;
          };
        };
      homeConfigurations = mkConfigurations "home";
      # Every configuration carries the full host registry (myconfig.hosts) with
      # each host's declared type; read it from one config so the OS-specific
      # outputs below can never desync from hosts/ when a host is added or retyped.
      hostTypes =
        builtins.mapAttrs (_: host: host.type)
          (builtins.head (builtins.attrValues homeConfigurations)).config.myconfig.hosts;
      filterHosts =
        wantDarwin: inputs.nixpkgs.lib.filterAttrs (name: _: (hostTypes.${name} == "darwin") == wantDarwin);
    in
    {
      nixosConfigurations = filterHosts false (mkConfigurations "nixos");
      darwinConfigurations = filterHosts true (mkConfigurations "darwin");
      inherit homeConfigurations;

      # Remote deployment targets (see docs/VPS.md). First install is done
      # with nixos-anywhere; subsequent updates with deploy-rs.
      deploy.nodes.juniper = {
        hostname = "juniper.netbird.cloud";
        profiles.system = {
          user = "root";
          sshUser = "root";
          path = inputs.deploy-rs.lib.x86_64-linux.activate.nixos inputs.self.nixosConfigurations.juniper;
        };
      };

      checks = builtins.mapAttrs (
        _: deployLib: deployLib.deployChecks inputs.self.deploy
      ) inputs.deploy-rs.lib;

      formatter = inputs.nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-darwin" ] (
        system: inputs.nixpkgs.legacyPackages.${system}.nixfmt
      );

      templates = {
        python = {
          path = ./templates/python;
          description = "Python development environment with devenv";
        };
        python-cad = {
          path = ./templates/python-cad;
          description = "Python CAD environment with build123d and cadquery";
        };
        python-electronics = {
          path = ./templates/python-electronics;
          description = "Python electronics environment with skidl";
        };
        python-datascience = {
          path = ./templates/python-datascience;
          description = "Python data science environment with devenv";
        };
        rust = {
          path = ./templates/rust;
          description = "Rust development environment with devenv";
        };
        node = {
          path = ./templates/node;
          description = "Node.js and TypeScript development environment with devenv";
        };
        gleam = {
          path = ./templates/gleam;
          description = "Gleam development environment with devenv";
        };
        haskell = {
          path = ./templates/haskell;
          description = "Haskell development environment with devenv";
        };
        amaranth = {
          path = ./templates/amaranth;
          description = "Amaranth HDL development environment with yosys and surfer";
        };
        lean = {
          path = ./templates/lean;
          description = "Lean 4 development environment with devenv";
        };
        formal = {
          path = ./templates/formal;
          description = "Formal methods environment with TLA+ and Alloy";
        };
        dafny = {
          path = ./templates/dafny;
          description = "Dafny verification-aware programming environment";
        };
        verus = {
          path = ./templates/verus;
          description = "Verus verified Rust development environment with devenv";
        };
      };

      packages.x86_64-linux.installer-iso =
        inputs.self.nixosConfigurations.installer.config.system.build.isoImage;
    };
}
