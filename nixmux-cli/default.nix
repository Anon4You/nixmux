# Copyright (c) 2019-2022, see AUTHORS. Licensed under MIT License, see LICENSE.

{ bash, coreutils, lib, nix, runCommand }:

runCommand
  "nixmux"
{
  preferLocalBuild = true;
  allowSubstitutes = false;
}
  ''
    install -D -m755  ${./nixmux.sh} $out/bin/nixmux

    substituteInPlace $out/bin/nixmux \
      --subst-var-by bash "${bash}" \
      --subst-var-by coreutils "${coreutils}" \
      --subst-var-by nix "${nix}"
  ''
