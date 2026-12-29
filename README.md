# Masyair Ops: Armuzna Operator Simulation
![Lazarus Supported](https://img.shields.io/badge/Lazarus-Supported-blue.svg)
![FPC Supported](https://img.shields.io/badge/FPC-Supported-yellow.svg)
![BGRABitmap](https://img.shields.io/badge/Dependency-BGRABitmap-brightgreen.svg)

**Masyair Ops** is a desktop simulation built with **Lazarus / Free Pascal** and **BGRABitmap** that puts you in the role of a Hajj command-post operator managing the **Armuzna (Arafah–Muzdalifah–Mina)** corridor. You coordinate *taraddudi* shuttle bus fleets, *maktab* tent blocks, regular and high-risk (*Risti*) pilgrim groups, field support units, and emergency decisions to balance **Worship Accuracy**, **Safety**, and **Efficiency**.


<img width="793" height="421" alt="image" src="https://github.com/user-attachments/assets/1dccce22-9c0f-4bdc-8b09-c838f86a71c2" />

## Key Features

* **Interactive Armuzna Topological Map (BGRABitmap)**
  * Displays 4 core nodes (**Hotel Makkah**, **Arafah**, **Muzdalifah**, and **Mina**), 4 *taraddudi* corridors (`H-A`, `A-Z`, `Z-M`, `M-H`), and the **Murur Lane** dedicated to *Risti* pilgrims.
  * Includes illustrated Holy Land topography: 3D-shaded mountain relief, desert valley contours, the **Ka'bah**, **Al-Khaif Mosque**, **Al-Mash'ar Al-Haram Mosque**, **Jabal Rahmah**, and **Namirah Mosque**.
  * Visualizes tent blocks for **Maktab A, B, and C**, token queues at Muzdalifah (regular pills vs. *Risti* diamonds), moving buses, bus breakdowns, and active ambulances.
* **Dynamic Day–Night Cycle & Desert Weather**
  * The map canvas transitions smoothly based on simulation time into **dark mode** during *Mabit* night (`19:45–04:30`), moving through dawn (`04:30–06:30`), daytime (`06:30–17:30`), and dusk (`17:30–19:45`).
  * The night layer adds a deeper northern sky gradient, 18 twinkling stars, and a crescent moon, while node cards, buses, corridor labels, the legend, and surrounding LCL UI panels stay bright and legible with subtle warm glows around stations and vehicles.
  * Includes a heat haze tint and 40 animated desert sand particles that intensify as field temperatures climb.
* **Phase Timeline Bar & Incident Markers**
  * Tracks segmented progress across every pilgrimage phase (`Tarwiyah`, `Arafah`, `Muzdalifah - Mina`, `Nahar`, `Tasyrik 1–3`, through `Completed`), a time/weather period badge (*Mabit Night*, *Dawn*, *Daytime*, *Extreme Heat*, *Dusk*), and up to 16 diamond markers for triggered incidents and emergency escalations.
* **Scenario Selector (3 Challenge Presets)**
  * **Standard Armuzna Operations** (*NORMAL*): balanced capacity parameters for standard workflow practice.
  * **Extreme Heatwave** (*HARD*): tighter comfort limits across nodes (`90%` of base comfort capacity).
  * **Fleet & Congestion Crisis** (*EXTREME*): stricter comfort capacities at Muzdalifah (`80%`), Mina (`82%`), and Mina *maktab* tents (`85%`).
* **Fleet, Support Units & PKO Emergency Actions**
  * Bus reallocation/addition, **Murur Lane (*Risti*)** toggling, deployment of **Flow Marshals**, **Medical Teams**, and **Ambulances**, **Hydration Unit** activation, and **PKO** emergency interventions (*Reserve Bus*, *Priority Lane*, *Emergency Water*, *Extra Medical*, *Tanazul Wave*, *Quick Tow*).
* **Field Radio & Dispatch Log**
  * Toggleable bottom panel using a ring buffer of up to **120 timestamped entries** (phase transitions, operator actions, triggered events, and density escalations/stabilizations).
  * Supports an **Alerts Only** filter, click-to-jump selection that opens the contextual inspector for the referenced node/corridor/maktab, and exporting the chronological log to a `.txt` file.
* **Live Quality Trend Chart**
  * Embedded card filling the lower left sidebar, plotting up to **90 recent telemetry samples** across the three core indices (**Worship**, **Safety**, **Efficiency**) with 25%, 50%, and 75% reference lines.
* **Floating Inspector & *Risti* Highlighting**
  * Contextual info popup when clicking nodes, tent blocks, corridors, or *maktab* cards (can be toggled on/off), plus quick filtering and highlighting for *Risti* pilgrims.
* **Event Director & Debrief**
  * Dynamic field incidents that pause the simulation for trade-off decisions, an end-of-session debrief grading outcomes (*Optimal*, *Partial*, *Critical Failure*), and a rewind option back to the crisis snapshot.
* **Operations Logbook & Best Records**
  * Saves up to **100 completed sessions** locally to `data/logbook.json` next to the executable.
  * Displays best-score cards per scenario, a full session history grid, and **5 operator achievement badges**: *Zero Missed Wukuf*, *Risti Guardian*, *Heat Survivor*, *Fleet Crisis Master*, and *Optimal Commander*.
* **Bilingual UI (ID / EN) & Audio**
  * Live switching between Indonesian and English with an integrated glossary of Hajj and logistics terms, alongside ambient desert audio and sound effects with mute support.

## Scoring System

| Evaluation Index | Weight | Focus Area |
| :--- | :---: | :--- |
| **Worship Accuracy** | 45% | Validity of *Wukuf*, *Mabit*, and *Murur* / *Nafar* compliance |
| **Safety** | 35% | Medical response, heat/crowd wait times, and *Risti* protection |
| **Efficiency** | 20% | Bus rotation flow, Muzdalifah queuing, and resource usage |



