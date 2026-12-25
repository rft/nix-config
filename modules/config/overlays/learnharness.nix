{ delib, ... }:
delib.overlayModule {
  name = "learnharness";
  # Not in nixpkgs — LearnHarness desktop app, repackaged from upstream releases.
  overlay = _final: prev: {
    learnharness = prev.callPackage ../../../packages/learnharness { };
  };
}
