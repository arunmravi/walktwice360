"""Prepare an equirectangular export for SLAM and later analysis.

Usage:
    python scripts/prepare_video.py path/to/export.mp4 [--fps 3] [--width 1920]

Outputs (next to the input):
    slam.mp4    equirectangular, width x width/2, 30 fps, for stella_vslam
    frames/     full-resolution JPEG frames sampled at --fps, for change detection
"""
import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path


def run(cmd: list[str]) -> None:
    print(">", " ".join(cmd))
    subprocess.run(cmd, check=True)


def probe(video: Path) -> tuple[int, int]:
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "v:0",
         "-show_entries", "stream=width,height", "-of", "json", str(video)],
        check=True, capture_output=True, text=True,
    ).stdout
    s = json.loads(out)["streams"][0]
    return int(s["width"]), int(s["height"])


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("video", type=Path)
    ap.add_argument("--fps", type=float, default=3.0, help="frames per second to sample into frames/")
    ap.add_argument("--width", type=int, default=1920, help="SLAM video width (height = width/2)")
    args = ap.parse_args()

    if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        sys.exit("ffmpeg not found: winget install Gyan.FFmpeg, then reopen the terminal")
    if not args.video.exists():
        sys.exit(f"Not found: {args.video}")

    w, h = probe(args.video)
    print(f"Input: {w}x{h}")
    if abs(w / h - 2.0) > 0.01:
        sys.exit("Not 2:1. Export from Insta360 Studio as a 360 (equirectangular) video, not a reframed one.")

    out_dir = args.video.parent
    slam = out_dir / "slam.mp4"
    run(["ffmpeg", "-y", "-i", str(args.video), "-an",
         "-vf", f"scale={args.width}:{args.width // 2}", "-r", "30",
         "-c:v", "libx264", "-crf", "18", "-preset", "veryfast", str(slam)])

    frames = out_dir / "frames"
    frames.mkdir(exist_ok=True)
    run(["ffmpeg", "-y", "-i", str(args.video), "-an",
         "-vf", f"fps={args.fps}", "-q:v", "2", str(frames / "f_%06d.jpg")])

    n = len(list(frames.glob("*.jpg")))
    print(f"\nDone: {slam} and {n} frames in {frames}")


if __name__ == "__main__":
    main()
