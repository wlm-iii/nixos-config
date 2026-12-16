{
  flake.modules.homeManager.neovim =
    {
      pkgs,
      ...
    }:
    {
      programs.neovim.plugins = with pkgs.vimPlugins; [
        # Appearance
        gruvbox-nvim
        lualine-nvim
        nvim-web-devicons
        bufferline-nvim

        # Editing
        mini-nvim
        oil-nvim
        which-key-nvim
        todo-comments-nvim

        # Completion, formatting and LSP
        blink-cmp
        conform-nvim
        nvim-lspconfig

        # Git
        gitsigns-nvim

        # Telescope
        plenary-nvim
        telescope-nvim
        telescope-fzf-native-nvim

        # Typst
        typst-preview-nvim

        # Treesitter
        (nvim-treesitter.withPlugins (p: [
          p.lua
          p.vim
          p.vimdoc
          p.markdown
          p.markdown_inline
          p.c
          p.cpp
          p.python
          p.bash
          p.json
          p.toml
          p.nix
          p.nasm
          p.typst
          p.rust
        ]))
      ];
    };
}
