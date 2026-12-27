#!/usr/bin/env python3
import base64
import json
import os
from pathlib import Path
import urllib.request


def main():
    request = urllib.request.Request(
        "https://api.github.com/repos/ahaan-shah/opentern/releases/latest",
        headers={"Accept": "application/vnd.github+json"},
    )
    if token := os.environ.get("GH_TOKEN"):
        request.add_header("Authorization", f"Bearer {token}")

    with urllib.request.urlopen(request, timeout=30) as response:
        release = json.load(response)

    assets = {asset["name"]: asset for asset in release["assets"]}
    hashes = {}
    for arch in ("x86_64", "aarch64"):
        name = f"opentern-{arch}-unknown-linux-gnu.tar.gz"
        algorithm, _, hex_digest = (assets.get(name, {}).get("digest") or "").partition(":")
        if algorithm != "sha256" or len(hex_digest) != 64:
            raise SystemExit(f"{release['tag_name']} has no SHA-256 digest for {name}")
        digest = base64.b64encode(bytes.fromhex(hex_digest)).decode("ascii")
        hashes[f"{arch}-linux"] = f"sha256-{digest}"

    pin = {"tag": release["tag_name"], "hashes": hashes}
    path = Path(__file__).resolve().parents[1] / "release.json"
    path.write_text(json.dumps(pin, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"Latest Opentern release is {pin['tag']}")


if __name__ == "__main__":
    main()
