# Modules Reference

Every denix module in this configuration. Modules use `delib.module` with
`singleEnableOption` for toggling. The `myconfig` block controls per-host
defaults; hosts set overrides in their own `myconfig`.

---

## Config

Infrastructure modules that are always active. They have no enable option.

### constants

- **Path:** `modules/config/constants.nix`
- **Name:** `constants`
- **Description:** User constants shared across all modules via `myconfig.constants`. Defaults are set for the `nano` user but can be overridden per-host.
- **Options:**
  - `constants.username` -- default `"nano"`
  - `constants.userfullname` -- default `"nano"`
  - `constants.useremail` -- default `"nano@nomolabs.net"`
  - `constants.gitname` -- default `"rft"`
  - `constants.timezone` -- default `"America/Phoenix"`. Read by the `desktop` module (as the `time.timeZone` default), the server hosts and Home Assistant.
  - `constants.sshKeys` -- attrset of SSH public keys keyed by machine name (e.g. `{ lemon = "ssh-ed25519 ..."; }`). All keys are automatically authorized for the user on every NixOS host via the `user` module.
- **Default behavior:** Always active. Values are published to `args.shared.constants`.
- **Overriding:** Set any constant in a host's `myconfig` block, e.g. `constants.username = "astro"` for a machine with a different user. To add SSH keys, extend the `sshKeys` attrset.
- **Dependencies:** None.

### home

- **Path:** `modules/config/home.nix`
- **Name:** `home`
- **Description:** Base Home Manager configuration. Enables home-manager, sets home directory, configures git identity (using constants), and writes Claude Code settings.
- **Options:** None (always active).
- **Default behavior:** Always active for all hosts.
- **Dependencies:** `constants` (reads `myconfig.constants.username`, `myconfig.constants.gitname`, `myconfig.constants.useremail`).

### user

- **Path:** `modules/config/user.nix`
- **Name:** `user`
- **Description:** Creates the NixOS user account with `networkmanager` and `wheel` groups. Enables flakes and nix-command experimental features. Authorizes all SSH keys from `myconfig.constants.sshKeys` for the user.
- **Options:** None (always active).
- **Default behavior:** Always active for all NixOS hosts. All SSH public keys in `constants.sshKeys` are added to the user's `openssh.authorizedKeys.keys`.
- **Dependencies:** `constants` (reads `myconfig.constants.username`, `myconfig.constants.sshKeys`).

### overlays

- **Path:** `modules/config/overlays/`
- **Name:** `overlays`
- **Description:** Configures nixpkgs overlays for both NixOS and Home Manager. Provides: unstable channel, pins `vscodium`/`claude-code`/`kando` to unstable, `oh-my-pi` from `numtide/llm-agents.nix` (wrapped with bun/node/git/python3 for plugins), `hermes-agent` and `hermes-desktop` from the same flake, `actual-mcp` (`packages/actual-mcp`), nix-vscode-extensions, and a wrapped `passage` that defaults `PASSAGE_DIR` to `~/heartwood` and `PASSAGE_IDENTITIES_FILE` to `~/.ssh/id_ed25519` (the store is encrypted to each host's SSH key). Each default applies only when the variable is unset, the matching `~/.passage` path is absent and the target exists.
- **Options:** None (always active).
- **Default behavior:** Always active. Sets `config.allowUnfree = true`.
- **Dependencies:** Flake inputs (`nixpkgs-unstable`, `nix-vscode-extensions`).

---

## Core

System-level packages and shell configuration. Always enabled, except `core.workstation`, which follows the host type.

### core

- **Path:** `modules/core/default.nix`
- **Name:** `core`
- **Description:** Installs ~30 system packages on every host (bat, ripgrep, fd, fzf, git, claude-code, codex, oh-my-pi, hermes-agent, yazi, zellij, etc.) plus podman and podman-tui on Linux. Tools that only make sense on a machine someone sits at live in `core.workstation`. Enables Podman virtualisation with Docker Hub registry. Sets default user shell to xonsh. Configures weekly garbage collection on NixOS (delete older than 30 days); on Darwin, Determinate Nix manages the store.
- **Options:** None (always active).
- **Default behavior:** Always active for all NixOS hosts. On Darwin, only the shared package set is applied (`wl-clipboard` and other Linux-only packages are excluded).
- **Dependencies:** `nixcats-nvim` flake input (for Neovim).

### core.workstation

- **Path:** `modules/core/workstation.nix`
- **Name:** `core.workstation`
- **Enable option:** `myconfig.core.workstation.enable` (default: `true` except on `server` and `installer` hosts)
- **Description:** Marks a host as a machine someone sits at. Installs aria2, ffmpeg, pandoc, pass, rink, syncthing, tio, visidata and yt-dlp (plus distrobox, wl-clipboard and picat on Linux), and is the default for `editors`, `terminal.kitty` and the data-science Python set in xonsh. Leaving it off saves a server roughly 4.5 GiB of store.
- **Default behavior:** On for desktops, WSL and Macs; off for bristlecone, juniper and the installer ISO. Set it, or any module that follows it, explicitly in a host to override.
- **Dependencies:** None.

### core.ssh

- **Path:** `modules/core/ssh.nix`
- **Name:** `core.ssh`
- **Enable option:** `myconfig.core.ssh.enable` (default: `true`)
- **Description:** Enables SSH key-only access across all hosts. On NixOS, enables the OpenSSH server with password authentication disabled, keyboard-interactive disabled, and root login prohibited. Opens firewall port 22. On all platforms (including Darwin), manages `~/.ssh/authorized_keys` via Home Manager using the public keys from `myconfig.constants.sshKeys`. On macOS, Remote Login must also be enabled manually in System Settings > General > Sharing.
- **Default behavior:** Enabled by default for all hosts. Can be disabled per-host.
- **Dependencies:** `constants` (reads `myconfig.constants.sshKeys`).

### core.xonsh

- **Path:** `modules/core/xonsh.nix`
- **Name:** `core.xonsh`
- **Description:** Enables the xonsh shell system-wide with extra packages from `lib/xonsh-extra-packages.nix`: the xontribs everywhere, plus the shared data-science Python set when `core.workstation` is on.
- **Options:** None (always active).
- **Default behavior:** Always active for all NixOS hosts.
- **Dependencies:** `lib/xonsh-extra-packages.nix`.

---

## Desktop

Desktop environment modules. The top-level `desktop` module gates all sub-modules.

### desktop

- **Path:** `modules/desktop/default.nix`
- **Name:** `desktop`
- **Enable option:** `myconfig.desktop.enable` (default: `false`)
- **Description:** Imports and enables Noctalia shell (both NixOS service and HM program). Sets Noctalia to a custom "Titanium" palette built from `lib/titanium-palette.nix` (shared with nvim, yazi, zellij and oh-my-pi). On NixOS also installs `netbird-ui` and Hermes Desktop (`hermes-desktop`, Nous Research's Electron app over the same `~/.hermes` as the `hermes` CLI).
- **Default behavior:** Disabled by default. Enabled in desktop-type hosts via `myconfig.desktop.enable = true`.
- **Dependencies:** `noctalia` flake input.

### desktop.paneru

- **Path:** `modules/desktop/paneru.nix`
- **Name:** `desktop.paneru`
- **Enable option:** `myconfig.desktop.paneru.enable` (default: `false`)
- **Description:** Installs and configures paneru, a sliding tiling window manager for macOS. Manages windows on an infinite horizontal strip — opening new windows never resizes existing ones. Configured via Home Manager with a launchd agent for automatic startup.
- **Default behavior:** Does NOT auto-enable with `desktop`. Must be explicitly enabled per-host (currently enabled on none — lemon uses `desktop.omniwm`). Darwin only.
- **Dependencies:** `paneru` flake input.
- **Keybindings:**

| Action | Binding |
|--------|---------|
| Focus west | `Cmd + H` |
| Focus east | `Cmd + L` |
| Focus north | `Cmd + K` |
| Focus south | `Cmd + J` |
| Swap west | `Shift + Cmd + H` |
| Swap east | `Shift + Cmd + L` |
| Swap north | `Shift + Cmd + K` |
| Swap south | `Shift + Cmd + J` |
| Resize (grow) | `Alt + R` |
| Shrink | `Alt + S` |
| Full width | `Alt + F` |
| Center | `Alt + C` |
| Toggle tiled/floating | `Ctrl + Alt + T` |
| Stack | `Alt + ]` |
| Unstack | `Alt + [` |
| Quit | `Ctrl + Alt + Q` |

### desktop.omniwm

- **Path:** `modules/desktop/omniwm.nix`
- **Name:** `desktop.omniwm`
- **Enable option:** `myconfig.desktop.omniwm.enable` (default: `false`)
- **Description:** Installs [OmniWM](https://omniwm.app/), a macOS tiling window manager with a Niri-style scrolling column layout, from the `omniwm` cask in homebrew/cask (the app self-updates). Starts it at login via a launchd user agent that only restarts it after a crash. Settings are not managed by Nix: OmniWM (0.9+) owns `~/.config/omniwm/settings.luau`, whose defaults already use the scrolling `niri` layout on every workspace. Don't drop an old `settings.toml` there — OmniWM tries to convert it on launch, and a failed conversion leaves it on defaults with "Settings writes blocked".
- **Default behavior:** Does NOT auto-enable with `desktop`. Must be explicitly enabled per-host (lemon). Darwin only, macOS 26+.
- **Dependencies:** Homebrew (`modules/config/darwin.nix`).

### desktop.login

- **Path:** `modules/desktop/login.nix`
- **Name:** `desktop.login`
- **Enable option:** `myconfig.desktop.login.enable` (default: `false`)
- **Description:** Configures greetd with tuigreet as the login manager. Default session launches niri-session with Wayland environment variables.
- **Default behavior:** Auto-enables when `myconfig.desktop.enable` is true.
- **Dependencies:** `desktop`.

### desktop.niri

- **Path:** `modules/desktop/niri.nix`
- **Name:** `desktop.niri`
- **Enable option:** `myconfig.desktop.niri.enable` (default: `false`)
- **Description:** Sets up the Niri Wayland compositor via Home Manager. Symlinks config from `config/niri/`. Installs niri, kanshi, and wdisplays. Creates a systemd user service for the compositor.
- **Default behavior:** Auto-enables when `myconfig.desktop.enable` is true.
- **Dependencies:** `desktop`. Config files in `config/niri/`.

### desktop.rofi

- **Path:** `modules/desktop/rofi.nix`
- **Name:** `desktop.rofi`
- **Enable option:** `myconfig.desktop.rofi.enable` (default: `false`)
- **Description:** Configures Rofi launcher with a "titanium" theme generated from `lib/titanium-palette.nix`.
- **Default behavior:** Auto-enables when `myconfig.desktop.enable` is true.
- **Dependencies:** `desktop`.

### desktop.gtk

- **Path:** `modules/desktop/gtk.nix`
- **Name:** `desktop.gtk`
- **Enable option:** `myconfig.desktop.gtk.enable` (default: `false`)
- **Description:** Dark GTK theming: adw-gtk3-dark theme, breeze-dark icons, and GTK3/GTK4 colour overrides generated from `lib/titanium-palette.nix` (libadwaita ignores themes, so the overrides carry GTK4). Sets the `breeze_cursors` pointer theme (size 24) so niri and Electron apps get resize/grab cursor shapes. Enables dconf on NixOS.
- **Default behavior:** Auto-enables when `myconfig.desktop.enable` is true.
- **Dependencies:** `desktop`.

### desktop.qt

- **Path:** `modules/desktop/qt.nix`
- **Name:** `desktop.qt`
- **Enable option:** `myconfig.desktop.qt.enable` (default: `false`)
- **Description:** Themes Qt/KDE apps (e.g. Dolphin) outside Plasma using the KDE platform theme with the Breeze style, breeze-dark icons, and a "Titanium" `kdeglobals` colour scheme from `lib/titanium-palette.nix`.
- **Default behavior:** Auto-enables when `myconfig.desktop.enable` is true.
- **Dependencies:** `desktop`.

### desktop.wallpaper

- **Path:** `modules/desktop/wallpaper.nix`
- **Name:** `desktop.wallpaper`
- **Enable option:** `myconfig.desktop.wallpaper.enable` (default: `false`)
- **Description:** Animated "Melancholic Forest" live wallpaper played by mpvpaper as a systemd user service (pauses while windows fully cover it). Disables Noctalia's own wallpaper and uses the video's first frame as the lock-screen image.
- **Default behavior:** Auto-enables when `myconfig.desktop.enable` is true.
- **Dependencies:** `desktop` (Noctalia settings).

---

## Applications

GUI applications installed at the NixOS level. Gated by `applications.enable`.

### applications

- **Path:** `modules/applications/default.nix`
- **Name:** `applications`
- **Enable option:** `myconfig.applications.enable` (default: `false`)
- **Description:** Installs base GUI applications: anki, audacity, calibre, discord, flameshot, dolphin, imv (default image viewer), kitty, mpv, obs-studio, ollama, pciutils, plover, rofi, spotify. Darwin: mpv from nixpkgs plus Homebrew casks for anki, audacity, calibre, discord, obs, plover, rustdesk and spotify.
- **Default behavior:** Disabled by default. Enabled per-host.
- **Dependencies:** None.

### applications.creative

- **Path:** `modules/applications/creative.nix`
- **Name:** `applications.creative`
- **Enable option:** `myconfig.applications.creative.enable` (default: `false`)
- **Description:** Creative tools: aseprite, blender (plus the Blender Lab MCP server and add-on), krita, reaper, and the ArtCraft suite — photocraft, vectorcraft, filmcraft and soundcraft (from unstable). effectcraft, texturecraft and materialcraft are Darwin-only until they land in nixpkgs. Darwin: Homebrew casks for blender, krita, reaper and all seven ArtCraft apps (photocraft, vectorcraft, filmcraft, effectcraft, texturecraft, materialcraft, soundcraft).
- **Default behavior:** Auto-enables when `myconfig.applications.enable` is true. Can be explicitly disabled per-host (e.g., myrtle sets `false`).
- **Dependencies:** `applications`.

### applications.engineering

- **Path:** `modules/applications/engineering.nix`
- **Name:** `applications.engineering`
- **Enable option:** `myconfig.applications.engineering.enable` (default: `false`)
- **Description:** Engineering and reverse-engineering tools: alloy6, chirp, fiji, ghidra, imhex, kicad, pulseview, qemu, sdrangel, solvespace, virt-manager.
- **Default behavior:** Auto-enables when `myconfig.applications.enable` is true. Can be explicitly disabled per-host.
- **Dependencies:** `applications`.

### applications.learnharness

- **Path:** `modules/applications/learnharness.nix` (package: `packages/learnharness`, overlay `modules/config/overlays/learnharness.nix`)
- **Name:** `applications.learnharness`
- **Enable option:** `myconfig.applications.learnharness.enable` (default: `false`)
- **Description:** [LearnHarness](https://github.com/amosblomqvist/learnharness), an agent harness for learning, repackaged from upstream releases (AppImage on NixOS, signed `.app` on Darwin). Its in-app updater is inert; bump the version in the package.
- **9router:** On NixOS the launcher exports `CUSTOM_OPENAI_API_KEY` from passage entry `ai/9router`, a 9router API key. Add that entry before first use. If it is missing, the variable stays unset. The endpoint URL can't be set from outside the app, so set it once under Settings → Providers → + Add a provider → Custom endpoint: `http://bristlecone.netbird.cloud:20128/v1`, **API key** mode, key field blank. On Darwin, paste the key into that form instead (a Dock launch runs no wrapper).
- **Default behavior:** Auto-enables when `myconfig.applications.enable` is true. Can be explicitly disabled per-host.
- **Dependencies:** `applications`; the 9router endpoint needs `services.ai-gateway` on bristlecone and NetBird.

### applications.archiving

- **Path:** `modules/applications/archiving.nix`
- **Name:** `applications.archiving`
- **Enable option:** `myconfig.applications.archiving.enable` (default: `false`)
- **Description:** Archiving tools: archivebox, gallery-dl, hydrus.
- **Default behavior:** Does NOT auto-enable with `applications`. Must be explicitly enabled per-host (e.g., myrtle).
- **Dependencies:** None (no auto-enable from parent).

### applications.gaming

- **Path:** `modules/applications/gaming.nix`
- **Name:** `applications.gaming`
- **Enable option:** `myconfig.applications.gaming.enable` (default: `false`)
- **Description:** Gaming stack. NixOS: Steam (with extest, protontricks, Proton-GE), gamescope, gamemode, heroic, lutris, mangohud, prismlauncher, protonup-qt. Darwin: Steam via Homebrew cask.
- **Default behavior:** Does NOT auto-enable with `applications`. Must be explicitly enabled per-host (currently maple, lemon and pineapple).
- **Dependencies:** None (no auto-enable from parent).

---

## Applications (Home Manager)

GUI application configs managed through Home Manager. Located in `modules/applications-home/`.

### applications.helium

- **Path:** `modules/applications-home/helium.nix`
- **Name:** `applications.helium`
- **Enable option:** `myconfig.applications.helium.enable` (default: `false`, auto-enabled by `applications`)
- **Description:** Installs Helium (Linux only, via the `helium` flake input) with managed Chromium policies: Kagi default search, `r`/`y`/`a` site searches (subreddit, YouTube, Amazon), blank new tab, and force-installed Chrome Web Store extensions. Loads a titanium-palette theme with `--force-dark-mode`, seeds pinned toolbar order plus the split tab and DevTools toolbar buttons on activation, and sets Helium as BROWSER and (via xdg-mime) default for http/https/html.

### applications.kando

- **Path:** `modules/applications-home/kando.nix`
- **Name:** `applications.kando`
- **Enable option:** `myconfig.applications.kando.enable` (default: `false`)
- **Description:** Installs Kando radial menu and creates a systemd user service to run it in the background. Writes a declarative `menus.json` config with application launchers, Rofi integration, and session controls.
- **Default behavior:** Auto-enables when `myconfig.applications.enable` is true.
- **Dependencies:** `applications`.

---

## Programming

Development tools. Gated by `programs.programming.enable`.

### programs.programming

- **Path:** `modules/programming/default.nix`
- **Name:** `programs.programming`
- **Enable option:** `myconfig.programs.programming.enable` (default: `false`)
- **Description:** Core development tools: direnv, nixd, nixfmt, nodejs 22, cucumber, plantuml-c4, texlab, TeX Live (scheme-medium), Python 3.13 with core packages. Sets `nix.nixPath` to the flake's nixpkgs.
- **Default behavior:** Disabled by default. Enabled per-host.
- **Dependencies:** `lib/python-core-packages.nix`.

### programs.programming.analysis

- **Path:** `modules/programming/analysis.nix`
- **Name:** `programs.programming.analysis`
- **Enable option:** `myconfig.programs.programming.analysis.enable` (default: `false`)
- **Description:** Security analysis and formal verification tools: aflplusplus, binwalk, file, tlaplusToolbox, tlaps.
- **Default behavior:** Auto-enables when `myconfig.programs.programming.enable` is true.
- **Dependencies:** `programs.programming`.

### programs.programming.cloud

- **Path:** `modules/programming/cloud.nix`
- **Name:** `programs.programming.cloud`
- **Enable option:** `myconfig.programs.programming.cloud.enable` (default: `false`)
- **Description:** Cloud infrastructure tools: google-cloud-sdk, terraform.
- **Default behavior:** Does NOT auto-enable with `programs.programming`. Must be explicitly enabled per-host (e.g., mistletoe).
- **Dependencies:** None (no auto-enable from parent).

### programs.programming.agent-skills

- **Path:** `modules/programming/agent-skills.nix`
- **Name:** `programs.programming.agent-skills`
- **Enable option:** `myconfig.programs.programming.agent-skills.enable` (default: `false`)
- **Description:** Links agent skills per skill into `~/.agents/skills` (Codex, OpenCode, oh-my-pi) and `~/.claude/skills` (Claude Code), via home-manager. Sources (flake inputs, updated by the weekly `flake.lock` PR): Matt Pocock's skills (`mattpocock-skills`, the list from upstream's `.claude-plugin/plugin.json`), ponytail (`ponytail-skills`, skills only, not its hooks), pstack (`pstack-skills`, backnotprop's port, minus `tdd` and `teach`, which clash with Matt's) and `sem-skills` (`guideme`). Skill names must be unique across sources; an assertion fails the build otherwise. Don't also install these repos as Claude Code plugins, or each skill appears twice.
- **Default behavior:** Auto-enables when `myconfig.programs.programming.enable` is true.
- **Dependencies:** `programs.programming`.

---

## Services

Self-hosted services. Gated by `services.enable`.

### services

- **Path:** `modules/services/` (one file per service; `default.nix` holds only the parent toggle)
- **Name:** `services`, `services.<name>`
- **Enable option:** `myconfig.services.enable` (default: `false`) turns on every service below. Each also has its own `myconfig.services.<name>.enable`, which follows the parent by default, so a host can take the whole set or individual services.
- **Description:** Self-hosted services for headless servers. Each module carries its service's firewall ports, systemd hardening (shared baseline in `lib/hardened-service-config.nix`) and the paths borgmatic should back up. See `docs/SERVICES.md` for the full reference.
- **Default behavior:** Disabled by default. `services.enable` is set on bristlecone (server host).
- **Modules and ports:**
  - `services.jellyfin` — media server (firewall auto-opened, port 8096)
  - `services.mqtt` — Mosquitto MQTT broker (port 1883, firewall opened manually; per-user ACLs for `hass`, the `livegrid` panel and `zigbee2mqtt`)
  - `services.home-assistant` — home automation (firewall auto-opened, default port 8123; also opens UDP 5353 for mDNS)
  - `services.zigbee2mqtt` — Zigbee coordinator bridged into Mosquitto/Home Assistant (frontend on port 8080, NetBird-only)
  - `services.paperless` — document management (port 28981, NetBird-only)
  - `services.scanner` — document scanner ingest into Paperless: SFTP jail plus the `//<host>/scan` SMB share, consume dir at `/var/lib/scan/consume`, subdirs become tags. Enables `services.paperless` and `services.samba`. Note that it relaxes sshd's host-key and MAC algorithms host-wide for the scanner's firmware.
  - `services.samba` — Samba base setup (ports 139/445, firewall auto-opened); shares are declared by `services.scanner` and by hosts
  - `services.changedetection` — changedetection.io website monitoring (port 5000, NetBird-only)
  - `services.actual` — Actual Budget sync server (port 5006, HTTPS with a self-signed cert generated on first start, NetBird-only)
  - `services.karakeep` — bookmarks / read-it-later (port 3000, NetBird-only; pulls in meilisearch on localhost:7700 and a headless chromium on localhost:9222; AI tagging points at `services.ai-gateway`)
  - `services.ai-gateway` — 9router AI gateway shared by the other hosts (port 20128, reachable only on the Netbird interface `wt0`)
  - `services.icloud-mirror` — read-only copy of chosen iCloud Mail folders (`mbsync`, default `Agent` only) and all iCloud calendars (`vdirsyncer`) in `/srv/icloud`, for Hermes (its own `himalaya` + `khal` and an `icloud-mirror` skill) and the login user (`khal`). Login in `/var/lib/icloud-mirror`, never visible to readers; nothing syncs back.
  - `services.hermes-agent` — Hermes Agent messaging gateway and cron (`hermes-agent`) plus the web dashboard (`hermes-backend`), using upstream's NixOS module (`inputs.hermes-agent`); state in `/var/lib/hermes`, model via `services.ai-gateway`, secrets in `/var/lib/hermes/env`. Terminal commands run in the official `bubblewrap` sandbox with a private writable HOME (`terminal.home_mode: profile`, `/var/lib/hermes/.hermes/home`) where Claude Code and Codex keep their logins and sessions, for unattended coding in `/srv/projects` (no tmux/zellij: the sandbox kills background processes); also loads the official `langfuse`, `mcp-serve` and `memory-wiki` plugins (`inputs.hermes-official-plugins`), this repo's `homelab` plugin (`packages/hermes-homelab`: Paperless, Karakeep, changedetection, server health) and, when those services are on, `homeassistant` and the `actual` MCP server (`packages/actual-mcp`). Builds the package with `version = "unknown"` so plugins' `requires_hermes` gates pass (upstream stamps `0.0.0`). Ports 8642 (API server, when switched on) and 9119 (dashboard), `wt0` only.
  - `services.backup` — daily borgmatic backups of whatever the enabled services and the host declare (bristlecone adds `/srv/share`)
- **Dependencies:** None.

---

## Security

Opt-in system hardening.

### security

- **Path:** `modules/security/default.nix`
- **Name:** `security`
- **Enable option:** `myconfig.security.enable` (default: `false`)
- **Description:** Enables [nix-mineral](https://github.com/cynicsketch/nix-mineral) with its default preset plus opt-in extras from the maximum preset (`lock-root`, `minimize-swapping`, `secure-chrony`, `bluetooth-kmodules`, `tcp-window-scaling`). DNSSEC is deliberately left off. Because nix-mineral mounts `/home` noexec, it punches a narrow exec bind mount for `~/.omp/natives` so oh-my-pi can load its native modules.
- **Default behavior:** Disabled by default. Enabled on bristlecone and juniper (juniper turns `minimize-swapping` back off because its only swap is zram). NixOS only.
- **Dependencies:** `nix-mineral` flake input (imported on every NixOS host, active only when enabled).

---

## Terminal

Shell and terminal emulator configuration. Enabled by default (`singleEnableOption true`).

### terminal

- **Path:** `modules/terminal/default.nix`
- **Name:** `terminal`
- **Enable option:** `myconfig.terminal.enable` (default: `true`)
- **Description:** Configures zsh (with autosuggestion, syntax highlighting, completion) and bash. Enables atuin (shell history sync for bash/zsh/nushell) and zoxide (smart cd for zsh/bash). Adds kitty hyperlink integration for ripgrep.
- **Default behavior:** Enabled by default for all hosts.
- **Dependencies:** None.

### terminal.himalaya

- **Path:** `modules/terminal/himalaya.nix`
- **Name:** `terminal.himalaya`
- **Enable option:** `myconfig.terminal.himalaya.enable` (default: follows `core.workstation`)
- **Description:** Installs the Himalaya CLI email client (v2, from unstable) and writes `~/.config/himalaya/config.toml` with an iCloud Mail account (`imap.mail.me.com` / `smtp.mail.me.com`) sending as `constants.useremail` (an iCloud+ custom domain). The IMAP/SMTP login is the account's primary @icloud.com address (iCloud rejects the custom-domain address as a login); it is kept out of the repo in `passage` as `email/icloud-user`, and a wrapper around `himalaya` exports it as `HIMALAYA_ICLOUD_USER`, which the config's `username` expands. The app-specific password is read at runtime with `passage show email/icloud`. The config is generated directly rather than through `programs.himalaya`, because home-manager release-26.05 still emits the v1 schema; switch back on release-26.11.
- **Default behavior:** Enabled on workstations; off on servers and the installer ISO.
- **Dependencies:** `passage` store entries `email/icloud` (app-specific password) and `email/icloud-user` (login address). The module installs `passage` and `age` itself, so it also works on hosts without `core.workstation` (bristlecone enables it explicitly).

### terminal.oh-my-pi

- **Path:** `modules/terminal/oh-my-pi.nix`
- **Name:** `terminal.oh-my-pi`
- **Enable option:** `myconfig.terminal.oh-my-pi.enable` (default: follows `core.workstation`)
- **Description:** Points oh-my-pi (`omp`, installed by `core`) at the shared 9router gateway. Links `~/.omp/agent/models.yml` with a `9router` provider that discovers its models from the gateway and reads its API key with `passage show ai/9router`. Creates `~/.omp/agent/config.yml` (default model `9router/cx/gpt-6.1-sol:high`, titanium theme) only if it doesn't exist, because omp writes to it at runtime. On a host that already has one, pick the model in omp or set `modelRoles.default` by hand.
- **Default behavior:** Enabled on workstations; off on servers and the installer ISO.
- **Dependencies:** `passage` entry `ai/9router`; `services.ai-gateway` on bristlecone and NetBird.

### terminal.even-terminal

- **Path:** `modules/terminal/even-terminal.nix`
- **Name:** `terminal.even-terminal`
- **Enable option:** `myconfig.terminal.even-terminal.enable` (default: follows `core.workstation`)
- **Description:** Installs [Even Terminal](https://www.evenrealities.com/terminal) (`packages/even-terminal`, packaged from the npm release), the host for Even Realities G2 Terminal Mode, which streams local coding-agent sessions (Claude, Codex, OpenCode, …) to the glasses through the Even app. On Linux the wrapper sets `EVEN_TERMINAL_CLAUDE_CODE_EXECUTABLE` to the nixpkgs `claude`, because the Agent SDK's bundled binary cannot run on NixOS. On NixOS it opens TCP 3456 (the default LAN-mode port) so the phone can reach it. Run `even-terminal` once to finish the setup wizard (`~/.even-terminal/config.json`), then scan the QR code it prints in the Even app (Settings → Terminal Mode).
- **Default behavior:** Enabled on workstations; also enabled on bristlecone. Off on other servers and the installer ISO.
- **Dependencies:** None.

### terminal.kitty

- **Path:** `modules/terminal/kitty.nix`
- **Name:** `terminal.kitty`
- **Enable option:** `myconfig.terminal.kitty.enable` (default: follows `core.workstation`)
- **Description:** Configures the Kitty terminal emulator with cursor trail, FiraCode Nerd Font, and disabled close confirmations.
- **Default behavior:** Enabled on workstations; off on servers and the installer ISO.
- **Dependencies:** None.

### terminal.starship

- **Path:** `modules/terminal/starship.nix`
- **Name:** `terminal.starship`
- **Enable option:** `myconfig.terminal.starship.enable` (default: `true`)
- **Description:** Configures the Starship prompt with a custom two-line format themed with "titanium" (palette from `lib/titanium-palette.nix`, shared with nvim, oh-my-pi, yazi and zellij). Shows username, hostname, shell indicator, directory, git info, language versions, command duration, time, and status symbols. Integrates with zsh and nushell.
- **Default behavior:** Enabled by default for all hosts.
- **Dependencies:** None.

### terminal.nushell

- **Path:** `modules/terminal/nushell.nix`
- **Name:** `terminal.nushell`
- **Enable option:** `myconfig.terminal.nushell.enable` (default: `true`)
- **Description:** Configures Nushell with carapace completions (fuzzy matching), zoxide, yazi, starship, broot, and eza integrations. Adds kitty hyperlink support for ripgrep.
- **Default behavior:** Enabled by default for all hosts.
- **Dependencies:** None.

### terminal.xonsh

- **Path:** `modules/terminal/xonsh.nix`
- **Name:** `terminal.xonsh`
- **Enable option:** `myconfig.terminal.xonsh.enable` (default: `true`)
- **Description:** Configures xonsh for Home Manager with atuin, starship, and zoxide init. Installs Python with xonsh. Includes WSL path handling: strips `/mnt/c/` paths for performance and re-adds select Windows executables (VS Code).
- **Default behavior:** Enabled by default for all hosts.
- **Dependencies:** `lib/xonsh-extra-packages.nix`.

### terminal.zellij

- **Path:** `modules/terminal/zellij.nix`
- **Name:** `terminal.zellij`
- **Enable option:** `myconfig.terminal.zellij.enable` (default: `true`)
- **Description:** Enables the Zellij terminal multiplexer with the "titanium" theme (palette from `lib/titanium-palette.nix`, shared with yazi, nvim and oh-my-pi).
- **Default behavior:** Enabled by default for all hosts.
- **Dependencies:** None.

### terminal.yazi

- **Path:** `modules/terminal/yazi.nix`
- **Name:** `terminal.yazi`
- **Enable option:** `myconfig.terminal.yazi.enable` (default: `true`)
- **Description:** Configures the Yazi file manager (via home-manager, `package = null`) with the "titanium" theme from `lib/titanium-palette.nix` (shared with zellij, nvim and oh-my-pi). Adds the `y` shell wrapper that changes directory on exit.
- **Default behavior:** Enabled by default for all hosts. The yazi binary itself comes from `core`.
- **Dependencies:** `core` (installs `yazi`).

---

## Editors

Editor configurations. Enabled by default (`singleEnableOption true`).

### editors

- **Path:** `modules/editors/default.nix`
- **Name:** `editors`
- **Enable option:** `myconfig.editors.enable` (default: follows `core.workstation`)
- **Description:** Parent toggle for the editor sub-modules (`editors.vscode`, `editors.opencode`). Has no configuration of its own. Neovim (nixcat-nvim) is installed by `core`, not here.
- **Default behavior:** Enabled on workstations; off on servers and the installer ISO.
- **Dependencies:** None.

### editors.vscode

- **Path:** `modules/editors/vscode.nix`
- **Name:** `editors.vscode`
- **Enable option:** `myconfig.editors.vscode.enable` (default: `true`)
- **Description:** Configures VSCodium with Wayland support (ozone flags). Installs 30+ extensions (Copilot, Vim, VSpaceCode, Nix IDE, Jupyter, Magit, Claude Code, etc.). Sets up VSpaceCode keybindings, Vim integration, language servers (nixd, Svelte, Python/Jedi with Ruff), and editor settings (FiraCode font, format-on-save, sticky scroll).
- **Default behavior:** Auto-enables when `myconfig.editors.enable` is true.
- **Dependencies:** `editors`. Overlays (`nix-vscode-extensions` for marketplace packages).

#### Shared VSpaceCode / Neovim keys

The [keybinding reference](KEYBINDINGS.md) documents the shared editor layout,
editor-specific actions and differences, and the complete active Niri keymap.
VSpaceCode uses `vspacecode.bindingOverrides`; Neovim's matching bindings live
in `rft/nixcat-nvim`.

For unpublished changes in a local Neovim checkout, follow the
[local input override instructions](KEYBINDINGS.md#local-neovim-checkout).
Without an override or updated lock entry, this flake still selects the
published Neovim revision rather than the local checkout.

### editors.opencode

- **Path:** `modules/editors/opencode.nix`
- **Name:** `editors.opencode`
- **Enable option:** `myconfig.editors.opencode.enable` (default: `true`)
- **Description:** Installs OpenCode 2 (`pkgs.opencode`, pinned to nixpkgs-unstable in `modules/config/overlays/unstable.nix`) through Home Manager on NixOS and Darwin. Writes the global v2 config (`~/.config/opencode/opencode.json`) with a provider policy that disables the built-in OpenCode provider; other authenticated providers remain available. Adds the shared 9router gateway as provider `9router` and makes `9router/cx/gpt-6.1-sol` (high effort) the default model; a wrapper exports `NINEROUTER_API_KEY` from `passage` entry `ai/9router`. Models are listed by hand in the module, because opencode 2.5.1 doesn't discover them. The background server keeps the environment it started with, so run `opencode service restart` after changing the key. (pineapple's llama.cpp server is reserved for Karakeep and is not wired in.)
- **Default behavior:** Auto-enables when `myconfig.editors.enable` is true. To disable on a specific host, set `myconfig.editors.opencode.enable = false`.
- **Dependencies:** `editors`; `passage` entry `ai/9router`; `services.ai-gateway` on bristlecone and NetBird.

---

## Fonts

Font packages and fontconfig. Auto-enables with desktop.

### fonts

- **Path:** `modules/fonts/default.nix`
- **Name:** `fonts`
- **Enable option:** `myconfig.fonts.enable` (default: `false`)
- **Description:** Installs Nerd Fonts (FiraCode, JetBrains Mono), Fira Code symbols, and Inter. Configures fontconfig defaults: Inter for serif/sans-serif, FiraCode for monospace.
- **Default behavior:** Auto-enables when `myconfig.desktop.enable` is true.
- **Dependencies:** `desktop` (via auto-enable).
