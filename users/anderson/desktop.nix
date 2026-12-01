# Desktop (yappy-yiqi) only: local llama.cpp models, CAD/ComfyUI MCP servers,
# and niri-computer-use for agents that drive GUI apps.
{
  config,
  pkgs,
  lib,
  ...
}:
let
  # From nixpkgs, so the servers don't depend on a hand-installed uv on PATH.
  uvx = lib.getExe' pkgs.uv "uvx";

  # Pinned: unpinned uvx runs whatever PyPI has at each omp start. The
  # solidcraft package downloads the solidcraft-cli of its own release from
  # GitHub on first run (checked against SHA256SUMS) into ~/.cache/solidcraft.
  solidcraftMcp = "solidcraft@0.53.0";
  blenderMcp = "mcp-for-blender@2.2.7";
in
{
  imports = [ ./niri-computer-use.nix ];

  omp.mcpServers = {
    solidcraft = {
      type = "stdio";
      command = uvx;
      args = [
        solidcraftMcp
        "mcp"
      ];
      timeout = 660000;
    };
    blender = {
      type = "stdio";
      command = uvx;
      args = [ blenderMcp ];
      timeout = 660000;
    };
    comfyui = {
      type = "stdio";
      command = "${config.home.homeDirectory}/.local/bin/comfyui-mcp";
      args = [
        "--comfyui-url"
        "http://127.0.0.1:8188"
      ];
      timeout = 660000;
    };
  };

  home.file = {
    ".omp/agent/models.yml".source = (pkgs.formats.yaml { }).generate "omp-models.yml" {
      providers."llama.cpp" = {
        baseUrl = "http://127.0.0.1:8080";
        api = "openai-responses";
        auth = "none";
        discovery.type = "llama.cpp";
        modelOverrides."qwen3.8-27b" = {
          name = "Qwen 3.8 27B Q4_K_P (local)";
          tokenizer = "qwen3";
          maxTokens = 32768;
        };
      };
    };
  };
}
