{
  lib,
  stdenv,
  stdenvNoCC,
  appimageTools,
  fetchurl,
  makeWrapper,
  unzip,
}:

let
  pname = "learnharness";
  version = "0.9.3";
  releaseUrl = "https://github.com/amosblomqvist/learnharness/releases/download/v${version}";

  meta = {
    description = "Agent harness for learning difficult things";
    homepage = "https://github.com/amosblomqvist/learnharness";
    changelog = "https://github.com/amosblomqvist/learnharness/releases/tag/v${version}";
    license = lib.licenses.agpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "learnharness";
    platforms = [
      "x86_64-linux"
      "aarch64-darwin"
    ];
  };

  # Upstream's Electron AppImage. Its bundled Next.js server ships prebuilt
  # .node addons (sharp, skia canvas, resvg, sherpa-onnx), so it runs in the
  # appimageTools FHS env rather than being rebuilt from source. In-app updates
  # can't replace a store path; bump the version here instead.
  linux =
    let
      src = fetchurl {
        url = "${releaseUrl}/LearnHarness-${version}-x86_64.AppImage";
        hash = "sha256-iJwRAax6dotveQITTmVx9EjIIDgmb7hH/qlxtmFfJ6I=";
      };
      contents = appimageTools.extractType2 { inherit pname version src; };
    in
    appimageTools.wrapType2 {
      inherit
        pname
        version
        src
        meta
        ;

      # Exec by bare name so a wrapper earlier on PATH (see
      # modules/applications/learnharness.nix) also covers launcher starts.
      extraInstallCommands = ''
        install -Dm444 ${contents}/learnharness.desktop -t $out/share/applications
        substituteInPlace $out/share/applications/learnharness.desktop \
          --replace-fail 'Exec=AppRun --no-sandbox %U' 'Exec=learnharness %U'
        cp -r ${contents}/usr/share/icons $out/share
      '';
    };

  # The signed, notarized .app from the arm64 zip; fixup is skipped so the
  # signature stays intact. bin/learnharness lets it be started from a shell.
  darwin = stdenvNoCC.mkDerivation {
    inherit pname version meta;

    src = fetchurl {
      url = "${releaseUrl}/LearnHarness-${version}-arm64-mac.zip";
      hash = "sha256-A3NPvtiEjLJPY7N3WbPaYkxwoeUXEbYo5b83p/6Qo9o=";
    };

    nativeBuildInputs = [
      makeWrapper
      unzip
    ];

    sourceRoot = ".";
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/Applications
      cp -R LearnHarness.app $out/Applications/
      makeWrapper $out/Applications/LearnHarness.app/Contents/MacOS/LearnHarness $out/bin/learnharness
      runHook postInstall
    '';
  };
in
if stdenv.hostPlatform.isDarwin then darwin else linux
