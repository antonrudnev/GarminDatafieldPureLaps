# Pure Laps

**Pure Laps** is a GPS-based Garmin Connect IQ `DataField` that automatically counts physical track or loop laps while running—completely independent of your watch's auto-lap splits or structured workout intervals.

---

## ✨ Key Features

* **Workout-Independent Track Lap Counting:** Automatically records a GPS anchor point (`markLocation`) once GPS accuracy reaches at least `QUALITY_POOR` and increments the lap counter every time you pass back through that starting point—even while executing multi-lap or time-based structured workout steps.
* **Haversine Proximity Detection & Guardrails:**
  * Uses the Haversine formula (`distanceBetween`) to detect when you return within `MarkAccuracy` meters of your starting anchor.
  * Prevents false double-triggers near the start/finish line by requiring you to travel at least `MinLapDistance` meters before a lap can register.
  * Automatically resets the anchor point (`markLocation = null`) if you leave the track or exceed `MaxLapDistance` meters without completing a loop.
* **Structured Workout Display Modes:** Choose total laps, the current workout step's completed/remaining laps, or rotate between those views on a configurable interval.
* **Demo Mode:** Preview every display mode with simulated lap counts without GPS movement.
* **Saved Track Estimates:** Stores up to 10 recently used start locations and average lap distances. These estimates help calculate remaining laps during the cold start of a workout or workout step without changing the current GPS lap anchor.
* **Optional Reset on Stop (`FieldReset`):** Choose whether the lap counter and GPS anchor reset when the activity timer stops (`onTimerStop`) or persist across stops.
* **Broad Device Support:** Compatible with Connect IQ API `1.3.0+` across fēnix 6/7/8 and Forerunner 55 through 970.

---

## 📊 How It Works

1. **Anchor Initialization:** When your activity starts with valid GPS signal (`currentLocationAccuracy >= Position.QUALITY_POOR`), the data field saves your current GPS coordinates as `markLocation` and records `distanceAtMark`.
   * If a saved track is within the configured `TrackSearchRadius`, its average lap distance is used for estimates until the current workout establishes its own average.
2. **Lap Validation:** Once `elapsedDistance - distanceAtMark >= MinLapDistance`, the field continuously checks your distance to `markLocation`.
   * **Lap Completed:** When `distanceBetween(markLocation, currentLocation) <= MarkAccuracy`, `lapCounter` increments by `1` and `lastLapTime` is recorded.
   * **Off-Track Reset:** If `elapsedDistance - distanceAtMark >= MaxLapDistance` without returning to the mark, `markLocation` clears and re-anchors at your current position on the next tick.
3. **Workout Step Countdown:** Remaining laps are estimated on the current time- or distance-based workout step using the average lap distance from the current workout, a nearby saved track, or the latest completed lap. The workout-step display mode shows the completed and estimated remaining laps; rotate mode alternates between that view and the total lap count.

---

## 📱 Supported Devices

Requires **Connect IQ API Level 1.3.0** or higher and the `Positioning` permission:

* **fēnix 6 Series:** fēnix 6, 6S, 6 Pro, 6S Pro, 6X Pro
* **fēnix 7 Series:** fēnix 7, 7S, 7X, 7 Pro, 7S Pro, 7X Pro (including No Wi-Fi editions)
* **fēnix 8 & fēnix E Series:** fēnix 8 (43mm, 47mm), fēnix 8 Pro (47mm), fēnix 8 Solar (47mm, 51mm), fēnix E
* **Forerunner Series:** Forerunner 55, 70, 165 / 165 Music, 170 / 170 Music, 245 / 245 Music, 255 / 255S / 255 Music / 255S Music, 265 / 265S, 570 (42mm, 47mm), 645 / 645 Music, 745, 935, 945 / 945 LTE, 955, 965, 970

---

## ⚙️ Configuration & Settings

Customize **Pure Laps** via **Garmin Connect** or **Garmin Express**:

| Property | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `DefaultTag` | Text (`alphaNumeric`) | Required, max 10 chars | Custom label displayed above the total lap counter. |
| `DoneTag` | Text (`alphaNumeric`) | Optional, max 10 chars | Label for completed interval laps; defaults to `DONE`. |
| `LeftTag` | Text (`alphaNumeric`) | Optional, max 10 chars | Label for remaining laps; defaults to `LEFT`. |
| `SeparatorTag` | Text (`alphaNumeric`) | Optional, max 2 chars | Symbol between completed and remaining interval laps; defaults to `/`. |
| `FrameColor` | List | Seven colors | Color of the frame around remaining laps; defaults to red. |
| `MinLapDistance` | Number (`numeric`) | Min `50` | Minimum distance (in meters) you must travel from the start point before a lap can be counted (e.g., `300`–`350` m for a 400 m track). |
| `MaxLapDistance` | Number (`numeric`) | Min `150` | Maximum distance (in meters) allowed before assuming you left the loop and resetting the GPS anchor point. |
| `TrackSearchRadius` | Number (`numeric`) | `0`–`5000` | Radius (in meters) for matching a recently saved track at workout start; `0` disables the search. |
| `MarkAccuracy` | Number (`numeric`) | Min `1` | Radius (in meters) around the starting GPS anchor within which a lap is triggered. |
| `DisplayMode` | List | `0` total, `1` workout step, `2` rotate | Selects total laps, workout-step completed/remaining laps, or alternating views. |
| `RotationIntervalSec` | Number (`numeric`) | `1`–`60` | Rotation interval in seconds when `DisplayMode` is set to rotate. |
| `DemoMode` | Toggle (`boolean`) | — | Uses simulated lap counts so display modes can be previewed without GPS movement. |
| `FieldReset` | Toggle (`boolean`) | — | Resets `lapCounter` to `0` and clears the GPS anchor whenever the activity timer is stopped (`onTimerStop`). |

---

## 🔐 Permissions

* **`Positioning`**: Required to read GPS coordinates (`currentLocation`) and signal quality (`currentLocationAccuracy`) for start/finish line proximity detection.

---

## 📲 Installation

1. Download **Pure Laps** from the [Garmin Connect IQ Store](https://apps.garmin.com/apps/92f29e12-74a9-439f-86f5-266e19cbc11e).
2. Sync your watch using **Garmin Connect** or **Garmin Express**.
3. On your Garmin device, open **Run** or **Track Run** → **Activity Settings** → **Data Screens**.
4. Choose a layout slot and assign **Connect IQ Fields** → **Pure Laps**.

---

## 🛠️ Building from Source

### Prerequisites
* [Visual Studio Code](https://visualstudio.com) with the **Monkey C** extension.
* [Garmin Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/) (SDK supporting API 1.3.0+) and a valid developer key.

### Build & Run
1. Clone the repository:
   ```bash
   git clone https://github.com
   cd GarminDatafieldPureLaps
   ```
2. Open the folder in **VS Code**.
3. Press `F5` (or run **Monkey C: Build for Device** from the Command Palette) to launch the Connect IQ Simulator.

---

## 📂 Project Structure

```text
GarminDatafieldPureLaps/
├── resources/        # App icons, strings, layouts, and settings XMLs
├── source/           # Monkey C (.mc) source code (PureLapsDataFieldView, etc.)
├── manifest.xml      # App metadata, API level (1.3.0), permissions, and target devices
└── monkey.jungle     # Build configuration and resource mapping
```

---

## 👤 Author

* **Anton Rudnev** (`@antonrudnev` / **endurolabs**)
* **Connect IQ Store:** [Pure Laps](https://apps.garmin.com/apps/92f29e12-74a9-439f-86f5-266e19cbc11e)
