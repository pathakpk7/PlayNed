"""Centralized PlayNed Update Manager backend service (SemVer + Release Manifest)."""

import json
import os
import re
from typing import Any, Dict, Tuple

MANIFEST_PATH = os.path.join(os.path.dirname(__file__), "releases.json")
_SEMVER_RE = re.compile(r"^v?(\d+)\.(\d+)\.(\d+)(?:[-+].*)?$")


def parse_semver(version_str: str) -> Tuple[int, int, int]:
    match = _SEMVER_RE.match((version_str or "").strip())
    if not match:
        return (0, 0, 0)
    return (int(match.group(1)), int(match.group(2)), int(match.group(3)))


def compare_semver(v1: str, v2: str) -> int:
    """Returns -1 if v1 < v2, 0 if equal, 1 if v1 > v2."""
    t1 = parse_semver(v1)
    t2 = parse_semver(v2)
    if t1 < t2:
        return -1
    if t1 > t2:
        return 1
    return 0


def load_release_manifest() -> Dict[str, Any]:
    with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
        return json.load(f)


def check_for_updates(current_version: str, platform: str = "web") -> Dict[str, Any]:
    manifest = load_release_manifest()
    latest = manifest.get("latest_version", "1.5.0")
    min_supported = manifest.get("min_supported_version", "1.4.0")
    current_clean = (current_version or "1.0.0").lstrip("vV").strip()

    update_available = compare_semver(current_clean, latest) < 0
    is_compatible = compare_semver(current_clean, min_supported) >= 0
    current_release = manifest.get("current_release", {})
    is_mandatory = bool(current_release.get("mandatory", False)) or (not is_compatible)

    plat_clean = (platform or "web").lower().strip()
    platforms_info = current_release.get("platforms", {})
    platform_delivery = platforms_info.get(plat_clean, platforms_info.get("web", {}))

    return {
        "installed_version": current_clean,
        "latest_version": latest,
        "min_supported_version": min_supported,
        "update_available": update_available,
        "is_mandatory": is_mandatory if update_available else False,
        "is_compatible": is_compatible,
        "platform": plat_clean,
        "platform_delivery": platform_delivery,
        "latest_release": current_release,
        "releases": manifest.get("releases", []),
    }
