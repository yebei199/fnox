{
  lib,
  stdenv,
  fetchurl,
  patchelf,
  udev,
}:
let
  release = lib.importJSON ./release.json;
  # patchelf 0.19.3 aborts on this binary when it sets the rpath (rewriteSectionsExecutable: curOff == neededSpace).
  patchelf_0_15 = patchelf.overrideAttrs {
    version = "0.15.2";
    src = fetchurl {
      url = "https://github.com/NixOS/patchelf/releases/download/0.15.2/patchelf-0.15.2.tar.bz2";
      hash = "sha256-F3RfVkFZyOIo/EEtplogSLhGxLa0Igt3y/IkFuAvLXw=";
    };
  };
in
stdenv.mkDerivation {
  pname = "fnox";
  inherit (release) version;

  src = fetchurl {
    url = "https://github.com/jdx/fnox/releases/download/v${release.version}/fnox-x86_64-unknown-linux-gnu.tar.gz";
    inherit (release) hash;
  };
  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 fnox $out/bin/fnox
    runHook postInstall
  '';

  postFixup = ''
    ${patchelf_0_15}/bin/patchelf \
      --set-interpreter ${stdenv.cc.bintools.dynamicLinker} \
      --set-rpath ${
        lib.makeLibraryPath [
          stdenv.cc.cc.lib
          udev
        ]
      } $out/bin/fnox
  '';

  # Running the binary catches a library the rpath misses.
  doInstallCheck = true;
  installCheckPhase = ''
    $out/bin/fnox --version | grep -F ${release.version}
  '';

  meta = {
    description = "fnox, packaged from the official Linux release";
    homepage = "https://github.com/jdx/fnox";
    changelog = "https://github.com/jdx/fnox/releases/tag/v${release.version}";
    license = lib.licenses.mit;
    mainProgram = "fnox";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
