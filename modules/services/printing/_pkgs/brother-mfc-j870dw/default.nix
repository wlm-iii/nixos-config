{ callPackage }:
callPackage ./cupswrapper.nix {
  lpr = callPackage ./lpr.nix { };
}
