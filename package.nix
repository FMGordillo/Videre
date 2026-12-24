{
  lib,
  stdenv,
  flutter335,
  makeDesktopItem,
  copyDesktopItems,
  gtk3,
  json-glib,
  pkg-config,
  fetchzip,
  alsa-lib,
  libpulseaudio,
  lame,
  libopus,
  libvorbis,
  opencore-amr,
  shine,
  soxr,
  speex,
  twolame,
  vo-amrwbenc,
  zlib,
}: let
  versionLine =
    lib.findFirst
    (lib.hasPrefix "version:")
    (throw "Missing version in pubspec.yaml")
    (lib.splitString "\n" (builtins.readFile ./pubspec.yaml));

  # Prefetched so cmake does not download during the sandbox build.
  ffmpegKitLinux = fetchzip {
    url = "https://github.com/sk3llo/ffmpeg_kit_flutter/releases/download/8.1.2-audio/ffmpeg-kit-linux-x86_64-audio-8.1.2.tar.gz";
    hash = "sha256-AWlaqsCo3goEiYaDH2FQj59t5XnfMr4JhDq9pvBw+F4=";
  };

  ffmpegKitRuntimeLibs = [
    stdenv.cc.cc.lib
    lame
    libopus
    libvorbis
    opencore-amr
    shine
    soxr
    speex
    twolame
    vo-amrwbenc
    zlib
  ];
in
  flutter335.buildFlutterApplication {
    pname = "videre";
    version = lib.head (lib.splitString "+" (lib.trim (lib.removePrefix "version:" versionLine)));

    src = lib.cleanSourceWith {
      src = ./.;
      filter = path: _type: let
        base = baseNameOf path;
      in
        !(builtins.elem base [
          ".git"
          ".devenv"
          ".direnv"
          "build"
          ".dart_tool"
          "android"
          "ios"
          "macos"
          "windows"
          "web"
          "submodules"
          "result"
        ]);
    };

    pubspecLock = lib.importJSON ./nix/pubspec-lock.json;

    gitHashes = {
      receive_sharing_intent = "sha256-8D5ZENARPZ7FGrdIErxOoV3Ao35/XoQ2tleegI42ZUY=";
    };

    nativeBuildInputs = [
      copyDesktopItems
      pkg-config
    ];

    buildInputs = [
      gtk3
      json-glib
      alsa-lib
      libpulseaudio
    ];

    desktopItems = [
      (makeDesktopItem {
        name = "videre";
        exec = "videre";
        icon = "videre";
        desktopName = "Videre";
        genericName = "Invidious client";
        comment = "Ad-free YouTube video and music client via Invidious";
        categories = ["AudioVideo" "Player"];
        startupWMClass = "com.github.dvbeckwitt.videre";
      })
    ];

    patches = [
      ./nix/linux-sembast-io.patch
    ];

    # Flutter asset transformers run `dart run <pkg>`, which invokes `pub get`
    # and fails in the offline Nix sandbox. Strip the transformer declaration in
    # the sandbox copy of pubspec.yaml and run vector_graphics_compiler offline
    # via dartConfigHook's `packageRun` in preBuild.
    postPatch = ''
      sed -i '/transformers:/,/args: \["--no-optimize-overdraw"\]/d' pubspec.yaml
    '';

    preBuild = ''
      mkdir -p .dart_tool
      cp ${./nix/package_graph.json} .dart_tool/package_graph.json
      packageRun vector_graphics_compiler \
        --libpathops=${flutter335}/bin/cache/artifacts/engine/linux-x64/libpath_ops.so \
        --input=assets/icon.svg \
        --output=assets/icon.svg.compiled \
        --no-optimize-overdraw
      mv assets/icon.svg.compiled assets/icon.svg
      export FFMPEGKIT_LOCAL_DIR=${ffmpegKitLinux}
    '';

    # ffmpeg_kit_flutter_new_audio dlopen()s libffmpegkit.so at runtime from
    # the bundled lib/ directory, which in turn needs its transitive codec libs.
    extraWrapProgramArgs = [
      "--prefix"
      "LD_LIBRARY_PATH"
      ":"
      "${placeholder "out"}/app/videre/lib:${lib.makeLibraryPath ffmpegKitRuntimeLibs}"
    ];

    postInstall = ''
      install -Dm644 ${./assets/icon-with-background.png} \
        $out/share/icons/hicolor/512x512/apps/videre.png
      install -Dm644 ${./assets/icon-with-background.svg} \
        $out/share/icons/hicolor/scalable/apps/videre.svg
    '';

    meta = with lib; {
      description = "Ad-free YouTube video and music client via Invidious";
      homepage = "https://github.com/DVBeckwitt/Videre";
      license = licenses.agpl3Plus;
      platforms = ["x86_64-linux"];
      mainProgram = "videre";
    };
  }
