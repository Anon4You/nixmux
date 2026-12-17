{ config, lib, pkgs, ... }:

{
  # Packages installed into your nixmux profile.
  # Nixmux already includes bash, coreutils, less, ncurses, cacert and nix.
  # Add only what you need; every package makes switches and builds larger.
  environment.packages = with pkgs; [
    vim

    # Basic Unix tools that are not in the bootstrap profile:
    gnugrep       # grep, egrep, fgrep
    gnused        # sed
    gawk          # awk, gawk
    findutils     # find, xargs
    diffutils     # diff, cmp, diff3, sdiff
    patch         # patch
    gnutar        # tar
    gzip          # gzip, gunzip, zcat
    bzip2         # bzip2, bunzip2, bzcat
    xz            # xz, unxz, xzcat
    unzip         # extract .zip files
    zip           # create .zip files
    file          # file
    which         # which
    procps        # ps, top, free, pgrep, pkill

    # Extra tools. Uncomment only what you need:
    # git           # version control
    # curl          # HTTP downloads
    # wget          # simple file downloads
    # jq            # JSON formatting
    # ripgrep       # fast grep (rg)
    # fd            # fast find
    # tree          # directory tree
    # htop          # interactive process viewer
    # tmux          # terminal multiplexer
    # nano          # simple editor
    # neovim        # modern vim
    # python3       # Python scripting
    # nodejs        # JavaScript runtime
    # gcc           # C compiler
    # gnumake       # make
  ];

  # Message printed when you enter the environment with nixmux login.
  # environment.motd = "Welcome to nixmux!";

  # Prompt and aliases used in the generated ~/.bashrc.
  # environment.ps1 = "\\[\\e[1;32m\\]\\u@\\h\\[\\e[0m\\]:\\w\\$ ";
  # environment.shellAliases.g = "git";

  # Extra environment variables set when the shell starts.
  # environment.sessionVariables = {
  #   EDITOR = "vim";
  #   PAGER = "less";
  # };

  # Optional Home Manager integration. First add its channel inside nixmux:
  #   nix-channel --add https://github.com/nix-community/home-manager/archive/release-26.11.tar.gz home-manager
  #   nix-channel --update home-manager
  # Then uncomment this block:
  # home-manager = {
  #   useGlobalPkgs = true;
  #   useUserPackages = true;
  #   backupFileExtension = "hm-bak";
  #
  #   config = { ... }: {
  #     home.stateVersion = "26.11";
  #
  #     programs.git = {
  #       enable = true;
  #       userName = "Your Name";
  #       userEmail = "you@example.com";
  #     };
  #   };
  # };

  # If an unmanaged file already exists in /etc, back it up as file.bak
  # instead of failing activation. Remove this to fail and protect /etc.
  environment.etcBackupExtension = ".bak";

  # Keep this matching the nixpkgs release you installed. Changing it later
  # can change default behavior; it is not the Nixmux package version.
  system.stateVersion = "26.11";

  # Enable flakes and the newer nix command:
  # nix.extraOptions = ''
  #   experimental-features = nix-command flakes
  # '';

  # Set your time zone. Run `ls /usr/share/zoneinfo` inside nixmux to see names.
  # time.timeZone = "Asia/Kolkata";
}

# vim: ft=nix
