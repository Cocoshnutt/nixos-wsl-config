{ config, ... }:
{
  flake.wrappers.vis =
    {
      config,
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      root = ./vis;
      aspell = pkgs.aspellWithDicts (dictionaries: [ dictionaries.en ]);

      fetchArchive =
        base:
        {
          owner,
          repo,
          rev,
          hash,
        }:
        pkgs.fetchzip {
          url = "${base}/${owner}/${repo}/archive/${rev}.tar.gz";
          inherit hash;
        };
      github = fetchArchive "https://github.com";
      codeberg = fetchArchive "https://codeberg.org";
      patch =
        name: src: patches:
        pkgs.applyPatches { inherit name src patches; };
      replaceInit =
        name: src: init:
        pkgs.runCommand name { } ''
          cp -R ${src}/. "$out"
          chmod -R u+w "$out"
          install -m 0644 ${init} "$out/init.lua"
        '';
      render =
        file: values:
        let
          names = builtins.attrNames values;
        in
        builtins.replaceStrings (map (name: "@${name}@") names) (map (name: "${values.${name}}") names) (
          builtins.readFile file
        );

      visRevision = "110a9b732b7c3c1c428e7b0607d0ee43699111e9";
      visDevelopment = pkgs.vis.overrideAttrs (old: {
        version = "0.9-unstable-2026-11-04";
        src = pkgs.fetchFromGitHub {
          owner = "martanne";
          repo = "vis";
          rev = visRevision;
          hash = "sha256-lZTLhNe/YxG0dvuVB+IR/RH4/kAPLFrhCzHM+FxTKac=";
        };
        patches = (old.patches or [ ]) ++ [ (root + "/patches/window-parent.patch") ];
        passthru = (old.passthru or { }) // {
          developmentSnapshot = true;
          upstreamRevision = visRevision;
          defaultClipboard = "system";
        };
      });

      sources = {
        lspc = codeberg {
          owner = "muhq";
          repo = "vis-lspc";
          rev = "66f39ab0909e5f5facc21f592afb9ff1a6420ca6";
          hash = "sha256-sXEde9xarjQkozxewwn2WHvs0rbnzz+y5JdLW2n/CB0=";
        };
        backspace = github {
          owner = "milhnl";
          repo = "vis-backspace";
          rev = "420b5b08101be56d822a48096d5dcffb95f9185e";
          hash = "sha256-l/F3LE1rc2HzEOh7Q+iGdhiXUaZAbHnPUwX5bj4dDBc=";
        };
        cursormode = github {
          owner = "ste1ee-dot";
          repo = "vis-cursormode";
          rev = "19435e619dcb6e60b5dfb04087ef787f52bf78ec";
          hash = "sha256-dVrY82Y3Xe6cK+S0VGfkd++MpyHKYzF0eBIhSqAswNQ=";
        };
        cursors = github {
          owner = "erf";
          repo = "vis-cursors";
          rev = "ddea23c7a19f70316bc3431efbade49aca39f474";
          hash = "sha256-ij/78EEKnZ+XVIgIkXqFzsD4L3Xbz8bjqBLhLCRcdBA=";
        };
        editorconfig = github {
          owner = "milhnl";
          repo = "vis-editorconfig-options";
          rev = "2f34c4501da79467f5b2af24708eae35e9918b45";
          hash = "sha256-1u13Vd447JCidXlplWf7v5PxfZS7P4jqxhReX92lV2k=";
        };
        format = github {
          owner = "milhnl";
          repo = "vis-format";
          rev = "1e37de7e9522383aa7bf769485767cfd0706c7e0";
          hash = "sha256-Tfj1VxROhmJ72sNmpHhPoq5QxgvZM7Bu3coPoGzv3O4=";
        };
        spellcheck = codeberg {
          owner = "muhq";
          repo = "vis-spellcheck";
          rev = "e96aeb6e82bf5d9f94600ee8c2733fc7e43fb712";
          hash = "sha256-DKnwqD15xijyZgp/KUQlKnLN/MIPBGdjpLzXiJzqVOQ=";
        };
        title = github {
          owner = "erf";
          repo = "vis-title";
          rev = "fc86d9bb92bdacedd2b8f40208fd58f4d5bcd9bb";
          hash = "sha256-dfLLAk55LsUIdozsbZy8wTXhs3blf9eDEcs8KKft5LU=";
        };
        colorizer = github {
          owner = "thimc";
          repo = "vis-colorizer";
          rev = "47e705e70edfacd4968b8038009caee3ef1eae3d";
          hash = "sha256-OTnvv9ghHn0QXx/hlvsa+0WVBifgKQZEZLekgx3HBkU=";
        };
        modal = pkgs.fetchgit {
          url = "https://git.symlinx.net/vis-modal";
          rev = "9c97d2455136ec9f9def295b850179fa76fee126";
          hash = "sha256-Z+ACVUeMpNlO2Gb0QZGu6zAWJz72xPyifM7wROnnfF4=";
        };
      };

      plugins = {
        "vis-lspc" = sources.lspc;
        "vis-backspace" = sources.backspace;
        "vis-cursormode" = patch "vis-cursormode" sources.cursormode [
          (root + "/patches/cursormode.patch")
        ];
        "vis-cursors" = patch "vis-cursors" sources.cursors [ (root + "/patches/cursors.patch") ];
        "vis-editorconfig-options" = patch "vis-editorconfig-options" sources.editorconfig [
          (root + "/patches/editorconfig.patch")
        ];
        "vis-format" = sources.format;
        "vis-spellcheck" = sources.spellcheck;
        "vis-colorizer" = patch "vis-colorizer" sources.colorizer [
          (root + "/patches/colorizer.patch")
        ];
        "vis-modal" = replaceInit "vis-modal" sources.modal (root + "/vis-modal.lua");
        "vis-title" = replaceInit "vis-title" sources.title (root + "/vis-title.lua");
      };

      visrc = render (root + "/visrc.lua") {
        shell = "${pkgs.bash}/bin/sh";
        stateInstall = "${pkgs.coreutils}/bin/install";
        nixfmt = "${pkgs.nixfmt}/bin/nixfmt";
        shfmt = "${pkgs.shfmt}/bin/shfmt";
        aspell = "${aspell}/bin/aspell";
        nixd = "${pkgs.nixd}/bin/nixd";
        nixpkgs = pkgs.path;
        marksman = "${pkgs.marksman}/bin/marksman";
        bashLanguageServer = "${pkgs.bash-language-server}/bin/bash-language-server";
      };
      pluginFiles = lib.mapAttrs' (
        name: source:
        lib.nameValuePair "plugin-${name}" {
          relPath = "vis-config/vis/plugins/${name}";
          builder = ''ln -s ${source} "$2"'';
        }
      ) plugins;

      visClipboard = pkgs.writeShellApplication {
        name = "vis-clipboard";
        text = ''
          mode=""

          windows_executable() {
            local executable
            local fallback

            case "$1" in
              clip.exe)
                fallback="/mnt/c/Windows/System32/clip.exe"
                ;;
              powershell.exe)
                fallback="/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe"
                ;;
              *)
                return 127
                ;;
            esac

            if executable="$(command -v "$1")"; then
              printf '%s\n' "$executable"
            elif [[ -x "$fallback" ]]; then
              printf '%s\n' "$fallback"
            else
              printf 'vis-clipboard: unable to find %s on PATH or at %s\n' "$1" "$fallback" >&2
              return 127
            fi
          }

          while (( $# > 0 )); do
            case "$1" in
              --usable | --copy | --paste)
                mode="$1"
                ;;
              --selection)
                shift
                ;;
            esac
            shift
          done

          case "$mode" in
            --usable)
              windows_executable clip.exe >/dev/null 2>&1 &&
                windows_executable powershell.exe >/dev/null 2>&1
              ;;
            --copy)
              clipboard="$(windows_executable clip.exe)" || exit
              exec "$clipboard"
              ;;
            --paste)
              powershell="$(windows_executable powershell.exe)" || exit
              exec "$powershell" \
                -NoProfile \
                -NonInteractive \
                -Command '[Console]::Out.Write(([string](Get-Clipboard -Raw)).Replace([string]::Concat([char]13, [char]10), [string][char]10))'
              ;;
            *)
              printf 'Usage: vis-clipboard [--selection primary|clipboard] --usable|--copy|--paste\n' >&2
              exit 2
              ;;
          esac
        '';
      };
    in
    {
      imports = [ wlib.modules.default ];

      package = lib.mkDefault visDevelopment;

      aliases = [
        "hx"
        "vi"
        "vim"
        "nvim"
      ];

      env.XDG_CONFIG_HOME = "${placeholder config.outputName}/vis-config";

      constructFiles = {
        visrc = {
          relPath = "vis-config/vis/visrc.lua";
          content = visrc;
        };
        tokyoNightTheme = {
          relPath = "vis-config/vis/themes/tokyonight.lua";
          content = builtins.readFile (root + "/tokyonight.lua");
        };
      }
      // pluginFiles;

      runtimePkgs = with pkgs; [
        {
          data = visClipboard;
          prefix = true;
        }
        aspell
        bash-language-server
        marksman
        nixd
        nixfmt
        prettier
        python3Packages.python-lsp-server
        shfmt
      ];

      passthru = {
        generatedConfig = "${config.wrapper.${config.outputName}}/vis-config/vis";
        inherit (visDevelopment) developmentSnapshot upstreamRevision defaultClipboard;
      };
    };

  flake.modules.nixos.vis = {
    imports = [ config.flake.wrappers.vis.install ];

    wrappers.vis.enable = true;
  };
}
