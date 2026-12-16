<img width="150" height="150" align="left" hspace="10" style="float: left; margin: 0 10px 0 0;" alt="nixmux logo" src="docs/nixmux.png">

# nixmux

**A declarative Nix environment for Termux on Android.**

Reproducible, proot-based Nix userland for aarch64 and x86_64 Termux, with
modern Nix 2.35.6, the `nixos-26.11` channel, `nixmux.conf`, generations, and
rollback — right inside Termux.

[![CI](https://img.shields.io/github/actions/workflow/status/Anon4You/nixmux/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/Anon4You/nixmux/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Anon4You/nixmux?style=flat-square&label=release)](https://github.com/Anon4You/nixmux/releases)
[![License](https://img.shields.io/badge/license-MIT-67ac09?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Android%2FTermux%20aarch64%20%7C%20x86__64-3ddc84?style=flat-square&logo=android&logoColor=white)](#requirements)
[![Nix](https://img.shields.io/badge/Nix-2.35.6-5277C3?style=flat-square&logo=nixos&logoColor=white)](https://nixos.org)
[![proot](https://img.shields.io/badge/runtime-proot-8b5cf6?style=flat-square)](#how-it-works)

## Why nixmux?

Other Nix environments for Android ship as a separate app, which means another
Termux fork, another runtime, and more storage used just to get started. nixmux
runs directly inside your existing Termux installation instead: no second app,
no switching terminals, and no duplicate Termux environment.

## Overview

nixmux extracts a prebuilt rootfs, runs the normal `aarch64-linux` or
`x86_64-linux` Nix/glibc userland under proot, and lets you manage packages and
environment settings from a single `nixmux.conf`.

It is **not full NixOS**: there is no systemd, PID 1, root, kernel control, or
namespaces. It uses proot path translation so standard binaries from
`cache.nixos.org` work inside Termux.

## Highlights

- **Declarative configuration** — evaluate `nixmux.conf` as a Nix module.
- **Declarative packages and environment** — `environment.packages`,
  `environment.etc`, session variables, MOTD, shell settings, and more.
- **Generations and rollback** — activate new configurations and switch back
  through previous generations.
- **Flakes support** — use a conventional `flake.nix` with
  `nixmux.lib.nixmuxConfiguration`.
- **Modern Nix and channel** — ships an official Nix 2.35.6 store closure and
  defaults to the `nixos-26.11` channel.
- **Prebuilt bootstrap** — includes `/bin/sh`, initial `/etc`, and the guest
  login script.
- **Termux-native runtime** — uses Termux's `proot` package instead of building
  or bundling another proot binary.
- **Private by default** — the guest `/home` lives inside the rootfs. Bind
  Termux home only when you ask for it with `--shared-home`.
- **CI-built bootstraps** — GitHub Actions builds the aarch64 and x86_64
  bootstraps and publishes release assets on version tags.

## Requirements

- aarch64 or x86_64 Android device with Termux (not the Play Store build).
- Termux packages. Installing from TermuxVoid pulls these in automatically;
  otherwise install them manually:

  ```sh
  pkg install bash coreutils wget tar xz-utils proot
  ```

- Network access on first setup.
- Disk space: the Nix store and a first activation need hundreds of MB to a few GB.

`nixmux` uses Termux's native `proot` package for running the rootfs.

## Install

### TermuxVoid (recommended)

nixmux is available from the [TermuxVoid repository](https://termuxvoid.github.io):

```sh
pkg install nixmux
```

The package installs the host CLI and its Termux dependencies. Then download the
latest bootstrap for your device:

```sh
nixmux install
```

### Manual install

Get the host CLI into Termux's `$PREFIX/bin`:

```sh
wget -q --show-progress -O "$PREFIX/bin/nixmux" \
  https://raw.githubusercontent.com/Anon4You/nixmux/main/bin/nixmux
chmod +x "$PREFIX/bin/nixmux"
```

Install the latest published bootstrap for your device:

```sh
nixmux install
```

Then start the environment:

```sh
nixmux login
```

The first login uses the bundled nixpkgs snapshot, updates the nixmux
channel, builds the first generation, updates `/etc`, installs the guest
`nixmux` command, and drops you into bash. After that, edit the config and apply
it:

```sh
nixmux switch
```

The rootfs lives under `$PREFIX/var/lib/nixmux/rootfs`.

## Quick start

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
Termux home directory bound to guest `/home`. `/storage` and `/sdcard` are bound
unless you pass `--isolated`. Use `--shared-tmp` to bind Termux's tmp directory
to `/tmp`, or `--shared-x11` to do that and make Termux:X11 sockets available.
You can also add bind mounts with `-b SRC:DST` and set inside environment
variables with `-e KEY=VALUE`.

## Configuration: `nixmux.conf`

Inside the guest, the config file is:

```text
~/.config/nixmux/nixmux.conf
```

It is a Nix module expression:

```nix
{ config, lib, pkgs, ... }:

{
  environment.packages = with pkgs; [
    vim
    git
    curl
  ];

  # Message printed when you enter the environment
  environment.motd = "Welcome to nixmux!";

  environment.etcBackupExtension = ".bak";
  system.stateVersion = "26.11";

  # time.timeZone = "Europe/Berlin";
  # environment.sessionVariables.EDITOR = "vim";
  # environment.ps1 = "\\[\\e[1;32m\\]\\u@\\h\\[\\e[0m\\]:\\w\\$ ";
  # environment.shellAliases.g = "git";
  # nix.extraOptions = ''
  #   experimental-features = nix-command flakes
  # '';
}
```

Then run `nixmux switch` (from Termux or from inside the guest).

Supported modules include `environment.packages`, `environment.etc`,
`environment.etcBackupExtension`, `environment.sessionVariables`,
`environment.motd`, `environment.ps1`, `environment.shellAliases`,
`nix.*`, `time.timeZone`, `networking.*`,
`home-manager.*` (after adding the home-manager channel), and `user.*`.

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
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixmux = {
      url = "github:Anon4You/nixmux";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixmux }: {
    nixmuxConfigurations.default = nixmux.lib.nixmuxConfiguration {
      pkgs = import nixpkgs { system = "aarch64-linux"; }; # or "x86_64-linux"
      modules = [ ./nixmux.conf ];
    };
  };
}
```

## How it works

- `nixmux` host script extracts a bootstrap archive containing an official
  `nix-2.35.6-<arch>-linux` store closure, `/bin/sh`, initial `/etc`, and the
  guest login script.
- It starts Termux's `proot` with `-r rootfs`, binds Android runtime paths
  (`/dev`, `/proc`, `/sys`, `/system`, `/vendor`, `/apex`, ...), a writable
  `/dev/shm`, fake `/proc/stat` and `/proc/uptime` when Android blocks them,
  `/storage` and `/sdcard`, and optional shared tmp and custom binds.
- Inside proot, standard `aarch64-linux` or `x86_64-linux` binaries from
  `cache.nixos.org` run normally. Nix uses `sandbox = false`, single-user mode,
  and the device's real Termux uid/gid.
- The guest `nixmux` command evaluates `nixmux.conf` through the Nix module
  system, builds an activation package, updates `/etc/static`, links `/bin/sh`
  and `/usr/bin/env`, updates the login script and user profile, and keeps
  generations under `/nix/var/nix/profiles/nixmux`.

## Build from source

The bootstrap is built by free GitHub Actions on `ubuntu-latest` and published
as a GitHub release asset when a tag such as `v0.1.3` is pushed:

```sh
nix build .#bootstrap-aarch64 --impure
nix build .#bootstrap-x86_64 --impure
```

These build `nixmux-bootstrap-aarch64.tar.xz` and
`nixmux-bootstrap-x86_64.tar.xz`. The workflow
[`.github/workflows/build.yml`](.github/workflows/build.yml)
uploads the archive as an artifact and attaches it to the release for `v*` tags.

The host CLI itself can be installed from a local checkout:

```sh
cp bin/nixmux "$PREFIX/bin/nixmux"
chmod +x "$PREFIX/bin/nixmux"
```

## Limitations and risks

- No real NixOS services or systemd; this is a userland environment only.
- Only aarch64 and x86_64 are supported.
- On-device builds can be slow and heavy; rely on binary substitutes where
  possible. Android's phantom process killer or battery optimization may stop
  large builds — keep the screen awake or disable restrictions if needed.
- proot is ptrace-based and device/kernel dependent; keep app-private storage
  for the rootfs and avoid moving it to shared storage.
- Do not mix Termux bionic binaries into the glibc guest environment.

## Credits and license

Created and maintained by [Anon4You](https://github.com/Anon4You).

`nixmux` is inspired by and adapts the MIT-licensed architecture and modules of
[Nix-on-Droid](https://github.com/nix-community/nix-on-droid). See
[`LICENSE`](LICENSE) and [`AUTHORS`](AUTHORS) for details.

Packaged and distributed by [TermuxVoid](https://termuxvoid.github.io).

MIT — see [`LICENSE`](LICENSE).

<div align="center">
  <sub>Built for <a href="https://termux.dev">Termux</a>. Runs aarch64-linux and x86_64-linux Nix via proot. Maintained by <a href="https://github.com/Anon4You">Anon4You</a>.</sub>
</div>
