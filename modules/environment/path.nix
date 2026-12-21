# Copyright (c) 2019-2022, see AUTHORS. Licensed under MIT License, see LICENSE.

{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.environment;
in

{

  ###### interface

  options = {

    environment = {
      packages = mkOption {
        type = types.listOf types.package;
        default = [ ];
        description = "List of packages to be installed as user packages.";
      };

      path = mkOption {
        type = types.package;
        readOnly = true;
        internal = true;
        description = "Derivation for installing user packages.";
      };

      extraOutputsToInstall = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [ "doc" "info" "devdoc" ];
        description = "List of additional package outputs to be installed as user packages.";
      };
    };

  };


  ###### implementation

  config = {

    build.activation.installPackages = ''
      _nix_profile_dir="$(readlink -m "${config.user.home}/.nix-profile" 2>/dev/null || true)"
      if [[ -z "$_nix_profile_dir" ]]; then
        _nix_profile_dir="/nix/var/nix/profiles/per-user/${config.user.userName}/profile"
      fi
      _nix_profile_dir="$(dirname "$_nix_profile_dir")"
      if [[ -z "''${DRY_RUN_CMD:-}" ]]; then
        if [[ ! -w /nix/store || ( -e "$_nix_profile_dir" && ! -w "$_nix_profile_dir" ) ]]; then
          errorEcho "Nix profile or store is not writable; cannot install packages."
          errorEcho "Check permissions on /nix/store and $_nix_profile_dir."
          exit 1
        fi
      fi

      if [[ -e "${config.user.home}/.nix-profile/manifest.json" ]]; then
        # manual removal and installation as two non-atomical steps is required
        # because of https://github.com/NixOS/nix/issues/6349

        nix_previous="$(command -v nix)"

        # Human output can contain ANSI color codes even when piped.
        profile_list="$(nix profile list --json)"
        if [[ "$profile_list" == *'"nixmux-path"'* ]]; then
          $DRY_RUN_CMD nix profile remove $VERBOSE_ARG nixmux-path
        fi
        unset profile_list

        $DRY_RUN_CMD $nix_previous profile install ${cfg.path}

        unset nix_previous
      else
        $DRY_RUN_CMD nix-env --install ${cfg.path}
      fi
    '';

    environment = {
      packages = [
        (pkgs.callPackage ../../nixmux-cli { nix = config.nix.package; })
        pkgs.bashInteractive
        pkgs.cacert
        pkgs.coreutils
        pkgs.less # since nix tools really want a pager available, #27
        pkgs.ncurses # clear, tput, ...
        config.nix.package
      ];

      path = pkgs.buildEnv {
        name = "nixmux-path";

        # nixmux's nix-build shortcut intentionally shadows Nix's nix-build.
        ignoreCollisions = true;

        paths = cfg.packages;

        inherit (cfg) extraOutputsToInstall;

        meta = {
          description = "Environment of packages installed through Nixmux.";
        };
      };
    };

  };

}
