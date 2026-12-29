unit uConfigLoader;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, IniFiles, fpjson, jsonparser,
  uMasyairConst, uMasyairTypes;

// Resolusi path aset relatif terhadap folder executable (bin\)
function ResolveAssetPath(const ABaseDir, ARelPath: string): string;

// Inisialisasi nilai bawaan (fallback aman jika file konfigurasi tidak ada)
procedure InitDefaultAppConfig(out AConfig: TAppConfig);
procedure InitDefaultScenarioConfig(out AScenario: TScenarioConfig);
procedure InitDefaultEventDirectorConfig(out ADirector: TEventDirectorConfig);

// Muat & simpan konfigurasi aplikasi (app.ini)
function LoadAppConfig(const ABaseDir: string; out AConfig: TAppConfig;
  const AIniRelPath: string = PATH_CONFIG_INI): Boolean;
function SaveAppLanguage(const ABaseDir, ALangCode: string;
  const AIniRelPath: string = PATH_CONFIG_INI): Boolean;

// Muat skenario simulasi & daftar gangguan dinamis (JSON)
function LoadScenarioConfig(const ABaseDir, ARelPath: string;
  out AScenario: TScenarioConfig): Boolean;
function LoadEventDirectorConfig(const ABaseDir, ARelPath: string;
  out ADirector: TEventDirectorConfig): Boolean;

implementation

var
  InvariantFS: TFormatSettings;

function ResolveAssetPath(const ABaseDir, ARelPath: string): string;
begin
  if ARelPath = '' then
    Exit('');
  // Deteksi path absolut Windows (C:\...) atau UNC (\\...)
  if ((Length(ARelPath) >= 2) and (ARelPath[2] = ':')) or
     ((Length(ARelPath) >= 2) and (ARelPath[1] = '\') and (ARelPath[2] = '\')) then
    Result := ARelPath
  else
    Result := ExpandFileName(IncludeTrailingPathDelimiter(ABaseDir) + ARelPath);
end;

// Parsing float dari INI independen terhadap regional setting OS (selalu titik)
function ReadIniFloatInv(AIni: TIniFile; const ASection, AIdent: string;
  ADefault: Double): Double;
var
  Raw: string;
begin
  Raw := Trim(AIni.ReadString(ASection, AIdent, ''));
  if Raw = '' then
    Exit(ADefault);
  Result := StrToFloatDef(Raw, ADefault, InvariantFS);
end;

function ReadIniBool01(AIni: TIniFile; const ASection, AIdent: string;
  ADefault: Boolean): Boolean;
var
  DefInt: Integer;
begin
  if ADefault then DefInt := 1 else DefInt := 0;
  Result := AIni.ReadInteger(ASection, AIdent, DefInt) <> 0;
end;

// Helper JSON aman terhadap perbedaan tipe integer/float maupun key hilang
function JsonObj(AParent: TJSONObject; const AKey: string): TJSONObject;
var
  D: TJSONData;
begin
  Result := nil;
  if AParent = nil then Exit;
  D := AParent.Find(AKey);
  if (D <> nil) and (D.JSONType = jtObject) then
    Result := TJSONObject(D);
end;

function JsonArr(AParent: TJSONObject; const AKey: string): TJSONArray;
var
  D: TJSONData;
begin
  Result := nil;
  if AParent = nil then Exit;
  D := AParent.Find(AKey);
  if (D <> nil) and (D.JSONType = jtArray) then
    Result := TJSONArray(D);
end;

function JsonFloat(AParent: TJSONObject; const AKey: string;
  ADefault: Double): Double;
var
  D: TJSONData;
begin
  Result := ADefault;
  if AParent = nil then Exit;
  D := AParent.Find(AKey);
  if (D <> nil) and (D.JSONType = jtNumber) then
    Result := D.AsFloat;
end;

function JsonInt(AParent: TJSONObject; const AKey: string;
  ADefault: Integer): Integer;
var
  D: TJSONData;
begin
  Result := ADefault;
  if AParent = nil then Exit;
  D := AParent.Find(AKey);
  if (D <> nil) and (D.JSONType = jtNumber) then
    Result := D.AsInteger;
end;

function JsonBool(AParent: TJSONObject; const AKey: string;
  ADefault: Boolean): Boolean;
var
  D: TJSONData;
begin
  Result := ADefault;
  if AParent = nil then Exit;
  D := AParent.Find(AKey);
  if (D <> nil) and (D.JSONType = jtBoolean) then
    Result := D.AsBoolean;
end;

function JsonStr(AParent: TJSONObject; const AKey: string;
  const ADefault: string = ''): string;
var
  D: TJSONData;
begin
  Result := ADefault;
  if AParent = nil then Exit;
  D := AParent.Find(AKey);
  if (D <> nil) and (D.JSONType = jtString) then
    Result := D.AsString;
end;

function ParseDeadlineObj(AParent: TJSONObject; const AKey: string;
  ADefaultTotalMin: Double): Double;
var
  Obj: TJSONObject;
begin
  Obj := JsonObj(AParent, AKey);
  if Obj = nil then
    Exit(ADefaultTotalMin);
  Result := MakeTotalGameMin(
    JsonInt(Obj, 'day', DAY_ARAFAH),
    JsonInt(Obj, 'hour', 0),
    JsonInt(Obj, 'minute', 0)
  );
end;

procedure InitDefaultAppConfig(out AConfig: TAppConfig);
begin
  FillChar(AConfig, SizeOf(AConfig), 0);
  // [Application]
  AConfig.Title := APP_NAME_DEFAULT;
  AConfig.Version := APP_VERSION;
  AConfig.Language := DEFAULT_LANG;
  AConfig.ActiveScenario := PATH_SCENARIO_MVP;
  AConfig.EventsFile := PATH_EVENTS_MVP;
  AConfig.SingleInstance := True;
  // [Localization]
  AConfig.LangFileID := PATH_LANG_ID;
  AConfig.LangFileEN := PATH_LANG_EN;
  AConfig.GlossaryFileID := PATH_GLOSSARY_ID;
  AConfig.GlossaryFileEN := PATH_GLOSSARY_EN;
  AConfig.FallbackLanguage := FALLBACK_LANG;
  // [Display]
  AConfig.WindowWidth := DEFAULT_WIN_WIDTH;
  AConfig.WindowHeight := DEFAULT_WIN_HEIGHT;
  AConfig.MinWidth := DEFAULT_WIN_WIDTH;
  AConfig.MinHeight := DEFAULT_WIN_HEIGHT;
  AConfig.StartMaximized := False;
  AConfig.Scaled := True;
  AConfig.TargetFPSActive := DEFAULT_FPS_ACTIVE;
  AConfig.TargetFPSPaused := DEFAULT_FPS_PAUSED;
  AConfig.HUDRefreshMs := DEFAULT_HUD_REFRESH_MS;
  AConfig.SleepMsActive := 1;
  AConfig.SleepMsPaused := 20;
  AConfig.FontName := 'Segoe UI';
  AConfig.FontNameMono := 'Consolas';
  AConfig.ShowLegend := True;
  AConfig.ShowCorridorLabels := True;
  // [Simulation]
  AConfig.FixedStepGameMin := SIM_FIXED_STEP_MIN;
  AConfig.MaxRealDeltaSec := SIM_MAX_REAL_DELTA_SEC;
  AConfig.DefaultSpeed := SIM_SPEED_1X;
  AConfig.MinSpeed := SIM_SPEED_1X;
  AConfig.MaxSpeed := SIM_SPEED_4X;
  AConfig.StartPaused := True;
  AConfig.AutoPauseOnCriticalEvent := True;
  AConfig.AutoSaveSnapshotOnPhase := True;
  AConfig.CriticalAlertRepeatSec := 6;
  // [Database]
  AConfig.DBLibraryFile := DLL_SQLITE_DEFAULT;
  AConfig.DatabasePath := PATH_DB_DEFAULT;
  AConfig.DBJournalMode := 'WAL';
  AConfig.DBSynchronous := 'NORMAL';
  AConfig.DBCacheSizeKB := 2048;
  AConfig.DBFlushIntervalSec := DEFAULT_DB_FLUSH_SEC;
  AConfig.DBLogTelemetry := True;
  AConfig.DBTelemetryStepGameMin := 10;
  AConfig.DBMaxHistorySessions := 50;
  // [Audio]
  AConfig.AudioEnabled := True;
  AConfig.AudioMuted := False;
  AConfig.AudioLibraryFile := DLL_BASS_DEFAULT;
  AConfig.AudioDeviceIndex := -1;
  AConfig.AudioSampleRate := DEFAULT_AUDIO_RATE;
  AConfig.MasterVolume := 0.85;
  AConfig.AmbienceVolume := 0.35;
  AConfig.AmbiencePausedVolume := 0.22;
  AConfig.SfxVolume := 0.75;
  AConfig.CrossfadeMs := 350;
  AConfig.AmbienceDesertFile := 'asset\audio\ambience_desert.mp3';
  AConfig.AmbiencePausedFile := 'asset\audio\ambience_paused.mp3';
  AConfig.SfxRoutineFile := 'asset\audio\sfx_chime_routine.mp3';
  AConfig.SfxCautionFile := 'asset\audio\sfx_alert_caution.mp3';
  AConfig.SfxCriticalFile := 'asset\audio\sfx_bell_critical.mp3';
  AConfig.SfxClickFile := 'asset\audio\sfx_ui_click.mp3';
  // [Debug]
  AConfig.DebugEnabled := False;
  AConfig.WriteLogFile := False;
  AConfig.LogFile := 'asset\data\masyair_ops.log';
  AConfig.ShowPerfOverlay := False;
end;

procedure InitDefaultScenarioConfig(out AScenario: TScenarioConfig);
begin
  FillChar(AScenario, SizeOf(AScenario), 0);
  AScenario.ScenarioID := 'mvp_9zulhijjah_crisis';
  AScenario.Version := APP_VERSION;
  AScenario.Mode := 'vertical_slice_crisis';
  AScenario.TitleKey := 'phase.muzdalifah_mina';
  AScenario.EventsFile := 'events_mvp.json';

  AScenario.StartTotalMin := MakeTotalGameMinFromDayMin(MVP_START_DAY, MVP_START_MIN_OF_DAY);
  AScenario.EndTotalMin := MakeTotalGameMinFromDayMin(MVP_END_DAY, MVP_END_MIN_OF_DAY);
  AScenario.WukufZawalMin := MakeTotalGameMinFromDayMin(DAY_ARAFAH, MIN_WUKUF_ZAWAL);
  AScenario.ArafahMaghribMin := MakeTotalGameMinFromDayMin(DAY_ARAFAH, MIN_ARAFAH_MAGHRIB);
  AScenario.MabitMidnightMin := MakeTotalGameMinFromDayMin(DAY_NAHAR, MIN_MABIT_MIDNIGHT);
  AScenario.WukufFajrCutoffMin := MakeTotalGameMinFromDayMin(DAY_NAHAR, MIN_WUKUF_FAJR_CUTOFF);
  AScenario.NafarAwalCutoffMin := MakeTotalGameMinFromDayMin(DAY_TASYRIK_2, MIN_NAFAR_AWAL_CUTOFF);
  AScenario.AllWukufValidOnStart := True;

  // Fase default Vertical Slice MVP
  SetLength(AScenario.Phases, 2);
  AScenario.Phases[0].Phase := phMuzdalifahMina;
  AScenario.Phases[0].LabelKey := 'phase.muzdalifah_mina';
  AScenario.Phases[0].StartTotalMin := MakeTotalGameMinFromDayMin(9, 1140);
  AScenario.Phases[0].EndTotalMin := MakeTotalGameMinFromDayMin(10, 450);
  AScenario.Phases[0].GameHoursPerRealMin := 1.05;
  AScenario.Phases[0].SnapshotOnEnter := True;

  AScenario.Phases[1].Phase := phNahar;
  AScenario.Phases[1].LabelKey := 'phase.nahar';
  AScenario.Phases[1].StartTotalMin := MakeTotalGameMinFromDayMin(10, 450);
  AScenario.Phases[1].EndTotalMin := MakeTotalGameMinFromDayMin(10, 600);
  AScenario.Phases[1].GameHoursPerRealMin := 1.25;
  AScenario.Phases[1].SnapshotOnEnter := True;

  // Kurva suhu minimal
  SetLength(AScenario.TempCurve, 3);
  AScenario.TempCurve[0].TotalMin := MakeTotalGameMinFromDayMin(9, 1140);
  AScenario.TempCurve[0].TempC := 37.0;
  AScenario.TempCurve[1].TotalMin := MakeTotalGameMinFromDayMin(10, 300);
  AScenario.TempCurve[1].TempC := 29.0;
  AScenario.TempCurve[2].TotalMin := MakeTotalGameMinFromDayMin(10, 600);
  AScenario.TempCurve[2].TempC := 43.0;

  // Profil 3 Maktab
  AScenario.Maktabs[mkA].ID := mkA;
  AScenario.Maktabs[mkA].NameKey := 'sidebar.maktab_a';
  AScenario.Maktabs[mkA].ZoneKey := 'sidebar.maktab_a_zone';
  AScenario.Maktabs[mkA].TotalGroups := MAKTAB_A_GROUPS;
  AScenario.Maktabs[mkA].RistiGroups := MAKTAB_A_RISTI;
  AScenario.Maktabs[mkA].RegularGroups := MAKTAB_A_GROUPS - MAKTAB_A_RISTI;
  AScenario.Maktabs[mkA].InitialBuses := MAKTAB_A_BUSES;
  AScenario.Maktabs[mkA].MinaComfortCap := MAKTAB_A_MINA_COMFORT;
  AScenario.Maktabs[mkA].HotelLoadingBays := HOTEL_BAYS_PER_MAKTAB;
  AScenario.Maktabs[mkA].InitialStaminaReg := 84;
  AScenario.Maktabs[mkA].InitialStaminaRisti := 74;
  AScenario.Maktabs[mkA].InitialHydration := 82;

  AScenario.Maktabs[mkB].ID := mkB;
  AScenario.Maktabs[mkB].NameKey := 'sidebar.maktab_b';
  AScenario.Maktabs[mkB].ZoneKey := 'sidebar.maktab_b_zone';
  AScenario.Maktabs[mkB].TotalGroups := MAKTAB_B_GROUPS;
  AScenario.Maktabs[mkB].RistiGroups := MAKTAB_B_RISTI;
  AScenario.Maktabs[mkB].RegularGroups := MAKTAB_B_GROUPS - MAKTAB_B_RISTI;
  AScenario.Maktabs[mkB].InitialBuses := MAKTAB_B_BUSES;
  AScenario.Maktabs[mkB].MinaComfortCap := MAKTAB_B_MINA_COMFORT;
  AScenario.Maktabs[mkB].HotelLoadingBays := HOTEL_BAYS_PER_MAKTAB;
  AScenario.Maktabs[mkB].InitialStaminaReg := 78;
  AScenario.Maktabs[mkB].InitialStaminaRisti := 60;
  AScenario.Maktabs[mkB].InitialHydration := 76;

  AScenario.Maktabs[mkC].ID := mkC;
  AScenario.Maktabs[mkC].NameKey := 'sidebar.maktab_c';
  AScenario.Maktabs[mkC].ZoneKey := 'sidebar.maktab_c_zone';
  AScenario.Maktabs[mkC].TotalGroups := MAKTAB_C_GROUPS;
  AScenario.Maktabs[mkC].RistiGroups := MAKTAB_C_RISTI;
  AScenario.Maktabs[mkC].RegularGroups := MAKTAB_C_GROUPS - MAKTAB_C_RISTI;
  AScenario.Maktabs[mkC].InitialBuses := MAKTAB_C_BUSES;
  AScenario.Maktabs[mkC].MinaComfortCap := MAKTAB_C_MINA_COMFORT;
  AScenario.Maktabs[mkC].HotelLoadingBays := HOTEL_BAYS_PER_MAKTAB;
  AScenario.Maktabs[mkC].HAExtraTravelMin := MAKTAB_C_HA_EXTRA_MIN;
  AScenario.Maktabs[mkC].InitialStaminaReg := 82;
  AScenario.Maktabs[mkC].InitialStaminaRisti := 70;
  AScenario.Maktabs[mkC].InitialHydration := 80;

  // Profil 4 Simpul
  AScenario.Nodes[ndHotelMakkah].ID := ndHotelMakkah;
  AScenario.Nodes[ndHotelMakkah].NameKey := 'node.hotel_makkah';
  AScenario.Nodes[ndHotelMakkah].ComfortCap := HOTEL_COMFORT_CAP;
  AScenario.Nodes[ndHotelMakkah].MaxCap := HOTEL_MAX_CAP;
  AScenario.Nodes[ndHotelMakkah].ParallelSlots := 6;
  AScenario.Nodes[ndHotelMakkah].RecoveryAllowed := True;

  AScenario.Nodes[ndArafah].ID := ndArafah;
  AScenario.Nodes[ndArafah].NameKey := 'node.arafah';
  AScenario.Nodes[ndArafah].ComfortCap := ARAFAH_COMFORT_CAP;
  AScenario.Nodes[ndArafah].MaxCap := ARAFAH_MAX_CAP;
  AScenario.Nodes[ndArafah].ParallelSlots := 6;
  AScenario.Nodes[ndArafah].HeatStaminaFactor := ARAFAH_HEAT_FACTOR;
  AScenario.Nodes[ndArafah].RecoveryAllowed := True;

  AScenario.Nodes[ndMuzdalifah].ID := ndMuzdalifah;
  AScenario.Nodes[ndMuzdalifah].NameKey := 'node.muzdalifah';
  AScenario.Nodes[ndMuzdalifah].ComfortCap := MUZDALIFAH_COMFORT_CAP;
  AScenario.Nodes[ndMuzdalifah].CrowdDrainThreshold := MUZDALIFAH_DRAIN_CAP;
  AScenario.Nodes[ndMuzdalifah].CrowdBoardPenaltyFactor := MUZDALIFAH_CROWD_MULT;
  AScenario.Nodes[ndMuzdalifah].MaxCap := MUZDALIFAH_MAX_CAP;
  AScenario.Nodes[ndMuzdalifah].ParallelSlots := MUZDALIFAH_SLOTS;
  AScenario.Nodes[ndMuzdalifah].OpenArea := True;
  AScenario.Nodes[ndMuzdalifah].HeatStaminaFactor := 1.0;

  AScenario.Nodes[ndMina].ID := ndMina;
  AScenario.Nodes[ndMina].NameKey := 'node.mina';
  AScenario.Nodes[ndMina].ComfortCap := MINA_COMFORT_CAP;
  AScenario.Nodes[ndMina].MaxCap := MINA_MAX_CAP;
  AScenario.Nodes[ndMina].ParallelSlots := 6;
  AScenario.Nodes[ndMina].HeatStaminaFactor := MINA_HEAT_FACTOR;
  AScenario.Nodes[ndMina].RecoveryAllowed := True;

  // Profil 4 Koridor
  AScenario.Corridors[crHA].ID := crHA;
  AScenario.Corridors[crHA].FromNode := ndHotelMakkah;
  AScenario.Corridors[crHA].ToNode := ndArafah;
  AScenario.Corridors[crHA].LabelKey := 'corridor.ha';
  AScenario.Corridors[crHA].TravelMinBase := CORR_HA_BASE_MIN;
  AScenario.Corridors[crHA].TravelMinMax := CORR_HA_MAX_MIN;
  AScenario.Corridors[crHA].ParallelCap := CORR_HA_CAP;

  AScenario.Corridors[crAZ].ID := crAZ;
  AScenario.Corridors[crAZ].FromNode := ndArafah;
  AScenario.Corridors[crAZ].ToNode := ndMuzdalifah;
  AScenario.Corridors[crAZ].LabelKey := 'corridor.az';
  AScenario.Corridors[crAZ].TravelMinBase := CORR_AZ_BASE_MIN;
  AScenario.Corridors[crAZ].TravelMinMax := CORR_AZ_MAX_MIN;
  AScenario.Corridors[crAZ].ParallelCap := CORR_AZ_CAP;

  AScenario.Corridors[crZM].ID := crZM;
  AScenario.Corridors[crZM].FromNode := ndMuzdalifah;
  AScenario.Corridors[crZM].ToNode := ndMina;
  AScenario.Corridors[crZM].LabelKey := 'corridor.zm';
  AScenario.Corridors[crZM].TravelMinBase := CORR_ZM_BASE_MIN;
  AScenario.Corridors[crZM].TravelMinMax := CORR_ZM_MAX_MIN;
  AScenario.Corridors[crZM].ParallelCap := CORR_ZM_CAP;
  AScenario.Corridors[crZM].SupportsMurur := True;

  AScenario.Corridors[crMH].ID := crMH;
  AScenario.Corridors[crMH].FromNode := ndMina;
  AScenario.Corridors[crMH].ToNode := ndHotelMakkah;
  AScenario.Corridors[crMH].LabelKey := 'corridor.mh';
  AScenario.Corridors[crMH].TravelMinBase := CORR_MH_BASE_MIN;
  AScenario.Corridors[crMH].TravelMinMax := CORR_MH_MAX_MIN;
  AScenario.Corridors[crMH].ParallelCap := CORR_MH_CAP;

  // Profil Rombongan
  AScenario.GroupProfiles[gtRegular].BoardingMin := REG_BOARD_MIN;
  AScenario.GroupProfiles[gtRegular].AlightingMin := REG_ALIGHT_MIN;
  AScenario.GroupProfiles[gtRegular].MarshalBoardingMin := REG_MARSHAL_BOARD_MIN;
  AScenario.GroupProfiles[gtRegular].MarshalAlightingMin := REG_MARSHAL_ALIGHT_MIN;
  AScenario.GroupProfiles[gtRegular].OpenHeatStaminaLossPerHr := REG_STAMINA_LOSS_HR;
  AScenario.GroupProfiles[gtRegular].OpenHeatHydrationLossPerHr := REG_HYDRATION_LOSS_HR;
  AScenario.GroupProfiles[gtRegular].TentComfortRecoveryPerHr := REG_RECOVERY_HR;
  AScenario.GroupProfiles[gtRegular].MedicalRiskStaminaThreshold := REG_MED_THRESHOLD;

  AScenario.GroupProfiles[gtRisti].BoardingMin := RISTI_BOARD_MIN;
  AScenario.GroupProfiles[gtRisti].AlightingMin := RISTI_ALIGHT_MIN;
  AScenario.GroupProfiles[gtRisti].MarshalBoardingMin := RISTI_MARSHAL_BOARD_MIN;
  AScenario.GroupProfiles[gtRisti].MarshalAlightingMin := RISTI_MARSHAL_ALIGHT_MIN;
  AScenario.GroupProfiles[gtRisti].OpenHeatStaminaLossPerHr := RISTI_STAMINA_LOSS_HR;
  AScenario.GroupProfiles[gtRisti].OpenHeatHydrationLossPerHr := RISTI_HYDRATION_LOSS_HR;
  AScenario.GroupProfiles[gtRisti].TentComfortRecoveryPerHr := RISTI_RECOVERY_HR;
  AScenario.GroupProfiles[gtRisti].MedicalRiskStaminaThreshold := RISTI_MED_THRESHOLD;
  AScenario.GroupProfiles[gtRisti].MururEligible := True;
  AScenario.GroupProfiles[gtRisti].TanazulPriority := True;

  // Distribusi awal fallback (total = 200 rombongan)
  AScenario.InitialDist[ndArafah, mkA].RegularCount := 26;
  AScenario.InitialDist[ndArafah, mkA].RistiCount := 8;
  AScenario.InitialDist[ndArafah, mkB].RegularCount := 19;
  AScenario.InitialDist[ndArafah, mkB].RistiCount := 13;
  AScenario.InitialDist[ndArafah, mkC].RegularCount := 29;
  AScenario.InitialDist[ndArafah, mkC].RistiCount := 5;

  AScenario.InitialDist[ndMuzdalifah, mkA].RegularCount := 24;
  AScenario.InitialDist[ndMuzdalifah, mkA].RistiCount := 6;
  AScenario.InitialDist[ndMuzdalifah, mkB].RegularCount := 19;
  AScenario.InitialDist[ndMuzdalifah, mkB].RistiCount := 9;
  AScenario.InitialDist[ndMuzdalifah, mkC].RegularCount := 26;
  AScenario.InitialDist[ndMuzdalifah, mkC].RistiCount := 4;

  AScenario.InitialDist[ndMina, mkA].RegularCount := 3;
  AScenario.InitialDist[ndMina, mkA].RistiCount := 1;
  AScenario.InitialDist[ndMina, mkB].RegularCount := 3;
  AScenario.InitialDist[ndMina, mkB].RistiCount := 1;
  AScenario.InitialDist[ndMina, mkC].RegularCount := 3;
  AScenario.InitialDist[ndMina, mkC].RistiCount := 1;

  // Armada & sumber daya
  AScenario.FatiguedBusCount := 7;
  AScenario.FatiguedCondMin := 55;
  AScenario.FatiguedCondMax := 68;
  AScenario.FatiguedInitLoops := 11;
  AScenario.HealthyCondMin := 88;
  AScenario.HealthyCondMax := 100;
  AScenario.HealthyInitLoops := 4;
  AScenario.InitialHydration := HYDRATION_INIT_MVP;
  AScenario.InitialPKO := PKO_INITIAL;
  AScenario.MururDefaultEnabled := False;
end;

procedure InitDefaultEventDirectorConfig(out ADirector: TEventDirectorConfig);
begin
  FillChar(ADirector, SizeOf(ADirector), 0);
  ADirector.Enabled := True;
  ADirector.MinIntervalGameMin := 65.0;
  ADirector.MaxActiveDialogs := 1;
  ADirector.MaxNotifyCards := MAX_NOTIFY_CARDS;
  ADirector.MaxEventsPerSession := 5;
  ADirector.AutoPauseOnEvent := True;
  ADirector.GracePeriodStartGameMin := 30.0;
  ADirector.SeedDeterministic := True;
  SetLength(ADirector.Events, 0);
end;

function LoadAppConfig(const ABaseDir: string; out AConfig: TAppConfig;
  const AIniRelPath: string): Boolean;
var
  FullPath: string;
  Ini: TIniFile;
begin
  InitDefaultAppConfig(AConfig);
  FullPath := ResolveAssetPath(ABaseDir, AIniRelPath);
  if (FullPath = '') or (not FileExists(FullPath)) then
    Exit(False);

  Ini := TIniFile.Create(FullPath);
  try
    // [Application]
    AConfig.Title := Ini.ReadString('Application', 'Title', AConfig.Title);
    AConfig.Version := Ini.ReadString('Application', 'Version', AConfig.Version);
    AConfig.Language := LowerCase(Trim(Ini.ReadString('Application', 'Language', AConfig.Language)));
    AConfig.ActiveScenario := Ini.ReadString('Application', 'ActiveScenario', AConfig.ActiveScenario);
    AConfig.EventsFile := Ini.ReadString('Application', 'EventsFile', AConfig.EventsFile);
    AConfig.SingleInstance := ReadIniBool01(Ini, 'Application', 'SingleInstance', AConfig.SingleInstance);

    // [Localization]
    AConfig.LangFileID := Ini.ReadString('Localization', 'LangFileID', AConfig.LangFileID);
    AConfig.LangFileEN := Ini.ReadString('Localization', 'LangFileEN', AConfig.LangFileEN);
    AConfig.GlossaryFileID := Ini.ReadString('Localization', 'GlossaryFileID', AConfig.GlossaryFileID);
    AConfig.GlossaryFileEN := Ini.ReadString('Localization', 'GlossaryFileEN', AConfig.GlossaryFileEN);
    AConfig.FallbackLanguage := LowerCase(Trim(Ini.ReadString('Localization', 'FallbackLanguage', AConfig.FallbackLanguage)));

    // [Display]
    AConfig.WindowWidth := Ini.ReadInteger('Display', 'WindowWidth', AConfig.WindowWidth);
    AConfig.WindowHeight := Ini.ReadInteger('Display', 'WindowHeight', AConfig.WindowHeight);
    AConfig.MinWidth := Ini.ReadInteger('Display', 'MinWidth', AConfig.MinWidth);
    AConfig.MinHeight := Ini.ReadInteger('Display', 'MinHeight', AConfig.MinHeight);
    AConfig.StartMaximized := ReadIniBool01(Ini, 'Display', 'StartMaximized', AConfig.StartMaximized);
    AConfig.Scaled := ReadIniBool01(Ini, 'Display', 'Scaled', AConfig.Scaled);
    AConfig.TargetFPSActive := Ini.ReadInteger('Display', 'TargetFPSActive', AConfig.TargetFPSActive);
    AConfig.TargetFPSPaused := Ini.ReadInteger('Display', 'TargetFPSPaused', AConfig.TargetFPSPaused);
    AConfig.HUDRefreshMs := Ini.ReadInteger('Display', 'HUDRefreshMs', AConfig.HUDRefreshMs);
    AConfig.SleepMsActive := Ini.ReadInteger('Display', 'SleepMsActive', AConfig.SleepMsActive);
    AConfig.SleepMsPaused := Ini.ReadInteger('Display', 'SleepMsPaused', AConfig.SleepMsPaused);
    AConfig.FontName := Ini.ReadString('Display', 'FontName', AConfig.FontName);
    AConfig.FontNameMono := Ini.ReadString('Display', 'FontNameMono', AConfig.FontNameMono);
    AConfig.ShowLegend := ReadIniBool01(Ini, 'Display', 'ShowLegend', AConfig.ShowLegend);
    AConfig.ShowCorridorLabels := ReadIniBool01(Ini, 'Display', 'ShowCorridorLabels', AConfig.ShowCorridorLabels);

    // [Simulation]
    AConfig.FixedStepGameMin := ReadIniFloatInv(Ini, 'Simulation', 'FixedStepGameMin', AConfig.FixedStepGameMin);
    AConfig.MaxRealDeltaSec := ReadIniFloatInv(Ini, 'Simulation', 'MaxRealDeltaSec', AConfig.MaxRealDeltaSec);
    AConfig.DefaultSpeed := Ini.ReadInteger('Simulation', 'DefaultSpeed', AConfig.DefaultSpeed);
    AConfig.MinSpeed := Ini.ReadInteger('Simulation', 'MinSpeed', AConfig.MinSpeed);
    AConfig.MaxSpeed := Ini.ReadInteger('Simulation', 'MaxSpeed', AConfig.MaxSpeed);
    AConfig.StartPaused := ReadIniBool01(Ini, 'Simulation', 'StartPaused', AConfig.StartPaused);
    AConfig.AutoPauseOnCriticalEvent := ReadIniBool01(Ini, 'Simulation', 'AutoPauseOnCriticalEvent', AConfig.AutoPauseOnCriticalEvent);
    AConfig.AutoSaveSnapshotOnPhase := ReadIniBool01(Ini, 'Simulation', 'AutoSaveSnapshotOnPhase', AConfig.AutoSaveSnapshotOnPhase);
    AConfig.CriticalAlertRepeatSec := Ini.ReadInteger('Simulation', 'CriticalAlertRepeatSec', AConfig.CriticalAlertRepeatSec);

    // [Database]
    AConfig.DBLibraryFile := Ini.ReadString('Database', 'LibraryFile', AConfig.DBLibraryFile);
    AConfig.DatabasePath := Ini.ReadString('Database', 'DatabasePath', AConfig.DatabasePath);
    AConfig.DBJournalMode := Ini.ReadString('Database', 'JournalMode', AConfig.DBJournalMode);
    AConfig.DBSynchronous := Ini.ReadString('Database', 'Synchronous', AConfig.DBSynchronous);
    AConfig.DBCacheSizeKB := Ini.ReadInteger('Database', 'CacheSizeKB', AConfig.DBCacheSizeKB);
    AConfig.DBFlushIntervalSec := Ini.ReadInteger('Database', 'FlushIntervalSec', AConfig.DBFlushIntervalSec);
    AConfig.DBLogTelemetry := ReadIniBool01(Ini, 'Database', 'LogTelemetry', AConfig.DBLogTelemetry);
    AConfig.DBTelemetryStepGameMin := Ini.ReadInteger('Database', 'TelemetryStepGameMin', AConfig.DBTelemetryStepGameMin);
    AConfig.DBMaxHistorySessions := Ini.ReadInteger('Database', 'MaxHistorySessions', AConfig.DBMaxHistorySessions);

    // [Audio]
    AConfig.AudioEnabled := ReadIniBool01(Ini, 'Audio', 'Enabled', AConfig.AudioEnabled);
    AConfig.AudioMuted := ReadIniBool01(Ini, 'Audio', 'Muted', AConfig.AudioMuted);
    AConfig.AudioLibraryFile := Ini.ReadString('Audio', 'LibraryFile', AConfig.AudioLibraryFile);
    AConfig.AudioDeviceIndex := Ini.ReadInteger('Audio', 'DeviceIndex', AConfig.AudioDeviceIndex);
    AConfig.AudioSampleRate := Ini.ReadInteger('Audio', 'SampleRate', AConfig.AudioSampleRate);
    AConfig.MasterVolume := ReadIniFloatInv(Ini, 'Audio', 'MasterVolume', AConfig.MasterVolume);
    AConfig.AmbienceVolume := ReadIniFloatInv(Ini, 'Audio', 'AmbienceVolume', AConfig.AmbienceVolume);
    AConfig.AmbiencePausedVolume := ReadIniFloatInv(Ini, 'Audio', 'AmbiencePausedVolume', AConfig.AmbiencePausedVolume);
    AConfig.SfxVolume := ReadIniFloatInv(Ini, 'Audio', 'SfxVolume', AConfig.SfxVolume);
    AConfig.CrossfadeMs := Ini.ReadInteger('Audio', 'CrossfadeMs', AConfig.CrossfadeMs);
    AConfig.AmbienceDesertFile := Ini.ReadString('Audio', 'AmbienceDesert', AConfig.AmbienceDesertFile);
    AConfig.AmbiencePausedFile := Ini.ReadString('Audio', 'AmbiencePaused', AConfig.AmbiencePausedFile);
    AConfig.SfxRoutineFile := Ini.ReadString('Audio', 'SfxRoutine', AConfig.SfxRoutineFile);
    AConfig.SfxCautionFile := Ini.ReadString('Audio', 'SfxCaution', AConfig.SfxCautionFile);
    AConfig.SfxCriticalFile := Ini.ReadString('Audio', 'SfxCritical', AConfig.SfxCriticalFile);
    AConfig.SfxClickFile := Ini.ReadString('Audio', 'SfxClick', AConfig.SfxClickFile);

    // [Debug]
    AConfig.DebugEnabled := ReadIniBool01(Ini, 'Debug', 'Enabled', AConfig.DebugEnabled);
    AConfig.WriteLogFile := ReadIniBool01(Ini, 'Debug', 'WriteLogFile', AConfig.WriteLogFile);
    AConfig.LogFile := Ini.ReadString('Debug', 'LogFile', AConfig.LogFile);
    AConfig.ShowPerfOverlay := ReadIniBool01(Ini, 'Debug', 'ShowPerfOverlay', AConfig.ShowPerfOverlay);

    Result := True;
  finally
    Ini.Free;
  end;
end;

function SaveAppLanguage(const ABaseDir, ALangCode: string;
  const AIniRelPath: string): Boolean;
var
  FullPath: string;
  Ini: TIniFile;
begin
  Result := False;
  FullPath := ResolveAssetPath(ABaseDir, AIniRelPath);
  if FullPath = '' then
    Exit;
  try
    Ini := TIniFile.Create(FullPath);
    try
      Ini.WriteString('Application', 'Language', LowerCase(Trim(ALangCode)));
      Ini.UpdateFile;
      Result := True;
    finally
      Ini.Free;
    end;
  except
    Result := False;
  end;
end;

function LoadScenarioConfig(const ABaseDir, ARelPath: string;
  out AScenario: TScenarioConfig): Boolean;
var
  FullPath: string;
  FS: TFileStream;
  RootData: TJSONData;
  Root, SubObj, ItemObj, NodesDistObj, MktDistObj, ProfObj: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
  PhaseVal: TSimPhase;
  MkID: TMaktabID;
  NdID, FromNd, ToNd: TNodeID;
  CrID: TCorridorID;
begin
  InitDefaultScenarioConfig(AScenario);
  Result := False;
  FullPath := ResolveAssetPath(ABaseDir, ARelPath);
  if (FullPath = '') or (not FileExists(FullPath)) then
    Exit;

  FS := nil;
  RootData := nil;
  try
    try
      FS := TFileStream.Create(FullPath, fmOpenRead or fmShareDenyNone);
      RootData := GetJSON(FS);
      if (RootData = nil) or (RootData.JSONType <> jtObject) then
        Exit;
      Root := TJSONObject(RootData);

      // Meta
      SubObj := JsonObj(Root, 'meta');
      if SubObj <> nil then
      begin
        AScenario.ScenarioID := JsonStr(SubObj, 'id', AScenario.ScenarioID);
        AScenario.Version := JsonStr(SubObj, 'version', AScenario.Version);
        AScenario.Mode := JsonStr(SubObj, 'mode', AScenario.Mode);
        AScenario.TitleKey := JsonStr(SubObj, 'title_key', AScenario.TitleKey);
        AScenario.EventsFile := JsonStr(SubObj, 'events_file', AScenario.EventsFile);
      end;

      // Clock
      SubObj := JsonObj(Root, 'clock');
      if SubObj <> nil then
      begin
        AScenario.StartTotalMin := MakeTotalGameMin(
          JsonInt(SubObj, 'start_day', MVP_START_DAY),
          JsonInt(SubObj, 'start_hour', 19),
          JsonInt(SubObj, 'start_minute', 0)
        );
        AScenario.EndTotalMin := MakeTotalGameMin(
          JsonInt(SubObj, 'end_day', MVP_END_DAY),
          JsonInt(SubObj, 'end_hour', 10),
          JsonInt(SubObj, 'end_minute', 0)
        );
      end;

      // Deadlines
      SubObj := JsonObj(Root, 'deadlines');
      if SubObj <> nil then
      begin
        AScenario.WukufZawalMin := ParseDeadlineObj(SubObj, 'wukuf_zawal', AScenario.WukufZawalMin);
        AScenario.ArafahMaghribMin := ParseDeadlineObj(SubObj, 'arafah_depart_maghrib', AScenario.ArafahMaghribMin);
        AScenario.MabitMidnightMin := ParseDeadlineObj(SubObj, 'mabit_muzdalifah_start', AScenario.MabitMidnightMin);
        AScenario.WukufFajrCutoffMin := ParseDeadlineObj(SubObj, 'wukuf_fajr_cutoff', AScenario.WukufFajrCutoffMin);
        AScenario.NafarAwalCutoffMin := ParseDeadlineObj(SubObj, 'nafar_awal_maghrib_cutoff', AScenario.NafarAwalCutoffMin);
      end;

      // Phases
      Arr := JsonArr(Root, 'phases');
      if (Arr <> nil) and (Arr.Count > 0) then
      begin
        SetLength(AScenario.Phases, Arr.Count);
        for I := 0 to Arr.Count - 1 do
        begin
          if Arr.Items[I].JSONType <> jtObject then Continue;
          ItemObj := TJSONObject(Arr.Items[I]);
          if not StrToSimPhase(JsonStr(ItemObj, 'id'), PhaseVal) then
            PhaseVal := phMuzdalifahMina;
          AScenario.Phases[I].Phase := PhaseVal;
          AScenario.Phases[I].LabelKey := JsonStr(ItemObj, 'label_key');
          AScenario.Phases[I].StartTotalMin := MakeTotalGameMinFromDayMin(
            JsonInt(ItemObj, 'start_day', 9), JsonInt(ItemObj, 'start_minute_of_day', 0));
          AScenario.Phases[I].EndTotalMin := MakeTotalGameMinFromDayMin(
            JsonInt(ItemObj, 'end_day', 10), JsonInt(ItemObj, 'end_minute_of_day', 600));
          AScenario.Phases[I].GameHoursPerRealMin := JsonFloat(ItemObj, 'game_hours_per_real_min', 1.1);
          AScenario.Phases[I].SnapshotOnEnter := JsonBool(ItemObj, 'snapshot_on_enter', True);
        end;
      end;

      // Temperature Curve
      Arr := JsonArr(Root, 'temperature_curve');
      if (Arr <> nil) and (Arr.Count > 0) then
      begin
        SetLength(AScenario.TempCurve, Arr.Count);
        for I := 0 to Arr.Count - 1 do
        begin
          if Arr.Items[I].JSONType <> jtObject then Continue;
          ItemObj := TJSONObject(Arr.Items[I]);
          AScenario.TempCurve[I].TotalMin := MakeTotalGameMinFromDayMin(
            JsonInt(ItemObj, 'day', 9), JsonInt(ItemObj, 'minute_of_day', 0));
          AScenario.TempCurve[I].TempC := JsonFloat(ItemObj, 'temp_c', 34.0);
        end;
      end;

      // Maktabs
      Arr := JsonArr(Root, 'maktabs');
      if Arr <> nil then
      begin
        for I := 0 to Arr.Count - 1 do
        begin
          if Arr.Items[I].JSONType <> jtObject then Continue;
          ItemObj := TJSONObject(Arr.Items[I]);
          if not StrToMaktabID(JsonStr(ItemObj, 'id'), MkID) then Continue;
          AScenario.Maktabs[MkID].ID := MkID;
          AScenario.Maktabs[MkID].NameKey := JsonStr(ItemObj, 'name_key', AScenario.Maktabs[MkID].NameKey);
          AScenario.Maktabs[MkID].ZoneKey := JsonStr(ItemObj, 'zone_key', AScenario.Maktabs[MkID].ZoneKey);
          AScenario.Maktabs[MkID].TotalGroups := JsonInt(ItemObj, 'total_groups', AScenario.Maktabs[MkID].TotalGroups);
          AScenario.Maktabs[MkID].RistiGroups := JsonInt(ItemObj, 'risti_groups', AScenario.Maktabs[MkID].RistiGroups);
          AScenario.Maktabs[MkID].RegularGroups := JsonInt(ItemObj, 'regular_groups', AScenario.Maktabs[MkID].RegularGroups);
          AScenario.Maktabs[MkID].InitialBuses := JsonInt(ItemObj, 'initial_buses', AScenario.Maktabs[MkID].InitialBuses);
          AScenario.Maktabs[MkID].MinaComfortCap := JsonInt(ItemObj, 'mina_comfort_cap', AScenario.Maktabs[MkID].MinaComfortCap);
          AScenario.Maktabs[MkID].HotelLoadingBays := JsonInt(ItemObj, 'hotel_loading_bays', AScenario.Maktabs[MkID].HotelLoadingBays);
          AScenario.Maktabs[MkID].HAExtraTravelMin := JsonFloat(ItemObj, 'ha_extra_travel_min', AScenario.Maktabs[MkID].HAExtraTravelMin);
          AScenario.Maktabs[MkID].InitialStaminaReg := JsonFloat(ItemObj, 'initial_stamina_regular', AScenario.Maktabs[MkID].InitialStaminaReg);
          AScenario.Maktabs[MkID].InitialStaminaRisti := JsonFloat(ItemObj, 'initial_stamina_risti', AScenario.Maktabs[MkID].InitialStaminaRisti);
          AScenario.Maktabs[MkID].InitialHydration := JsonFloat(ItemObj, 'initial_hydration', AScenario.Maktabs[MkID].InitialHydration);
        end;
      end;

      // Nodes
      Arr := JsonArr(Root, 'nodes');
      if Arr <> nil then
      begin
        for I := 0 to Arr.Count - 1 do
        begin
          if Arr.Items[I].JSONType <> jtObject then Continue;
          ItemObj := TJSONObject(Arr.Items[I]);
          if not StrToNodeID(JsonStr(ItemObj, 'id'), NdID) then Continue;
          AScenario.Nodes[NdID].ID := NdID;
          AScenario.Nodes[NdID].NameKey := JsonStr(ItemObj, 'name_key', AScenario.Nodes[NdID].NameKey);
          AScenario.Nodes[NdID].ComfortCap := JsonInt(ItemObj, 'comfort_cap', AScenario.Nodes[NdID].ComfortCap);
          AScenario.Nodes[NdID].CrowdDrainThreshold := JsonInt(ItemObj, 'crowd_drain_threshold', AScenario.Nodes[NdID].CrowdDrainThreshold);
          AScenario.Nodes[NdID].CrowdBoardPenaltyFactor := JsonFloat(ItemObj, 'crowd_board_penalty_factor', AScenario.Nodes[NdID].CrowdBoardPenaltyFactor);
          AScenario.Nodes[NdID].MaxCap := JsonInt(ItemObj, 'max_cap', AScenario.Nodes[NdID].MaxCap);
          AScenario.Nodes[NdID].ParallelSlots := JsonInt(ItemObj, 'parallel_slots', AScenario.Nodes[NdID].ParallelSlots);
          AScenario.Nodes[NdID].OpenArea := JsonBool(ItemObj, 'open_area', AScenario.Nodes[NdID].OpenArea);
          AScenario.Nodes[NdID].HeatStaminaFactor := JsonFloat(ItemObj, 'heat_stamina_factor', AScenario.Nodes[NdID].HeatStaminaFactor);
          AScenario.Nodes[NdID].RecoveryAllowed := JsonBool(ItemObj, 'recovery_allowed', AScenario.Nodes[NdID].RecoveryAllowed);
        end;
      end;

      // Corridors
      Arr := JsonArr(Root, 'corridors');
      if Arr <> nil then
      begin
        for I := 0 to Arr.Count - 1 do
        begin
          if Arr.Items[I].JSONType <> jtObject then Continue;
          ItemObj := TJSONObject(Arr.Items[I]);
          if not StrToCorridorID(JsonStr(ItemObj, 'id'), CrID) then Continue;
          AScenario.Corridors[CrID].ID := CrID;
          if StrToNodeID(JsonStr(ItemObj, 'from_node'), FromNd) then
            AScenario.Corridors[CrID].FromNode := FromNd;
          if StrToNodeID(JsonStr(ItemObj, 'to_node'), ToNd) then
            AScenario.Corridors[CrID].ToNode := ToNd;
          AScenario.Corridors[CrID].LabelKey := JsonStr(ItemObj, 'label_key', AScenario.Corridors[CrID].LabelKey);
          AScenario.Corridors[CrID].TravelMinBase := JsonFloat(ItemObj, 'travel_min_base', AScenario.Corridors[CrID].TravelMinBase);
          AScenario.Corridors[CrID].TravelMinMax := JsonFloat(ItemObj, 'travel_min_max', AScenario.Corridors[CrID].TravelMinMax);
          AScenario.Corridors[CrID].ParallelCap := JsonInt(ItemObj, 'parallel_cap', AScenario.Corridors[CrID].ParallelCap);
          AScenario.Corridors[CrID].SupportsMurur := JsonBool(ItemObj, 'supports_murur', AScenario.Corridors[CrID].SupportsMurur);
        end;
      end;

      // Initial Distribution
      SubObj := JsonObj(Root, 'initial_distribution');
      if SubObj <> nil then
      begin
        AScenario.AllWukufValidOnStart := JsonBool(SubObj, 'all_wukuf_valid', True);
        NodesDistObj := JsonObj(SubObj, 'nodes');
        if NodesDistObj <> nil then
        begin
          FillChar(AScenario.InitialDist, SizeOf(AScenario.InitialDist), 0);
          for NdID := Low(TNodeID) to High(TNodeID) do
          begin
            ItemObj := JsonObj(NodesDistObj, NodeIDToStr(NdID));
            if ItemObj = nil then Continue;
            for MkID := Low(TMaktabID) to High(TMaktabID) do
            begin
              MktDistObj := JsonObj(ItemObj, MaktabIDToStr(MkID));
              if MktDistObj = nil then Continue;
              AScenario.InitialDist[NdID, MkID].RegularCount := JsonInt(MktDistObj, 'regular', 0);
              AScenario.InitialDist[NdID, MkID].RistiCount := JsonInt(MktDistObj, 'risti', 0);
            end;
          end;
        end;
      end;

      // Fleet
      SubObj := JsonObj(Root, 'fleet');
      if SubObj <> nil then
      begin
        AScenario.FatiguedBusCount := JsonInt(SubObj, 'fatigued_bus_count', AScenario.FatiguedBusCount);
        AScenario.FatiguedCondMin := JsonInt(SubObj, 'fatigued_condition_min', AScenario.FatiguedCondMin);
        AScenario.FatiguedCondMax := JsonInt(SubObj, 'fatigued_condition_max', AScenario.FatiguedCondMax);
        AScenario.FatiguedInitLoops := JsonInt(SubObj, 'fatigued_initial_loops', AScenario.FatiguedInitLoops);
        AScenario.HealthyCondMin := JsonInt(SubObj, 'healthy_condition_min', AScenario.HealthyCondMin);
        AScenario.HealthyCondMax := JsonInt(SubObj, 'healthy_condition_max', AScenario.HealthyCondMax);
        AScenario.HealthyInitLoops := JsonInt(SubObj, 'healthy_initial_loops', AScenario.HealthyInitLoops);
      end;

      // Group Profiles
      SubObj := JsonObj(Root, 'group_profiles');
      if SubObj <> nil then
      begin
        ProfObj := JsonObj(SubObj, 'regular');
        if ProfObj <> nil then
        begin
          AScenario.GroupProfiles[gtRegular].BoardingMin := JsonFloat(ProfObj, 'boarding_min', REG_BOARD_MIN);
          AScenario.GroupProfiles[gtRegular].AlightingMin := JsonFloat(ProfObj, 'alighting_min', REG_ALIGHT_MIN);
          AScenario.GroupProfiles[gtRegular].MarshalBoardingMin := JsonFloat(ProfObj, 'marshal_boarding_min', REG_MARSHAL_BOARD_MIN);
          AScenario.GroupProfiles[gtRegular].MarshalAlightingMin := JsonFloat(ProfObj, 'marshal_alighting_min', REG_MARSHAL_ALIGHT_MIN);
          AScenario.GroupProfiles[gtRegular].OpenHeatStaminaLossPerHr := JsonFloat(ProfObj, 'open_heat_stamina_loss_per_hr', REG_STAMINA_LOSS_HR);
          AScenario.GroupProfiles[gtRegular].OpenHeatHydrationLossPerHr := JsonFloat(ProfObj, 'open_heat_hydration_loss_per_hr', REG_HYDRATION_LOSS_HR);
          AScenario.GroupProfiles[gtRegular].TentComfortRecoveryPerHr := JsonFloat(ProfObj, 'tent_comfort_recovery_per_hr', REG_RECOVERY_HR);
          AScenario.GroupProfiles[gtRegular].MedicalRiskStaminaThreshold := JsonFloat(ProfObj, 'medical_risk_stamina_threshold', REG_MED_THRESHOLD);
          AScenario.GroupProfiles[gtRegular].MururEligible := JsonBool(ProfObj, 'murur_eligible', False);
          AScenario.GroupProfiles[gtRegular].TanazulPriority := JsonBool(ProfObj, 'tanazul_priority', False);
        end;

        ProfObj := JsonObj(SubObj, 'risti');
        if ProfObj <> nil then
        begin
          AScenario.GroupProfiles[gtRisti].BoardingMin := JsonFloat(ProfObj, 'boarding_min', RISTI_BOARD_MIN);
          AScenario.GroupProfiles[gtRisti].AlightingMin := JsonFloat(ProfObj, 'alighting_min', RISTI_ALIGHT_MIN);
          AScenario.GroupProfiles[gtRisti].MarshalBoardingMin := JsonFloat(ProfObj, 'marshal_boarding_min', RISTI_MARSHAL_BOARD_MIN);
          AScenario.GroupProfiles[gtRisti].MarshalAlightingMin := JsonFloat(ProfObj, 'marshal_alighting_min', RISTI_MARSHAL_ALIGHT_MIN);
          AScenario.GroupProfiles[gtRisti].OpenHeatStaminaLossPerHr := JsonFloat(ProfObj, 'open_heat_stamina_loss_per_hr', RISTI_STAMINA_LOSS_HR);
          AScenario.GroupProfiles[gtRisti].OpenHeatHydrationLossPerHr := JsonFloat(ProfObj, 'open_heat_hydration_loss_per_hr', RISTI_HYDRATION_LOSS_HR);
          AScenario.GroupProfiles[gtRisti].TentComfortRecoveryPerHr := JsonFloat(ProfObj, 'tent_comfort_recovery_per_hr', RISTI_RECOVERY_HR);
          AScenario.GroupProfiles[gtRisti].MedicalRiskStaminaThreshold := JsonFloat(ProfObj, 'medical_risk_stamina_threshold', RISTI_MED_THRESHOLD);
          AScenario.GroupProfiles[gtRisti].MururEligible := JsonBool(ProfObj, 'murur_eligible', True);
          AScenario.GroupProfiles[gtRisti].TanazulPriority := JsonBool(ProfObj, 'tanazul_priority', True);
        end;
      end;

      // Resources & Policies
      SubObj := JsonObj(Root, 'resources');
      if SubObj <> nil then
      begin
        AScenario.InitialHydration := JsonInt(SubObj, 'initial_hydration_units', AScenario.InitialHydration);
        AScenario.InitialPKO := JsonInt(SubObj, 'initial_pko', AScenario.InitialPKO);
      end;

      SubObj := JsonObj(Root, 'policies');
      if SubObj <> nil then
        AScenario.MururDefaultEnabled := JsonBool(SubObj, 'murur_default_enabled', False);

      Result := True;
    except
      Result := False;
    end;
  finally
    RootData.Free;
    FS.Free;
  end;
end;

function LoadEventDirectorConfig(const ABaseDir, ARelPath: string;
  out ADirector: TEventDirectorConfig): Boolean;
var
  FullPath: string;
  FS: TFileStream;
  RootData: TJSONData;
  Root, DirObj, EvtObj, TrigObj, SubObj, ChoiceObj, EffObj: TJSONObject;
  EventsArr, ChoicesArr: TJSONArray;
  I, J, ChoiceLimit: Integer;
begin
  InitDefaultEventDirectorConfig(ADirector);
  Result := False;
  FullPath := ResolveAssetPath(ABaseDir, ARelPath);
  if (FullPath = '') or (not FileExists(FullPath)) then
    Exit;

  FS := nil;
  RootData := nil;
  try
    try
      FS := TFileStream.Create(FullPath, fmOpenRead or fmShareDenyNone);
      RootData := GetJSON(FS);
      if (RootData = nil) or (RootData.JSONType <> jtObject) then
        Exit;
      Root := TJSONObject(RootData);

      DirObj := JsonObj(Root, 'director');
      if DirObj <> nil then
      begin
        ADirector.Enabled := JsonBool(DirObj, 'enabled', ADirector.Enabled);
        ADirector.MinIntervalGameMin := JsonFloat(DirObj, 'min_interval_game_min', ADirector.MinIntervalGameMin);
        ADirector.MaxActiveDialogs := JsonInt(DirObj, 'max_active_dialogs', ADirector.MaxActiveDialogs);
        ADirector.MaxNotifyCards := JsonInt(DirObj, 'max_notify_cards', ADirector.MaxNotifyCards);
        ADirector.MaxEventsPerSession := JsonInt(DirObj, 'max_events_per_session', ADirector.MaxEventsPerSession);
        ADirector.AutoPauseOnEvent := JsonBool(DirObj, 'auto_pause_on_event', ADirector.AutoPauseOnEvent);
        ADirector.GracePeriodStartGameMin := JsonFloat(DirObj, 'grace_period_start_game_min', ADirector.GracePeriodStartGameMin);
        ADirector.SeedDeterministic := JsonBool(DirObj, 'seed_deterministic', ADirector.SeedDeterministic);
      end;

      EventsArr := JsonArr(Root, 'events');
      if EventsArr <> nil then
      begin
        SetLength(ADirector.Events, EventsArr.Count);
        for I := 0 to EventsArr.Count - 1 do
        begin
          if EventsArr.Items[I].JSONType <> jtObject then Continue;
          EvtObj := TJSONObject(EventsArr.Items[I]);

          ADirector.Events[I].ID := JsonStr(EvtObj, 'id');
          ADirector.Events[I].Enabled := JsonBool(EvtObj, 'enabled', True);
          ADirector.Events[I].Category := StrToEventCategory(JsonStr(EvtObj, 'category'));
          ADirector.Events[I].Severity := StrToStatusLevel(JsonStr(EvtObj, 'severity', 'caution'));
          ADirector.Events[I].Priority := JsonInt(EvtObj, 'priority', 50);
          ADirector.Events[I].MaxOccurrences := JsonInt(EvtObj, 'max_occurrences', 1);
          ADirector.Events[I].CooldownGameMin := JsonFloat(EvtObj, 'cooldown_game_min', 180.0);
          ADirector.Events[I].Occurrences := 0;
          ADirector.Events[I].LastTriggeredMin := -9999.0;
          ADirector.Events[I].TargetType := JsonStr(EvtObj, 'target_type');
          ADirector.Events[I].TargetID := JsonStr(EvtObj, 'target_id');

          TrigObj := JsonObj(EvtObj, 'trigger');
          if TrigObj <> nil then
          begin
            ADirector.Events[I].WindowStartMin := MakeTotalGameMinFromDayMin(
              JsonInt(TrigObj, 'window_start_day', 9),
              JsonInt(TrigObj, 'window_start_min', 0));
            ADirector.Events[I].WindowEndMin := MakeTotalGameMinFromDayMin(
              JsonInt(TrigObj, 'window_end_day', 10),
              JsonInt(TrigObj, 'window_end_min', 600));
            ADirector.Events[I].Probability := JsonFloat(TrigObj, 'probability', 0.50);
            ADirector.Events[I].TriggerJSON := TrigObj.AsJSON;
          end;

          EffObj := JsonObj(EvtObj, 'direct_effects');
          if EffObj <> nil then
            ADirector.Events[I].DirectEffectsJSON := EffObj.AsJSON;

          SubObj := JsonObj(EvtObj, 'title');
          if SubObj <> nil then
          begin
            ADirector.Events[I].TitleID := JsonStr(SubObj, 'id');
            ADirector.Events[I].TitleEN := JsonStr(SubObj, 'en');
          end;

          SubObj := JsonObj(EvtObj, 'description');
          if SubObj <> nil then
          begin
            ADirector.Events[I].DescID := JsonStr(SubObj, 'id');
            ADirector.Events[I].DescEN := JsonStr(SubObj, 'en');
          end;

          SubObj := JsonObj(EvtObj, 'impact_summary');
          if SubObj <> nil then
          begin
            ADirector.Events[I].ImpactID := JsonStr(SubObj, 'id');
            ADirector.Events[I].ImpactEN := JsonStr(SubObj, 'en');
          end;

          ChoicesArr := JsonArr(EvtObj, 'choices');
          if ChoicesArr <> nil then
          begin
            ChoiceLimit := ChoicesArr.Count;
            if ChoiceLimit > MAX_EVENT_CHOICES then
              ChoiceLimit := MAX_EVENT_CHOICES;
            ADirector.Events[I].ChoiceCount := ChoiceLimit;

            for J := 0 to ChoiceLimit - 1 do
            begin
              if ChoicesArr.Items[J].JSONType <> jtObject then Continue;
              ChoiceObj := TJSONObject(ChoicesArr.Items[J]);
              ADirector.Events[I].Choices[J].ID := JsonStr(ChoiceObj, 'id');
              ADirector.Events[I].Choices[J].CostPKO := JsonInt(ChoiceObj, 'cost_pko', 0);
              ADirector.Events[I].Choices[J].CostWater := JsonInt(ChoiceObj, 'cost_water', 0);
              ADirector.Events[I].Choices[J].RequiresMarshal := JsonBool(ChoiceObj, 'requires_marshal', False);

              SubObj := JsonObj(ChoiceObj, 'label');
              if SubObj <> nil then
              begin
                ADirector.Events[I].Choices[J].LabelID := JsonStr(SubObj, 'id');
                ADirector.Events[I].Choices[J].LabelEN := JsonStr(SubObj, 'en');
              end;

              SubObj := JsonObj(ChoiceObj, 'tradeoff');
              if SubObj <> nil then
              begin
                ADirector.Events[I].Choices[J].TradeoffID := JsonStr(SubObj, 'id');
                ADirector.Events[I].Choices[J].TradeoffEN := JsonStr(SubObj, 'en');
              end;

              EffObj := JsonObj(ChoiceObj, 'effects');
              if EffObj <> nil then
                ADirector.Events[I].Choices[J].EffectsJSON := EffObj.AsJSON;
            end;
          end;
        end;
      end;

      Result := True;
    except
      Result := False;
    end;
  finally
    RootData.Free;
    FS.Free;
  end;
end;

initialization
  InvariantFS := DefaultFormatSettings;
  InvariantFS.DecimalSeparator := '.';
  InvariantFS.ThousandSeparator := ',';

end.

