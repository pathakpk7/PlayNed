"""Platform-wide Centralized Update & Release Center API endpoints."""

from fastapi import APIRouter, Query
from backend.app.platform.update_service import check_for_updates, load_release_manifest

router = APIRouter(prefix="/updates", tags=["Platform Updates"])


@router.get("/manifest")
def get_release_manifest():
    """Returns the official PlayNed release manifest and changelog history."""
    return load_release_manifest()


@router.get("/check")
def check_platform_update(
    current_version: str = Query(default="1.5.0"),
    platform: str = Query(default="web"),
):
    """Compares client SemVer against the latest official release and returns update metadata."""
    return check_for_updates(current_version=current_version, platform=platform)
