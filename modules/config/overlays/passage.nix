{ delib, ... }:
delib.overlayModule {
  name = "passage";
  # The store is the rft/heartwood repo, cloned to ~/heartwood, and it is
  # encrypted to each host's SSH key (heartwood's .age-recipients), so the
  # identity is ~/.ssh/id_ed25519 rather than an age-keygen key. passage
  # defaults to ~/.passage/{store,identities} instead, so it is wrapped to
  # point at those. Doing it in the wrapper rather than in shell variables
  # means xonsh and nushell (which don't read home.sessionVariables), zsh,
  # and the himalaya wrapper all get it.
  #
  # Each default only applies when the variable is unset, passage's own
  # ~/.passage path doesn't exist, and the target does, so a host that
  # already keeps its store or identity under ~/.passage is left as is.
  overlay = _final: prev: {
    passage = prev.symlinkJoin {
      name = "passage-${prev.passage.version}";
      inherit (prev.passage) version meta;
      paths = [ prev.passage ];
      nativeBuildInputs = [ prev.makeWrapper ];
      postBuild = ''
        rm $out/bin/passage
        makeWrapper ${prev.passage}/bin/passage $out/bin/passage \
          --run 'if [ -z "''${PASSAGE_DIR-}" ] && [ ! -e "$HOME/.passage/store" ] && [ -d "$HOME/heartwood" ]; then export PASSAGE_DIR="$HOME/heartwood"; fi' \
          --run 'if [ -z "''${PASSAGE_IDENTITIES_FILE-}" ] && [ ! -e "$HOME/.passage/identities" ] && [ -e "$HOME/.ssh/id_ed25519" ]; then export PASSAGE_IDENTITIES_FILE="$HOME/.ssh/id_ed25519"; fi'
      '';
    };
  };
}
