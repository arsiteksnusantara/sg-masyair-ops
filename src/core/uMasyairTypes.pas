unit uMasyairTypes;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, uMasyairConst;

type
  // =========================================================================
  // Enumerasi Domain Inti Armuzna
  // =========================================================================
  TMaktabID = (mkA, mkB, mkC);

  TNodeID = (
    ndHotelMakkah,
    ndArafah,
    ndMuzdalifah,
    ndMina
  );

  TCorridorID = (
    crHA, // Hotel Makkah -> Arafah
    crAZ, // Arafah -> Muzdalifah
    crZM, // Muzdalifah -> Mina
    crMH  // Mina -> Hotel Makkah
  );

  TSimPhase = (
    phTarwiyah,
    phArafah,
    phMuzdalifahMina,
    phNahar,
    phTasyrik1,
    phTasyrik2,
    phTasyrik3,
    phCompleted
  );

  TGroupType = (gtRegular, gtRisti);

  TGroupState = (
    gsAtNode,
    gsBoarding,
    gsInTransit,
    gsAlighting,
    gsOutdoorActivity,
    gsWaitingVerify,
    gsFinalized
  );

  TRiteStatus = (
    rsNone,
    rsInProgress,
    rsValid,
    rsMururValid,
    rsMissed
  );

  TNafarPlan = (
    npUnset,
    npNafarAwal,
    npNafarTsani,
    npTanazul
  );

  TBusState = (
    bsInactive,
    bsIdle,
    bsBoarding,
    bsMovingLoaded,
    bsAlighting,
    bsReturningEmpty,
    bsRepositioning,
    bsResting,
    bsBreakdown
  );

  TSupportUnitType = (
    suFlowMarshal,
    suMedicalTeam,
    suAmbulance
  );

  TSupportUnitState = (
    ssIdle,
    ssInTransit,
    ssDeployed,
    ssTreating,
    ssReferring
  );

  TStatusLevel = (
    slSafe,      // Hijau Sage
    slCaution,   // Kuning Oker
    slCritical,  // Oranye Terakota
    slEmergency  // Merah Bata Redup Berdenyut
  );

  TMedicalSeverity = (msMild, msModerate, msSevere);

  TIncidentState = (
    isActive,
    isBeingTreated,
    isResolved,
    isEscalatedDelayed
  );

  TEventCategory = (
    ecTraffic,
    ecWeather,
    ecFleet,
    ecHuman
  );

  TOutcomeGrade = (
    ogNone,
    ogOptimal,
    ogPartial,
    ogCriticalFailure
  );

  TSelectionKind = (
    skNone,
    skNode,
    skCorridor,
    skMaktab
  );

  TPKOActionType = (
    pkoReserveBus,
    pkoPriorityLane,
    pkoEmergencyWater,
    pkoExtraMedical,
    pkoTanazulWave,
    pkoQuickTow
  );

  TSfxKind = (
    sfxRoutine,
    sfxCaution,
    sfxCritical,
    sfxClick
  );

  // =========================================================================
  // Konfigurasi Aplikasi (Mapping app.ini)
  // =========================================================================
  TAppConfig = record
    // [Application]
    Title: string;
    Version: string;
    Language: string;
    ActiveScenario: string;
    EventsFile: string;
    SingleInstance: Boolean;
    // [Localization]
    LangFileID: string;
    LangFileEN: string;
    GlossaryFileID: string;
    GlossaryFileEN: string;
    FallbackLanguage: string;
    // [Display]
    WindowWidth: Integer;
    WindowHeight: Integer;
    MinWidth: Integer;
    MinHeight: Integer;
    StartMaximized: Boolean;
    Scaled: Boolean;
    TargetFPSActive: Integer;
    TargetFPSPaused: Integer;
    HUDRefreshMs: Integer;
    SleepMsActive: Integer;
    SleepMsPaused: Integer;
    FontName: string;
    FontNameMono: string;
    ShowLegend: Boolean;
    ShowCorridorLabels: Boolean;
    // [Simulation]
    FixedStepGameMin: Double;
    MaxRealDeltaSec: Double;
    DefaultSpeed: Integer;
    MinSpeed: Integer;
    MaxSpeed: Integer;
    StartPaused: Boolean;
    AutoPauseOnCriticalEvent: Boolean;
    AutoSaveSnapshotOnPhase: Boolean;
    CriticalAlertRepeatSec: Integer;
    // [Database]
    DBLibraryFile: string;
    DatabasePath: string;
    DBJournalMode: string;
    DBSynchronous: string;
    DBCacheSizeKB: Integer;
    DBFlushIntervalSec: Integer;
    DBLogTelemetry: Boolean;
    DBTelemetryStepGameMin: Integer;
    DBMaxHistorySessions: Integer;
    // [Audio]
    AudioEnabled: Boolean;
    AudioMuted: Boolean;
    AudioLibraryFile: string;
    AudioDeviceIndex: Integer;
    AudioSampleRate: Integer;
    MasterVolume: Single;
    AmbienceVolume: Single;
    AmbiencePausedVolume: Single;
    SfxVolume: Single;
    CrossfadeMs: Integer;
    AmbienceDesertFile: string;
    AmbiencePausedFile: string;
    SfxRoutineFile: string;
    SfxCautionFile: string;
    SfxCriticalFile: string;
    SfxClickFile: string;
    // [Debug]
    DebugEnabled: Boolean;
    WriteLogFile: Boolean;
    LogFile: string;
    ShowPerfOverlay: Boolean;
  end;

  // =========================================================================
  // Struktur Profil Statis Skenario (Mapping scenario_*.json)
  // =========================================================================
  TPhaseDef = record
    Phase: TSimPhase;
    LabelKey: string;
    StartTotalMin: Double;
    EndTotalMin: Double;
    GameHoursPerRealMin: Double;
    SnapshotOnEnter: Boolean;
  end;

  TTempPoint = record
    TotalMin: Double;
    TempC: Double;
  end;

  TMaktabProfile = record
    ID: TMaktabID;
    NameKey: string;
    ZoneKey: string;
    TotalGroups: Integer;
    RistiGroups: Integer;
    RegularGroups: Integer;
    InitialBuses: Integer;
    MinaComfortCap: Integer;
    HotelLoadingBays: Integer;
    HAExtraTravelMin: Double;
    InitialStaminaReg: Double;
    InitialStaminaRisti: Double;
    InitialHydration: Double;
  end;

  TNodeProfile = record
    ID: TNodeID;
    NameKey: string;
    ComfortCap: Integer;
    CrowdDrainThreshold: Integer;
    CrowdBoardPenaltyFactor: Double;
    MaxCap: Integer;
    ParallelSlots: Integer;
    OpenArea: Boolean;
    HeatStaminaFactor: Double;
    RecoveryAllowed: Boolean;
  end;

  TCorridorProfile = record
    ID: TCorridorID;
    FromNode: TNodeID;
    ToNode: TNodeID;
    LabelKey: string;
    TravelMinBase: Double;
    TravelMinMax: Double;
    ParallelCap: Integer;
    SupportsMurur: Boolean;
  end;

  TGroupProfile = record
    BoardingMin: Double;
    AlightingMin: Double;
    MarshalBoardingMin: Double;
    MarshalAlightingMin: Double;
    OpenHeatStaminaLossPerHr: Double;
    OpenHeatHydrationLossPerHr: Double;
    TentComfortRecoveryPerHr: Double;
    MedicalRiskStaminaThreshold: Double;
    MururEligible: Boolean;
    TanazulPriority: Boolean;
  end;

  TInitNodeMaktabDist = record
    RegularCount: Integer;
    RistiCount: Integer;
  end;

  TScenarioConfig = record
    ScenarioID: string;
    Version: string;
    Mode: string;
    TitleKey: string;
    EventsFile: string;
    StartTotalMin: Double;
    EndTotalMin: Double;
    WukufZawalMin: Double;
    ArafahMaghribMin: Double;
    MabitMidnightMin: Double;
    WukufFajrCutoffMin: Double;
    NafarAwalCutoffMin: Double;
    AllWukufValidOnStart: Boolean;
    Phases: array of TPhaseDef;
    TempCurve: array of TTempPoint;
    Maktabs: array[TMaktabID] of TMaktabProfile;
    Nodes: array[TNodeID] of TNodeProfile;
    Corridors: array[TCorridorID] of TCorridorProfile;
    GroupProfiles: array[TGroupType] of TGroupProfile;
    InitialDist: array[TNodeID, TMaktabID] of TInitNodeMaktabDist;
    // Parameter armada awal
    FatiguedBusCount: Integer;
    FatiguedCondMin: Integer;
    FatiguedCondMax: Integer;
    FatiguedInitLoops: Integer;
    HealthyCondMin: Integer;
    HealthyCondMax: Integer;
    HealthyInitLoops: Integer;
    // Sumber daya awal
    InitialHydration: Integer;
    InitialPKO: Integer;
    MururDefaultEnabled: Boolean;
  end;

  // =========================================================================
  // Entitas Dinamis Runtime (Flat Records untuk Cache Locality Win32)
  // =========================================================================
  TGroupData = record
    ID: Integer;
    Maktab: TMaktabID;
    GroupType: TGroupType;
    State: TGroupState;
    CurrentNode: TNodeID;
    TargetNode: TNodeID;
    AssignedBusID: Integer;       // -1 jika tidak berada di bus
    Stamina: Double;              // 0..100
    Hydration: Double;            // 0..100
    WukufStatus: TRiteStatus;
    MabitStatus: TRiteStatus;
    NafarPlan: TNafarPlan;
    WaitMinutes: Double;          // Akumulasi tunggu di simpul saat ini
    UncomfortableWaitMin: Double; // Total tunggu panas/padat untuk Indeks Keselamatan
    BlockedMinutes: Double;       // > 0 bila terpisah / menunggu verifikasi
    IsMururTagged: Boolean;
    IsTanazulTagged: Boolean;
    HasActiveIncident: Boolean;
  end;

  TBusData = record
    ID: Integer;
    Maktab: TMaktabID;
    IsReserve: Boolean;
    Active: Boolean;
    State: TBusState;
    CurrentNode: TNodeID;
    TargetNode: TNodeID;
    CurrentCorridor: TCorridorID;
    Progress01: Double;           // 0.0..1.0 sepanjang koridor untuk render
    StateTimerMin: Double;        // Sisa waktu untuk state saat ini
    CarryingGroupID: Integer;     // -1 jika kosong
    IsMururTrip: Boolean;
    ConditionPct: Double;         // 0..100
    ConsecutiveLoops: Integer;
    IsFatigued: Boolean;
    BreakdownRemainingMin: Double;
  end;

  TNodeRuntime = record
    ID: TNodeID;
    GroupCount: Integer;
    RistiCount: Integer;
    RegularCount: Integer;
    GroupCountByMaktab: array[TMaktabID] of Integer;
    RistiCountByMaktab: array[TMaktabID] of Integer;
    MarshalCount: Integer;
    MedicalTeamCount: Integer;
    HydrationActiveMin: Double;      // Sisa durasi efek Unit Hidrasi
    HoldDepartureMin: Double;        // Sisa jeda tahan pelepasan
    RestrictRegularBoardMin: Double; // Sisa pembatasan boarding reguler
    PlatformPauseMin: Double;        // Sisa jeda peron pencarian rombongan
    ACFailureMin: Double;            // Sisa durasi gangguan AC tenda
    ACFailureMaktab: TMaktabID;
    MaxWaitMin: Double;
    PeakQueueCount: Integer;
    StatusLevel: TStatusLevel;
  end;

  TCorridorRuntime = record
    ID: TCorridorID;
    ActiveBusCount: Integer;
    BreakdownCount: Integer;
    BaseCap: Integer;
    EffectiveCap: Integer;
    CapOverride: Integer;            // 0 jika tidak aktif
    CapOverrideTimerMin: Double;
    PriorityLaneTimerMin: Double;
    SpeedFactor: Double;             // 0.1..1.25
    Density01: Double;               // 0.0..1.0+
    GridlockMinutes: Double;
    StatusLevel: TStatusLevel;
    AmbulanceActive: Boolean;
    AmbulanceProgress01: Double;
  end;

  TSupportUnit = record
    ID: Integer;
    UnitType: TSupportUnitType;
    State: TSupportUnitState;
    AssignedNode: TNodeID;
    TargetNode: TNodeID;
    TargetIncidentID: Integer;       // -1 jika tidak menangani insiden
    TimerMin: Double;
    IsTemporaryExtra: Boolean;
    TempRemainingMin: Double;
  end;

  TMedicalIncident = record
    ID: Integer;
    GroupID: Integer;
    Maktab: TMaktabID;
    Node: TNodeID;
    Severity: TMedicalSeverity;
    State: TIncidentState;
    ElapsedMin: Double;
    DeadlineMin: Double;
    AssignedUnitID: Integer;         // -1 jika belum ditangani
  end;

  TMaktabRuntime = record
    ID: TMaktabID;
    ActiveBusCount: Integer;
    TotalGroups: Integer;
    MovedGroups: Integer;            // Jumlah rombongan yang sudah maju/selesai
    RistiCount: Integer;
    AvgStamina: Double;
    AvgHydration: Double;
    HighlightRisti: Boolean;
    StatusLevel: TStatusLevel;
  end;

  // =========================================================================
  // Gangguan Dinamis (Event Director) & Kartu Notifikasi HUD
  // =========================================================================
  TEventChoiceDef = record
    ID: string;
    CostPKO: Integer;
    CostWater: Integer;
    RequiresMarshal: Boolean;
    LabelID: string;
    LabelEN: string;
    TradeoffID: string;
    TradeoffEN: string;
    EffectsJSON: string; // Disimpan sebagai JSON ringkas untuk eksekusi fleksibel
  end;

  TEventDef = record
    ID: string;
    Enabled: Boolean;
    Category: TEventCategory;
    Severity: TStatusLevel;
    Priority: Integer;
    MaxOccurrences: Integer;
    CooldownGameMin: Double;
    Occurrences: Integer;
    LastTriggeredMin: Double;
    TargetType: string;
    TargetID: string;
    WindowStartMin: Double;
    WindowEndMin: Double;
    Probability: Double;
    TriggerJSON: string;
    DirectEffectsJSON: string;
    TitleID: string;
    TitleEN: string;
    DescID: string;
    DescEN: string;
    ImpactID: string;
    ImpactEN: string;
    ChoiceCount: Integer;
    Choices: array[0..MAX_EVENT_CHOICES - 1] of TEventChoiceDef;
  end;

  TEventDirectorConfig = record
    Enabled: Boolean;
    MinIntervalGameMin: Double;
    MaxActiveDialogs: Integer;
    MaxNotifyCards: Integer;
    MaxEventsPerSession: Integer;
    AutoPauseOnEvent: Boolean;
    GracePeriodStartGameMin: Double;
    SeedDeterministic: Boolean;
    Events: array of TEventDef;
  end;

  TNotifyCard = record
    Active: Boolean;
    ID: string;
    Severity: TStatusLevel;
    DisplayText: string;
    TargetKind: TSelectionKind;
    TargetNode: TNodeID;
    TargetCorridor: TCorridorID;
    TargetMaktab: TMaktabID;
    CreatedGameMin: Double;
  end;

  // =========================================================================
  // Glosarium Bilingual
  // =========================================================================
  TGlossaryTerm = record
    ID: string;
    Term: string;
    Category: string;
    Phase: string;
    ShortText: string;
    OperationalText: string;
    SyariNote: string;
  end;
  TGlossaryTermArray = array of TGlossaryTerm;

  // =========================================================================
  // Metrik Evaluasi, Telemetri SQLite & Ringkasan Debrief
  // =========================================================================
  TSectorMetrics = record
    WorshipIndex: Double;      // 0..100 (bobot 45%)
    SafetyIndex: Double;       // 0..100 (bobot 35%)
    EfficiencyIndex: Double;   // 0..100 (bobot 20%)
    FinalScore: Double;        // 0..100
    ValidWukufCount: Integer;
    MissedWukufCount: Integer;
    RistiProtectedCount: Integer;
    MedicalHandledCount: Integer;
    MedicalDelayedCount: Integer;
    MururUsedCount: Integer;
    MururViolationCount: Integer;
    LateNafarAwalCount: Integer;
    PeakMuzdalifahQueue: Integer;
    TotalGridlockMin: Double;
    Outcome: TOutcomeGrade;
  end;

  TTelemetryPoint = record
    GameTotalMin: Double;
    Day: Integer;
    MinuteOfDay: Integer;
    TempC: Double;
    HotelCount: Integer;
    ArafahCount: Integer;
    MuzdalifahCount: Integer;
    MinaCount: Integer;
    AvgStamina: Double;
    WorshipIndex: Double;
    SafetyIndex: Double;
    EfficiencyIndex: Double;
    WaterStock: Integer;
    PKOStock: Integer;
    ActiveMedicalCount: Integer;
  end;
  TTelemetryArray = array of TTelemetryPoint;

  TSessionSummary = record
    SessionID: Int64;
    ScenarioID: string;
    StartedAtISO: string;
    EndedAtISO: string;
    Outcome: TOutcomeGrade;
    FinalScore: Double;
    WorshipIndex: Double;
    SafetyIndex: Double;
    EfficiencyIndex: Double;
    PeakMuzdalifah: Integer;
    MedicalHandled: Integer;
    MedicalDelayed: Integer;
    MururUsed: Integer;
    PKORemaining: Integer;
    WaterRemaining: Integer;
    TurningPointGameMin: Double;
    TurningPointText: string;
  end;

  // =========================================================================
  // State Utama Simulasi (Single Source of Truth)
  // =========================================================================
  TSimState = record
    // Waktu & Cuaca
    TotalGameMin: Double;
    CurrentDay: Integer;
    MinuteOfDay: Integer;
    CurrentPhase: TSimPhase;
    CurrentTempC: Double;
    TempEventDeltaC: Double;
    WeatherPenaltyTimerMin: Double;
    HydrationLossEventMult: Double;
    // Kontrol & Status Sesi
    Paused: Boolean;
    SpeedMultiplier: Integer;
    IsFinished: Boolean;
    ActiveEventIndex: Integer; // -1 jika tidak ada dialog event aktif
    TotalEventsTriggered: Integer;
    LastEventGameMin: Double;
    NextIncidentID: Integer;
    // Sumber Daya & Kebijakan
    HydrationStock: Integer;
    PKOStock: Integer;
    ReserveBusesUsed: Integer;
    ExtraMedicalUsed: Integer;
    ScheduledResupplyDone: Boolean;
    MururEnabled: Boolean;
    MururQuotaUsed: Integer;
    BoardingPriorityRisti: Boolean;
    // Seleksi UI Saat Ini
    SelectionKind: TSelectionKind;
    SelectedNode: TNodeID;
    SelectedCorridor: TCorridorID;
    SelectedMaktab: TMaktabID;
    FilterRistiOnly: Boolean;
    // Entitas Inti
    Maktabs: array[TMaktabID] of TMaktabRuntime;
    Nodes: array[TNodeID] of TNodeRuntime;
    Corridors: array[TCorridorID] of TCorridorRuntime;
    Groups: array[0..TOTAL_GROUPS - 1] of TGroupData;
    Buses: array[0..MAX_TOTAL_BUSES - 1] of TBusData;
    Marshals: array[0..FLOW_MARSHAL_TOTAL - 1] of TSupportUnit;
    MedicalTeams: array[0..MEDICAL_TEAM_TOTAL + PKO_EXTRA_MED_MAX_USE - 1] of TSupportUnit;
    Ambulances: array[0..AMBULANCE_TOTAL - 1] of TSupportUnit;
    Incidents: array of TMedicalIncident;
    NotifyCards: array[0..MAX_NOTIFY_CARDS - 1] of TNotifyCard;
    // Evaluasi & Titik Kritis
    Metrics: TSectorMetrics;
    TurningPointGameMin: Double;
    TurningPointText: string;
  end;

// ===========================================================================
// Helper Konversi Waktu & Identifier (Inline/Cepat)
// ===========================================================================
function MakeTotalGameMin(ADay, AHour, AMinute: Integer): Double; inline;
function MakeTotalGameMinFromDayMin(ADay, AMinuteOfDay: Integer): Double; inline;
procedure SplitTotalGameMin(ATotalMin: Double; out ADay, AHour, AMinute: Integer);
function FormatGameClock(AHour, AMinute: Integer): string;

function StrToMaktabID(const AStr: string; out AOut: TMaktabID): Boolean;
function MaktabIDToStr(AID: TMaktabID): string;

function StrToNodeID(const AStr: string; out AOut: TNodeID): Boolean;
function NodeIDToStr(AID: TNodeID): string;

function StrToCorridorID(const AStr: string; out AOut: TCorridorID): Boolean;
function CorridorIDToStr(AID: TCorridorID): string;

function StrToSimPhase(const AStr: string; out AOut: TSimPhase): Boolean;
function SimPhaseToStr(APhase: TSimPhase): string;

function StrToEventCategory(const AStr: string): TEventCategory;
function StrToStatusLevel(const AStr: string): TStatusLevel;

implementation

function MakeTotalGameMin(ADay, AHour, AMinute: Integer): Double;
begin
  Result := ((ADay - DAY_TARWIYAH) * MINUTES_PER_DAY) + (AHour * MINUTES_PER_HOUR) + AMinute;
end;

function MakeTotalGameMinFromDayMin(ADay, AMinuteOfDay: Integer): Double;
begin
  Result := ((ADay - DAY_TARWIYAH) * MINUTES_PER_DAY) + AMinuteOfDay;
end;

procedure SplitTotalGameMin(ATotalMin: Double; out ADay, AHour, AMinute: Integer);
var
  WholeMin, DayOffset, RemMin: Integer;
begin
  if ATotalMin < 0 then
    WholeMin := 0
  else
    WholeMin := Trunc(ATotalMin);

  DayOffset := WholeMin div MINUTES_PER_DAY;
  RemMin := WholeMin mod MINUTES_PER_DAY;

  ADay := DAY_TARWIYAH + DayOffset;
  AHour := RemMin div MINUTES_PER_HOUR;
  AMinute := RemMin mod MINUTES_PER_HOUR;
end;

function FormatGameClock(AHour, AMinute: Integer): string;
begin
  Result := Format('%.2d:%.2d', [AHour, AMinute]);
end;

function StrToMaktabID(const AStr: string; out AOut: TMaktabID): Boolean;
var
  S: string;
begin
  S := UpperCase(Trim(AStr));
  Result := True;
  if S = 'A' then AOut := mkA
  else if S = 'B' then AOut := mkB
  else if S = 'C' then AOut := mkC
  else
  begin
    AOut := mkA;
    Result := False;
  end;
end;

function MaktabIDToStr(AID: TMaktabID): string;
const
  NAMES: array[TMaktabID] of string = ('A', 'B', 'C');
begin
  Result := NAMES[AID];
end;

function StrToNodeID(const AStr: string; out AOut: TNodeID): Boolean;
var
  S: string;
begin
  S := LowerCase(Trim(AStr));
  Result := True;
  if S = 'hotel_makkah' then AOut := ndHotelMakkah
  else if S = 'arafah' then AOut := ndArafah
  else if S = 'muzdalifah' then AOut := ndMuzdalifah
  else if S = 'mina' then AOut := ndMina
  else
  begin
    AOut := ndHotelMakkah;
    Result := False;
  end;
end;

function NodeIDToStr(AID: TNodeID): string;
const
  NAMES: array[TNodeID] of string = (
    'hotel_makkah', 'arafah', 'muzdalifah', 'mina'
  );
begin
  Result := NAMES[AID];
end;

function StrToCorridorID(const AStr: string; out AOut: TCorridorID): Boolean;
var
  S: string;
begin
  S := LowerCase(Trim(AStr));
  Result := True;
  if S = 'ha' then AOut := crHA
  else if S = 'az' then AOut := crAZ
  else if S = 'zm' then AOut := crZM
  else if S = 'mh' then AOut := crMH
  else
  begin
    AOut := crHA;
    Result := False;
  end;
end;

function CorridorIDToStr(AID: TCorridorID): string;
const
  NAMES: array[TCorridorID] of string = ('ha', 'az', 'zm', 'mh');
begin
  Result := NAMES[AID];
end;

function StrToSimPhase(const AStr: string; out AOut: TSimPhase): Boolean;
var
  S: string;
begin
  S := LowerCase(Trim(AStr));
  Result := True;
  if S = 'tarwiyah' then AOut := phTarwiyah
  else if S = 'arafah' then AOut := phArafah
  else if S = 'muzdalifah_mina' then AOut := phMuzdalifahMina
  else if S = 'nahar' then AOut := phNahar
  else if S = 'tasyrik_1' then AOut := phTasyrik1
  else if S = 'tasyrik_2' then AOut := phTasyrik2
  else if S = 'tasyrik_3' then AOut := phTasyrik3
  else if S = 'completed' then AOut := phCompleted
  else
  begin
    AOut := phMuzdalifahMina;
    Result := False;
  end;
end;

function SimPhaseToStr(APhase: TSimPhase): string;
const
  NAMES: array[TSimPhase] of string = (
    'tarwiyah', 'arafah', 'muzdalifah_mina', 'nahar',
    'tasyrik_1', 'tasyrik_2', 'tasyrik_3', 'completed'
  );
begin
  Result := NAMES[APhase];
end;

function StrToEventCategory(const AStr: string): TEventCategory;
var
  S: string;
begin
  S := LowerCase(Trim(AStr));
  if S = 'traffic' then Result := ecTraffic
  else if S = 'weather' then Result := ecWeather
  else if S = 'fleet' then Result := ecFleet
  else Result := ecHuman;
end;

function StrToStatusLevel(const AStr: string): TStatusLevel;
var
  S: string;
begin
  S := LowerCase(Trim(AStr));
  if S = 'emergency' then Result := slEmergency
  else if S = 'critical' then Result := slCritical
  else if S = 'caution' then Result := slCaution
  else Result := slSafe;
end;

end.

