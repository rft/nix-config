{
  delib,
  lib,
  pkgs,
  ...
}:
delib.module {
  name = "terminal.himalaya";

  options = delib.singleEnableOption false;

  myconfig.always =
    { myconfig, ... }:
    {
      terminal.himalaya.enable = lib.mkDefault myconfig.core.workstation.enable;
    };

  home.ifEnabled =
    { myconfig, ... }:
    {
      programs.himalaya.enable = true;

      # iCloud+ custom domain: the Apple ID is the nomolabs address, so it is
      # both the From address and the IMAP/SMTP login. iCloud needs an
      # app-specific password (account.apple.com → Sign-In and Security),
      # kept in passage as email/icloud with the password on the first line.
      accounts.email.accounts.icloud = {
        primary = true;
        address = myconfig.constants.useremail;
        userName = myconfig.constants.useremail;
        realName = myconfig.constants.userfullname;
        passwordCommand = "${lib.getExe pkgs.passage} show email/icloud";

        imap = {
          host = "imap.mail.me.com";
          port = 993;
        };
        smtp = {
          host = "smtp.mail.me.com";
          port = 587;
          tls.useStartTls = true;
        };

        # iCloud's IMAP folder names
        folders = {
          inbox = "INBOX";
          sent = "Sent Messages";
          drafts = "Drafts";
          trash = "Deleted Messages";
        };

        himalaya.enable = true;
      };
    };
}
