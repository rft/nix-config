{
  delib,
  inputs,
  lib,
  ...
}:
let
  skill = dir: name: {
    inherit name;
    path = "${dir}/${name}";
  };

  # Every subdirectory of `dir` that holds a SKILL.md.
  skillsIn =
    dir:
    map (skill dir) (
      lib.attrNames (
        lib.filterAttrs (name: type: type == "directory" && lib.pathExists "${dir}/${name}/SKILL.md") (
          builtins.readDir dir
        )
      )
    );

  mattpocock = inputs.mattpocock-skills;

  # Skills ({ name, path }) from every source. A skill's name is its directory
  # name, so two sources must not ship the same one: pstack's tdd and teach are
  # dropped in favour of Matt Pocock's.
  skills =
    # Follow upstream's own curated list (the Claude Code plugin manifest): the
    # engineering and productivity buckets, without in-progress/, misc/ or deprecated/.
    map (
      dir: skill "${mattpocock}/${dirOf (lib.removePrefix "./" dir)}" (baseNameOf dir)
    ) (lib.importJSON "${mattpocock}/.claude-plugin/plugin.json").skills
    # Skills only: the plugin's hooks (task board, webhook) are not installed.
    ++ skillsIn "${inputs.ponytail-skills}/skills"
    ++ lib.filter (
      s:
      !lib.elem s.name [
        "tdd"
        "teach"
      ]
    ) (skillsIn "${inputs.pstack-skills}/skills")
    ++ skillsIn inputs.sem-skills;

  # Each skill is linked as its own directory so the parent dirs stay writable
  # for skills installed by hand or by the agents themselves.
  linkInto =
    dest:
    lib.listToAttrs (
      map (s: {
        name = "${dest}/${s.name}";
        value.source = s.path;
      }) skills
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
  # these repos as Claude Code plugins, or every skill shows up twice.
  home.ifEnabled = {
    assertions = [
      {
        assertion = lib.allUnique (map (s: s.name) skills);
        message = "agent-skills: two skill sources ship a skill with the same name.";
      }
    ];
    home.file = linkInto ".agents/skills" // linkInto ".claude/skills";
  };
}
