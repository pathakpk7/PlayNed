"""Tests for PlayNed Centralized Update Manager & Release Center endpoints."""

import os

os.environ["DATABASE_URL"] = "sqlite:///./scratch/test_updates_bootstrap.db"

from fastapi.testclient import TestClient
from backend.app.main import app
from backend.app.platform.update_service import compare_semver, parse_semver

client = TestClient(app)


def test_semver_comparison():
    assert parse_semver("v1.5.0") == (1, 5, 0)
    assert compare_semver("1.4.3", "1.5.0") == -1
    assert compare_semver("1.5.0", "1.5.0") == 0
    assert compare_semver("2.0.0", "1.5.0") == 1


def test_update_manifest_and_check():
    manifest_res = client.get("/api/v1/updates/manifest")
    assert manifest_res.status_code == 200
    manifest = manifest_res.json()
    assert manifest["latest_version"] == "1.5.0"
    assert len(manifest["releases"]) >= 2

    older = client.get("/api/v1/updates/check?current_version=1.4.3&platform=web").json()
    assert older["update_available"] is True
    assert older["is_compatible"] is True
    assert older["latest_version"] == "1.5.0"

    same = client.get("/api/v1/updates/check?current_version=1.5.0&platform=pwa").json()
    assert same["update_available"] is False
    assert same["is_mandatory"] is False

    ancient = client.get("/api/v1/updates/check?current_version=1.0.0&platform=android").json()
    assert ancient["update_available"] is True
    assert ancient["is_compatible"] is False
    assert ancient["is_mandatory"] is True
