{ config, ... }:
let
  wsl = config.flake.nixosConfigurations.wsl.config;
  home = wsl.home-manager.users.nixos;
in
{
  perSystem =
    { pkgs, ... }:
    let
      inherit (pkgs) lib;
      packageNames = map lib.getName home.home.packages;
      hasPackage = name: lib.elem name packageNames;
      fishContract = pkgs.writeText "wsl-shell-contract.fish" ''
        function cheat
        ${home.programs.fish.functions.cheat}
        end

        function j
        ${home.programs.fish.functions.j}
        end

        ${home.programs.fish.interactiveShellInit}
      '';
      piPackage = lib.findFirst (
        package: (package.meta.mainProgram or null) == "pi"
      ) null home.home.packages;
      piActivation = home.home.activation.piSettings.data;
      piTheme = home.home.file.".pi/agent/themes/tokyonight.json".source;
    in
    {
      checks = {
        shell-contract =
          assert wsl.users.users.nixos.shell == pkgs.fish;
          assert home.home.username == "nixos";
          assert home.home.homeDirectory == "/home/nixos";
          assert home.programs.bash.enable;
          assert home.programs.fish.enable;
          assert home.programs.fzf.enableFishIntegration;
          assert home.programs.fastfetch.enable;
          assert home.programs.starship.enableFishIntegration;
          assert home.myHome.terminal.autoAttachTmux;
          assert home.myHome.terminal.showBanner;
          assert home.myHome.terminal.devenvIntegration;
          assert home.home.shellAliases.nrs == "nh os switch path:.#wsl --no-write-lock-file";
          assert home.home.sessionVariables.EDITOR == "vis";
          assert hasPackage "devenv";
          assert hasPackage "du-dust";
          assert hasPackage "tldr";
          assert lib.elem pkgs.starship wsl.environment.systemPackages;
          assert wsl.wrappers.tmux.clipboardMode == "windows";
          assert wsl.wrappers.vis.enable;
          assert wsl.wrappers.vis.package.passthru.defaultClipboard == "system";
          pkgs.runCommand "wsl-shell-contract"
            {
              nativeBuildInputs = [ pkgs.fish ];
            }
            ''
              fish --no-execute ${fishContract}
              touch "$out"
            '';

        pi-coding-agent =
          assert piPackage != null;
          assert !(home.home.file ? ".pi/agent/settings.json");
          assert !(home.home.file ? ".pi/agent/auth.json");
          assert home.home.file ? ".pi/agent/AGENTS.md";
          assert home.home.file ? ".pi/agent/skills/caveman/SKILL.md";
          assert home.home.file ? ".pi/agent/packages/pi-subscription-usage";
          assert home.home.file ? ".pi/agent/themes/tokyonight.json";
          pkgs.runCommand "pi-coding-agent-contract"
            {
              nativeBuildInputs = [
                piPackage
                pkgs.jq
                pkgs.nodejs
              ];
            }
            ''
              export HOME="$TMPDIR/home"
              export PI_CODING_AGENT_DIR="$HOME/.pi/agent"
              mkdir -p "$HOME"

              configure_pi() {
                run() { "$1" "$PI_CODING_AGENT_DIR"; }
                ${piActivation}
              }

              configure_pi
              test "$(stat -c %a "$PI_CODING_AGENT_DIR")" = 700
              test "$(stat -c %a "$PI_CODING_AGENT_DIR/settings.json")" = 600
              jq -e '
                .defaultProvider == "openai"
                and .theme == "tokyonight"
                and .packages == ["./packages/pi-subscription-usage", "npm:billion-context@0.1.218"]
              ' "$PI_CODING_AGENT_DIR/settings.json"

              printf '%s\n' '{"test":"untouched"}' > "$PI_CODING_AGENT_DIR/auth.json"
              mkdir -p "$PI_CODING_AGENT_DIR/sessions"
              echo retained > "$PI_CODING_AGENT_DIR/sessions/marker"
              printf '%s\n' '{"theme":"light","compaction":{"enabled":false},"packages":["npm:@specode/pi-subscription-usage@1.3.1","npm:billion-context",{"source":"npm:billion-context@0.1.217"},{"source":"npm:@example/pi-tools","extensions":[]}]}' \
                > "$PI_CODING_AGENT_DIR/settings.json"
              configure_pi
              jq -e '
                .theme == "tokyonight"
                and .defaultProvider == "openai"
                and .compaction.enabled == false
                and .packages == [
                  {"source":"npm:@example/pi-tools","extensions":[]},
                  "./packages/pi-subscription-usage",
                  "npm:billion-context@0.1.218"
                ]
              ' "$PI_CODING_AGENT_DIR/settings.json"
              jq -e '.test == "untouched"' "$PI_CODING_AGENT_DIR/auth.json"
              test "$(cat "$PI_CODING_AGENT_DIR/sessions/marker")" = retained

              echo invalid > "$PI_CODING_AGENT_DIR/settings.json"
              if configure_pi; then exit 1; fi
              test "$(cat "$PI_CODING_AGENT_DIR/settings.json")" = invalid
              rm "$PI_CODING_AGENT_DIR/settings.json"
              ln -s ${pkgs.writeText "pi-readonly-settings.json" "{}"} "$PI_CODING_AGENT_DIR/settings.json"
              if configure_pi; then exit 1; fi
              rm "$PI_CODING_AGENT_DIR/settings.json"
              configure_pi

              pi --version > version.log 2>&1
              grep -Fx '${piPackage.version}' version.log
              node --input-type=module <<'JS'
              import assert from 'node:assert/strict';
              import { openaiCodexProvider } from '${piPackage}/lib/pi/node_modules/@earendil-works/pi-ai/dist/providers/openai-codex.js';
              import { loadThemeFromPath, setThemeJsonValidator } from '${piPackage}/lib/pi/node_modules/@earendil-works/pi-coding-agent/dist/modes/interactive/theme/theme.js';
              import { validateThemeJson } from '${piPackage}/lib/pi/node_modules/@earendil-works/pi-coding-agent/dist/modes/interactive/theme/theme-schema.js';
              setThemeJsonValidator(validateThemeJson);
              const theme = loadThemeFromPath('${piTheme}');
              assert.equal(theme.name, 'tokyonight');
              assert.equal(theme.appearance, 'dark');
              const provider = openaiCodexProvider();
              assert.ok(provider.getAllModels().length > 0);
              assert.equal(provider.auth.oauth.isSubscription, true);
              assert.equal(typeof provider.auth.oauth.login, 'function');
              assert.equal(typeof provider.auth.oauth.refresh, 'function');
              JS
              touch "$out"
            '';
      };
    };
}
