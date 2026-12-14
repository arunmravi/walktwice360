# Footage layout

Everything under `data/routes/` is git-ignored.

```
data/routes/
  r01/                      one folder per route
    2026-12-20/             one folder per walk (date of capture)
      VID_..._00_001.insv   original camera file (keep it: telemetry lives here)
      export.mp4            equirectangular export from Insta360 Studio
      imu.csv               made by extract_telemetry.py
      telemetry_raw.json    made by extract_telemetry.py
      slam.mp4              made by prepare_video.py
      frames/               made by prepare_video.py
      map.msg               made by run_slam.sh map (walk 1 only)
      slam_log/             trajectories from run_slam.sh
    2026-12-27/
      ...
```

Keep a `notes.txt` per walk: time of day, weather, camera model, anything unusual.
