# nixmux

Nix-on-Droid-style Nix environment for **Android/Termux** on **aarch64**, powered by
proot and a prebuilt bootstrap. It gives you Nix, nixpkgs, declarative
`nixmux.conf` configuration, generations and rollback — inside Termux.

It is **not full NixOS**: there is no systemd, PID 1, root, kernel control or
namespaces. Like Nix-on-Droid, it uses proot path translation to run the normal
`aarch64-linux` Nix/glibc userland.

## Requirements

- aarch64 Android device with Termux (not the Play Store build).
- Termux packages:
  ```sh
  pkg install bash coreutils curl tar xz-utils
  ```
- Network access on first setup.
- Disk space: the Nix store and a first activation need hundreds of MB to a few GB.

`proot` is bundled as a static binary in the bootstrap, so `pkg install proot` is
not required.

## Install

Get the host CLI into Termux's `$PREFIX/bin`:

```sh
curl -fsSL https://raw.githubusercontent.com/Anon4You/nixmux/main/bin/nixmux \
  -o "$PREFIX/bin/nixmux"
chmod +x "$PREFIX/bin/nixmux"
```

Install the latest published aarch64 bootstrap:

```sh
nixmux install
```

Then start the environment:

```sh
nixmux login
```

The first login downloads nixpkgs and nixmux channels, builds the first
generation, updates `/etc`, installs the guest `nixmux` command, and drops you
into bash. After that, edit the config and apply it:

```sh
nixmux switch
```

The rootfs lives under `$PREFIX/var/lib/nixmux/rootfs`.

Useful host commands:

```sh
nixmux login                 # enter the environment
nixmux run uname -m          # run one guest command
nixmux run --shared-home ... # bind Termux home to guest /home
nixmux switch                # build + activate ~/.config/nixmux/nixmux.conf
nixmux build                 # build only
nixmux rollback              # activate previous generation
nixmux generations           # list generations
nixmux remove                # delete the rootfs (asks first)
```

By default the guest has a private `/home` inside the rootfs. Use
`nixmux login --shared-home` (or `nixmux run --shared-home ...`) if you want the
Termux home directory bound to guest `/home`. You can also add bind mounts with
`-b SRC:DST` and set inside environment variables with `-e KEY=VALUE`.

## Configuration: `nixmux.conf`

Inside the guest, the config file is:

```
~/.config/nixmux/nixmux.conf
```

It is a Nix module expression, just like Nix-on-Droid's config:

```nix
{ config, lib, pkgs, ... }:

{
  environment.packages = with pkgs; [
    vim
    git
    curl
  ];

  environment.etcBackupExtension = ".bak";
  system.stateVersion = "24.05";

  # time.timeZone = "Europe/Berlin";
  # environment.sessionVariables.EDITOR = "vim";
  # nix.extraOptions = ''
  #   experimental-features = nix-command flakes
  # '';
}
```

Then run `nixmux switch` (from Termux or from inside the guest).

### Flakes

`nixmux` also supports flake-based configs. Inside the guest:

```sh
nixmux switch --flake ~/.config/nixmux
```

Or from Termux, targeting the guest path (with `--shared-home` if the flake
lives in your Termux home):

```sh
nixmux run --shared-home nixmux switch --flake /home/.config/nixmux
```

A minimal flake template is in [`templates/minimal`](templates/minimal):

```nix
{
  description = "Minimal example of a nixmux configuration using flakes.";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
    nixmux = {
      url = "github:Anon4You/nixmux";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixmux }: {
    nixmuxConfigurations.default = nixmux.lib.nixmuxConfiguration {
      pkgs = import nixpkgs { system = "aarch64-linux"; };
      modules = [ ./nixmux.conf ];
    };
  };
}
```

## How it works

- `nixmux` host script extracts a bootstrap archive containing an official
  `nix-2.20.5-aarch64-linux` store closure, a static patched
  [`termux/proot`](https://github.com/termux/proot), `/bin/sh`, initial `/etc`
  and the guest login script.
- It starts `proot-static` with `-r rootfs`, binds Android runtime paths
  (`/dev`, `/proc`, `/sys`, `/system`, `/vendor`, `/apex`, ...), a writable
  `/dev/shm`, fake `/proc/stat` and `/proc/uptime` when Android blocks them,
  and optionally `/storage` and custom binds.
- Inside proot, standard `aarch64-linux` binaries from `cache.nixos.org` run
  normally. Nix uses `sandbox = false`, single-user mode, and the device's real
  Termux uid/gid.
- The guest `nixmux` command evaluates `nixmux.conf` through the Nix module
  system, builds an activation package, updates `/etc/static`, links
  `/bin/sh` and `/usr/bin/env`, updates the login script and user profile, and
  keeps generations under `/nix/var/nix/profiles/nixmux`.

Supported modules include `environment.packages`, `environment.etc`,
`environment.etcBackupExtension`, `environment.sessionVariables`,
`environment.motd`, `nix.*`, `time.timeZone`, `networking.*`,
`home-manager.*` (after adding the home-manager channel) and `user.*`.

## Build from source

The bootstrap is built by free GitHub Actions on `ubuntu-latest` and published
as a GitHub release asset when a tag such as `v0.1.0` is pushed:

```sh
nix build .#bootstrap-aarch64 --impure
```

This builds `nixmux-bootstrap-aarch64.tar.xz` and cross-compiles the static
`proot-termux` binary. The workflow `.github/workflows/build.yml` uploads the
archive as an artifact and attaches it to the release for `v*` tags.

The host CLI itself can be installed from a local checkout:

```sh
cp bin/nixmux "$PREFIX/bin/nixmux"
chmod +x "$PREFIX/bin/nixmux"
```

## Limitations and risks

- No real NixOS services/systemd; this is a userland environment only.
- Only aarch64 is supported.
- On-device builds can be slow and heavy; rely on binary substitutes where
  possible. Android's phantom process killer or battery optimization may stop
  large builds — keep the screen awake / disable restrictions if needed.
- proot is ptrace-based and device/kernel dependent; keep app-private storage
  for the rootfs and avoid moving it to shared storage.
- Do not mix Termux bionic binaries into the glibc guest environment.
- `nixmux` is based on the MIT-licensed architecture and modules of
  [nix-on-droid](https://github.com/nix-community/nix-on-droid); see `LICENSE`
  and `AUTHORS`.
