{ config, lib, pkgs, ... }:

{
  # Packages installed into your nixmux profile.
  environment.packages = with pkgs; [
    vim # or nano/neovim
  ];

  # Message printed when you enter the environment.
  # environment.motd = "Welcome to nixmux!";

  # Prompt and aliases used by the generated ~/.bashrc.
  # environment.ps1 = "\\[\\e[1;32m\\]\\u@\\h\\[\\e[0m\\]:\\w\\$ ";
  # environment.shellAliases.g = "git";

  # Back up conflicting /etc files instead of failing activation.
  environment.etcBackupExtension = ".bak";

  system.stateVersion = "26.11";

  # Set up nix for flakes
  # nix.extraOptions = ''
  #   experimental-features = nix-command flakes
  # '';

  # Set your time zone
  #time.timeZone = "Europe/Berlin";
}

# vim: ft=nix
