{
  delib,
  inputs,
  lib,
  ...
}:
let
  src = inputs.mattpocock-skills;

  # Follow upstream's own curated list (the Claude Code plugin manifest): the
  # engineering and productivity buckets, without in-progress/, misc/ or deprecated/.
  skillDirs = (lib.importJSON "${src}/.claude-plugin/plugin.json").skills;

  # Each skill is linked as its own directory so the parent dirs stay writable
  # for skills installed by hand or by the agents themselves.
  linkInto =
    dest:
    lib.listToAttrs (
      map (dir: {
        name = "${dest}/${baseNameOf dir}";
        value.source = "${src}/${lib.removePrefix "./" dir}";
      }) skillDirs
    );
in
delib.module {
  name = "programs.programming.agent-skills";

  options = delib.singleEnableOption false;

  myconfig.always =
    { myconfig, ... }:
    {
      programs.programming.agent-skills.enable = lib.mkDefault (
        myconfig.programs.programming.enable or false
      );
    };

  # ~/.agents/skills: Codex, OpenCode, oh-my-pi and other Agent Skills harnesses.
  # ~/.claude/skills: Claude Code (it does not read ~/.agents). Do not also install
  # the mattpocock-skills Claude Code plugin, or every skill shows up twice.
  home.ifEnabled = {
    home.file = linkInto ".agents/skills" // linkInto ".claude/skills";
  };
}
