# Android APK Build Progress

## Overview

Building 14 Android applications using Nix with gradle2nix v2 for reproducible APKs.

## Build Status

| App | Status | Notes |
|-----|--------|-------|
| aegis | ✅ Source | 6.3MB unsigned APK (gradle2nix) |
| antennapod | ✅ Source | 18.6MB unsigned APK (gradle2nix) |
| bitwarden | ✅ Prebuilt | 88.7MB F-Droid APK |
| comaps | ✅ Prebuilt | 56.3MB APK |
| fossify-calendar | ✅ Source | 8.7MB unsigned APK (gradle2nix) |
| fossify-contacts | ✅ Source | 8.5MB unsigned APK (gradle2nix) |
| fossify-files | ✅ Source | 9.9MB unsigned APK (gradle2nix) |
| fossify-gallery | ✅ Source | 38.6MB unsigned APK (gradle2nix) |
| futo-keyboard | ✅ Source | 161MB unsigned APK (gradle2nix) |
| ironfox | ✅ Prebuilt | 133.8MB APK |
| logseq | ✅ Prebuilt | 34.5MB APK |
| molly | ✅ Source | 110MB FOSS debug APK (gradle2nix) |
| syncthing-fork | ✅ Source | 66MB universal APK (Go + gradle2nix) |
| tailscale | ✅ Source | 40MB debug APK (Go + gradle2nix) |

**Legend**: ✅ Source = Built from source | ✅ Prebuilt = Official release APK

## Summary

**All 14/14 apps working (100%)**

| Build Type | Count | Apps |
|------------|-------|------|
| From Source | 10 | aegis, antennapod, fossify-*, futo-keyboard, molly, syncthing-fork, tailscale |
| Prebuilt APK | 4 | bitwarden, comaps, ironfox, logseq |

---

## Apps Built From Source

### Phase 1: Simple Gradle Apps

#### aegis ✅
- **Version**: 3.4.1
- **Status**: ✅ Success
- **gradle.lock**: ✅ Generated (228KB)
- **Build time**: ~50 seconds
- **Output**: `/nix/store/.../aegis-3.4.1/aegis-3.4.1.apk`
- **Size**: 6.3MB unsigned APK

**Key fixes required:**
1. Patched git calls in build.gradle (replaced with static values)
2. Used system protoc instead of downloading via Maven
3. Patched AAPT2 native binary using autoPatchelfHook override
4. Added missing `com.google:google:5` parent POM to gradle.lock
5. Added `com.google.protobuf:protoc:3.25.1` to gradle.lock

#### fossify-calendar ✅
- **Version**: 1.8.1
- **Status**: ✅ Success
- **gradle.lock**: ✅ Generated
- **Build command**: `assembleFossRelease`
- **Size**: 8.7MB unsigned APK

**Key fixes required:**
1. Patched AAPT2 native binary (version 8.11.1-12782657)

#### fossify-contacts ✅
- **Version**: 1.4.0
- **Status**: ✅ Success
- **gradle.lock**: ✅ Generated
- **Build command**: `assembleFossRelease`
- **Size**: 8.5MB unsigned APK

**Key fixes required:**
1. Patched AAPT2 native binary (version 8.11.1-12782657)

#### fossify-files ✅
- **Version**: 1.4.0
- **Status**: ✅ Success
- **gradle.lock**: ✅ Regenerated
- **Build command**: `assembleFossRelease`
- **Size**: 9.9MB unsigned APK

**Key fixes required:**
1. Patched AAPT2 native binary (version 8.11.1-12782657)
2. Fixed installPhase APK filename pattern (`file-manager-*` not `file_manager-*`)

#### fossify-gallery ✅
- **Version**: 1.9.1
- **Status**: ✅ Success
- **gradle.lock**: ✅ Regenerated
- **Build command**: `assembleFossRelease`
- **Size**: 38.6MB unsigned APK

**Key fixes required:**
1. Patched AAPT2 native binary (version 8.11.1-12782657)
2. Regenerated gradle.lock to include all transitive dependencies

#### futo-keyboard ✅
- **Version**: 0.1.26.2
- **Status**: ✅ Success
- **gradle.lock**: ✅ Generated (241KB)
- **Build command**: `assembleStableRelease`
- **Size**: 161MB unsigned APK (includes voice models)

**Key fixes required:**
1. Patched AAPT2 native binary (version 8.10.1-12782657)
2. Added python3 to nativeBuildInputs for locale update script
3. Fixed installPhase APK path (build/outputs vs java/build)

#### antennapod ✅
- **Version**: 3.9.0
- **Status**: ✅ Success
- **gradle.lock**: ✅ Generated (244KB)
- **Build command**: `assembleFreeDebug`
- **Size**: 18.6MB unsigned APK

**Key fixes required:**
1. Patched AAPT2 native binary (version 8.6.0-11315950)
2. Used FreeDebug variant to avoid signing validation

---

### Phase 2: Apps Requiring Native Builds

#### molly ✅
- **Version**: 7.66.5-1
- **Status**: ✅ Success
- **gradle.lock**: ✅ Generated (435KB)
- **Build command**: `assembleProdFossWebsiteDebug`
- **Size**: 110MB FOSS debug APK
- **NDK Version**: 28.0.13004108 ✅ (added to flake.nix)
- **Gradle**: 8.11.1 (upgraded wrapper to 8.14.3)

**Key fixes required:**
1. Patched AAPT2 native binary (version 8.10.1-12782657)
2. Removed gradle/verification-metadata.xml (we use lockfile for reproducibility)
3. Upgraded gradle wrapper to 8.14.3 to match Nix builder
4. Configured Gradle to use current JDK instead of auto-detecting toolchain

#### syncthing-fork ✅
- **Version**: 2.0.12.1
- **Status**: ✅ Success - Full build with native libraries
- **gradle.lock**: ✅ Generated (274KB)
- **Build command**: `assembleRelease -x :syncthing:buildNative`
- **Output sizes**:
  - arm64-v8a: 31MB release APK
  - armeabi-v7a: 31MB release APK
  - x86: 32MB release APK
  - x86_64: 32MB release APK
  - universal: 66MB release APK (all architectures)
- **NDK Version**: 29.0.14206865 ✅
- **Java**: 21
- **Go**: 1.25.4 (from nixpkgs)

**Two-stage build:**
1. `syncthing-native` - Builds `libsyncthingnative.so` for all 4 Android architectures using `buildGoModule`
2. `syncthing-fork` - Builds Android APK with pre-built native libs using `buildGradlePackage`

**Key fixes applied:**
1. Patched AAPT2 native binary (version 8.13.1-13719691)
2. Created `syncthing-native.nix` using `buildGoModule` with vendorHash
3. Cross-compile syncthing using NDK toolchain via `build.go -goos android`
4. Fetch source from GitHub with `fetchSubmodules = true`
5. Patched git version calls in syncthing/build.gradle.kts
6. Set IS_COPILOT=true to skip native build dependency check

#### tailscale ✅
- **Version**: 1.82.0
- **Status**: ✅ Success
- **gradle.lock**: ✅ Generated (234KB)
- **Build command**: `assembleDebug`
- **Size**: 40MB debug APK
- **NDK Version**: 23.1.7779620
- **Go Version**: 1.25.5 (custom built from source)
- **Java**: 17

**Two-stage build:**
1. `tailscale-native` - Builds `libtailscale.aar` using gomobile bind (fixed-output derivation)
2. `tailscale` - Builds Android APK with pre-built AAR using `buildGradlePackage`

**Key fixes applied:**
1. Built Go 1.25.5 from source (required by go.mod)
2. Set `TOOLCHAIN_DIR` to use stock Go instead of Tailscale's patched version
   - Tailscale's patched Go includes `runtime.TailscaleCurrentP` which doesn't exist in stock Go
   - Setting `TOOLCHAIN_DIR` makes build-tags.sh return `not_tailscale_go` instead of `tailscale_go`
3. Added JDK to native build (gomobile requires javac for AAR packaging)
4. Fixed-output derivation for gomobile bind (requires network access)
5. Patched AAPT2 native binary (version 8.6.1-11315950)

---

## Prebuilt APKs

### bitwarden ✅
- **Version**: 2025.11.1
- **Status**: ✅ Prebuilt (F-Droid variant)
- **Size**: 88.7MB
- **Source**: Official GitHub releases

**Why prebuilt:**
- Requires private SDK (`com.bitwarden:sdk-android`) from GitHub Packages
- SDK is built from `bitwarden/sdk-internal` using Rust + UniFFI
- Would require Rust cross-compilation to 4 Android targets
- Official F-Droid variant available without proprietary dependencies

### comaps ✅
- **Version**: 2025.11.25-4
- **Status**: ✅ Prebuilt
- **Size**: 56.3MB
- **Source**: Official Codeberg releases

**Why prebuilt:**
- Complex CMake build with 21+ git submodules
- Boost library alone is ~800MB
- Requires configure.sh to generate data files (symbols, drules)
- CMake cross-compilation for Android NDK
- Official releases available from Codeberg

### ironfox ✅
- **Version**: 145.0.2
- **Status**: ✅ Prebuilt
- **Size**: 133.8MB
- **Source**: Official GitLab releases

**Why prebuilt:**
- Full Mozilla build system required (mach, Rust, LLVM, etc.)
- Would take 10+ days to package for Nix
- Build time: several hours
- Official signed releases available

### logseq ✅
- **Version**: 0.10.15
- **Status**: ✅ Prebuilt
- **Size**: 34.5MB
- **Source**: Official GitHub releases

**Why prebuilt:**
- Multi-stage build: ClojureScript + Capacitor + Gradle
- 200+ npm packages, 30+ Clojure deps
- shadow-cljs compilation with offline mode challenges
- Capacitor sync modifies source tree
- Official releases available from GitHub

---

## Lessons Learned

### AAPT2 Native Binary Patching

Android Gradle Plugin downloads AAPT2 as a JAR containing a native Linux binary. This binary needs patching for NixOS. Solution:

```nix
overrides = {
  "com.android.tools.build:aapt2:8.10.0-12782657" = {
    "aapt2-8.10.0-12782657-linux.jar" = src: stdenv.mkDerivation {
      name = src.name;
      nativeBuildInputs = [ openjdk17 autoPatchelfHook ];
      buildInputs = [ zlib stdenv.cc.cc.lib ];
      dontAutoPatchelf = true;
      phases = [ "buildPhase" "installPhase" ];
      buildPhase = ''
        cp ${src} aapt2.jar
        jar xf aapt2.jar aapt2
        chmod +x aapt2
        autoPatchelf aapt2
        jar uf aapt2.jar aapt2
      '';
      installPhase = "cp aapt2.jar $out";
    };
  };
};
```

### System Protoc for Protobuf Builds

When apps use the protobuf-gradle-plugin with `artifact = '...:protoc:...'`, the downloaded binary won't work in Nix sandbox. Replace with system protoc:

```groovy
// In postPatch
substituteInPlace app/build.gradle \
  --replace "artifact = 'com.google.protobuf:protoc:3.25.1'" \
            "path = '${protobuf}/bin/protoc'"
```

### Missing Parent POMs

gradle2nix v2 may not capture all transitive parent POMs. Check build errors for missing POMs and add them manually to gradle.lock.

### Regenerating gradle.lock

When builds fail with missing dependencies, regenerate gradle.lock using the FHS shell:
```bash
# For Java 17 apps
nix run .#fhs-shell -- -c "cd app-name/src && gradle2nix -t assembleRelease && cp gradle.lock ../"

# For Java 21 apps (e.g., syncthing-fork)
nix run .#fhs-shell-21 -- -c "cd app-name/src && IS_COPILOT=true gradle2nix -t assembleDebug && cp gradle.lock ../"
```

### NDK Configuration

Several apps require specific NDK versions. To enable NDK builds, the flake.nix needs to be updated with:
```nix
androidComposition = pkgs.androidenv.composeAndroidPackages {
  # ... existing config ...
  includeNDK = true;
  ndkVersions = [ "28.2.13676358" "26.1.10909125" ]; # Add required versions
};
```

### Java Version Requirements

Different apps require different Java versions:
- **Java 17**: aegis, fossify-*, antennapod, futo-keyboard, molly, tailscale
- **Java 21**: syncthing-fork (due to Kotlin 2.x / Gradle 8.13+ requirements)

The flake.nix provides two FHS environments:
- `fhs-shell` - Java 17 (default)
- `fhs-shell-21` - Java 21 + Go for native builds

---

## Future Work: Building Complex Apps From Source

For those who want to build the prebuilt apps from source, here are implementation notes:

### bitwarden (3-5 days effort)
1. Build Rust SDK from `bitwarden/sdk-internal`
2. Cross-compile `libbitwarden_uniffi.so` for 4 Android targets
3. Generate Kotlin bindings with UniFFI
4. Package as AAR
5. Build Android APK with gradle2nix

### comaps (2-3 days effort)
1. Fetch source with all 21+ submodules recursively
2. Bootstrap boost library
3. Run configure.sh for data generation
4. CMake cross-compile for Android NDK
5. Build APK with gradle2nix

### logseq (2-4 days effort)
1. Set up Node.js 22.20+ with yarn
2. Install npm deps with yarn2nix
3. Install Clojure deps with clj-nix
4. Compile ClojureScript with shadow-cljs (offline mode)
5. Capacitor sync to Android
6. Build APK with gradle2nix

### ironfox (10+ days effort - not recommended)
1. Package Mozilla's mach build system for Nix
2. Set up Rust with Android targets
3. Configure Clang/LLVM toolchain
4. Fetch and patch Firefox source
5. Build with mach (several hours)
