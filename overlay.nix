# You can use this file as a nixpkgs overlay. This is useful in the
# case where you don't want to add the whole NUR namespace to your
# configuration.

final: prev:
let
  packagesFor =
    pkgs:
    removeAttrs (import ./default.nix { inherit pkgs; }) [
      "lib"
      "overlays"
      "modules"
    ];
  packages = packagesFor prev;
in
packages
// {
  personal = packagesFor prev;
  fishPlugins = prev.fishPlugins.overrideScope (_: packages.fishPlugins.packages);
}
