# Ported from nix-on-droid (MIT). See LICENSE and README credits.

{ pkgs
, home-manager-path
, isFlake
, targetSystem  # system to compile for
}:

[
  ./build/activation.nix
  ./build/config.nix
  ./environment/ca.nix
  ./environment/etc
  ./environment/links.nix
  ./environment/login
  ./environment/networking.nix
  ./environment/nix.nix
  ./environment/path.nix
  ./environment/session-init.nix
  ./environment/shell.nix
  ./home-manager.nix
  ./nixpkgs/options.nix
  ./time.nix
  ./user.nix
  ./version.nix
  (pkgs.path + "/nixos/modules/misc/assertions.nix")

  {
    _file = ./module-list.nix;
    _module.args = {
      inherit home-manager-path isFlake targetSystem;
      pkgs = pkgs.lib.mkDefault pkgs;
    };
  }
] ++ pkgs.lib.optionals (!isFlake) [ ./nixpkgs/config.nix ]
