{
  delib,
  inputs,
  lib,
  pkgs,
  ...
}:
delib.module {
  name = "security";

  options = delib.singleEnableOption false;

  nixos.always.imports = [
    inputs.nix-mineral.nixosModules.nix-mineral
  ];

  # nix-mineral turns this into services.resolved.settings.Resolve.DNSSEC.
  # 26.05 defines that option natively (25.11 did not, which is why this used
  # to need a shim), so this is now a deliberate opt-out rather than a
  # compatibility workaround — flip it to true to actually enforce DNSSEC.
  nixos.always = {
    nix-mineral.settings.misc.dnssec = false;
  };

  nixos.ifEnabled =
    { myconfig, ... }:
    let
      ompDir = "/home/${myconfig.constants.username}/.omp";
      ompNatives = "${ompDir}/natives";
    in
    {
      # Enable nix-mineral with default preset
      nix-mineral = {
        enable = true;

        # Extras: opt-in hardening from maximum preset
        extras = {
          system = {
            lock-root = true;
            minimize-swapping = true;
          };
          misc = { };
          network = {
            tcp-window-scaling = true;
          };
        };

        # Keep bluetooth kernel modules loadable (formerly
        # extras.network.bluetooth-kmodules = true; the new option is inverted).
        kernel-modules.disable.bluetooth-related = false;

        # oh-my-pi (modules/core) embeds its napi natives in the
        # `bun build --compile` binary and extracts them to
        # ~/.omp/natives/<version> on first run. nix-mineral mounts /home
        # noexec, so dlopen()ing those .node files fails with "failed to map
        # segment from shared object" and omp refuses to start. The natives are
        # not published as release assets, so they cannot be staged into the
        # store — punch the narrowest exec hole that fixes it instead of
        # relaxing all of /home.
        filesystems.normal.${ompNatives} = {
          enable = true;
          options = {
            noexec = false;
            exec = true;
          };
        };
      };

      # Chrony with NTS, ported from nix-mineral's deprecated
      # extras.system.secure-chrony (config from GrapheneOS infrastructure,
      # rev 1f4d731, etc/chrony.conf).
      services.timesyncd.enable = lib.mkDefault false;
      services.chrony = {
        enable = lib.mkDefault true;
        # -F 1: seccomp filter; -r: reload server history on restart.
        extraFlags = lib.mkDefault [
          "-F 1"
          "-r"
        ];
        # rtcsync below conflicts with rtcautotrim.
        enableRTCTrimming = lib.mkDefault false;
        # Servers are declared in extraConfig.
        servers = lib.mkDefault [ ];
        # Deprecated in favour of makestep, which extraConfig sets.
        initstepslew.enabled = lib.mkDefault false;
        extraConfig = ''
          server time.cloudflare.com iburst nts
          server ntppool1.time.nl iburst nts
          server nts.netnod.se iburst nts
          server ptbtime1.ptb.de iburst nts
          server time.dfm.dk iburst nts
          server time.cifelli.xyz iburst nts

          minsources 3
          authselectmode require

          # EF
          dscp 46

          driftfile /var/lib/chrony/drift
          dumpdir /var/lib/chrony
          ntsdumpdir /var/lib/chrony

          leapseclist ${pkgs.tzdata}/share/zoneinfo/leap-seconds.list
          makestep 1.0 3

          rtconutc
          rtcsync

          cmdport 0

          noclientlog
        '';
      };

      # systemd creates the bind mount's target root-owned, which would leave
      # omp unable to extract into it; tmpfiles restores user ownership.
      systemd.tmpfiles.rules = [
        "d ${ompDir} 0755 ${myconfig.constants.username} users -"
        "d ${ompNatives} 0755 ${myconfig.constants.username} users -"
      ];
    };
}
