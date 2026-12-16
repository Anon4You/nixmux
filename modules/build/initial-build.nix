# Ported from nix-on-droid (MIT). See LICENSE and README credits.

{ config, lib, ... }:

with lib;

let
  defaultNixpkgsBranch = "nixos-26.11";
  defaultNixmuxBranch = "main";

  defaultNixpkgsChannel = "https://nixos.org/channels/${defaultNixpkgsBranch}";
  defaultNixmuxChannel = "https://github.com/Anon4You/nixmux/archive/${defaultNixmuxBranch}.tar.gz";
in
{

  ###### interface

  options = {

    build = {
      channel = {
        nixpkgs = mkOption {
          type = types.str;
          default = defaultNixpkgsChannel;
          description = "Channel URL for nixpkgs.";
        };

        nixmux = mkOption {
          type = types.str;
          default = defaultNixmuxChannel;
          description = "Channel URL for nixmux.";
        };
      };
    };

  };


  ###### implementation

  config = {

    build.initialBuild = true;

    # /etc/group and /etc/passwd are built on the target device because
    # uid and gid are determined there.
    environment.etc = {
      "group".enable = false;
      "passwd".enable = false;
      "UNINTIALISED".text = "";
    };

  };

}
