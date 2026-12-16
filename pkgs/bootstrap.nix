# Ported from nix-on-droid (MIT). See LICENSE and README credits.

{ runCommand, nixDirectory, bash, pkgs, config, initialPackageInfo, channelsEnv }:

runCommand "bootstrap" { } ''
  mkdir --parents $out/{.l2s,bin,dev/shm,etc,home,root,tmp,usr/{bin,lib/nixmux}}
  mkdir --parents $out/nix

  cp --recursive ${nixDirectory}/store $out/nix/store
  cp --recursive ${nixDirectory}/var $out/nix/var
  chmod --recursive u+w $out/nix

  mkdir --parents $out/nix/var/nix/{profiles,gcroots}/per-user/${config.user.userName}
  ln --symbolic /nix/var/nix/profiles/per-user/${config.user.userName}/profile \
    $out/home/.nix-profile

  # Seed the channels profile with the prebuilt nixpkgs channel.
  mkdir --parents $out/home/.local/state/nix/profiles $out/home/.nix-defexpr
  ln --symbolic channels-1-link $out/home/.local/state/nix/profiles/channels
  ln --symbolic ${channelsEnv} $out/home/.local/state/nix/profiles/channels-1-link
  ln --symbolic /home/.local/state/nix/profiles/channels $out/home/.nix-defexpr/channels
  install -m 0644 ${config.environment.files.bashrc} $out/home/.bashrc
  install -m 0644 ${../modules/environment/bash_profile.sh} $out/home/.bash_profile

  ln --symbolic ${initialPackageInfo.bash}/bin/sh $out/bin/sh

  cp ${config.environment.files.loginInner} $out/usr/lib/login-inner

  printf 'btime 0\n' > $out/usr/lib/nixmux/fakeProcStat
  printf '0.00 0.00\n' > $out/usr/lib/nixmux/fakeProcUptime

  ${bash}/bin/bash ${../modules/environment/etc/setup-etc.sh} $out/etc ${config.build.activationPackage}/etc

  cp --dereference --recursive $out/etc/static $out/etc/.static.tmp
  rm $out/etc/static
  mv $out/etc/.static.tmp $out/etc/static
''
