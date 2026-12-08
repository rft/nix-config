# AGENTS.md

Guidelines for AI agents working in this nix-config repository.

## Repository structure

- **`flake.nix`** — Flake definition with 18 inputs (nixpkgs 26.05, home-manager, denix, nix-darwin, nixos-wsl, disko, deploy-rs, etc.)
- **`hosts/`** — 11 host configs using `delib.host` (NixOS desktops: cottonwood, redwood, sequoia, myrtle, maple; NixOS servers: bristlecone, juniper (VPS); WSL: mistletoe; Darwin: lemon, pineapple; installer)
- **`modules/`** — Shared modules using `delib.module` with `singleEnableOption` pattern, organized by category (config, core, desktop, applications, applications-home, programming, terminal, editors, fonts, services, security)
- **`config/`** — Static app config files (niri, kando, espanso)
- **`lib/`** — Shared Nix utilities (python-core-packages.nix, xonsh-extra-packages.nix, titanium-palette.nix, hardened-service-config.nix)
- **`packages/`** — Custom packages (ai-usagebar)
- **`hardware/`** — Hardware-specific configs for desktop hosts and disko disk layouts for remote servers
- **`templates/`** — 11 devenv project templates (registered in `flake.nix` and listed in docs/TEMPLATES.md and readme.md)
- **`docs/`** — Documentation (MODULES.md, SETUP.md, SERVICES.md, KEYBINDINGS.md, TEMPLATES.md, VPS.md, architecture diagram `architecture.puml` → `nix-config-architecture.png`)

## Verify the target first

- Before making changes, identify the exact target config and the machine/OS required to validate it.
- Do not assume the edited path name matches the flake output or the machine that must run the verification command.
- State this explicitly before editing: `Target config: <name>. Validation host: <machine/OS>. Planned verification: <command>.`

### Host-to-system mapping

| Host | System | Type | Flake output |
|------|--------|------|-------------|
| bristlecone | x86_64-linux | server | `nixosConfigurations.bristlecone` |
| juniper | x86_64-linux | server | `nixosConfigurations.juniper` (VPS — installed via nixos-anywhere, updated via `deploy.nodes.juniper`, see docs/VPS.md) |
| cottonwood | x86_64-linux | desktop | `nixosConfigurations.cottonwood` |
| redwood | x86_64-linux | desktop | `nixosConfigurations.redwood` |
| sequoia | x86_64-linux | desktop | `nixosConfigurations.sequoia` |
| myrtle | x86_64-linux | desktop | `nixosConfigurations.myrtle` |
| maple | x86_64-linux | desktop | `nixosConfigurations.maple` (`hardware/maple.nix` is a placeholder until installed) |
| mistletoe | x86_64-linux | wsl | `nixosConfigurations.mistletoe` |
| lemon | aarch64-darwin | darwin | `darwinConfigurations.lemon` |
| pineapple | aarch64-darwin | darwin | `darwinConfigurations.pineapple` |
| installer | x86_64-linux | installer | `nixosConfigurations.installer` |

## Always validate with eval

- After every Nix change, run a matching `nix eval` against the exact target output before claiming success.
- Preferred eval targets:
  - NixOS: `nix eval .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath`
  - Darwin: `nix eval .#darwinConfigurations.<host>.config.system.build.toplevel.drvPath`
  - Home Manager: `nix eval .#homeConfigurations.<config>.activationPackage.drvPath`
- When practical, follow eval with the matching dry-run/build/test command. Eval is the minimum bar, not the whole test plan.
- If editing a module used by multiple hosts/platforms, eval at least one NixOS and one Darwin target (if applicable).
- CI (`.github/workflows/check.yml`) evals every NixOS host on Linux and every Darwin host on macOS for each push/PR, runs `nix flake check --no-build`, and fails on unformatted Nix — run `git ls-files -z '*.nix' | xargs -0 nix fmt --` before committing.
- `.github/workflows/update-flake-lock.yml` opens a weekly PR with the updated `flake.lock`.

## Prefer upstream fixes

- If an issue appears to come from upstream, first check whether it is already fixed upstream.
- This repo uses flakes — update the relevant flake input or `flake.lock` first (`nix flake update <input>` or `nix flake lock --update-input <input>`).
- Prefer an upstream PR commit or a commit already merged upstream before writing a local patch.
- Only write a local patch when those options fail. Keep it minimal.

## Denix module conventions

This repo uses the [denix](https://github.com/yunfachi/denix) framework. All modules follow a consistent pattern:

### Module template

```nix
{ delib, lib, pkgs, inputs, ... }:
let
  sharedPackages = with pkgs; [ ... ];
  linuxOnlyPackages = with pkgs; [ ... ];
in
delib.module {
  name = "category.name";
  options = delib.singleEnableOption false;

  myconfig.always = { myconfig, ... }: {
    # Auto-enable from parent module
    module.name.enable = lib.mkDefault (myconfig.parent.enable or false);
  };

  nixos.ifEnabled = {
    environment.systemPackages = sharedPackages ++ linuxOnlyPackages;
  };

  darwin.ifEnabled = {
    environment.systemPackages = sharedPackages;
  };

  home.ifEnabled = { ... };
}
```

### Key rules

- Use `delib.module` for all shared modules, `delib.host` for host configs.
- Use `delib.singleEnableOption` for feature toggles (default `false` unless always-on).
- Config modules (constants, home, user, overlays, darwin) have no enable toggle — they are always active.
- Route config by block: `nixos.*` for NixOS-only, `darwin.*` for macOS-only, `home.*` for both (via home-manager), `myconfig.*` for pre-evaluation defaults.
- Use `lib.mkDefault` for values that hosts should be able to override.
- Split packages into `sharedPackages`, `linuxOnlyPackages`, `darwinOnlyPackages` when a module targets multiple platforms.
- Shared NixOS desktop defaults (locale, pipewire, xserver, printing, timezone, firefox) live in `modules/desktop/default.nix` under `nixos.ifEnabled` with `lib.mkDefault` — override per host instead of re-declaring them.
- The timezone comes from `myconfig.constants.timezone` (default `America/Phoenix`); the desktop module, the server hosts and Home Assistant read it. Set the constant in a host's `myconfig` instead of `time.timeZone`.
- Self-hosted services are one module per service under `modules/services/` (`services.<name>`, auto-enabled by `services.enable`). A service declares its own firewall ports, systemd hardening (`lib/hardened-service-config.nix`) and borgmatic paths (`services.borgmatic.settings.*`) in its own file. Web UIs are opened on the NetBird interface only (`networking.firewall.interfaces.wt0.allowedTCPPorts`); only ports LAN devices need are opened globally.
- `networking.hostName` defaults to the denix host name (set in `modules/core/default.nix`); only set it in a host when the hostname differs from the host name (e.g. myrtle → "sequoia-archive").
- `nixosConfigurations`/`darwinConfigurations` are filtered by each host's declared `type` in `flake.nix` — adding a host requires no flake change.

### Host template

```nix
{ delib, pkgs, inputs, lib, ... }:
delib.host {
  name = "hostname";
  type = "desktop";  # desktop | wsl | darwin | installer | server
  system = "x86_64-linux";  # or aarch64-darwin

  home.home.stateVersion = "24.05";

  nixos = {
    # Freeze at the release the host was installed with — never bump on upgrades.
    # Existing hosts range from 24.11 (desktops) to 25.11 (bristlecone).
    system.stateVersion = "24.11";
    imports = [ ../../hardware/hostname.nix ];
  };

  myconfig = {
    constants.username = "nano";
    modules.feature.enable = true;
  };
}
```

## Package and overlay patterns

- Unstable packages are pinned via overlays in `modules/config/overlays/` — add new unstable pins to `unstable.nix` there, not inline.
- Custom packages live in `packages/` and are added to the overlay.
- Shared Python package lists live in `lib/python-core-packages.nix` and `lib/xonsh-extra-packages.nix`.

## Cross-platform awareness

- This repo targets NixOS (x86_64-linux), Darwin (aarch64-darwin), and WSL.
- When editing a module, check whether it uses `nixos.*`, `darwin.*`, or both — ensure changes work on all applicable platforms.
- Darwin uses Homebrew casks for GUI apps. The baseline list is in `modules/config/darwin.nix`; a cask that mirrors a feature module goes in that module's `darwin.ifEnabled` so it follows the toggle. Removing a cask from a host uninstalls and zaps it (`onActivation.cleanup = "zap"`). NixOS installs GUI apps via `environment.systemPackages`.
- lemon uses OmniWM (Homebrew cask, `desktop.omniwm`) in its scrolling Niri-style layout; the `desktop.paneru` module remains but is unused. NixOS desktops use `niri` (Wayland).

## Naming conventions

- **Hosts**: Named after trees/plants (bristlecone, redwood, lemon, mistletoe, etc.)
- **Modules**: Hierarchical dot notation (`desktop.niri`, `programming.cloud`, `applications.creative`)
- **Commit messages**: Short imperative style — "added opencode", "fixed autohide", "changed kitty to accept alt"

## What NOT to do

- Do not create NixOS options when a simple `environment.systemPackages` addition suffices.
- Do not hardcode usernames — use `myconfig.constants.username`.
- Do not add packages to `modules/core/default.nix` unless they should be on every single host, servers and the installer ISO included. Tools for machines someone sits at go in `modules/core/workstation.nix` (`core.workstation`, off on `server`/`installer` hosts); everything else in feature modules.
- Do not manage secrets (API keys, tokens, SSH keys) through Nix — they are handled outside this repo.
- Do not add Claude Code settings to home-manager — `~/.claude/settings.json` must remain writable at runtime.
