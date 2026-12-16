# Copyright (c) 2019-2024, see AUTHORS. Licensed under MIT License, see LICENSE.

{ config
, lib
, stdenvNoCC
, proot
, pkgsStatic
, runCommandLocal
, system
, bashClosure
}:

let
  buildRootDirectory = "root-directory";

  # nixpkgs' static Nix 2.35 only ships bin/nix; expose the legacy nix-store name.
  staticNix = runCommandLocal "static-nix" { } ''
    mkdir -p $out/bin
    install -m755 ${pkgsStatic.nix}/bin/nix $out/bin/nix
    ln -s nix $out/bin/nix-store
  '';

  prootCommand = lib.concatStringsSep " " [
    "${proot}/bin/proot"
    "-b ${staticNix}:/static-nix"
    "-b /proc:/proc" # needed because tries to access /proc/self/exe
    "-r ${buildRootDirectory}"
    "-w /"
  ];
in

stdenvNoCC.mkDerivation {
  name = "nix-directory";

  src = builtins.fetchurl {
    url = "https://nixos.org/releases/nix/nix-2.35.6/nix-2.35.6-${system}.tar.xz";
    sha256 =
      let
        nixShas = {
          aarch64-linux = "sha256-Hxd7Vyuq34wJdQAo8Ef+lDo2FaNPPkpDknNnoeASCAE=";
          x86_64-linux = "sha256-sSq2SikeQYRrnaN7f1bq+naD3qome6+y7UNECrL0XxM=";
        };
      in
      nixShas.${system};
  };

  PROOT_NO_SECCOMP = 1; # see https://github.com/proot-me/PRoot/issues/106

  buildPhase = ''
    # create nix state directory to satisfy nix heuristics to recognize the manual create /nix directory as valid nix store
    mkdir --parents ${buildRootDirectory}/nix/var/nix/db
    cp --recursive store ${buildRootDirectory}/nix/store

    while IFS= read -r path; do
      cp --recursive "$path" ${buildRootDirectory}/nix/store/
    done < ${bashClosure}/store-paths

    CACERT=$(find ${buildRootDirectory}/nix/store -path '*-nss-cacert-*/ca-bundle.crt' | sed 's,^${buildRootDirectory},,')
    PKG_BASH=$(find ${buildRootDirectory}/nix/store -path '*/bin/bash' | sed 's,^${buildRootDirectory},,')
    PKG_BASH=''${PKG_BASH%/bin/bash}
    PKG_NIX=$(find ${buildRootDirectory}/nix/store -path '*/bin/nix' | sed 's,^${buildRootDirectory},,')
    PKG_NIX=''${PKG_NIX%/bin/nix}
    PKG_BUSYBOX=$(find ${buildRootDirectory}/nix/store -path '*/bin/busybox' | sed 's,^${buildRootDirectory},,')
    PKG_BUSYBOX=''${PKG_BUSYBOX%/bin/busybox}

    cat .reginfo ${bashClosure}/registration > .reginfo.all
    USER=${config.user.userName} ${prootCommand} "/static-nix/bin/nix-store" --init
    USER=${config.user.userName} ${prootCommand} "/static-nix/bin/nix-store" --load-db < .reginfo.all

    cat > package-info.nix <<EOF
    {
      bash = "$PKG_BASH";
      busybox = "$PKG_BUSYBOX";
      cacert = "$CACERT";
      nix = "$PKG_NIX";
    }
    EOF
  '';

  installPhase = ''
    mkdir $out
    cp --recursive ${buildRootDirectory}/nix/store $out/store
    cp --recursive ${buildRootDirectory}/nix/var $out/var
    install -D -m 0644 package-info.nix $out/nix-support/package-info.nix
  '';

  fixupPhase = "true";
}
