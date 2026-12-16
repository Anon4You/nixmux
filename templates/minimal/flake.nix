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
