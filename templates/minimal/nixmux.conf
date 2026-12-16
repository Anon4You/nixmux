{ config, lib, pkgs, ... }:

{
  # Packages installed into your nixmux profile.
  environment.packages = with pkgs; [
    vim # or nano/neovim
  ];

  # Message printed when you enter the environment.
  # environment.motd = "Welcome to nixmux!";

  # Back up conflicting /etc files instead of failing activation.
  environment.etcBackupExtension = ".bak";

  system.stateVersion = "26.11";

  # Set your time zone
  #time.timeZone = "Europe/Berlin";
}

# vim: ft=nix
