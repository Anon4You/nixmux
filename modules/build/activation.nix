# Ported from nix-on-droid (MIT). See LICENSE and README credits.

{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.build;

  profileDirectory = "/nix/var/nix/profiles/nixmux";

  activationBinPaths = lib.makeBinPath [
    pkgs.bash
    pkgs.coreutils
    pkgs.diffutils
    pkgs.findutils
    pkgs.gnugrep
    pkgs.gnused
    pkgs.ncurses # For `tput`.
    config.nix.package
  ];

  mkActivationCmds = activation: concatStringsSep "\n" (
    mapAttrsToList
      (name: value: ''
        noteEcho "Activating ${name}"
        ${value}
      '')
      activation
  );

  activationScript = pkgs.writeScript "activation-script" ''
    #!${pkgs.runtimeShell}

    set -eu
    set -o pipefail

    export PATH="${activationBinPaths}"
    _NIXMUX_GENERATION_DIR="$(realpath "$(dirname "$0")")"
    cd "$HOME"

    ${builtins.readFile ../lib-bash/color-echo.sh}
    ${builtins.readFile ../lib-bash/activation-init.sh}

    ${mkActivationCmds cfg.activationBefore}
    ${mkActivationCmds cfg.activation}
    ${mkActivationCmds cfg.activationAfter}
  '';

  activationOptionDescriptionSuffix = ''
    Any script should respect DRY_RUN / VERBOSE using DRY_RUN_CMD and
    VERBOSE_ARG, like the NixOS activation scripts.
  '';
in
{

  ###### interface

  options = {

    build = {
      activation = mkOption {
        default = { };
        type = types.attrs;
        description = "Activation scripts for the nixmux environment." + activationOptionDescriptionSuffix;
      };

      activationBefore = mkOption {
        default = { };
        type = types.attrs;
        description = "Activation scripts that run first." + activationOptionDescriptionSuffix;
      };

      activationAfter = mkOption {
        default = { };
        type = types.attrs;
        description = "Activation scripts that run last." + activationOptionDescriptionSuffix;
      };

      activationPackage = mkOption {
        type = types.package;
        readOnly = true;
        internal = true;
        description = "Derivation with activation script.";
      };

      etc = mkOption {
        type = types.package;
        internal = true;
        description = "Package containing /etc files.";
      };

      sessionInit = mkOption {
        type = types.package;
        internal = true;
        description = "Package containing the session-init script.";
      };
    };

  };


  ###### implementation

  config = {

    build = {
      activationAfter.linkProfile = ''
        generationDir="$(dirname $0)"

        if [[ $generationDir =~ ^${profileDirectory}-([0-9]+)-link$ ]]; then
          $DRY_RUN_CMD nix-env --profile "${profileDirectory}" --switch-generation "''${BASH_REMATCH[1]}"
        else
          $DRY_RUN_CMD nix-env --profile "${profileDirectory}" --set "$_NIXMUX_GENERATION_DIR"
        fi
      '';

      activationPackage =
        pkgs.runCommand
          "nixmux-generation"
          {
            preferLocalBuild = true;
            allowSubstitutes = false;
          }
          ''
            mkdir --parents $out
            cp ${activationScript} $out/activate
            chmod +x $out/activate
            ln --symbolic ${config.build.etc}/etc $out/etc
            ln --symbolic ${config.environment.path} $out/nixmux-path
          '';
    };

  };

}
