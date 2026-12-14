#!/usr/bin/env bash
# WalkTwice360 - SLAM for Phase 0. Run inside WSL Ubuntu from the project folder:
#   cd /mnt/d/Projects/walktwice360
#
#   bash scripts/run_slam.sh map       <walk1_dir>
#   bash scripts/run_slam.sh localize  <walkN_dir> <walk1_dir>
#
# One-time setup (inside Ubuntu), following https://stella-cv.readthedocs.io/en/latest/installation.html :
#   1. Build stella_vslam plus stella_vslam_examples (native build or the Docker image in their docs).
#   2. Download the ORB vocabulary:  https://github.com/stella-cv/FBoW_orb_vocab  (orb_vocab.fbow)
#   3. Set the two paths below (or export them before running).
#
# Flags follow stella_vslam_examples' run_video_slam; run it with --help if your version differs.

set -euo pipefail

RUN_VIDEO_SLAM="${RUN_VIDEO_SLAM:-$HOME/lib/stella_vslam_examples/build/run_video_slam}"
VOCAB="${VOCAB:-$HOME/lib/orb_vocab.fbow}"
CONFIG="$(dirname "$0")/../config/stella_equirect.yaml"

mode="${1:-}"
[[ -x "$RUN_VIDEO_SLAM" ]] || { echo "run_video_slam not found at $RUN_VIDEO_SLAM (set RUN_VIDEO_SLAM)"; exit 1; }
[[ -f "$VOCAB" ]]          || { echo "ORB vocabulary not found at $VOCAB (set VOCAB)"; exit 1; }

case "$mode" in
  map)
    walk="${2:?walk1 folder required}"
    mkdir -p "$walk/slam_log"
    "$RUN_VIDEO_SLAM" -v "$VOCAB" -c "$CONFIG" -m "$walk/slam.mp4" \
      --frame-skip 2 --no-sleep --auto-term \
      --map-db-out "$walk/map.msg" --eval-log-dir "$walk/slam_log"
    echo "Map saved: $walk/map.msg"
    ;;
  localize)
    walk="${2:?walkN folder required}"; ref="${3:?walk1 folder required}"
    [[ -f "$ref/map.msg" ]] || { echo "No map at $ref/map.msg: run 'map' on walk 1 first"; exit 1; }
    mkdir -p "$walk/slam_log"
    "$RUN_VIDEO_SLAM" -v "$VOCAB" -c "$CONFIG" -m "$walk/slam.mp4" \
      --frame-skip 2 --no-sleep --auto-term \
      --map-db-in "$ref/map.msg" --disable-mapping --eval-log-dir "$walk/slam_log"
    echo "Trajectory for this walk, in walk 1's frame: $walk/slam_log"
    ;;
  *)
    sed -n '2,8p' "$0"; exit 1 ;;
esac
