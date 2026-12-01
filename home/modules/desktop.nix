{ pkgs, lib, ... }:
let
  vesktop =
    (pkgs.unstable.vesktop.override { electron_44 = pkgs.unstable.electron_45; }).overrideAttrs
      (
        final: prev: {
          version = "1.7.2";
          buildInputs =
            prev.buildInputs
            ++ (with pkgs; [
              libx11
              libxrandr
              libxtst
              libxt
            ]);
          src = pkgs.fetchFromGitHub {
            owner = "Vencord";
            repo = "Vesktop";
            rev = "v${final.version}";
            hash = "sha256-BvUcoCNUj+O5Qs3V2V4hvZJI6RwcxfmwmPFNYNQXX4U=";
          };
          pnpmDeps = prev.pnpmDeps.overrideAttrs {
            inherit (final) src version;
            outputHash = "sha256-5p6YlhwN8k/8sfJvdg+VllQhG1B1dmKyH8BP5elVjCA=";
          };
        }
      );
in
{
  home.packages = with pkgs; [
    spotify
    gimp
    zoom
    google-chrome
    (alias "chrome" "${google-chrome}/bin/google-chrome-stable")
    (appAlias "jellyfin" jellyfin-desktop { })
    pwvucontrol
    htop
    vial
    (appAlias "discord" vesktop {
      params = "--enable-features=WebRTCPipeWireCapturer --ozone-platform-hint=auto";
      copy = discord;
    })
  ];

  home.sessionPath = [ "$HOME/.cargo/bin" ];
}
