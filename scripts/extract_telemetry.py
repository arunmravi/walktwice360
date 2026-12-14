"""Extract gyro / accelerometer (and raw metadata incl. GPS if present) from an Insta360 file.

Run it on the ORIGINAL .insv: Studio exports may drop the telemetry.

Usage:
    python scripts/extract_telemetry.py path/to/VID_xxx.insv [--out-dir DIR]

Outputs (next to the input unless --out-dir is given):
    imu.csv              timestamp_ms, gyro_x, gyro_y, gyro_z, accl_x, accl_y, accl_z
    telemetry_raw.json   everything telemetry-parser found (look here for GPS)
"""
import argparse
import csv
import json
import sys
from pathlib import Path

try:
    import telemetry_parser
except ImportError:
    sys.exit("telemetry-parser missing: pip install -r requirements.txt")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("video", type=Path)
    ap.add_argument("--out-dir", type=Path)
    args = ap.parse_args()

    if not args.video.exists():
        sys.exit(f"Not found: {args.video}")
    out = args.out_dir or args.video.parent
    out.mkdir(parents=True, exist_ok=True)

    tp = telemetry_parser.Parser(str(args.video))
    print(f"Camera: {tp.camera} {tp.model}")

    imu = tp.normalized_imu() or []
    with open(out / "imu.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["timestamp_ms", "gyro_x", "gyro_y", "gyro_z", "accl_x", "accl_y", "accl_z"])
        for s in imu:
            g = s.get("gyro") or [None] * 3
            a = s.get("accl") or [None] * 3
            w.writerow([s.get("timestamp_ms"), *g, *a])
    print(f"IMU samples: {len(imu)} -> {out / 'imu.csv'}")

    raw = tp.telemetry()
    with open(out / "telemetry_raw.json", "w") as f:
        json.dump(raw, f, default=str)
    has_gps = "GPS" in json.dumps(raw, default=str)
    print(f"Raw telemetry -> {out / 'telemetry_raw.json'} (GPS {'found' if has_gps else 'not found'})")
    if not has_gps:
        print("No GPS: pair the camera with the GPS remote or the phone app while recording.")


if __name__ == "__main__":
    main()
