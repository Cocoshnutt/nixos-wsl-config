{
  systems = [ "x86_64-linux" ];

  perSystem =
    { config, pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;
      packages.default = config.packages.neovim;
    };
}
