# Ported from nix-on-droid (MIT). See LICENSE and README credits.

{ nixpkgs
, system  # system to compile for, user-facing name of targetSystem
, _nativeSystem ? null  # system building the bootstrap, see flake.nix
, nixmuxChannelURL ? null
, nixpkgsChannelURL ? null
}:

let
  nativeSystem = if _nativeSystem == null then system else _nativeSystem;
  pkgs = import nixpkgs { system = nativeSystem; };
  targetPkgs = if nativeSystem == system then pkgs else import nixpkgs { system = system; };

  # Prebuild the nixpkgs channel so first login does not unpack ~56k files
  # through proot on the device.
  nixpkgsBundle = pkgs.runCommandLocal "nixpkgs-26.11" { } ''
    mkdir -p $out
    ln -s ${pkgs.path} $out/nixpkgs
  '';

  channelManifest = pkgs.writeText "env-manifest.nix" ''
    [ { meta = { }; name = "nixpkgs-26.11"; out = { outPath = "${nixpkgsBundle}"; }; outPath = "${nixpkgsBundle}"; outputs = [ "out" ]; system = "builtin"; type = "derivation"; } ]
  '';

  channelsEnv = pkgs.runCommandLocal "user-environment" { } ''
    mkdir -p $out
    ln -s ${nixpkgsBundle}/nixpkgs $out/nixpkgs
    ln -s ${channelManifest} $out/manifest.nix
  '';

  # Official Nix 2.35 tarballs no longer ship bash; add it from nixpkgs.
  bashClosure = pkgs.closureInfo {
    rootPaths = [ targetPkgs.bashInteractive channelsEnv ];
  };

  nixDirectory = callPackage ./nix-directory.nix {
    inherit system bashClosure;
  };
  initialPackageInfo = import "${nixDirectory}/nix-support/package-info.nix";

  urlOptionValue = url: envVar:
    let
      envValue = builtins.getEnv envVar;
    in
    pkgs.lib.mkIf
      (envValue != "" || url != null)
      (if url == null then envValue else url);

  modules = import ../modules {
    inherit pkgs;
    targetSystem = system;

    isFlake = true;

    config = {
      imports = [ ../modules/build/initial-build.nix ];

      _module.args = {
        inherit initialPackageInfo;
        pkgs = pkgs.lib.mkForce pkgs; # to override ./modules/nixpkgs/config.nix
      };

      system.stateVersion = "26.11";

      # Fix invoking bash after initial build.
      user.shell = "${initialPackageInfo.bash}/bin/bash";

      build = {
        channel = {
          nixpkgs = urlOptionValue nixpkgsChannelURL "NIXPKGS_CHANNEL_URL";
          nixmux = urlOptionValue nixmuxChannelURL "NIXMUX_CHANNEL_URL";
        };
      };
    };
  };

  callPackage = pkgs.lib.callPackageWith (
    pkgs // customPkgs // {
      inherit (modules) config;
      inherit callPackage nixpkgs nixDirectory initialPackageInfo;
      targetSystem = system;
    }
  );

  customPkgs = {
    bootstrap = callPackage ./bootstrap.nix { inherit channelsEnv; };
    bootstrapTar = callPackage ./bootstrap-tar.nix { };
  };
in

{
  inherit (modules) config;
  inherit customPkgs;
}
