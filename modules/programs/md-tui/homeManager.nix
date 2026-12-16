{
  flake.modules.homeManager.md-tui =
    {
      pkgs,
      ...
    }:
    {
      home.packages = with pkgs; [
        md-tui
      ];
    };
}
