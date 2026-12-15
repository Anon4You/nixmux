{
  description = "Nix-on-Droid-style Nix environment for Android/Termux (aarch64)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";

    # Fixed nixpkgs for the proot cross-build and bootstrap generation.
    nixpkgs-for-bootstrap.url = "github:NixOS/nixpkgs/49ee0e94463abada1de470c9c07bfc12b36dcf40";

    home-manager = {
      url = "github:nix-community/home-manager/release-24.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-for-bootstrap, home-manager }:
    let
      forEachSystem = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ];

      packagesFor = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          bootstrap = import ./pkgs {
            _nativeSystem = system;
            system = "aarch64-linux";
            nixpkgs = nixpkgs-for-bootstrap;
          };
        in
        {
          nixmux = pkgs.callPackage ./nixmux-cli { };
          bootstrap-aarch64 = bootstrap.customPkgs.bootstrapTar;
          proot-static-aarch64 = bootstrap.customPkgs.prootTermux;
        };
    in
    {
      packages = forEachSystem packagesFor;

      lib.nixmuxConfiguration =
        { pkgs
        , modules ? [ ]
        , extraSpecialArgs ? { }
        , home-manager-path ? home-manager.outPath
        }:
        if pkgs.stdenv.hostPlatform.system != "aarch64-linux" then
          throw "${pkgs.stdenv.hostPlatform.system} is not supported; aarch64-linux is the only supported target"
        else
          import ./modules {
            targetSystem = pkgs.stdenv.hostPlatform.system;
            inherit extraSpecialArgs home-manager-path pkgs;
            config.imports = modules;
            isFlake = true;
          };

      templates = {
        default = self.templates.minimal;

        minimal = {
          path = ./templates/minimal;
          description = "Minimal example of a nixmux configuration.";
        };
      };
    };
}
