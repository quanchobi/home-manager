# niri-computer-use (github.com/ayagmar/niri-computer-use): the CLI, its MCP
# server and the skill that drives it for omp and Claude Code, and the policy
# file. Agents get a background desktop, a nested niri on a workspace of its own,
# so they never touch the live desktop.
#
# niri's config (not managed here) must end with `include "niri-computer-use.kdl"`
# and should bind the stop key to ~/.nix-profile/bin/niri-computer-use stop.
{
  pkgs,
  lib,
  inputs,
  ...
}:
let
  unwrapped = inputs.niri-computer-use.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # The server takes grim from PATH, and Ubuntu's grim is built without the JPEG
  # support screenshots need, so Nix's goes first.
  ncu = pkgs.symlinkJoin {
    name = "niri-computer-use";
    paths = [ unwrapped ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = "wrapProgram $out/bin/niri-computer-use --prefix PATH : ${lib.getBin pkgs.grim}/bin";
    inherit (unwrapped) meta;
  };

  server = {
    type = "stdio";
    command = lib.getExe ncu;
    args = [ "serve" ];
  };

  skill = "${ncu}/share/niri-computer-use/skills/niri-computer-use";
in
{
  # `status`, `stop`, `resume` and `recover` for the user and the stop key.
  home.packages = [ ncu ];

  home.file.".omp/agent/skills/niri-computer-use".source = skill;
  home.file.".claude/skills/niri-computer-use".source = skill;

  # Read once per server start: restart the omp session after a switch.
  xdg.configFile."niri-computer-use/policy.toml".source =
    (pkgs.formats.toml { }).generate "niri-computer-use-policy.toml"
      {
        unrestricted = true;
        # The host bus: snap apps (Blender) exit at once on a private one, since
        # snapd cannot create their systemd scope there.
        background = {
          bus = "host";
          width = 1600;
          height = 1000;
        };

        # Apps agents start in the background desktop with `launch`. app_id is
        # what `launch` waits for; a wrong one still starts the app but reports
        # `observed: none`.
        preset = [
          {
            # Qt's setDesktopFileName in src/lichii/main.cpp sets the app_id.
            name = "lichii";
            argv = [ "/home/anderson/.local/bin/lichii-linux-x86_64.AppImage" ];
            app_id = "io.github.zortos293.lichii";
          }
          {
            name = "blender";
            argv = [ "/snap/bin/blender" ];
            app_id = "blender";
          }
          {
            # The policy allows `flatpak run` of an app, but not `--command`.
            name = "orca-slicer";
            argv = [
              "/usr/bin/flatpak"
              "run"
              "com.orcaslicer.OrcaSlicer"
            ];
            app_id = "com.orcaslicer.OrcaSlicer";
          }
        ];
      };

  omp.mcpServers.niri-computer-use = server;

  # Claude Code keeps user-scope MCP servers in ~/.claude.json, which it rewrites
  # itself, so the server is merged in by name. Restart Claude Code after a switch.
  home.activation.claudeNiriComputerUse = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    claude="$HOME/.claude.json"
    tmp=$(mktemp)
    if { [ -s "$claude" ] && cat "$claude" || echo '{}'; } \
      | ${lib.getExe pkgs.jq} --argjson server ${lib.escapeShellArg (builtins.toJSON server)} \
        '.mcpServers["niri-computer-use"] = $server' > "$tmp"; then
      run cp "$tmp" "$claude"
    fi
    rm -f "$tmp"
  '';
}
