# Videre on NixOS

Additive NixOS desktop packaging for [DVBeckwitt/Videre](https://github.com/DVBeckwitt/Videre) (no upstream source files modified).

## Quick Start

Run directly without installing:

```bash
nix run github:FMGordillo/Videre
```

Build locally:

```bash
nix build github:FMGordillo/Videre
```

## Installing with Flakes

Add this repository to your flake inputs:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    videre.url = "github:FMGordillo/Videre";
  };
}
```

### NixOS Module

```nix
{ inputs, ... }: {
  imports = [ inputs.videre.nixosModules.default ];

  programs.videre.enable = true;
}
```

Or add the package directly to `environment.systemPackages`:

```nix
{ inputs, pkgs, ... }: {
  environment.systemPackages = [
    inputs.videre.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
```

### Home Manager Module

```nix
{ inputs, ... }: {
  imports = [ inputs.videre.homeManagerModules.default ];

  programs.videre.enable = true;
}
```

### Overlay

`overlays.default` exposes `pkgs.videre` for `x86_64-linux`.

## Desktop Entry and Icons

The package installs:

- `share/applications/videre.desktop` (`StartupWMClass=com.github.dvbeckwitt.videre`)
- `share/icons/hicolor/512x512/apps/videre.png`
- `share/icons/hicolor/scalable/apps/videre.svg`

## Platform Notes

- **Architecture:** `x86_64-linux` only (`ffmpeg_kit_flutter_new_audio` only publishes `x86_64` Linux prebuilt libraries).
- **Upstream Linux runtime status:** Because this fork keeps all changes strictly additive (no upstream source files modified in git), the Nix build applies `nix/linux-sembast-io.patch` in the build sandbox so local storage uses `sembast_io` on Linux instead of Android-only `sqflite`. Media playback plugins (`river_player`, `just_audio`) still do not ship Linux backends upstream.

## Syncing with Upstream

Because all NixOS packaging files (`flake.nix`, `flake.lock`, `package.nix`, `NIXOS.md`, `nix/pubspec-lock.json`, `nix/package_graph.json`, `nix/linux-sembast-io.patch`) are additive, merging upstream changes stays conflict-free:

```bash
git remote add upstream https://github.com/DVBeckwitt/Videre.git
git fetch upstream
git merge upstream/master
```

If `pubspec.lock` changed upstream, regenerate the Nix lock metadata and rebuild:

```bash
python3 -c 'import yaml, json; json.dump(yaml.safe_load(open("pubspec.lock")), open("nix/pubspec-lock.json", "w"), indent=2)'
flutter pub get
cp .dart_tool/package_graph.json nix/package_graph.json
nix flake check && nix build
```
