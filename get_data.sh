#!/usr/bin/env bash
# Download the authors' replication package (OSF jc7fu) into ./osf
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p osf output
curl -sL -o osf/osf.zip "https://files.osf.io/v1/resources/jc7fu/providers/osfstorage/?zip="
(cd osf && unzip -o -q osf.zip)
ls osf/data/final
