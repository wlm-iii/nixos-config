{
  flake.modules.homeManager.localsend =
    { lib, pkgs, ... }:
    {
      xdg.desktopEntries.LocalSend = {
        name = "LocalSend";
        icon = "localsend";
        exec = "${pkgs.coreutils}/bin/env LD_LIBRARY_PATH=${
          lib.makeLibraryPath [ pkgs.zlib ]
        } /run/current-system/sw/bin/localsend_app %U";
      };
    };
}
