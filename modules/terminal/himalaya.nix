{
  delib,
  lib,
  pkgs,
  ...
}:
let
  tomlFormat = pkgs.formats.toml { };
in
delib.module {
  name = "terminal.himalaya";

  options = delib.singleEnableOption false;

  myconfig.always =
    { myconfig, ... }:
    {
      terminal.himalaya.enable = lib.mkDefault myconfig.core.workstation.enable;
    };

  # himalaya comes from unstable (v2, pinned in overlays/unstable.nix), but the
  # programs.himalaya module in home-manager release-26.05 still writes the v1
  # config schema, which v2 rejects. v2 support landed on home-manager master
  # (nix-community/home-manager#9794), so the config is written by hand here;
  # switch back to programs.himalaya + accounts.email once on release-26.11.
  home.ifEnabled =
    { myconfig, ... }:
    let
      # iCloud+ custom domain: mail is sent as the nomolabs address, but iCloud
      # only accepts the account's primary @icloud.com address as the IMAP/SMTP
      # login. That address is kept out of this repo: it lives in passage as
      # email/icloud-user, and the wrapper below exports it as
      # HIMALAYA_ICLOUD_USER, which himalaya expands in `username`.
      # iCloud also needs an app-specific password (account.apple.com →
      # Sign-In and Security), kept in passage as email/icloud.
      login = {
        username = "\${HIMALAYA_ICLOUD_USER}";
        password.command = [
          (lib.getExe pkgs.passage)
          "show"
          "email/icloud"
        ];
      };

      # Fails before connecting when the login can't be read, instead of
      # logging in with an empty name (a failed login iCloud counts).
      # symlinkJoin keeps the package's man pages and shell completions.
      himalaya = pkgs.symlinkJoin {
        name = "himalaya-${pkgs.himalaya.version}";
        paths = [ pkgs.himalaya ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/himalaya \
            --run 'HIMALAYA_ICLOUD_USER=$(${lib.getExe pkgs.passage} show email/icloud-user) || exit 1' \
            --run 'export HIMALAYA_ICLOUD_USER'
        '';
      };
    in
    {
      # passage comes with the module: core.workstation installs it everywhere
      # else, but a server enabling himalaya needs it to store the login, and age
      # for age-keygen to make the identity.
      home.packages = [
        himalaya
        pkgs.passage
        pkgs.age
      ];

      xdg.configFile."himalaya/config.toml".source = tomlFormat.generate "himalaya-config.toml" {
        accounts.icloud = {
          default = true;
          email = myconfig.constants.useremail;
          display-name = myconfig.constants.userfullname;

          # iCloud does not file messages sent over SMTP into Sent itself.
          message.send.save-copy = "sent";

          # iCloud's IMAP folder names
          mailbox.alias = {
            inbox = "INBOX";
            sent = "Sent Messages";
            drafts = "Drafts";
            trash = "Deleted Messages";
          };

          imap = {
            server = "imaps://imap.mail.me.com:993";
            sasl.plain = login;
          };

          smtp = {
            server = "smtp://smtp.mail.me.com:587";
            starttls = true;
            sasl.plain = login;
          };
        };
      };
    };
}
