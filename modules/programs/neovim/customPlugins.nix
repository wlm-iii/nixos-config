{ inputs, ... }:
{
  flake.modules.homeManager.neovim =
    { pkgs, ... }:
    {
      programs.neovim.plugins = [
        (pkgs.vimUtils.buildVimPlugin {
          pname = "deadcolumn.nvim";
          version = inputs.deadcolumn.shortRev;
          src = inputs.deadcolumn;
        })
      ];
    };
}
