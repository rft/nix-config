{
  delib,
  lib,
  pkgs,
  ...
}:
let
  # even-terminal's default listen port (LAN mode binds the first private IPv4
  # address plus loopback). Pairing tokens gate every request.
  port = 3456;
in
delib.module {
  name = "terminal.even-terminal";

  options = delib.singleEnableOption false;

  myconfig.always =
    { myconfig, ... }:
    {
      terminal.even-terminal.enable = lib.mkDefault myconfig.core.workstation.enable;
    };

  # Even Realities G2 Terminal Mode: run `even-terminal` (first run starts the
  # setup wizard, writes ~/.even-terminal/config.json) and scan the QR in the
  # Even app under Settings → Terminal Mode.
  nixos.ifEnabled = {
    environment.systemPackages = [ pkgs.even-terminal ];
    # The phone reaches the host over the LAN, not NetBird.
    networking.firewall.allowedTCPPorts = [ port ];
  };

  darwin.ifEnabled = {
    environment.systemPackages = [ pkgs.even-terminal ];
  };
}
