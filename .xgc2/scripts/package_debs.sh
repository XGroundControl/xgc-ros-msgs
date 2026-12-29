#!/usr/bin/env bash
set -euo pipefail

INSTALL_ROOT=""
OUTPUT_DIR=""
ROS_DISTRO="${ROS_DISTRO:-noetic}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

ROS_PACKAGES=(
  xgc_camera_msgs
  state_machine_msgs
  hover_thrust_estimator_msgs
  rigid_state_estimator_msgs
  multirotor_reference_trajectory_msgs
  px4_multirotor_controller_msgs
  unicycle_reference_trajectory_msgs
  scout_msgs
  xgc2_geometry_msgs
  ugv_reset_msgs
)

deb_package_for_ros_package() {
  case "$1" in
    xgc_camera_msgs) echo "ros-${ROS_DISTRO}-xgc-camera-msgs" ;;
    state_machine_msgs) echo "ros-${ROS_DISTRO}-xgc-state-machine-msgs" ;;
    hover_thrust_estimator_msgs) echo "ros-${ROS_DISTRO}-xgc-estimator-hover-thrust-msgs" ;;
    rigid_state_estimator_msgs) echo "ros-${ROS_DISTRO}-xgc-estimator-rigid-state-msgs" ;;
    multirotor_reference_trajectory_msgs) echo "ros-${ROS_DISTRO}-xgc-multirotor-reference-trajectory-msgs" ;;
    px4_multirotor_controller_msgs) echo "ros-${ROS_DISTRO}-xgc-px4-multirotor-controller-msgs" ;;
    unicycle_reference_trajectory_msgs) echo "ros-${ROS_DISTRO}-xgc-unicycle-reference-trajectory-msgs" ;;
    xgc2_geometry_msgs) echo "ros-${ROS_DISTRO}-xgc-geometry-msgs" ;;
    scout_msgs) echo "ros-${ROS_DISTRO}-scout-msgs" ;;
    ugv_reset_msgs) echo "ros-${ROS_DISTRO}-xgc-ugv-reset-msgs" ;;
    *) echo "unknown ROS package: $1" >&2; exit 2 ;;
  esac
}

deb_description_for_ros_package() {
  case "$1" in
    xgc_camera_msgs) echo "XGC2 encoded-camera timing and stream metadata interfaces" ;;
    state_machine_msgs) echo "XGC2 generic state-machine trace message interfaces" ;;
    hover_thrust_estimator_msgs) echo "XGC2 hover thrust estimator message interfaces" ;;
    rigid_state_estimator_msgs) echo "XGC2 rigid state estimator message interfaces" ;;
    multirotor_reference_trajectory_msgs) echo "XGC2 multirotor reference trajectory message interfaces" ;;
    px4_multirotor_controller_msgs) echo "XGC2 PX4 multirotor controller message interfaces" ;;
    unicycle_reference_trajectory_msgs) echo "XGC2 unicycle reference trajectory message interfaces" ;;
    xgc2_geometry_msgs) echo "XGC2 scene geometry and obstacle message interfaces" ;;
    scout_msgs) echo "AgileX Scout status and light command message interfaces" ;;
    ugv_reset_msgs) echo "XGC2 coordinated UGV reset message interfaces" ;;
    *) echo "XGC2 ROS message interfaces" ;;
  esac
}

deb_depends_for_ros_package() {
  case "$1" in
    xgc_camera_msgs|state_machine_msgs|hover_thrust_estimator_msgs|scout_msgs)
      echo "ros-${ROS_DISTRO}-message-runtime, ros-${ROS_DISTRO}-std-msgs"
      ;;
    *)
      echo "ros-${ROS_DISTRO}-message-runtime, ros-${ROS_DISTRO}-std-msgs, ros-${ROS_DISTRO}-geometry-msgs"
      ;;
  esac
}

product_version() {
  # mawk (bionic) does not implement POSIX [[:space:]].
  awk '/^version:/ {print $2; exit}' "${REPO_ROOT}/.xgc2/product.yml"
}

VERSION="$(product_version)"
if [[ -n "${PACKAGE_VERSION:-}" && "${PACKAGE_VERSION}" != "$VERSION" ]]; then
  echo "PACKAGE_VERSION must match product metadata" >&2
  exit 1
fi
if [[ -z "${VERSION}" ]]; then
  echo "package version is missing; set PACKAGE_VERSION or .xgc2/product.yml version" >&2
  exit 1
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install-root)
      INSTALL_ROOT="$2"
      shift 2
      ;;
    --output-dir)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    *)
      echo "unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "${INSTALL_ROOT}" || -z "${OUTPUT_DIR}" ]]; then
  echo "--install-root and --output-dir are required" >&2
  exit 1
fi

MIT_LICENSE_FILE="${REPO_ROOT}/LICENSES/MIT.txt"
SCOUT_LICENSE_FILE="${REPO_ROOT}/LICENSES/westonrobot-scout_ros-LICENSE.txt"

validate_license_source() {
  local file="$1" digest="$2"
  if [[ ! -s "$file" || ! -f "$file" || -L "$file" || "$(sha256sum < "$file")" != "$digest  -" ]]; then
    echo "Missing or modified license file: $file" >&2
    exit 1
  fi
}

validate_license_source "$MIT_LICENSE_FILE" 49b6f13f9709ff35fd73ee3907a5c87db535388241db66d53072ea9ae31cc7b6
validate_license_source "$SCOUT_LICENSE_FILE" f7b39b8321c2a6b305a5bceda92ce8547c5627ee9981640c7d560e522f9eb037

format_dep5_license_body() {
  local src_file="$1"
  tr -d '\r' < "${src_file}" | awk '{ if ($0 == "") print " ."; else print " " $0 }'
}

write_ros_msgs_copyright() {
  local scope="$1"
  local deb_pkg="$2"
  local doc_dir="$3"
  local ros_pkg="${4:-}"
  local out_file="${doc_dir}/copyright"
  mkdir -p "${doc_dir}"
  case "${scope}" in
    scout)
      {
        printf 'Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/\n'
        printf 'Upstream-Name: scout_msgs\n'
        printf 'Upstream-Contact: Ruixiang Du / WestonRobot <contact@westonrobot.com>\n'
        printf 'Source: https://github.com/westonrobot/scout_ros\n'
        printf '\n'
        printf 'Files: *\n'
        printf 'Copyright: 2019 Ruixiang Du (rdu)\n'
        printf '           2020 WestonRobot\n'
        printf 'License: BSD-3-Clause\n'
        format_dep5_license_body "${SCOUT_LICENSE_FILE}"
      } > "${out_file}"
      ;;
    xgc-mit)
      {
        printf 'Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/\n'
        printf 'Upstream-Name: %s\n' "${ros_pkg}"
        printf 'Upstream-Contact: XGC <apt@xgroundcontrol.com>\n'
        printf 'Source: https://github.com/XGroundControl/xgc-ros-msgs\n'
        printf '\n'
        printf 'Files: *\n'
        printf 'Copyright: 2026 XGC Team\n'
        printf 'License: MIT\n'
        format_dep5_license_body "${MIT_LICENSE_FILE}"
      } > "${out_file}"
      ;;
    aggregate)
      {
        printf 'Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/\n'
        printf 'Upstream-Name: xgc-ros-msgs\n'
        printf 'Upstream-Contact: XGC <apt@xgroundcontrol.com>\n'
        printf 'Source: https://github.com/XGroundControl/xgc-ros-msgs\n'
        printf 'Comment: Aggregate metapackage depending on nine XGC MIT message packages\n'
        printf ' and one third-party BSD-3-Clause package (scout_msgs).\n'
        printf '\n'
        printf 'Files: xgc_camera_msgs/*\n'
        printf '       state_machine_msgs/*\n'
        printf '       hover_thrust_estimator_msgs/*\n'
        printf '       rigid_state_estimator_msgs/*\n'
        printf '       multirotor_reference_trajectory_msgs/*\n'
        printf '       px4_multirotor_controller_msgs/*\n'
        printf '       unicycle_reference_trajectory_msgs/*\n'
        printf '       xgc2_geometry_msgs/*\n'
        printf '       ugv_reset_msgs/*\n'
        printf '       usr/share/doc/%s/*\n' "${deb_pkg}"
        printf 'Copyright: 2026 XGC Team\n'
        printf 'License: MIT\n'
        format_dep5_license_body "${MIT_LICENSE_FILE}"
        printf '\n'
        printf 'Files: scout_msgs/*\n'
        printf 'Copyright: 2019 Ruixiang Du (rdu)\n'
        printf '           2020 WestonRobot\n'
        printf 'License: BSD-3-Clause\n'
        format_dep5_license_body "${SCOUT_LICENSE_FILE}"
      } > "${out_file}"
      ;;
    *)
      echo "unknown copyright scope: ${scope}" >&2
      exit 2
      ;;
  esac
  "${SCRIPT_DIR}/check_copyright_file.sh" "${scope}" "${out_file}"
}

# Default to the release date (UTC) in source archives without Git.
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1798502400}"
if [[ ! "$SOURCE_DATE_EPOCH" =~ ^[1-9][0-9]{0,9}$ ]] || (( SOURCE_DATE_EPOCH > 4294967295 )); then
  echo "Invalid SOURCE_DATE_EPOCH" >&2
  exit 1
fi

build_deb() {
  local root="$1" deb="$2"
  find "$root" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
  fakeroot dpkg-deb --build "$root" "$deb" >/dev/null
}

ARCH="$(dpkg --print-architecture)"
PREFIX="/opt/ros/${ROS_DISTRO}"
PREFIX_ROOT="${INSTALL_ROOT}${PREFIX}"
BUILD_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "${BUILD_DIR}"
}
trap cleanup EXIT

mkdir -p "${OUTPUT_DIR}"
if [[ -n "$(find "${OUTPUT_DIR}" -maxdepth 1 -name '*.deb' -print -quit)" ]]; then
  echo "Use an output directory without existing debs" >&2
  exit 1
fi

copy_path() {
  local src="$1"
  local dst_root="$2"
  if [[ -e "${src}" ]]; then
    mkdir -p "${dst_root}$(dirname "${src#${INSTALL_ROOT}}")"
    cp -a "${src}" "${dst_root}${src#${INSTALL_ROOT}}"
  fi
}

copy_ros_package() {
  local ros_package="$1"
  local pkg_root="$2"
  copy_path "${PREFIX_ROOT}/share/${ros_package}" "${pkg_root}"
  copy_path "${PREFIX_ROOT}/include/${ros_package}" "${pkg_root}"
  copy_path "${PREFIX_ROOT}/lib/pkgconfig/${ros_package}.pc" "${pkg_root}"
  copy_path "${PREFIX_ROOT}/lib/python3/dist-packages/${ros_package}" "${pkg_root}"
  copy_path "${PREFIX_ROOT}/lib/python2.7/dist-packages/${ros_package}" "${pkg_root}"
  copy_path "${PREFIX_ROOT}/share/gennodejs/ros/${ros_package}" "${pkg_root}"
  copy_path "${PREFIX_ROOT}/share/common-lisp/ros/${ros_package}" "${pkg_root}"
  copy_path "${PREFIX_ROOT}/share/roseus/ros/${ros_package}" "${pkg_root}"
}

normalize_bindings() {
  local staged="$1" ros_package="$2" python=python3 pyver=python3
  if [[ "$ROS_DISTRO" == melodic ]]; then
    python=python2
    pyver=python2.7
  fi
  local module="${PREFIX}/lib/${pyver}/dist-packages/${ros_package}"
  local js="${staged}${PREFIX}/share/gennodejs/ros/${ros_package}/msg"

  # Regenerate caches with the installed filename and the source timestamp.
  if [[ -d "$staged$module" ]]; then
    find "$staged$module" -type f -name '*.py' -exec touch -d "@$SOURCE_DATE_EPOCH" {} +
    env -u SOURCE_DATE_EPOCH PYTHONHASHSEED=0 "$python" -m compileall -q -f -d "$module" "$staged$module"
  fi

  # gennodejs walks directories and sets in unspecified order. Sort only
  # independent declarations and named exports, never wire field code.
  if [[ -d "$js" ]]; then
    "$python" - "$js" <<'PYTHON'
import glob
import os
import re
import sys

for path in glob.glob(os.path.join(sys.argv[1], "*.js")):
    with open(path, "rb") as file:
        lines = file.readlines()
    if os.path.basename(path) == "_index.js":
        patterns = [br"^let (\w+) = require\('\./\1\.js'\);$", br"^  (\w+): \1,$"]
    else:
        patterns = [br"^let (\w+) = _finder\('\1'\);$"]
    for pattern in patterns:
        indices = [i for i, line in enumerate(lines) if re.match(pattern, line)]
        if indices:
            start, stop = indices[0], indices[-1] + 1
            if stop - start != len(indices):
                raise ValueError("Unexpected declaration group in " + path)
            lines[start:stop] = sorted(lines[start:stop])
    with open(path, "wb") as file:
        file.writelines(lines)
PYTHON
  fi
}

INDIVIDUAL_DEBS=()
for ros_package in "${ROS_PACKAGES[@]}"; do
  deb_package="$(deb_package_for_ros_package "${ros_package}")"
  pkg_root="${BUILD_DIR}/${deb_package}"
  mkdir -p "${pkg_root}"
  copy_ros_package "${ros_package}" "${pkg_root}"
  normalize_bindings "$pkg_root" "$ros_package"

  if [[ ! -d "${pkg_root}${PREFIX}/share/${ros_package}" ]]; then
    echo "missing installed ${ros_package} share directory" >&2
    exit 1
  fi

  mkdir -p "${pkg_root}/DEBIAN" "${pkg_root}/usr/share/doc/${deb_package}"
  cat > "${pkg_root}/DEBIAN/control" <<EOF
Package: ${deb_package}
Version: ${VERSION}
Section: misc
Priority: optional
Architecture: ${ARCH}
Maintainer: XGroundControl Maintainers <apt@xgroundcontrol.com>
Depends: $(deb_depends_for_ros_package "${ros_package}")
Description: $(deb_description_for_ros_package "${ros_package}")
EOF

  # Reject incompatible Noetic consumers.
  if [[ "${ROS_DISTRO}" == "noetic" && "${ros_package}" == "xgc2_geometry_msgs" ]]; then
    cat >> "${pkg_root}/DEBIAN/control" <<EOF
Breaks: ros-noetic-xgc2-ugv-controller (<< 2.1.0-3),
 ros-noetic-xgc2-scene-runtime (<< 1.3.0-4),
 ros-noetic-xgc2-world-lidar (<< 1.3.0-4),
 ros-noetic-xgc2-scene-adapter (<< 0.8.0-5),
 ros-noetic-xgc2-gazebo-scene (<< 1.5.0-9),
 xsim (<< 1.4.0-4)
EOF
  fi

  # Require the current reset wire format.
  if [[ "${ROS_DISTRO}" == "noetic" && "${ros_package}" == "ugv_reset_msgs" ]]; then
    cat >> "${pkg_root}/DEBIAN/control" <<EOF
Breaks: ros-noetic-xgc2-ugv-controller (<< 3.0.0-1)
EOF
  fi

  if [[ "${ros_package}" == "scout_msgs" ]]; then
    cat >> "${pkg_root}/DEBIAN/control" <<EOF
Conflicts: ros-${ROS_DISTRO}-xgc-agilex-scout-msgs
Replaces: ros-${ROS_DISTRO}-xgc-agilex-scout-msgs
Provides: ros-${ROS_DISTRO}-xgc-agilex-scout-msgs
EOF
  fi

  printf '%s package\n' "${deb_package}" > "${pkg_root}/usr/share/doc/${deb_package}/README"
  if [[ "${ros_package}" == "scout_msgs" ]]; then
    write_ros_msgs_copyright scout "${deb_package}" "${pkg_root}/usr/share/doc/${deb_package}" "${ros_package}"
  else
    write_ros_msgs_copyright xgc-mit "${deb_package}" "${pkg_root}/usr/share/doc/${deb_package}" "${ros_package}"
  fi
  find "${pkg_root}" -type d -exec chmod 0755 {} +
  find "${pkg_root}" -type f -exec chmod 0644 {} +
  chmod 0755 "${pkg_root}/DEBIAN"
  deb_path="${OUTPUT_DIR}/${deb_package}_${VERSION}_${ARCH}.deb"
  build_deb "$pkg_root" "$deb_path"
  INDIVIDUAL_DEBS+=("${deb_package} (= ${VERSION})")
done

aggregate_package="ros-${ROS_DISTRO}-xgc-ros-msgs"
aggregate_root="${BUILD_DIR}/${aggregate_package}"
mkdir -p "${aggregate_root}/DEBIAN" "${aggregate_root}/usr/share/doc/${aggregate_package}"
aggregate_depends=""
for deb in "${INDIVIDUAL_DEBS[@]}"; do
  if [[ -n "${aggregate_depends}" ]]; then
    aggregate_depends+=", "
  fi
  aggregate_depends+="${deb}"
done
cat > "${aggregate_root}/DEBIAN/control" <<EOF
Package: ${aggregate_package}
Version: ${VERSION}
Section: misc
Priority: optional
Architecture: ${ARCH}
Maintainer: XGroundControl Maintainers <apt@xgroundcontrol.com>
Depends: ${aggregate_depends}
Description: XGC2 aggregate ROS1 message interface package
EOF
printf '%s package\n' "${aggregate_package}" > "${aggregate_root}/usr/share/doc/${aggregate_package}/README"
write_ros_msgs_copyright aggregate "${aggregate_package}" "${aggregate_root}/usr/share/doc/${aggregate_package}"
find "${aggregate_root}" -type d -exec chmod 0755 {} +
find "${aggregate_root}" -type f -exec chmod 0644 {} +
chmod 0755 "${aggregate_root}/DEBIAN"
build_deb "$aggregate_root" "${OUTPUT_DIR}/${aggregate_package}_${VERSION}_${ARCH}.deb"

find "${OUTPUT_DIR}" -maxdepth 1 -type f -name '*.deb' -print | sort
