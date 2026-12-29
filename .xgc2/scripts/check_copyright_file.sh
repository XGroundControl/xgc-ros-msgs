#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-XGC-NonCommercial-1.0
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: $0 <xgc-mit|scout|aggregate> <copyright_path>" >&2
  exit 2
fi

scope="$1"
copyright_path="$2"

if [[ ! -f "${copyright_path}" || ! -s "${copyright_path}" || -L "${copyright_path}" ]]; then
  echo "missing, empty, or symlinked copyright file: ${copyright_path}" >&2
  exit 1
fi

if LC_ALL=C grep -q $'\r' "${copyright_path}"; then
  echo "carriage return (CR) found in copyright file: ${copyright_path}" >&2
  exit 1
fi

if ! grep -Fxq "Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/" "${copyright_path}"; then
  echo "missing DEP-5 Format header in copyright file: ${copyright_path}" >&2
  exit 1
fi

if grep -Eiq '(^|[^A-Za-z0-9_])(PENDING|TODO|FIXME)([^A-Za-z0-9_]|$)|MISSING LICENSE|DO NOT PUBLISH|VERIFY BEFORE' "${copyright_path}"; then
  echo "forbidden placeholder token found in copyright file: ${copyright_path}" >&2
  exit 1
fi

if grep -Eq '([0-9a-f]{40}|/home/|@example[.]com)' "${copyright_path}"; then
  echo "Unexpected reference in copyright file" >&2
  exit 1
fi

# Validate each complete license body, including the disclaimer.
require_body() {
  local label="$1" expected="$2" digest
  digest="$(awk -v label="$label" '
    /^License: / { active = ($2 == label); next }
    /^[^ ]|^$/ { active = 0 }
    active { print ($0 == " ." ? "" : substr($0, 2)) }
  ' "$copyright_path" | sha256sum | cut -d " " -f 1)"
  if [[ "$digest" != "$expected" ]]; then
    echo "Incorrect $label license text" >&2
    exit 1
  fi
}

require_fixed() {
  local needle="$1"
  if ! grep -Fq "${needle}" "${copyright_path}"; then
    echo "copyright file (${scope}) missing required text '${needle}': ${copyright_path}" >&2
    exit 1
  fi
}

forbid_fixed() {
  local needle="$1"
  if grep -Fq "${needle}" "${copyright_path}"; then
    echo "copyright file (${scope}) contains forbidden text '${needle}': ${copyright_path}" >&2
    exit 1
  fi
}

case "${scope}" in
  xgc-mit)
    require_body MIT 49b6f13f9709ff35fd73ee3907a5c87db535388241db66d53072ea9ae31cc7b6
    require_fixed "License: MIT"
    require_fixed "Copyright: 2026 XGC Team"
    require_fixed "Permission is hereby granted, free of charge"
    forbid_fixed "BSD-3-Clause"
    forbid_fixed "WestonRobot"
    ;;
  scout)
    require_fixed "Upstream-Name: scout_msgs"
    require_fixed "Source: https://github.com/westonrobot/scout_ros"
    require_body BSD-3-Clause f7b39b8321c2a6b305a5bceda92ce8547c5627ee9981640c7d560e522f9eb037
    require_fixed "License: BSD-3-Clause"
    require_fixed "Ruixiang Du"
    require_fixed "Copyright (c) 2020, WestonRobot"
    require_fixed "Redistribution and use in source and binary forms"
    forbid_fixed "License: MIT"
    forbid_fixed "MIT License"
    ;;
  aggregate)
    require_body MIT 49b6f13f9709ff35fd73ee3907a5c87db535388241db66d53072ea9ae31cc7b6
    require_fixed "License: MIT"
    require_fixed "Copyright: 2026 XGC Team"
    require_fixed "Permission is hereby granted, free of charge"
    require_fixed "Files: scout_msgs/*"
    require_body BSD-3-Clause f7b39b8321c2a6b305a5bceda92ce8547c5627ee9981640c7d560e522f9eb037
    require_fixed "License: BSD-3-Clause"
    require_fixed "Copyright (c) 2020, WestonRobot"
    require_fixed "Redistribution and use in source and binary forms"
    ;;
  *)
    echo "unknown copyright scope: ${scope}" >&2
    exit 2
    ;;
esac
