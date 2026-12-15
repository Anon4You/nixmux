# Ported from nix-on-droid (MIT). See LICENSE and README credits.

{ config, lib, pkgs, initialPackageInfo ? null, targetSystem, ... }:

with lib;

let
  loginInner = pkgs.callPackage ./login-inner.nix {
    inherit config pkgs initialPackageInfo targetSystem;
  };
in
{

  ###### interface

  options = {

    environment.files = {
      loginInner = mkOption {
        type = types.package;
        readOnly = true;
        internal = true;
        description = "Login-inner script.";
      };
    };

  };


  ###### implementation

  config = {

    build.activation.installLoginInner = ''
      if ! diff /usr/lib/login-inner ${loginInner} > /dev/null 2>&1; then
        $DRY_RUN_CMD mkdir $VERBOSE_ARG --parents /usr/lib
        $DRY_RUN_CMD cp $VERBOSE_ARG ${loginInner} /usr/lib/.login-inner.tmp
        $DRY_RUN_CMD chmod $VERBOSE_ARG u+w /usr/lib/.login-inner.tmp
        $DRY_RUN_CMD mv $VERBOSE_ARG /usr/lib/.login-inner.tmp /usr/lib/login-inner
      fi
    '';

    environment.files = {
      inherit loginInner;
    };

  };

}
