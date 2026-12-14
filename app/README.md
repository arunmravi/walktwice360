# WalkTwice360 desktop app (Flutter, Windows first)

What it does today:
1. **Import** - finds the camera or SD card (`<drive>:\DCIM\Camera*`) and copies `.insv` files into `data/routes/<route>/<yyyy-mm-dd>/`.
2. **Camera over Wi-Fi** - connects with the open OSC protocol (camera at 192.168.42.1): camera info, start/stop recording, list videos.
3. **Process a walk** - runs `scripts/extract_telemetry.py` and `scripts/prepare_video.py` on a walk folder.

The Python pipeline in `../scripts` does the work; the app starts it as a local process.

## First run

Only `lib/` and `pubspec.yaml` are here. Let Flutter generate the Windows runner once:

```powershell
cd D:\Projects\walktwice360\app
flutter create --platforms=windows --project-name walktwice360_app .
flutter pub get
flutter run -d windows
```

`flutter create .` adds the missing platform files and keeps the existing `lib/` and `pubspec.yaml`.
If Windows desktop is not enabled: `flutter config --enable-windows-desktop`, and install Visual Studio with the "Desktop development with C++" workload.

## Connecting the camera
- **USB:** connect the camera and choose USB drive mode on the camera screen if it asks; or put the SD card in a reader.
- **Wi-Fi:** turn on the camera's Wi-Fi, join its hotspot from the PC (X4 password: camera Settings > Wi-Fi), then press Connect. The PC has no internet while on the camera's hotspot.

## Code map
```
lib/main.dart                     single-screen UI + log panel
lib/services/card_import.dart     USB / SD card discovery and copy
lib/services/osc_client.dart      OSC over Wi-Fi
lib/services/pipeline_runner.dart runs the Python scripts
```
