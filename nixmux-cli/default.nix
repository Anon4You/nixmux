# Copyright (c) 2019-2022, see AUTHORS. Licensed under MIT License, see LICENSE.

{ bash, coreutils, lib, nix, runCommand }:

let
  versionLine = lib.findFirst (line: lib.hasPrefix "NIXMUX_VERSION=" line) ""
    (lib.splitString "\n" (builtins.readFile ../bin/nixmux));
  version = lib.removePrefix "NIXMUX_VERSION=\"" (lib.removeSuffix "\"" versionLine);
in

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
      --subst-var-by nix "${nix}" \
      --subst-var-by version "${version}"

    ln -s nixmux $out/bin/nix-switch
    ln -s nixmux $out/bin/nix-build
    ln -s nixmux $out/bin/nix-rollback
    ln -s nixmux $out/bin/nix-gens

    cat > $out/bin/nix-gc <<EOF
    #!${bash}/bin/bash
    exec ${nix}/bin/nix-collect-garbage -d "\$@"
    EOF
    chmod +x $out/bin/nix-gc
  ''
