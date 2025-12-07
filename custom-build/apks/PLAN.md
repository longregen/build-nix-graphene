# Android APK Building with Nix

## Goal

Build 14 Android applications from source using Nix, producing reproducible APKs that can be included in custom GrapheneOS builds via robotnix.

## Target Applications

| App | Repository | Version | Build System | Complexity |
|-----|------------|---------|--------------|------------|
| aegis | beemdevelopment/Aegis | v3.4.1 | Gradle 8.14.1 (Groovy) | Standard |
| antennapod | AntennaPod/AntennaPod | - | Gradle 8.13 (Groovy) | Standard |
| bitwarden | bitwarden/android | v2025.1.0 | Gradle 9.0.0 (Kotlin DSL) | Complex multi-module |
| comaps | comaps/comaps | v2025.10.16 | CMake | C++ with Android wrapper |
| fossify-calendar | FossifyOrg/Calendar | 1.3.0 | Gradle 8.13 (Kotlin DSL) | Standard |
| fossify-contacts | FossifyOrg/Contacts | 1.2.1 | Gradle 8.13 (Kotlin DSL) | Standard |
| fossify-files | FossifyOrg/File-Manager | 1.1.0 | Gradle 8.13 (Kotlin DSL) | Standard |
| fossify-gallery | FossifyOrg/Gallery | 1.3.0 | Gradle 8.13 (Kotlin DSL) | Standard |
| futo-keyboard | futo-org/android-keyboard | 0.1.23.2 | Gradle 8.14.3 (Groovy) | Standard |
| ironfox | ironfox-oss/IronFox | v145.0.2 | Mozilla build system | Very complex (Firefox patches) |
| logseq | logseq/logseq | 0.10.15 | Capacitor/ClojureScript | npm/yarn + Capacitor |
| molly | mollyim/mollyim-android | v7.66.5-1 | Gradle 8.11.1 (Kotlin DSL) | Complex (Signal fork) |
| syncthing-fork | researchxxl/syncthing-android | v2.0.12.1 | Gradle 8.13 (Kotlin DSL) | Standard |
| tailscale | tailscale/tailscale-android | 1.82.0 | Go + Gradle | Has own flake.nix |

## Approaches for Gradle-based Android Builds in Nix

### 1. gradle2nix v2 (Primary approach)

**Repository**: https://github.com/tadfisher/gradle2nix/tree/v2

**How it works**:
- Runs Gradle in online mode to resolve all dependencies
- Generates a `gradle.lock` file containing all artifact URLs and hashes
- Provides `buildGradlePackage` function for reproducible offline builds

**Usage**:
```bash
# Generate lockfile
gradle2nix -t assembleRelease -p /path/to/project

# In flake.nix
gradle2nix.builders.${system}.buildGradlePackage {
  pname = "my-app";
  version = "1.0";
  src = ./src;
  lockFile = ./gradle.lock;
  gradleBuildFlags = [ "assembleRelease" ];
}
```

**Pros**:
- Actively maintained (last commit Aug 2025)
- Generates comprehensive lockfiles
- Handles complex multi-module projects
- Native flake support

**Cons**:
- Requires network access during lockfile generation
- May need patches for Android build tools containing native binaries

**Key resources**:
- README: https://github.com/tadfisher/gradle2nix/blob/v2/README.org
- Discourse announcement: https://discourse.nixos.org/t/gradle2nix-v2-call-for-testers/46199

---

### 2. nixpkgs mitmCache (Alternative approach)

**Documentation**: https://github.com/NixOS/nixpkgs/blob/master/doc/languages-frameworks/gradle.section.md

**How it works**:
- Uses a MITM proxy to record HTTP requests during dependency resolution
- Stores artifacts in a `deps.json` lockfile
- Replays cached responses during sandboxed builds

**Usage**:
```nix
{ gradle, ... }:
stdenv.mkDerivation {
  pname = "my-app";
  nativeBuildInputs = [ gradle ];

  mitmCache = gradle.fetchDeps {
    pname = "my-app";
    data = ./deps.json;
  };

  gradleBuildTask = "assembleRelease";
}
```

**Update script**:
```bash
$(nix-build -A myApp.mitmCache.updateScript)
```

**Pros**:
- Built into nixpkgs (no external dependencies)
- Well-documented
- Works with any Gradle version

**Cons**:
- Newer, less battle-tested for Android
- May have issues with complex plugin configurations

**Key resources**:
- Nixpkgs Gradle docs: https://nixos.org/manual/nixpkgs/stable/#sec-language-gradle
- Discourse thread: https://discourse.nixos.org/t/how-to-record-mitm-cache-with-gradle/68135

---

### 3. robotnix gradle-env.nix (Legacy approach)

**Source**: Existing robotnix APK builds (e.g., `robotnix/apks/auditor/`)

**How it works**:
- Uses older gradle2nix to generate `gradle-env.json`
- Custom `gradle-env.nix` wrapper builds offline Maven repository
- Configures init.gradle to use offline repos

**Pros**:
- Proven to work for Android builds
- Already integrated with robotnix

**Cons**:
- Uses older gradle2nix (compatibility issues with Gradle 7+)
- Requires manual patches for newer Android Gradle Plugin versions
- Less maintained

---

### 4. nix-buildproxy (Experimental)

**Repository**: (referenced in discourse)
**Discourse**: https://discourse.nixos.org/t/nix-buildproxy-reproducible-http-https-responder-in-sandboxed-nix-builds/40081

**How it works**:
- General-purpose HTTP/HTTPS proxy for sandboxed builds
- Captures requests in capture phase, replays in build phase
- Uses mitmproxy under the hood

**Pros**:
- Works for any build system needing network access
- Handles redirects intelligently

**Cons**:
- More complex setup
- Not specifically designed for Gradle

---

## Non-Gradle Applications

### comaps (CMake)
- C++ codebase with Android folder containing Gradle wrapper
- Needs: Android NDK, CMake, custom build script
- Approach: Mix of CMake for native code + Gradle for APK packaging

### ironfox (Mozilla build system)
- Firefox fork with patches
- Extremely complex Mozilla build infrastructure
- Options:
  1. Use prebuilt APKs from releases (simpler)
  2. Full Mozilla build (requires mach, rust, clang, etc.)
- Reference: Mozilla's own Nix expressions

### logseq (Capacitor/ClojureScript)
- ClojureScript app wrapped with Capacitor for mobile
- Needs: Node.js, npm/yarn, Capacitor CLI, Gradle
- Build flow: ClojureScript → JavaScript → Capacitor → Android

### tailscale (Go + Gradle)
- Already has `flake.nix` in repository!
- Go backend + Android UI wrapper
- Can potentially reuse their existing Nix setup

---

## Implementation Order

**Phase 1: Simple Gradle apps (gradle2nix v2)**
1. aegis - Simple, well-structured
2. fossify-calendar - Kotlin DSL, good test case
3. fossify-contacts
4. fossify-files
5. fossify-gallery
6. futo-keyboard
7. antennapod

**Phase 2: Complex Gradle apps**
8. syncthing-fork - May need Go for backend
9. molly - Signal fork, complex dependencies
10. bitwarden - Multi-module, Gradle 9.0

**Phase 3: Alternative build systems**
11. tailscale - Leverage existing flake.nix
12. comaps - CMake + NDK
13. logseq - ClojureScript/Capacitor

**Phase 4: Very complex**
14. ironfox - Consider prebuilt APKs

---

## References

### Official Documentation
- Nixpkgs Gradle: https://nixos.org/manual/nixpkgs/stable/#sec-language-gradle
- Android in Nix: https://nixos.wiki/wiki/Android

### Tools
- gradle2nix v2: https://github.com/tadfisher/gradle2nix/tree/v2
- robotnix: https://github.com/nix-community/robotnix

### Community Discussions
- gradle2nix v2 announcement: https://discourse.nixos.org/t/gradle2nix-v2-call-for-testers/46199
- mitmCache for Gradle: https://discourse.nixos.org/t/how-to-record-mitm-cache-with-gradle/68135
- nix-buildproxy: https://discourse.nixos.org/t/nix-buildproxy-reproducible-http-https-responder-in-sandboxed-nix-builds/40081
- buildGradleApplication: https://discourse.nixos.org/t/buildgradleapplication-a-simpler-approach-to-packaging-gradle-projects/46012

### Example Builds
- robotnix Auditor: `robotnix/apks/auditor/`
- robotnix Seedvault: `robotnix/apks/seedvault_10/`
- nixpkgs signal-desktop (reference for complex builds)

---

## Progress Tracking

| App | gradle2nix v2 | mitmCache | Notes |
|-----|---------------|-----------|-------|
| aegis | ✅ | - | Build successful |
| antennapod | ✅ | - | Build successful |
| bitwarden | ✅ (prebuilt) | - | F-Droid APK (private SDK required for source) |
| comaps | ✅ (prebuilt) | - | Official release (CMake + 21 submodules) |
| fossify-calendar | ✅ | - | Build successful |
| fossify-contacts | ✅ | - | Build successful |
| fossify-files | ✅ | - | Build successful |
| fossify-gallery | ✅ | - | Build successful |
| futo-keyboard | ✅ | - | Build successful |
| ironfox | ✅ (prebuilt) | - | Official release (Mozilla build system) |
| logseq | ✅ (prebuilt) | - | Official release (ClojureScript/Capacitor) |
| molly | ✅ | - | Build successful |
| syncthing-fork | ✅ | - | Full build with native libs via buildGoModule |
| tailscale | ✅ | - | Full build with Go 1.25.5 + gomobile |

Legend: ✅ Success | ✅ (prebuilt) = Official APK used
