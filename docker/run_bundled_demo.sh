#!/bin/bash
# Bundled-data demo: the repository ships only 5 of the ~1000 Pandar64 scans
# its sample calibration needs, so this checks what can be checked with them:
# the built binaries run and the BALM surface-feature extraction works on the
# authors' own scans.
set -u
ROOT=/opt/LiDAR2INS
BIN=$ROOT/bin/run_lidar2imu
FEAT=$ROOT/docker/tools/build/feature_check

echo "[demo] run_lidar2imu usage check"
"$BIN" | head -3
echo "[demo] pose file: $(wc -l < "$ROOT/data/NovAtel-pose-lidar-time.txt") poses;" \
     "bundled scans: $(ls "$ROOT"/data/top_center_lidar/*.pcd | wc -l)"
if "$FEAT" "$ROOT"/data/top_center_lidar/*.pcd; then
  echo "[demo] RESULT: PASS (build + feature extraction on bundled scans; calibration itself: see docker/REPLICATION_LOG.md)"
else
  echo "[demo] RESULT: FAIL"
  exit 1
fi
