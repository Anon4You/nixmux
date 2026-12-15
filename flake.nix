{
  description = "Nix-on-Droid-style Nix environment for Android/Termux";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";

    # Fixed nixpkgs for bootstrap generation.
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
          bootstrapFor = targetSystem: import ./pkgs {
            _nativeSystem = system;
            system = targetSystem;
            nixpkgs = nixpkgs-for-bootstrap;
          };
        in
        {
          nixmux = pkgs.callPackage ./nixmux-cli { };
          bootstrap-aarch64 = (bootstrapFor "aarch64-linux").customPkgs.bootstrapTar;
          bootstrap-x86_64 = (bootstrapFor "x86_64-linux").customPkgs.bootstrapTar;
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
        if !(builtins.elem pkgs.stdenv.hostPlatform.system [ "aarch64-linux" "x86_64-linux" ]) then
          throw "${pkgs.stdenv.hostPlatform.system} is not supported; use aarch64-linux or x86_64-linux"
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
