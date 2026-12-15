# Used by the nixmux channel: nix build --file "<nixmux>" nixmux

{ pkgs ? import <nixpkgs> { } }:

{
  nixmux = pkgs.callPackage ./nixmux-cli { };
}
