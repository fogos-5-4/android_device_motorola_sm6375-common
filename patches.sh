#!/usr/bin/env bash
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# patches.sh — Apply required out-of-tree patches before building.
#
# Usage (run from the Android source root):
#   bash device/motorola/sm6375-common/patches.sh
#
# This script is idempotent: patches that have already been applied are
# detected via `git apply --check` and skipped safely, so it is safe to
# call multiple times without corrupting the target repository.

set -euo pipefail

DEVICE_TREE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_ROOT="$(cd "${DEVICE_TREE_DIR}/../../.." && pwd)"
PATCHES_DIR="${DEVICE_TREE_DIR}/patches"

# Colour helpers
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Colour

info()    { echo -e "${GREEN}[patches] INFO:${NC}  $*"; }
warn()    { echo -e "${YELLOW}[patches] WARN:${NC}  $*"; }
error()   { echo -e "${RED}[patches] ERROR:${NC} $*"; exit 1; }

apply_patch() {
    local repo_path="$1"
    local patch_file="$2"
    local abs_repo="${ANDROID_ROOT}/${repo_path}"

    if [[ ! -d "${abs_repo}" ]]; then
        error "Repository not found: ${abs_repo}"
    fi

    if [[ ! -f "${patch_file}" ]]; then
        error "Patch file not found: ${patch_file}"
    fi

    local patch_name
    patch_name="$(basename "${patch_file}")"

    # Check if already applied.
    if git -C "${abs_repo}" apply --check --reverse "${patch_file}" &>/dev/null; then
        warn "${patch_name} is already applied to ${repo_path} — skipping."
        return 0
    fi

    # Verify the patch applies cleanly before attempting.
    if ! git -C "${abs_repo}" apply --check "${patch_file}" &>/dev/null; then
        error "${patch_name} does not apply cleanly to ${repo_path}." \
              "The base commit may have changed. Please review the patch manually."
    fi

    git -C "${abs_repo}" am --keep-cr "${patch_file}"
    info "Applied: ${patch_name} → ${repo_path}"
}

# ---------------------------------------------------------------------------
# hardware/google/pixel — libperfmgr ADPF patches
# ---------------------------------------------------------------------------
# Required for ADPF hint session support.  Fixes a heap-use-after-free
# (ASan) caused by unsynchronised ADPF profile and callback storage access
# during concurrent session registration and event delivery.
# Base: lineage-23.2 @ 8d37122

info "Applying patches for hardware/google/pixel ..."
apply_patch \
    "hardware/google/pixel" \
    "${PATCHES_DIR}/hardware_google_pixel/0001-libperfmgr-synchronize-adpf-callbacks.patch"

info "All patches applied successfully."
