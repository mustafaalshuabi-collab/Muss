#!/usr/bin/env python3
"""Validate MUSS version metadata and generate release manifest + notes.

Uses only the Python standard library so it runs on GitHub-hosted runners
without extra installation steps.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from datetime import date, datetime, timezone
from pathlib import Path
from typing import Any

SEMVER_RE = re.compile(r"^[0-9]+\.[0-9]+\.[0-9]+(?:[-+][0-9A-Za-z.-]+)?$")
DATE_RE = re.compile(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}$")
PACKAGE_ID = "com.muss.app"


def fail(message: str) -> None:
    print(f"::error::{message}", file=sys.stderr)
    raise SystemExit(1)


def read_pubspec_version(pubspec_path: Path) -> tuple[str, int]:
    if not pubspec_path.is_file():
        fail(f"pubspec not found: {pubspec_path}")
    match: re.Match[str] | None = None
    for line in pubspec_path.read_text(encoding="utf-8").splitlines():
        match = re.match(r"^version:\s*([^\s#]+)", line)
        if match:
            break
    if not match:
        fail("pubspec.yaml must contain a version: X.Y.Z+CODE entry")
    raw = match.group(1).strip().strip("\"'")
    parts = raw.split("+", 1)
    if len(parts) != 2:
        fail(f"pubspec version must include +versionCode: {raw}")
    version_name, version_code_text = parts
    if not SEMVER_RE.match(version_name):
        fail(f"invalid semantic versionName in pubspec: {version_name}")
    if not version_code_text.isdigit() or int(version_code_text) <= 0:
        fail(f"invalid versionCode in pubspec: {version_code_text}")
    return version_name, int(version_code_text)


def load_json(path: Path, label: str) -> Any:
    if not path.is_file():
        fail(f"{label} not found: {path}")
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as error:
        fail(f"{label} is not valid JSON ({path}): {error}")


def require_string(mapping: dict[str, Any], key: str, field: str) -> str:
    value = mapping.get(key)
    if not isinstance(value, str) or not value.strip():
        fail(f"{field}.{key} must be a non-empty string")
    return value.strip()


def require_string_list(mapping: dict[str, Any], key: str, field: str) -> list[str]:
    value = mapping.get(key, [])
    if not isinstance(value, list) or not all(
        isinstance(item, str) and item.strip() for item in value
    ):
        fail(f"{field}.{key} must be a list of non-empty strings")
    return [item.strip() for item in value]


def validate_localized_notes(value: Any, language: str) -> dict[str, Any]:
    field = f"releaseNotes.{language}"
    if not isinstance(value, dict):
        fail(f"{field} must be an object")
    return {
        "summary": require_string(value, "summary", field),
        "newFeatures": require_string_list(value, "newFeatures", field),
        "improvements": require_string_list(value, "improvements", field),
        "bugFixes": require_string_list(value, "bugFixes", field),
    }


def load_and_validate_notes(path: Path, version_name: str, version_code: int) -> dict[str, Any]:
    data = load_json(path, "release notes")
    if not isinstance(data, dict):
        fail("release notes must be a JSON object")
    if data.get("versionName") != version_name:
        fail(
            f"release notes versionName {data.get('versionName')!r} does not match pubspec {version_name!r}"
        )
    if data.get("versionCode") != version_code:
        fail(
            f"release notes versionCode {data.get('versionCode')!r} does not match pubspec {version_code}"
        )
    release_date = require_string(data, "releaseDate", "notes")
    if not DATE_RE.match(release_date):
        fail("notes.releaseDate must be YYYY-MM-DD")
    try:
        date.fromisoformat(release_date)
    except ValueError:
        fail("notes.releaseDate is not a valid calendar date")
    minimum = data.get("minimumSupportedVersionCode")
    if not isinstance(minimum, int) or isinstance(minimum, bool) or minimum < 0:
        fail("notes.minimumSupportedVersionCode must be a non-negative integer")
    if minimum > version_code:
        fail("minimumSupportedVersionCode cannot exceed versionCode")
    mandatory = data.get("mandatory")
    if not isinstance(mandatory, bool):
        fail("notes.mandatory must be a boolean")
    play_url = data.get("playStoreUrl", "")
    if not isinstance(play_url, str):
        fail("notes.playStoreUrl must be a string")
    play_url = play_url.strip()
    if play_url:
        if not play_url.startswith("https://play.google.com/store/apps/details?id="):
            fail("playStoreUrl must be an HTTPS play.google.com listing URL")
        if not play_url.endswith(PACKAGE_ID) and f"id={PACKAGE_ID}&" not in play_url:
            fail(f"playStoreUrl must point to {PACKAGE_ID}")
    notes = data.get("releaseNotes")
    if not isinstance(notes, dict):
        fail("notes.releaseNotes must be an object")
    return {
        "versionName": version_name,
        "versionCode": version_code,
        "releaseDate": release_date,
        "minimumSupportedVersionCode": minimum,
        "mandatory": mandatory,
        "playStoreUrl": play_url,
        "releaseNotes": {
            "en": validate_localized_notes(notes.get("en"), "en"),
            "ar": validate_localized_notes(notes.get("ar"), "ar"),
        },
    }


def check_previous_manifest(previous_path: Path, version_name: str, version_code: int) -> None:
    data = load_json(previous_path, "previous update manifest")
    if not isinstance(data, dict) or not isinstance(data.get("release"), dict):
        fail("previous update manifest is malformed")
    previous = data["release"]
    previous_code = previous.get("versionCode")
    previous_name = previous.get("versionName")
    if not isinstance(previous_code, int) or isinstance(previous_code, bool):
        fail("previous update manifest has invalid versionCode")
    if version_code <= previous_code:
        fail(
            f"versionCode must increase monotonically: new {version_code} is not greater than published {previous_code} ({previous_name!r})"
        )


def tag_matches(tag: str, version_name: str) -> bool:
    return tag == f"v{version_name}"


def cmd_inspect(args: argparse.Namespace) -> None:
    version_name, version_code = read_pubspec_version(Path(args.pubspec))
    if args.notes:
        load_and_validate_notes(Path(args.notes), version_name, version_code)
    lines = [
        f"version_name={version_name}",
        f"version_code={version_code}",
    ]
    for line in lines:
        print(line)
    if args.github_output:
        with open(args.github_output, "a", encoding="utf-8") as output:
            output.write("\n".join(lines) + "\n")


def cmd_validate_release(args: argparse.Namespace) -> None:
    version_name, version_code = read_pubspec_version(Path(args.pubspec))
    load_and_validate_notes(Path(args.notes), version_name, version_code)
    if args.tag:
        if not tag_matches(args.tag, version_name):
            fail(
                f"tag {args.tag!r} does not match pubspec version v{version_name}"
            )
    if args.previous:
        previous = Path(args.previous)
        if previous.is_file():
            check_previous_manifest(previous, version_name, version_code)
    print(
        f"Validated MUSS {version_name} ({version_code}); notes={args.notes}"
    )


def localized_markdown(title: str, notes: dict[str, Any]) -> list[str]:
    lines = [f"## {title}", "", notes["summary"], ""]
    for key, label in (
        ("newFeatures", "New Features"),
        ("improvements", "Improvements"),
        ("bugFixes", "Bug Fixes"),
    ):
        items = notes[key]
        if items:
            lines.append(f"### {label}")
            lines.append("")
            lines.extend(f"- {item}" for item in items)
            lines.append("")
    return lines


def build_manifest(
    notes: dict[str, Any], apk_path: Path, repo: str, release_tag: str, asset_name: str
) -> dict[str, Any]:
    if not apk_path.is_file() or apk_path.stat().st_size == 0:
        fail(f"APK missing or empty: {apk_path}")
    sha256 = hashlib.sha256(apk_path.read_bytes()).hexdigest()
    size_bytes = apk_path.stat().st_size
    apk_url = f"https://github.com/{repo}/releases/download/{release_tag}/{asset_name}"
    play_url = notes["playStoreUrl"]
    distribution = "both" if play_url else "direct"
    entry: dict[str, Any] = {
        "versionName": notes["versionName"],
        "versionCode": notes["versionCode"],
        "releaseDate": notes["releaseDate"],
        "minimumSupportedVersionCode": notes["minimumSupportedVersionCode"],
        "mandatory": notes["mandatory"],
        "distribution": distribution,
    }
    if play_url:
        entry["playStoreUrl"] = play_url
    entry["apk"] = {
        "url": apk_url,
        "sha256": sha256,
        "sizeBytes": size_bytes,
    }
    entry["releaseNotes"] = notes["releaseNotes"]
    return {
        "schemaVersion": 1,
        "generatedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "packageId": PACKAGE_ID,
        "release": entry,
    }


def cmd_generate(args: argparse.Namespace) -> None:
    version_name, version_code = read_pubspec_version(Path(args.pubspec))
    notes = load_and_validate_notes(Path(args.notes), version_name, version_code)
    if args.release_tag and not tag_matches(args.release_tag, version_name):
        fail(
            f"release tag {args.release_tag!r} does not match version v{version_name}"
        )
    release_tag = args.release_tag or f"v{version_name}"
    manifest = build_manifest(
        notes, Path(args.apk), args.repo, release_tag, args.asset_name
    )
    manifest_path = Path(args.manifest_out)
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    apk = manifest["release"]["apk"]
    lines = [
        f"# MUSS v{version_name}",
        "",
        f"- Release date: {notes['releaseDate']}",
        f"- Version code: {version_code}",
        f"- Minimum supported version code: {notes['minimumSupportedVersionCode']}",
        f"- Mandatory update: {'Yes' if notes['mandatory'] else 'No'}",
        f"- Distribution: {manifest['release']['distribution']}",
        "",
    ]
    lines.extend(localized_markdown("English", notes["releaseNotes"]["en"]))
    lines.extend(localized_markdown("العربية", notes["releaseNotes"]["ar"]))
    lines.extend(
        [
            "## Download",
            "",
            f"- APK: {apk['url']}",
            f"- SHA-256: `{apk['sha256']}`",
            f"- Size: {apk['sizeBytes']} bytes",
            f"- Update manifest: https://raw.githubusercontent.com/{args.repo}/updates/latest.json",
            "",
            "## Data & upgrades",
            "",
            "- Package id remains `com.muss.app`; install over the previous signed release without uninstalling.",
            "- Local SQLite data is upgraded incrementally and existing accounting records are preserved.",
            "- Android verifies the APK signature and asks for user confirmation before installing.",
            "",
        ]
    )
    notes_path = Path(args.notes_out)
    notes_path.parent.mkdir(parents=True, exist_ok=True)
    notes_path.write_text("\n".join(lines), encoding="utf-8")
    print(
        f"Generated {manifest_path} and {notes_path} for MUSS {version_name} ({version_code})"
    )


def cmd_check_previous(args: argparse.Namespace) -> None:
    check_previous_manifest(
        Path(args.manifest), args.version_name, args.version_code
    )
    print(
        f"Monotonic version check passed for {args.version_name} ({args.version_code})"
    )


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    inspect = sub.add_parser("inspect", help="Read pubspec version and validate notes")
    inspect.add_argument("--pubspec", default="pubspec.yaml")
    inspect.add_argument("--notes")
    inspect.add_argument("--github-output")
    inspect.set_defaults(func=cmd_inspect)

    validate = sub.add_parser(
        "validate-release", help="Validate tag, notes and monotonic version code"
    )
    validate.add_argument("--pubspec", default="pubspec.yaml")
    validate.add_argument("--notes", required=True)
    validate.add_argument("--tag")
    validate.add_argument("--previous")
    validate.set_defaults(func=cmd_validate_release)

    generate = sub.add_parser(
        "generate", help="Generate update manifest and GitHub release notes"
    )
    generate.add_argument("--pubspec", default="pubspec.yaml")
    generate.add_argument("--notes", required=True)
    generate.add_argument("--apk", required=True)
    generate.add_argument("--repo", required=True)
    generate.add_argument("--release-tag")
    generate.add_argument("--asset-name", default="app-release.apk")
    generate.add_argument("--manifest-out", required=True)
    generate.add_argument("--notes-out", required=True)
    generate.set_defaults(func=cmd_generate)

    previous = sub.add_parser(
        "check-previous", help="Reject a downgrade against an existing manifest"
    )
    previous.add_argument("--manifest", required=True)
    previous.add_argument("--version-name", required=True)
    previous.add_argument("--version-code", required=True, type=int)
    previous.set_defaults(func=cmd_check_previous)
    return parser


def main() -> None:
    parser = build_parser()
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
