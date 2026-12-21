{
  description = "Slopcord for iOS — native SwiftUI client and SlopcordKit library with Discord SSO";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        slopcordkit = pkgs.callPackage ./nix/slopcordkit.nix { };
        default = slopcordkit;
      });

      checks = forAllSystems (pkgs: {
        slopcordkit = self.packages.${pkgs.stdenv.hostPlatform.system}.slopcordkit;

        # The iOS app bundle requires Xcode/iOS SDK on macOS. On Linux we syntax-check every
        # SwiftUI source file, enforce strict swift-format lint, validate Info.plist XML, and
        # run a secret scan.
        app = pkgs.swiftPackages.stdenv.mkDerivation {
          name = "slopcord-ios-app-check";
          src = ./.;
          nativeBuildInputs = [
            pkgs.swiftPackages.swift
            pkgs.swift-format
            pkgs.python3
          ];
          dontConfigure = true;
          buildPhase = ''
            find Slopcord SlopcordWatch -name '*.swift' -print0 | xargs -0 swiftc -parse
            swift-format lint --strict --recursive Slopcord SlopcordWatch SlopcordKit/Package.swift SlopcordKit/Sources SlopcordKit/Tests
            python3 -c 'import plistlib; d=plistlib.load(open("Config/Slopcord-Info.plist","rb")); assert d["CFBundleURLTypes"][0]["CFBundleURLSchemes"]==["slopcord"]'
            python3 -c 'import plistlib; d=plistlib.load(open("Config/SlopcordWatch-Info.plist","rb")); assert d["WKCompanionAppBundleIdentifier"]=="net.freifick.slopcord" and d["NSMicrophoneUsageDescription"]'
          '';
          installPhase = "touch $out";
        };

        secret-scan = pkgs.runCommand "slopcord-ios-secret-scan" { } ''
          set -eu
          if ${pkgs.gnugrep}/bin/grep -rnE '(BEGIN [A-Z ]+PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|coreroute)' ${./Slopcord} ${./SlopcordWatch} ${./SlopcordKit}; then
            echo "Potential secret found"
            exit 1
          fi
          touch "$out"
        '';
      });

      # Hydra CI (x86_64-linux; Swift is marked broken on aarch64-linux in nixpkgs).
      hydraJobs =
        let
          linux = [
            "x86_64-linux"
            "aarch64-linux"
          ];
          evaluates = drv: (builtins.tryEval drv.drvPath).success;
        in
        nixpkgs.lib.genAttrs (builtins.attrNames self.checks.x86_64-linux) (
          check:
          nixpkgs.lib.filterAttrs (_: evaluates) (
            nixpkgs.lib.genAttrs linux (system: self.checks.${system}.${check})
          )
        );

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell.override { inherit (pkgs.swiftPackages) stdenv; } {
          packages = [
            pkgs.swiftPackages.swift
            pkgs.swiftPackages.swiftpm
            pkgs.swift-format
          ];
          SWT_SWIFT_ERROR_BACKTRACING_ENABLED = "0";
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
