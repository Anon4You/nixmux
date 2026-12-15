{ config, lib, pkgs, ... }:

{
  # Packages installed into your nixmux profile.
  environment.packages = with pkgs; [
    vim # or nano/neovim
  ];

  # Back up conflicting /etc files instead of failing activation.
  environment.etcBackupExtension = ".bak";

  system.stateVersion = "24.05";

  # Set your time zone
  #time.timeZone = "Europe/Berlin";
}

# vim: ft=nix
