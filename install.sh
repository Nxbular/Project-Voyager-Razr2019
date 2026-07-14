#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

# Project Root
PROJECT_ROOT="$(pwd)"
IMAGES_DIR="$PROJECT_ROOT/images"
BUILD_DIR="$PROJECT_ROOT/Voyager"

echo "================================================================="
echo "  LineageOS 23.2 GSI Build Script for Motorola Razr (Voyager)"
echo "================================================================="

# 1. User Preferences
echo ""
echo "Choose Build Variant:"
echo "1) Vanilla (No Google Apps)"
echo "2) GAPPS (With Google Apps)"
read -p "Selection [1/2]: " VARIANT_CHOICE

if [ "$VARIANT_CHOICE" == "2" ]; then
    VARIANT="bg"
else
    VARIANT="bv"
fi

echo ""
echo "Choose File System:"
echo "1) EROFS (Not Recommended might not work with Razr, Read-Only)"
echo "2) EXT4 (Recommended for Razr, Read-Write)"
read -p "Selection [1/2]: " FS_CHOICE

if [ "$FS_CHOICE" == "2" ]; then
    FS="N4"
else
    FS="NE"
fi

TARGET="lineage_arm64_${VARIANT}${FS}-bp4a-userdebug"
echo "Selected Target: $TARGET"

echo ""
echo "Choose Treble Manifest Source:"
echo "1) Remote (Clone Nxbular/treble_manifest from GitHub - default)"
echo "2) Local (Use manifest.xml from this project root)"
read -p "Selection [1/2]: " MANIFEST_CHOICE

if [ "$MANIFEST_CHOICE" == "2" ]; then
    MANIFEST_TYPE="local"
else
    MANIFEST_TYPE="remote"
fi

# 2. Environment Check
echo ""
echo "[*] Checking Java version..."
if ! command -v java &> /dev/null || [[ "$(java -version 2>&1 | grep -oP 'version "17\.')" == "" ]]; then
    echo "ERROR: Java 17 is required. Please install it and set it as default."
    exit 1
fi

if ! command -v repo &> /dev/null; then
    echo "ERROR: 'repo' tool not found. Please install the Android repo tool."
    exit 1
fi

# 3. Source Syncing
echo ""
echo "[*] Preparing build directory..."
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

echo ""
echo "Choose an action:"
echo "1) Full installation/sync (default)"
echo "2) Resume/Recover (Skip repo init and manifest clone)"
read -p "Selection [1/2]: " ACTION_CHOICE

if [ "$ACTION_CHOICE" != "2" ]; then
    echo "[*] Initializing LineageOS 23.2 repository..."
    repo init -u https://github.com/LineageOS/android.git -b lineage-23.2 --git-lfs

    if [ "$MANIFEST_TYPE" == "local" ]; then
        echo "[*] Using local manifest.xml..."
        rm -rf .repo/local_manifests
        mkdir -p .repo/local_manifests
        cp "$PROJECT_ROOT/manifest.xml" .repo/local_manifests/manifest.xml
    else
        echo "[*] Adding Treble Manifest..."
        if [ ! -d ".repo/local_manifests/.git" ]; then
            rm -rf .repo/local_manifests
            mkdir -p .repo/local_manifests
            git clone https://github.com/Nxbular/treble_manifest.git .repo/local_manifests -b A16
        else
            echo "[*] Treble Manifest already exists, updating..."
            git -C .repo/local_manifests pull
        fi
    fi
else
    echo "[*] Resuming... skipping repo init."
    if [ "$MANIFEST_TYPE" == "local" ]; then
        echo "[*] Updating local manifest.xml..."
        rm -rf .repo/local_manifests
        mkdir -p .repo/local_manifests
        cp "$PROJECT_ROOT/manifest.xml" .repo/local_manifests/manifest.xml
    else
        echo "[*] Skipping remote manifest clone/pull for Resume/Recover."
    fi
fi

echo "[*] Syncing source code (this may take a long time)..."
repo sync --force-sync --optimized-fetch --no-tags --no-clone-bundle --prune -j$(nproc --all)

# 4. Applying Project Patches
echo ""
echo "[*] Applying local patches from $PROJECT_ROOT/patches..."
# Ensure Voyager exists (it should be synced by the manifest)
if [ -d "Voyager" ]; then
    # Overwrite the synced patches with the local project patches
    rm -rf Voyager/patches
    cp -r "$PROJECT_ROOT/patches" Voyager/patches
    
    echo "[*] Executing apply-patches.sh..."
    bash Voyager/patches/apply-patches.sh .
else
    echo "ERROR: Voyager directory not found. Sync might have failed."
    exit 1
fi

# 5. Building the Image
echo ""
echo "[*] Configuring build environment..."
export USE_CCACHE=1
export CCACHE_COMPRESS=1
export CCACHE_MAXSIZE=50G

. build/envsetup.sh
ccache -M 50G -F 0

echo "[*] Setting target: $TARGET"
breakfast "$TARGET"

echo "[*] Starting build process (make systemimage)..."
make systemimage -j$(nproc --all)

# 6. Finalizing Output
echo ""
echo "[*] Collecting images..."
mkdir -p "$IMAGES_DIR"

# The GSI path is usually out/target/product/tdgsi_arm64_ab/system.img
SYSTEM_IMG="out/target/product/tdgsi_arm64_ab/system.img"

if [ -f "$SYSTEM_IMG" ]; then
    cp "$SYSTEM_IMG" "$IMAGES_DIR/LineageOS-23.2-Voyager-system.img"
    echo "================================================================="
    echo "SUCCESS: Image created at $IMAGES_DIR/LineageOS-23.2-Voyager-system.img"
    echo "================================================================="
else
    echo "ERROR: system.img not found at $SYSTEM_IMG"
    exit 1
fi
