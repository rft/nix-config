{
  lib,
  stdenv,
  buildNpmPackage,
  fetchurl,
  jq,
  makeWrapper,
  python3,
  nodejs_24,
  claude-code,
}:

buildNpmPackage (finalAttrs: {
  pname = "even-terminal";
  version = "0.20.1";

  # The npm tarball ships the prebuilt dist/main.js bundle (dependencies left
  # external), so there is nothing to compile beyond node-pty's native addon.
  src = fetchurl {
    url = "https://registry.npmjs.org/@evenrealities/even-terminal/-/even-terminal-${finalAttrs.version}.tgz";
    hash = "sha256-+LGf3NgZ58nhCtGY/9Up3CPy+R7GxX/kDfNjLHAn6+U=";
  };

  nodejs = nodejs_24;

  # The published tarball has no lockfile. package-lock.json here was generated
  # with `npm install --package-lock-only --ignore-scripts` against the tarball's
  # package.json minus devDependencies/scripts (build-only tooling) — regenerate
  # it the same way on version bumps.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-5j5qvGGeOrVs0apaHALXSrb4SXLPQ/iwZ7sLVXHWa/w=";

  dontNpmBuild = true;

  # node-pty has no Linux prebuild and compiles through node-gyp.
  nativeBuildInputs = [
    makeWrapper
    python3
  ];

  # The Claude Agent SDK's bundled `claude` is an unpatched prebuilt binary
  # that cannot run on NixOS; use the nixpkgs CLI for both SDK and wrapped
  # sessions. --set-default keeps it overridable per run.
  postFixup = lib.optionalString stdenv.hostPlatform.isLinux ''
    wrapProgram $out/bin/even-terminal \
      --set-default EVEN_TERMINAL_CLAUDE_CODE_EXECUTABLE ${lib.getExe claude-code}
  '';

  meta = {
    description = "Bridge between the Even Realities app (G2 glasses Terminal Mode) and local AI coding agents";
    homepage = "https://www.evenrealities.com/terminal";
    license = lib.licenses.unfree;
    mainProgram = "even-terminal";
    platforms = lib.platforms.unix;
  };
})
