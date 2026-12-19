# opencode (github.com/anomalyco/opencode), built from the upstream flake and
# configured through home-manager's programs.opencode: `settings` becomes
# ~/.config/opencode/opencode.json, `tui` tui.json; agents, commands, skills,
# themes and tools have options of their own.
{ pkgs, inputs, ... }:
{
  programs.opencode = {
    enable = true;
    package = inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.default;
    # Updates come from `nix flake update`; the store copy cannot replace itself.
    settings.autoupdate = false;
  };
}
