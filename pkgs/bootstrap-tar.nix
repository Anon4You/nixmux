# Ported from nix-on-droid bootstrap-zip.nix (MIT).

{ lib, runCommand, gnutar, xz, bootstrap, targetSystem }:

let
  arch = lib.strings.removeSuffix "-linux" targetSystem;
in
runCommand "nixmux-bootstrap-${arch}.tar.xz" { } ''
  ${gnutar}/bin/tar \
    --sort=name \
    --mtime='@1' \
    --owner=0 \
    --group=0 \
    --numeric-owner \
    -C ${bootstrap} \
    -cf - . | ${xz}/bin/xz -9 > $out
''
