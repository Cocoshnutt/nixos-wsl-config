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
  vis
  lazygit
  tmux
];
```

## Program Configuration

- Alacritty: `modules/programs/alacritty.nix`
- Vis: `modules/programs/vis.nix`
- lazygit: `modules/programs/lazygit.nix`
- tmux: `modules/programs/tmux.nix`
- shell and CLI defaults: `modules/programs/shell.nix`
- Git defaults: `modules/programs/git.nix`

Alacritty and tmux use upstream `nix-wrapper-modules` wrapper modules. Vis and
lazygit use small local wrappers built with `wlib.modules.default`: the Vis
wrapper supplies a pinned development snapshot, Lua configuration, theme,
plugins, language tools, and WSL clipboard bridge from the Nix store, while the
lazygit wrapper generates YAML from a Nix attribute set and launches lazygit
with `--use-config-file` pointing at the generated store path.

No Home Manager module is used to place application dotfiles. Generated config
files live in the Nix store and the wrapper executables point at them directly.

## Vis on WSL

The Vis wrapper carries a Tokyo Night theme, four-space defaults, relative line
numbers, EditorConfig support, smart Backspace, cursor persistence, spellcheck,
six-digit color previews, safe terminal titles, and a mode-aware status bar and
software cursor cell. Command, search, insert, replace, visual, and normal modes
each use a distinct Tokyo Night accent. `Space f` formats Nix and Bash through
`nixfmt` and `shfmt`; Prettier is available to the format plugin for its other
supported file types. `Space f m` opens the built-in file menu.

Nix-managed `nixd`, `marksman`, and `bash-language-server` provide Nix,
Markdown, and Bash language support. Python uses `python-lsp-server` through
`vis-lspc`'s built-in `pylsp` mapping; Rust continues to use `rust-analyzer`
when it is supplied by a project environment. The `hx`, `vi`, `vim`, and
`nvim` commands all launch the configured Vis wrapper.

The source system uses `wl-clipboard` under Wayland. This WSL configuration
instead gives Vis's `"+` register a `clip.exe`/PowerShell bridge while retaining
Vis's internal register as the default. Visual-mode `Space y` targets the
Windows clipboard explicitly. Vis does not provide direct equivalents for every
previous editor feature, so scroll offset, terminal cursor shapes, inlay hints,
automatic formatting on save, default system-clipboard yanks, and Slint
language support are not carried over.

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
nix run .#vis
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
