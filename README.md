# nixos-wsl-config

A dendritic NixOS-WSL flake for a terminal development environment. The host is
small and composes named NixOS and Home Manager aspects. Store-backed program
behavior uses `nix-wrapper-modules`, while Fish and Pi's user-owned files are
managed through the integrated Home Manager module.

## Architecture

- `flake.nix` declares inputs and delegates to `import-tree ./modules`.
- `modules/inputs.nix` enables `flake-parts.flakeModules.modules` and
  `nix-wrapper-modules.flakeModules.wrappers`.
- `modules/hosts/wsl.nix` instantiates `nixosConfigurations.wsl` from the
  `wsl-host` aspect.
- `modules/system/home-manager.nix` integrates Home Manager into that NixOS
  configuration; it is not intended to be activated separately.
- Program aspects live in `modules/programs/*.nix` and install their configured
  wrappers with each wrapper's `.install` module.

The main composition is:

```nix
imports = with modules.nixos; [
  nix
  wsl
  home-manager
  user
  shell
  git
  vis
  lazygit
  tmux
  atb-cli
];
```

## Shell and Program Configuration

- Vis: `modules/programs/vis.nix`
- lazygit: `modules/programs/lazygit.nix`
- tmux: `modules/programs/tmux.nix`
- Fish, Bash fallback, prompt, and CLI defaults: `modules/programs/shell.nix`
- Pi coding agent: `modules/development/pi-coding-agent.nix`
- Git defaults: `modules/programs/git.nix`

Tmux uses an upstream `nix-wrapper-modules` wrapper module. Vis and lazygit use
small local wrappers built with `wlib.modules.default`: the Vis wrapper supplies
a pinned development snapshot, Lua configuration, theme, plugins, language
tools, and WSL clipboard bridge from the Nix store, while the lazygit wrapper
generates YAML from a Nix attribute set and launches lazygit with
`--use-config-file` pointing at the generated store path.

Fish is the default login shell. Home Manager configures Starship, fzf,
Fastfetch, the `cheat` and `j` functions, Bash history fallback, and common CLI
tools. Local interactive Fish sessions show Fastfetch, attach to the `Default`
tmux session, and load the devenv hook. The `nrs` alias rebuilds `path:.#wsl`,
so newly created files are included before they are added to Git.

## Pi Coding Agent

Pi is installed from the pinned `earendil-works/pi` input. Home Manager manages
its global instructions, caveman skill, Tokyo Night theme, and local
`pi-subscription-usage` package under `~/.pi/agent`. It also declares the pinned
`npm:billion-context` extension, which Pi fetches from npm on first launch
if it is not already installed.

Pi settings remain writable. During activation, the configuration atomically
merges the Nix-owned defaults (`defaultProvider = "openai"`, Tokyo Night, and
the two package entries) into `settings.json` while retaining unrelated valid
user settings. Authentication, OAuth tokens, sessions, and other runtime
state remain mutable. Activation refuses to overwrite malformed settings or a
settings symlink.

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
instead gives Vis's `"+` register a `clip.exe`/PowerShell bridge and uses it by
default for `y`, `Y`, `p`, and `P` in normal and visual modes. Explicitly named
registers still take precedence. Vis does not provide direct equivalents for
every previous editor feature, so scroll offset, terminal cursor shapes, inlay
hints, automatic formatting on save, and Slint language support are not carried
over.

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
```

These are the same configured wrapper derivations installed by the WSL host.
