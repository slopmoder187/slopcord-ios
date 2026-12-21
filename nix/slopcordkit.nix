{
  lib,
  swiftPackages,
}:

let
  inherit (swiftPackages) stdenv swift swiftpm;
in
stdenv.mkDerivation {
  pname = "slopcordkit";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ../SlopcordKit;
    fileset = lib.fileset.unions [
      ../SlopcordKit/Package.swift
      ../SlopcordKit/Sources
      ../SlopcordKit/Tests
    ];
  };

  nativeBuildInputs = [
    swift
    swiftpm
  ];

  SWT_SWIFT_ERROR_BACKTRACING_ENABLED = "0";
  doCheck = !stdenv.hostPlatform.isDarwin;

  postInstall = ''
    modules="$(swiftpmBinPath)/Modules"
    dest="$out/lib/swift/${stdenv.hostPlatform.swift.platform}"
    mkdir -p "$dest"
    cp -r "$modules/SlopcordKit.swiftmodule" "$dest/"
  '';

  meta = {
    description = "Pure-Swift client, Discord PKCE SSO, and SSE library for Slopcord";
    homepage = "https://woof.rip/slopwife/slopcord-ios";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
}
