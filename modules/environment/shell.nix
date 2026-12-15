# Copyright (c) 2019-2021, see AUTHORS. Licensed under MIT License, see LICENSE.

{ config, lib, pkgs, ... }:

with lib;

{

  ###### interface

  options = { };


  ###### implementation

  config = {

    build.activation.seedDefaultShellFiles = ''
      if [[ ! -e "$HOME/.bashrc" ]]; then
        $DRY_RUN_CMD install -m 0644 ${./bashrc.sh} "$HOME/.bashrc"
      fi
      if [[ ! -e "$HOME/.bash_profile" && ! -e "$HOME/.bash_login" && ! -e "$HOME/.profile" ]]; then
        $DRY_RUN_CMD install -m 0644 ${./bash_profile.sh} "$HOME/.bash_profile"
      fi
    '';

    environment.etc = {
      "profile".text = ''
        . "${config.build.sessionInit}/etc/profile.d/nixmux-session-init.sh"
      '';

      "zshenv".text = ''
        . "${config.build.sessionInit}/etc/profile.d/nixmux-session-init.sh"
      '';
    };

  };

}
