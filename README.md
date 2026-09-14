# nixos-wsl-config

A dendritic NixOS-WSL flake for a terminal development environment. The host is
small and composes named aspects from `flake.modules.nixos`; program behavior is
kept inside Nix through `nix-wrapper-modules`.

## Architecture

- `flake.nix` declares inputs and delegates to `import-tree ./modules`.
- `modules/inputs.nix` enables `flake-parts.flakeModules.modules` and
  `nix-wrapper-modules.flakeModules.wrappers`.
- `modules/hosts/wsl.nix` instantiates `nixosConfigurations.wsl` from the
  `wsl-host` aspect.
- Program aspects live in `modules/programs/*.nix` and install their configured
  wrappers with each wrapper's `.install` module.

The main composition is:

```nix
imports = with modules.nixos; [
  nix
  wsl
  user
  shell
  git
  alacritty
  neovim
  lazygit
  tmux
];
```

## Program Configuration

- Alacritty: `modules/programs/alacritty.nix`
- Neovim: `modules/programs/neovim.nix`
- lazygit: `modules/programs/lazygit.nix`
- tmux: `modules/programs/tmux.nix`
- shell and CLI defaults: `modules/programs/shell.nix`
- Git defaults: `modules/programs/git.nix`

Alacritty, Neovim, and tmux use upstream `nix-wrapper-modules` wrapper modules.
`nix-wrapper-modules` does not currently ship a lazygit wrapper, so this flake
defines a small local wrapper using `wlib.modules.default`, generates lazygit
YAML from a Nix attribute set with `pkgs.formats.yaml`, and launches lazygit with
`--use-config-file` pointing at the generated store path.

No Home Manager module is used to place application dotfiles. Generated config
files live in the Nix store and the wrapper executables point at them directly.

## NixOS-WSL

Bootstrap NixOS-WSL from the upstream project, enter the distro, clone this
repository, then rebuild:

```bash
sudo nixos-rebuild switch --flake .#wsl
```

This configuration keeps WSL focused on terminal development. It enables modern
NixOS-WSL systemd support and preserves Windows interoperability, including the
Windows PATH and `.exe` execution.

## Updating

Update inputs with:

```bash
nix flake update
```

Then rebuild:

```bash
sudo nixos-rebuild switch --flake .#wsl
```

## Wrapper Packages

The configured wrappers are also exposed as flake packages:

```bash
nix run .#neovim
nix run .#tmux -- -V
nix run .#lazygit -- --version
nix run .#alacritty -- --version
```

These are the same configured wrapper derivations installed by the WSL host.

## Alacritty on WSL

This flake provides a Linux Alacritty wrapper configured with Tokyo Night. Under
WSL it runs through WSLg when launched from inside the distribution. A
Windows-native Alacritty installed on the Windows side will not automatically use
this Nix store configuration unless you explicitly launch the Nix-wrapped Linux
binary from WSL.
