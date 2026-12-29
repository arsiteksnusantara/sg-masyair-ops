# Masyair Ops: Armuzna Operator Simulation
![Lazarus Supported](https://img.shields.io/badge/Lazarus-Supported-blue.svg)
![FPC Supported](https://img.shields.io/badge/FPC-Supported-yellow.svg)
![BGRABitmap](https://img.shields.io/badge/Dependency-BGRABitmap-brightgreen.svg)

# Masyair Ops: Armuzna Operator Simulation

A desktop simulation application modeling Hajj operational logistics across the **Armuzna** area (Arafah – Muzdalifah – Mina). Players act as command-post operators managing pilgrim movement across 4 core nodes (**Hotel Makkah**, **Arafah**, **Muzdalifah**, and **Mina**) and 3 maktabs (**A**, **B**, **C**) while balancing **Worship Accuracy** (45%), **Safety** (35%), and **Efficiency** (20%).

---

## Key Features

### 1. Armuzna Logistics Simulation & Operational Controls
- **Taraddudi Routes & Murur Lane:** 4 bus corridors (`H-A`, `A-Z`, `Z-M`, `M-H`) plus a dedicated **Murur Risti** bypass lane (for high-risk pilgrim groups) from Arafah toward Mina.
- **Fleet & Support Unit Allocation:** Bus additions and cross-maktab reallocation (`+1 Bus`), deployment of **Flow Marshals**, **Medical Teams**, **Ambulances**, and **Hydration Units**, along with **Emergency PKO** actions (*Reserve Bus*, *Priority Lane*, *Emergency Water*, *Extra Medical*, *Tanazul Wave*, and *Quick Tow*).
- **Time Controls & Dynamic Events:** Pause/resume, simulation speed controls (`1x`, `2x`, `4x`) driven by a fixed-timestep loop, field incident decision dialogs (*Event Director*), **Risti** filtering/highlighting, and crisis-point *snapshot & rewind* from the final debrief screen.
- **Bilingual UI & Audio:** Live **Indonesian / English** switching (`ID` / `EN`), built-in glossary (`F1`), and muteable ambience/SFX (`M`).

### 2. Scenario Selector (`S`)
Three difficulty presets accessible from **Application → Select Scenario...**:
- **Standard Armuzna Operations** (*Normal*) — Balanced weather, fleet, water reserves, and comfort capacities.
- **Extreme Heatwave** (*Hard*) — Tighter comfort capacities across Arafah, Muzdalifah, and Mina under harsher desert heat.
- **Fleet & Congestion Crisis** (*Extreme*) — Reduced comfort capacities at Muzdalifah, Mina, and individual maktab tent zones for heavier queue pressure.

### 3. Topographic Visuals & Day–Night Cycle (Map *Dark Mode*)
- **2D Holy Land Landscape:** Relief-shaded desert hills, valley contour lines, and stylized landmarks (Ka'bah, Al-Khaif Mosque, Al-Mash'ar Al-Haram Mosque, Namirah Mosque, and Jabal Rahmah).
- **Time-Driven Atmospheric Transitions:** The map shifts smoothly with the simulation clock (Dawn → Daytime → Dusk → Night). During night hours (~19:45–04:30), the map canvas transitions into a dark mode complete with twinkling stars and a crescent moon, while operational objects (nodes, tents, buses, ambulances, Murur lane, legend, and timeline) stay bright with subtle warm glows. Standard LCL panels keep their light desert palette for consistent readability.
- **Desert Weather Atmosphere:** Heat haze begins above `36.5°C`, accompanied by wind-blown sand particles that intensify in extreme heat (`>= 38°C`).
- **Phase Timeline:** A segmented progress bar from *Tarwiyah* through *Completed / Final Evaluation*, displaying crisis markers and the active time-of-day badge.

### 4. Field Radio & Dispatch Log (`L`)
- Backed by a static ring buffer (`120` entries) to avoid repeated heap allocations during simulation ticks.
- Automatically records phase transitions, operator actions, node/corridor congestion escalations and recoveries, incidents, and operator decisions.
- Includes an **Alerts Only** filter, **click-to-locate** navigation (selects the related node/corridor/maktab and opens the Inspector), and chronological **`.TXT` Export**.

### 5. Real-Time Quality Trend Chart
- A compact sidebar panel below the Maktab cards plotting **Worship Accuracy**, **Safety**, and **Efficiency** over time (up to `90` ring-buffer samples), paired with the current combined score and 25%, 50%, and 75% guide lines.

### 6. Operations Logbook & Best Records (`B`)
- Automatically persists completed runs locally to `data/logbook.json` (up to `100` most recent sessions).
- Displays **Best Records by Scenario**, a **Session History** grid, and **5 Operator Achievement Badges**:
  - *Zero Missed Wukuf*
  - *Risti Guardian*
  - *Heat Survivor*
  - *Fleet Crisis Master*
  - *Optimal Commander*

---

## Tech Stack

- **Language:** Object Pascal (`{$mode objfpc}{$H+}`) / Free Pascal Compiler (FPC)
- **IDE & UI Framework:** Lazarus (`LCLVersion 4.8.0.0`, LCL — tuned for Windows/Win32 palette and rendering behavior)
- **2D Graphics Engine:** `BGRABitmap` (`BGRABitmap`, `BGRABitmapTypes`) separating a cached static background layer from the dynamic frame buffer (targeting `~30 FPS`)
- **Data & Configuration:** `fpjson` & `jsonparser` (scenarios, event director, and `data/logbook.json`), `app.ini` configuration, and bilingual ID/EN localization (`uLocaleManager`)

---



## How to Build

### Prerequisites
1. **Lazarus IDE** with Free Pascal Compiler (the form metadata uses LCL `4.8.0.0`).
2. **`BGRABitmap`** installed in Lazarus:
   - Open **Package → Online Package Manager** in Lazarus.
   - Search for **BGRABitmap** (`bgrabitmappack.lpk`), click **Install**, and rebuild the IDE if prompted.

### Building in Lazarus IDE
1. Clone this repository or download the source archive.
2. Open the project `.lpi` file in Lazarus IDE.
3. Verify that all added units are registered under **Project → Project Inspector** (specifically `uFrameDispatchLog.pas`, `uFormScenarioSelect.pas`, `uFrameQualityChart.pas`, `uLogbookStore.pas`, and `uFormLogbook.pas`).
4. Place the runtime configuration files (`app.ini`, scenario/event JSON files, and any localization or audio assets) in the same directory as the compiled executable, since paths are loaded relative to `ExtractFilePath(ParamStr(0))`.
5. Run **Run → Build** (`Shift+F9`) to compile, then **Run → Run** (`F9`) to launch the simulation.

### CLI Build (`lazbuild`)
If `lazbuild` is available on your `PATH`, you can compile from a terminal by pointing it to the project's `.lpi` file (e.g., `lazbuild project_name.lpi`). The `data/logbook.json` file is created automatically next to the executable after the first completed run.

### Platform Notes
LCL color constants in `uThemePalette.pas` use the Win32 `$00BBGGRR` format, and the `TTopoRenderer` pipeline is tuned for Windows/Win32. Cross-platform builds through Lazarus/LCL are generally possible with additional verification of fonts, audio, and double buffering.


