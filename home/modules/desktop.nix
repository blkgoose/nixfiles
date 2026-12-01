{ pkgs, lib, ... }:
let
  vesktop = pkgs.unstable.vesktop.overrideAttrs (
    final: prev: {
      version = "1.7.2";
      src = pkgs.fetchFromGitHub {
        owner = "Vencord";
        repo = "Vesktop";
        rev = "v${final.version}";
        hash = lib.fakeHash;
      };
      pnpmDeps = prev.pnpmDeps.overrideAttrs { hash = lib.fakeHash; };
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
