# Build Go 1.25.5 from source using system Go as bootstrap
{ lib, stdenv, fetchurl, go }:

stdenv.mkDerivation rec {
  pname = "go";
  version = "1.25.5";

  src = fetchurl {
    url = "https://go.dev/dl/go${version}.src.tar.gz";
    sha256 = "22a5fd0a91efcd28a1b0537106b9959b2804b61f59c3758b51e8e5429c1a954f";
  };

  nativeBuildInputs = [ go ];

  # Don't add Go to propagated inputs - we just need it for bootstrap
  propagatedBuildInputs = [ ];

  # Go builds itself
  dontConfigure = true;
  dontFixup = true;

  buildPhase = ''
    runHook preBuild

    export HOME=$TMPDIR
    export GOROOT_BOOTSTRAP=${go}/share/go
    export GOCACHE=$TMPDIR/go-cache
    export GOROOT=$PWD

    cd src
    bash make.bash

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/go $out/bin
    cd ..

    cp -a bin pkg src lib misc api doc go.env $out/share/go/

    # Create bin symlinks
    ln -s $out/share/go/bin/go $out/bin/go
    ln -s $out/share/go/bin/gofmt $out/bin/gofmt

    runHook postInstall
  '';

  # These passthru attributes are required by buildGoModule
  passthru = {
    CGO_ENABLED = "1";
    GOOS = "linux";
    GOARCH = "amd64";
  };

  # Also expose as package attributes for compatibility with some tools
  GOOS = "linux";
  GOARCH = "amd64";
  CGO_ENABLED = "1";

  meta = with lib; {
    description = "Go programming language (built from source)";
    homepage = "https://go.dev";
    license = licenses.bsd3;
    platforms = platforms.unix;
  };
}
