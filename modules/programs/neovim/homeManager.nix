{
  inputs,
  ...
}:
{
  flake.modules.homeManager.neovim =
    {
      pkgs,
      ...
    }:
    {
      programs.neovim = {
        enable = true;
        defaultEditor = true;
        withPython3 = false;
        withRuby = false;
      };

      home.packages = with pkgs; [
        asm-lsp
        black
        clang-tools
        fd
        fzf
        gcc
        gnumake
        lua-language-server
        nasmfmt
        nil
        nixd
        nixfmt
        pyright
        ripgrep
        tinymist
        tree-sitter
        websocat
      ];

      xdg.configFile.nvim.source = inputs.nvim-config;

      programs.zsh.shellAliases = {
        nv = "nvim";
      };
    };
}
