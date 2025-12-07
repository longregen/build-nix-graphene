# Build libtailscale.aar for Android using gomobile bind
#
# This builds the Go backend as an Android AAR library that the Kotlin app imports.
# Uses gomobile from golang.org/x/mobile to create Java bindings for Go code.
#
# NOTE: This uses a fixed-output derivation because gomobile bind requires
# network access for `go mod tidy` in its temp directories.
#
{ lib, pkgs, go_1_25_5, androidSdk, git, fetchFromGitHub, stdenv, cacert, openjdk17 }:

let
  # NDK version required by tailscale (from Makefile)
  ndkVersion = "23.1.7779620";

  # Path to NDK
  ndkHome = "${androidSdk}/libexec/android-sdk/ndk/${ndkVersion}";

  # Go 1.25.5 required by tailscale
  go = go_1_25_5;

  # Tailscale version - matches git describe output from src
  version = "1.82.0-t6676b1261-gf9c063919-73-g207d15a";
  # Commit hash from the src submodule
  rev = "207d15a909601fc7de657f15f6f0e16147a53bc1";

  src = fetchFromGitHub {
    owner = "tailscale";
    repo = "tailscale-android";
    inherit rev;
    hash = "sha256-ih0KFFeOL9XTRfW29ChR/xuy8ZTwc5GWKlM0GJhallM=";
    fetchSubmodules = false;
  };

in stdenv.mkDerivation {
  pname = "libtailscale";
  inherit version src;

  # Fixed-output derivation - allows network access
  outputHashMode = "recursive";
  outputHashAlgo = "sha256";
  outputHash = "sha256-KdYwpLoju7prVpurDe+lveQh40D0R63MTronf2T0Xyg=";

  nativeBuildInputs = [ go git pkgs.bash cacert openjdk17 ];

  # gomobile requires ANDROID_HOME and ANDROID_NDK_HOME
  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_NDK_HOME = ndkHome;

  # For network access in FOD
  SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";

  # Fix shebangs in build scripts
  postPatch = ''
    patchShebangs build-tags.sh version-ldflags.sh tool/go || true
  '';

  buildPhase = ''
    runHook preBuild

    export HOME=$TMPDIR
    export GOFLAGS="-buildvcs=false"
    export CGO_ENABLED=1
    export GOPROXY="https://proxy.golang.org,direct"
    export GOROOT="${go}/share/go"
    export GOPATH=$TMPDIR/go
    export PATH="${go}/bin:$PATH"

    # GOBIN for gomobile/gobind tools
    export GOBIN=$TMPDIR/gobin
    mkdir -p $GOBIN
    export PATH="$GOBIN:$PATH"

    # Use stock Go toolchain, not Tailscale's patched version
    # This makes build-tags.sh return "not_tailscale_go" instead of "tailscale_go"
    # The tailscale_go tag requires runtime.TailscaleCurrentP which is only in Tailscale's patched Go
    export TOOLCHAIN_DIR="${go}"

    # Install gomobile and gobind
    echo "Installing gomobile..."
    go install golang.org/x/mobile/cmd/gomobile@latest
    go install golang.org/x/mobile/cmd/gobind@latest

    # Initialize gomobile
    echo "Initializing gomobile..."
    gomobile init

    # Generate tailscale.version file (required by build)
    echo 'VERSION_SHORT="1.82.0"' > tailscale.version
    echo 'VERSION_LONG="${version}"' >> tailscale.version
    echo 'VERSION_GIT_HASH="nix-build"' >> tailscale.version
    echo 'EXTRA=""' >> tailscale.version

    # Build AAR using gomobile bind
    echo "Building libtailscale.aar..."
    mkdir -p $out

    # Get build tags
    BUILD_TAGS=""
    if [ -f build-tags.sh ]; then
      chmod +x build-tags.sh
      BUILD_TAGS=$(bash build-tags.sh 2>/dev/null || echo "")
    fi

    # Get version ldflags (join multiple lines into single space-separated string)
    VERSION_LDFLAGS=""
    if [ -f version-ldflags.sh ]; then
      chmod +x version-ldflags.sh
      # Capture output and replace newlines with spaces
      VERSION_LDFLAGS=$(bash version-ldflags.sh 2>/dev/null | tr '\n' ' ' || echo "")
    fi

    echo "Build tags: $BUILD_TAGS"
    echo "Version ldflags: $VERSION_LDFLAGS"

    # Construct full ldflags string
    # Note: omit -linkmode=external as it may cause issues with CGO cross-compilation
    LDFLAGS="$VERSION_LDFLAGS"
    echo "Full ldflags: $LDFLAGS"

    # Run gomobile bind with full debug output
    # Limit to arm64-v8a only (skip x86 which has build issues)
    # Use -work to preserve the work directory on failure

    # Set NDK toolchain paths explicitly
    TOOLCHAIN="${ndkHome}/toolchains/llvm/prebuilt/linux-x86_64"
    export PATH="$TOOLCHAIN/bin:$PATH"

    # Debug: show environment
    echo "=== Environment ==="
    echo "ANDROID_HOME=$ANDROID_HOME"
    echo "ANDROID_NDK_HOME=$ANDROID_NDK_HOME"
    echo "CC path check:"
    ls -la "$TOOLCHAIN/bin/aarch64-linux-android26-clang" 2>&1 || echo "Compiler not found at expected path"

    set -x
    gomobile bind \
      -v \
      -x \
      -work \
      -target android/arm64 \
      -androidapi 26 \
      -tags "$BUILD_TAGS" \
      -ldflags "$LDFLAGS" \
      -o $out/libtailscale.aar \
      ./libtailscale 2>&1 || {
        echo "gomobile bind failed"
        echo "=== Looking for errors ==="
        # Show any work directory contents
        echo "=== Work directory ==="
        find /build -name "gomobile-work-*" -type d -exec ls -laR {} \; 2>/dev/null | head -200 || true
        exit 1
      }
    set +x

    echo "Built libtailscale.aar"
    ls -la $out/

    runHook postBuild
  '';

  # Skip install phase - output is already in $out
  dontInstall = true;

  meta = with lib; {
    description = "Tailscale Android native library (libtailscale.aar)";
    homepage = "https://tailscale.com";
    license = licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
