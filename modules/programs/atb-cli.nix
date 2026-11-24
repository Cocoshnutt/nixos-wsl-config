{ ... }:
let
  mkAtbCli =
    pkgs:
    pkgs.buildGoModule rec {
      pname = "atb-cli";
      version = "0.22.1";

      src = pkgs.fetchFromGitHub {
        owner = "AllTheBacteria";
        repo = "atb-cli";
        rev = "v${version}";
        hash = "sha256-bC5d86EEeJmjljaelYEmdoAyQjr3gUw/cWMkiLLlkdE=";
      };

      vendorHash = "sha256-eRWGbzVSUJ811og4VcwCmc56j77jL+fVz3sS8eQ5k4U=";
      subPackages = [ "cmd/atb" ];
      env.CGO_ENABLED = 0;

      ldflags = [
        "-s"
        "-w"
        "-X main.version=v${version}"
      ];

      meta = {
        description = "CLI for querying the AllTheBacteria genomics database";
        homepage = "https://github.com/AllTheBacteria/atb-cli";
        changelog = "https://github.com/AllTheBacteria/atb-cli/blob/v${version}/CHANGELOG.md";
        license = pkgs.lib.licenses.mit;
        mainProgram = "atb";
        platforms = pkgs.lib.platforms.unix;
      };
    };
in
{
  perSystem =
    { pkgs, ... }:
    {
      packages.atb-cli = mkAtbCli pkgs;
    };

  flake.modules.nixos.atb-cli =
    { pkgs, ... }:
    {
      environment.systemPackages = [ (mkAtbCli pkgs) ];
    };
}
