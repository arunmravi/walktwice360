# WalkTwice360

Walk a route once with an Insta360 to build a reference map; walk it again later and get a geotagged list of what changed.
Free and open source: every dependency is permissively licensed (see the licence check in the plan doc).

**Current stage: Phase 0 — feasibility spike.**
Goal: prove that a second walk can be relocalised inside the first walk's map.

---

## Project layout

```
walktwice360/
  app/                     Flutter desktop app: camera import (USB/SD), Wi-Fi control (OSC), runs the pipeline
  config/
    stella_equirect.yaml   stella_vslam camera config for Insta360 equirectangular video
  data/                    your footage (git-ignored), see data/README.md
  scripts/
    check_system.ps1       step 0: prints GPU, RAM, and which tools are installed
    extract_telemetry.py   step 2: gyro/accel/GPS from the original .insv
    prepare_video.py       step 3: makes the SLAM-size video and sampled frames
    run_slam.sh            steps 4-5: build the map from walk 1, relocalise walk 2 (WSL)
  requirements.txt
```

---

## Phase 0, step by step

### 0. Check this machine
In PowerShell, from this folder:
```powershell
powershell -ExecutionPolicy Bypass -File scripts\check_system.ps1
```
It reports CPU, RAM, GPUs (NVIDIA or not) and whether Python, ffmpeg, WSL and Docker are installed. Phase 0 works without an NVIDIA GPU.

### 1. Capture two walks
- Pick a 300-500 m route. Walk it twice, a few days apart, same direction, same side of the road.
- 360 video, highest resolution at 30 fps, camera on a stick above head height.
- Start and finish each walk with a slow full turn on the spot.
- Copy the original `.insv` files into `data/routes/<route-id>/<yyyy-mm-dd>/` (see `data/README.md`).
- Export each walk from **Insta360 Studio** as an equirectangular MP4 (2:1) into the same folder, named `export.mp4`.

### 2. Install the Python tools (once)
```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
```
Install ffmpeg too (`winget install Gyan.FFmpeg`) and reopen the terminal.

### 3. Extract telemetry and prepare video (for each walk)
```powershell
python scripts\extract_telemetry.py data\routes\r01\2026-12-20\VID_xxx.insv
python scripts\prepare_video.py data\routes\r01\2026-12-20\export.mp4
```
Outputs land next to the input: `imu.csv`, `telemetry_raw.json`, `slam.mp4` (1920x960), `frames/`.

### 4-5. SLAM: map walk 1, relocalise walk 2 (inside WSL Ubuntu)
stella_vslam builds on Linux, so this step runs in WSL2 with Docker. One-time setup:
```bash
wsl --install -d Ubuntu          # in PowerShell, if WSL is not installed yet
# then inside Ubuntu: install Docker, clone and build stella_vslam (see run_slam.sh header)
```
Then:
```bash
bash scripts/run_slam.sh map       data/routes/r01/2026-12-20
bash scripts/run_slam.sh localize  data/routes/r01/2026-12-27  data/routes/r01/2026-12-20
```

### Phase 0 gate
Walk 2 tracks against walk 1's map for most of the route (the viewer shows it as localised, not lost).
If it keeps losing track: slow down, keep the camera height constant, walk at a similar time of day, and re-capture.

---

## Notes
- Choose an open-source licence for this repo before publishing (MIT or Apache-2.0 both fit every dependency chosen).
- Do not commit footage: faces and number plates are personal data.
