unit uMasyairConst;

{$mode objfpc}{$H+}

interface

const
  // =========================================================================
  // Identitas Aplikasi & Path Relatif Default (Relatif terhadap folder bin\)
  // =========================================================================
  APP_NAME_DEFAULT       = 'Masyair Ops: Simulasi Operator Armuzna';
  APP_VERSION            = '1.0.0-mvp';
  DEFAULT_LANG           = 'id';
  FALLBACK_LANG          = 'id';

  PATH_CONFIG_INI        = 'asset\config\app.ini';
  PATH_SCENARIO_MVP      = 'asset\config\scenario_mvp_9zulhijjah.json';
  PATH_EVENTS_MVP        = 'asset\config\events_mvp.json';
  PATH_LANG_ID           = 'asset\config\lang_id.json';
  PATH_LANG_EN           = 'asset\config\lang_en.json';
  PATH_GLOSSARY_ID       = 'asset\config\glossary_id.json';
  PATH_GLOSSARY_EN       = 'asset\config\glossary_en.json';
  PATH_DB_DEFAULT        = 'asset\data\masyair_ops.db';
  DLL_SQLITE_DEFAULT     = 'sqlite3.dll';
  DLL_BASS_DEFAULT       = 'bass.dll';

  // =========================================================================
  // Batas Struktural Statis (Optimasi Memori & Array Tetap Win32)
  // =========================================================================
  MAKTAB_COUNT           = 3;
  NODE_COUNT             = 4;
  CORRIDOR_COUNT         = 4;
  TOTAL_GROUPS           = 200;
  PILGRIMS_PER_GROUP     = 45;
  TOTAL_PILGRIMS         = TOTAL_GROUPS * PILGRIMS_PER_GROUP; // 9.000 jemaah
  TOTAL_RISTI_GROUPS     = 48;
  TOTAL_REGULAR_GROUPS   = 152;

  INITIAL_ACTIVE_BUSES   = 24;
  MAX_RESERVE_BUSES      = 6;
  MAX_TOTAL_BUSES        = INITIAL_ACTIVE_BUSES + MAX_RESERVE_BUSES; // 30

  MAX_NOTIFY_CARDS       = 3;
  MAX_EVENT_CHOICES      = 3;
  MAX_PHASE_SNAPSHOTS    = 8;

  // =========================================================================
  // Profil Default 3 Maktab (A=0, B=1, C=2)
  // =========================================================================
  MAKTAB_A_GROUPS        = 68;
  MAKTAB_A_RISTI         = 15;
  MAKTAB_A_BUSES         = 8;
  MAKTAB_A_MINA_COMFORT  = 62;

  MAKTAB_B_GROUPS        = 64;
  MAKTAB_B_RISTI         = 23;
  MAKTAB_B_BUSES         = 9;
  MAKTAB_B_MINA_COMFORT  = 54;

  MAKTAB_C_GROUPS        = 68;
  MAKTAB_C_RISTI         = 10;
  MAKTAB_C_BUSES         = 7;
  MAKTAB_C_MINA_COMFORT  = 64;
  MAKTAB_C_HA_EXTRA_MIN  = 8.0;

  // =========================================================================
  // Waktu Simulasi, Fixed-Timestep & Batas Waktu Syar'i (dalam Menit)
  // =========================================================================
  MINUTES_PER_HOUR       = 60;
  MINUTES_PER_DAY        = 1440;

  SIM_FIXED_STEP_MIN     = 0.25;  // 1 tick logika = 15 detik waktu game
  SIM_MAX_REAL_DELTA_SEC = 0.10;  // Cegah lonjakan delta saat window di-drag
  SIM_SPEED_1X           = 1;
  SIM_SPEED_2X           = 2;
  SIM_SPEED_4X           = 4;

  // Batas waktu syar'i (hari Zulhijjah & menit sejak 00:00)
  DAY_TARWIYAH           = 8;
  DAY_ARAFAH             = 9;
  DAY_NAHAR              = 10;
  DAY_TASYRIK_1          = 11;
  DAY_TASYRIK_2          = 12;
  DAY_TASYRIK_3          = 13;

  MIN_WUKUF_ZAWAL        = 12 * 60 + 20; // 12:20 (9 Zulhijjah)
  MIN_ARAFAH_MAGHRIB     = 18 * 60 + 45; // 18:45 (9 Zulhijjah)
  MIN_MABIT_MIDNIGHT     = 0;            // 00:00 (10 Zulhijjah)
  MIN_WUKUF_FAJR_CUTOFF  = 4 * 60 + 15;  // 04:15 (10 Zulhijjah)
  MIN_NAFAR_AWAL_CUTOFF  = 18 * 60 + 45; // 18:45 (12 Zulhijjah)

  // Jendela default Vertical Slice MVP (9 Zulhijjah 19:00 - 10 Zulhijjah 10:00)
  MVP_START_DAY          = 9;
  MVP_START_MIN_OF_DAY   = 19 * 60;      // 1140
  MVP_END_DAY            = 10;
  MVP_END_MIN_OF_DAY     = 10 * 60;      // 600

  // =========================================================================
  // Kapasitas Simpul (Node) & Penalti Kepadatan
  // =========================================================================
  HOTEL_COMFORT_CAP      = 200;
  HOTEL_MAX_CAP          = 200;
  HOTEL_BAYS_PER_MAKTAB  = 2;

  ARAFAH_COMFORT_CAP     = 200;
  ARAFAH_MAX_CAP         = 200;
  ARAFAH_HEAT_FACTOR     = 0.30;

  MUZDALIFAH_COMFORT_CAP = 90;
  MUZDALIFAH_DRAIN_CAP   = 105;  // Di atas ini pemulihan berubah jadi pengurasan
  MUZDALIFAH_MAX_CAP     = 130;  // Memicu back-pressure ke gerbang Arafah
  MUZDALIFAH_SLOTS       = 4;    // Maks. 4 slot bus bongkar-muat paralel
  MUZDALIFAH_CROWD_MULT  = 1.40; // +40% durasi naik-turun saat padat

  MINA_COMFORT_CAP       = 180;  // 62 + 54 + 64 (defisit alami 20 rombongan)
  MINA_MAX_CAP           = 200;
  MINA_HEAT_FACTOR       = 0.35;

  // =========================================================================
  // Parameter Koridor Taraddudi (Waktu Tempuh Dasar & Kapasitas Paralel)
  // =========================================================================
  CORR_HA_BASE_MIN       = 20.0;
  CORR_HA_MAX_MIN        = 25.0;
  CORR_HA_CAP            = 10;

  CORR_AZ_BASE_MIN       = 15.0;
  CORR_AZ_MAX_MIN        = 20.0;
  CORR_AZ_CAP            = 8;

  CORR_ZM_BASE_MIN       = 18.0;
  CORR_ZM_MAX_MIN        = 22.0;
  CORR_ZM_CAP            = 6;     // Koridor terketat

  CORR_MH_BASE_MIN       = 22.0;
  CORR_MH_MAX_MIN        = 28.0;
  CORR_MH_CAP            = 8;

  // =========================================================================
  // Armada Bus, Kelelahan Kru & Kerusakan Mekanis
  // =========================================================================
  BUS_REPOSITION_MIN     = 12.0;  // Jeda realokasi lintas maktab tanpa penumpang
  BUS_FATIGUE_LOOPS      = 14;    // Ambang putaran beruntun tanpa istirahat
  BUS_BREAKDOWN_COND     = 45.0;  // Ambang kondisi mekanis rawan mogok (%)
  BUS_BREAKDOWN_RISK_X   = 2.0;
  BUS_REPAIR_REGULAR_MIN = 35.0;
  BUS_REPAIR_TOW_MIN     = 10.0;
  BUS_CREW_REST_RATIO    = 0.30;
  BUS_CREW_REST_MIN      = 45.0;

  // =========================================================================
  // Profil Rombongan (Reguler vs Risti)
  // =========================================================================
  REG_BOARD_MIN          = 6.0;
  REG_ALIGHT_MIN         = 5.0;
  REG_MARSHAL_BOARD_MIN  = 4.0;
  REG_MARSHAL_ALIGHT_MIN = 3.0;
  REG_STAMINA_LOSS_HR    = 6.0;   // % per jam di area terbuka >= 40°C
  REG_HYDRATION_LOSS_HR  = 7.0;
  REG_RECOVERY_HR        = 8.0;   // % per jam di tenda nyaman
  REG_MED_THRESHOLD      = 25.0;

  RISTI_BOARD_MIN        = 11.0;
  RISTI_ALIGHT_MIN       = 10.0;
  RISTI_MARSHAL_BOARD_MIN  = 5.0;
  RISTI_MARSHAL_ALIGHT_MIN = 5.0;
  RISTI_STAMINA_LOSS_HR  = 11.0;  // % per jam di area terbuka >= 40°C
  RISTI_HYDRATION_LOSS_HR = 10.0;
  RISTI_RECOVERY_HR      = 4.0;
  RISTI_MED_THRESHOLD    = 40.0;

  HEAT_OPEN_THRESHOLD_C  = 40.0;

  // =========================================================================
  // Tim Pendukung & Medis Lapangan
  // =========================================================================
  FLOW_MARSHAL_TOTAL     = 9;
  FLOW_MARSHAL_MAX_NODE  = 2;
  FLOW_MARSHAL_SPEEDUP   = 0.40;

  MEDICAL_TEAM_TOTAL     = 6;
  MEDICAL_TREAT_MIN      = 20.0;
  MEDICAL_TRANSIT_MIN    = 15.0;
  MEDICAL_TRANSIT_MAX    = 25.0;

  AMBULANCE_TOTAL        = 4;
  AMBULANCE_REFERRAL_MIN = 35.0;
  AMBULANCE_REFERRAL_MAX = 45.0;
  SEVERE_DEADLINE_MIN    = 40.0;  // Batas tanggap kasus berat

  // =========================================================================
  // Logistik Hidrasi, Kebijakan Murur/Tanazul & Biaya PKO
  // =========================================================================
  HYDRATION_INIT_MVP     = 96;
  HYDRATION_INIT_FULL    = 120;
  HYDRATION_RESUPPLY     = 40;
  HYDRATION_ACT_COST     = 12;
  HYDRATION_LOSS_MULT    = 0.50;
  HYDRATION_DUR_MIN      = 360.0; // 6 jam waktu game

  PKO_INITIAL            = 100;
  PKO_EFFICIENCY_RESERVE = 10;
  PKO_COST_RESERVE_BUS   = 15;
  PKO_COST_PRIORITY_LANE = 12;
  PKO_COST_EMERG_WATER   = 8;
  PKO_COST_EXTRA_MED     = 18;
  PKO_COST_TANAZUL       = 10;
  PKO_COST_QUICK_TOW     = 6;

  PKO_PRIORITY_DUR_MIN   = 180.0; // 3 jam waktu game
  PKO_EMERG_WATER_GAIN   = 25;
  PKO_EXTRA_MED_DUR_MIN  = 1440.0;
  PKO_EXTRA_MED_MAX_USE  = 2;
  TANAZUL_MAX_GROUPS     = 8;
  TANAZUL_STAMINA_TRIG   = 35.0;

  MURUR_BASE_QUOTA       = 48;
  MURUR_CYCLE_MIN        = 35.0;
  NORMAL_CYCLE_MIN       = 50.0;
  MURUR_VIOLATION_PENALTY = 4.0;

  // =========================================================================
  // Bobot Indeks Evaluasi & Ambang Hasil Akhir (Skala 0..100)
  // =========================================================================
  WEIGHT_WORSHIP         = 0.45;
  WEIGHT_SAFETY          = 0.35;
  WEIGHT_EFFICIENCY      = 0.20;

  SCORE_OPTIMAL_MIN      = 85.0;
  SCORE_OPTIMAL_EACH_MIN = 75.0;
  SCORE_PARTIAL_MIN      = 60.0;
  CRITICAL_SEVERE_MAX    = 5;
  CRITICAL_SAFETY_MIN    = 30.0;

  PENALTY_MISS_WUKUF     = 18.0;
  PENALTY_LATE_NAFAR     = 1.5;
  PENALTY_SEVERE_DELAYED = 6.0;
  GRIDLOCK_GRACE_MIN     = 30.0;
  GRIDLOCK_PENALTY_10MIN = 1.5;

  // =========================================================================
  // Batas Status Visual 4 Tingkat (Antrean / Kepadatan)
  // =========================================================================
  STATUS_CAUTION_RATIO   = 0.60;
  STATUS_CRITICAL_RATIO  = 0.80;
  STATUS_EMERGENCY_RATIO = 0.95;

  // =========================================================================
  // Default Tampilan, Audio & Database (Fallback jika app.ini absen)
  // =========================================================================
  DEFAULT_WIN_WIDTH      = 1280;
  DEFAULT_WIN_HEIGHT     = 720;
  DEFAULT_FPS_ACTIVE     = 30;
  DEFAULT_FPS_PAUSED     = 10;
  DEFAULT_HUD_REFRESH_MS = 220;
  DEFAULT_DB_FLUSH_SEC   = 8;
  DEFAULT_AUDIO_RATE     = 44100;

implementation

end.

