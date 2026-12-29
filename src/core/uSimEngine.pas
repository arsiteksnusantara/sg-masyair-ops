unit uSimEngine;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Math,
  uMasyairConst, uMasyairTypes, uLocaleManager,
  uMetricsCalculator, uEventDirector, uSnapshotJSON;

type
  TOnSimEventTriggered = procedure(Sender: TObject; AEventIdx: Integer) of object;
  TOnSimPhaseChanged = procedure(Sender: TObject; APhase: TSimPhase;
    ANeedSnapshot: Boolean) of object;
  TOnSimTelemetryReady = procedure(Sender: TObject;
    const APoint: TTelemetryPoint) of object;
  TOnSimSfxRequest = procedure(Sender: TObject; ASfx: TSfxKind) of object;
  TOnSimFinished = procedure(Sender: TObject; AOutcome: TOutcomeGrade) of object;

  // =========================================================================
  // Mesin Simulasi Inti Headless (Tanpa ketergantungan LCL / BGRABitmap)
  // Mengelola siklus waktu adaptif, bus Taraddudi, 200 rombongan, medis,
  // gangguan dinamis, dan seluruh aksi operator lapangan.
  // =========================================================================
  TSimEngine = class
  private
    FScenario: TScenarioConfig;
    FState: TSimState;
    FDirector: TEventDirector;
    FLocale: TLocaleManager;

    FTelemetryStepMin: Double;
    FTelemetryAccumMin: Double;
    FMetricsAccumMin: Double;
    FMedSpawnAccumMin: Double;
    FEventSafetyBonus: Double;
    FEventEfficiencyBonus: Double;
    FRngState: LongWord;

    FOnEventTriggered: TOnSimEventTriggered;
    FOnPhaseChanged: TOnSimPhaseChanged;
    FOnTelemetryReady: TOnSimTelemetryReady;
    FOnSfxRequest: TOnSimSfxRequest;
    FOnSimFinished: TOnSimFinished;

    function NextRand01: Double; inline;
    function TrSafe(const AKey: string): string;
    function TrFmtSafe(const AKey: string; const AArgs: array of const): string;
    procedure RequestSfx(ASfx: TSfxKind); inline;

    function InterpolateTempC(ATotalMin: Double): Double;
    function ResolvePhase(ATotalMin: Double): TSimPhase;
    function FindPhaseIndex(APhase: TSimPhase): Integer;
    function CountBusesInNodeSlot(ANode: TNodeID): Integer;
    function PickNextGroupForBus(AMaktab: TMaktabID; ANode: TNodeID;
      AAllowMurur: Boolean; out AIsMururTrip: Boolean): Integer;
    function FindCorridorBetween(AFrom, ATo: TNodeID): TCorridorID;
    function ComputeBoardingTime(const AGrp: TGroupData; ANode: TNodeID;
      AIsBoarding: Boolean): Double;
    function ComputeCorridorTravelMin(ACorr: TCorridorID; AMaktab: TMaktabID;
      AIsMurur, AIsFatigued: Boolean): Double;

    procedure SpawnAutoMedicalIncident(AGroupIdx: Integer);
    procedure UpdatePhaseAndTimers(AStepMin: Double);
    procedure UpdateCorridors(AStepMin: Double);
    procedure UpdateBuses(AStepMin: Double);
    procedure UpdateGroups(AStepMin: Double);
    procedure UpdateSupportAndMedical(AStepMin: Double);
    procedure RebuildAggregates;
    procedure RebuildNotifyCards;
    procedure CheckEndCondition;
  public
    constructor Create(ALocale: TLocaleManager = nil);
    destructor Destroy; override;

    // Inisialisasi sesi baru dari konfigurasi skenario & event
    procedure Initialize(const AScenario: TScenarioConfig;
      const AEventsCfg: TEventDirectorConfig;
      AStartPaused: Boolean = True;
      ATelemetryStepMin: Double = 10.0;
      ASeed: LongWord = 20260909);

    // Jalankan satu langkah fixed-timestep (menit waktu dalam game)
    procedure Step(AStepGameMin: Double);

    // Rasio kompresi waktu adaptif (jam game per menit nyata = menit game per detik nyata)
    function GetAdaptivePhaseRate: Double;

    // Kontrol waktu & seleksi peta
    procedure SetPaused(APaused: Boolean);
    procedure TogglePause;
    procedure SetSpeed(ASpeed: Integer);
    procedure SelectNode(ANode: TNodeID);
    procedure SelectCorridor(ACorridor: TCorridorID);
    procedure SelectMaktab(AMaktab: TMaktabID);
    procedure ClearSelection;
    procedure ToggleHighlightRisti(AMaktab: TMaktabID);
    procedure ToggleFilterRisti;

    // Aksi operasional pemain (Panel Aksi Kontekstual & Kartu Maktab)
    function ReassignBus(ASourceMaktab, ATargetMaktab: TMaktabID;
      out AMsgKey: string): Boolean;
    function AutoAddBusToSelected(out ASrcMaktab, ADstMaktab: TMaktabID;
      out AMsgKey: string): Boolean;
    function SetMururEnabled(AEnabled: Boolean; out AMsgKey: string): Boolean;
    function DeployFlowMarshal(ATargetNode: TNodeID; out AMsgKey: string): Boolean;
    function DeployMedicalTeam(ATargetNode: TNodeID; out AMsgKey: string): Boolean;
    function DispatchAmbulance(ATargetNode: TNodeID; out AETAMin: Integer;
      out AMsgKey: string): Boolean;
    function ActivateHydration(ATargetNode: TNodeID; out AMsgKey: string): Boolean;
    function ExecutePKOAction(AAction: TPKOActionType; out AMsgKey: string): Boolean;

    // Resolusi pilihan pada dialog gangguan dinamis
    function CanResolveEventChoice(AChoiceIdx: Integer; out AErrorKey: string): Boolean;
    function ResolveActiveEvent(AChoiceIdx: Integer;
      out APKODelta, AWaterDelta: Integer): Boolean;

    // Snapshot & Rewind Titik Krisis
    function ExportSnapshotJSON: string;
    function RestoreSnapshotJSON(const AJSON: string): Boolean;

    // Query cepat ketersediaan unit pendukung & metadata event
    function GetAvailableSupportCount(AType: TSupportUnitType;
      out ATotal: Integer): Integer;
    function GetActiveEventDef(out ADef: TEventDef): Boolean;
    procedure RefreshLocalizedText;

    property State: TSimState read FState;
    property Scenario: TScenarioConfig read FScenario;
    property Director: TEventDirector read FDirector;

    property OnEventTriggered: TOnSimEventTriggered read FOnEventTriggered write FOnEventTriggered;
    property OnPhaseChanged: TOnSimPhaseChanged read FOnPhaseChanged write FOnPhaseChanged;
    property OnTelemetryReady: TOnSimTelemetryReady read FOnTelemetryReady write FOnTelemetryReady;
    property OnSfxRequest: TOnSimSfxRequest read FOnSfxRequest write FOnSfxRequest;
    property OnSimFinished: TOnSimFinished read FOnSimFinished write FOnSimFinished;
  end;

implementation

const
  METRICS_UPDATE_STEP_MIN   = 1.0;
  MED_SPAWN_CHECK_STEP_MIN  = 4.0;
  MINA_ALL_ARRIVED_GRACE    = 200;

constructor TSimEngine.Create(ALocale: TLocaleManager);
begin
  inherited Create;
  FLocale := ALocale;
  FDirector := TEventDirector.Create;
  FillChar(FScenario, SizeOf(FScenario), 0);
  FillChar(FState, SizeOf(FState), 0);
  FTelemetryStepMin := 10.0;
  FTelemetryAccumMin := 0.0;
  FMetricsAccumMin := 0.0;
  FMedSpawnAccumMin := 0.0;
  FEventSafetyBonus := 0.0;
  FEventEfficiencyBonus := 0.0;
  FRngState := 20260909;
end;

destructor TSimEngine.Destroy;
begin
  SetLength(FState.Incidents, 0);
  FDirector.Free;
  inherited Destroy;
end;

function TSimEngine.NextRand01: Double;
var
  X: LongWord;
begin
  X := FRngState;
  if X = 0 then
    X := 123456789;
  X := X xor (X shl 13);
  X := X xor (X shr 17);
  X := X xor (X shl 5);
  FRngState := X;
  Result := (X and $00FFFFFF) / 16777216.0;
end;

function TSimEngine.TrSafe(const AKey: string): string;
begin
  if FLocale <> nil then
    Result := FLocale.Tr(AKey)
  else
    Result := AKey;
end;

function TSimEngine.TrFmtSafe(const AKey: string;
  const AArgs: array of const): string;
begin
  if FLocale <> nil then
    Result := FLocale.TrFmt(AKey, AArgs)
  else
    Result := AKey;
end;

procedure TSimEngine.RequestSfx(ASfx: TSfxKind);
begin
  if Assigned(FOnSfxRequest) then
    FOnSfxRequest(Self, ASfx);
end;

function TSimEngine.InterpolateTempC(ATotalMin: Double): Double;
var
  I, N: Integer;
  T0, T1, Ratio: Double;
begin
  N := Length(FScenario.TempCurve);
  if N = 0 then
    Exit(34.0);
  if ATotalMin <= FScenario.TempCurve[0].TotalMin then
    Exit(FScenario.TempCurve[0].TempC);
  if ATotalMin >= FScenario.TempCurve[N - 1].TotalMin then
    Exit(FScenario.TempCurve[N - 1].TempC);

  for I := 0 to N - 2 do
  begin
    T0 := FScenario.TempCurve[I].TotalMin;
    T1 := FScenario.TempCurve[I + 1].TotalMin;
    if (ATotalMin >= T0) and (ATotalMin <= T1) then
    begin
      if T1 > T0 then
        Ratio := (ATotalMin - T0) / (T1 - T0)
      else
        Ratio := 0.0;
      Exit(FScenario.TempCurve[I].TempC +
           (FScenario.TempCurve[I + 1].TempC - FScenario.TempCurve[I].TempC) * Ratio);
    end;
  end;
  Result := FScenario.TempCurve[N - 1].TempC;
end;

function TSimEngine.ResolvePhase(ATotalMin: Double): TSimPhase;
var
  I: Integer;
begin
  for I := 0 to High(FScenario.Phases) do
  begin
    if (ATotalMin >= FScenario.Phases[I].StartTotalMin) and
       (ATotalMin < FScenario.Phases[I].EndTotalMin) then
      Exit(FScenario.Phases[I].Phase);
  end;
  if ATotalMin >= FScenario.EndTotalMin then
    Result := phCompleted
  else if Length(FScenario.Phases) > 0 then
    Result := FScenario.Phases[0].Phase
  else
    Result := phMuzdalifahMina;
end;

function TSimEngine.FindPhaseIndex(APhase: TSimPhase): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(FScenario.Phases) do
    if FScenario.Phases[I].Phase = APhase then
      Exit(I);
end;

function TSimEngine.GetAdaptivePhaseRate: Double;
var
  Idx: Integer;
begin
  Idx := FindPhaseIndex(FState.CurrentPhase);
  if (Idx >= 0) and (FScenario.Phases[Idx].GameHoursPerRealMin > 0.0) then
    Result := FScenario.Phases[Idx].GameHoursPerRealMin
  else
    Result := 1.1;
end;

procedure TSimEngine.Initialize(const AScenario: TScenarioConfig;
  const AEventsCfg: TEventDirectorConfig; AStartPaused: Boolean;
  ATelemetryStepMin: Double; ASeed: LongWord);
var
  I, GrpIdx, BusIdx, K, RegCnt, RistiCnt, FatiguedLeft: Integer;
  H, M: Integer;
  Mk: TMaktabID;
  Nd: TNodeID;
  Cr: TCorridorID;
begin
  FScenario := AScenario;
  FillChar(FState, SizeOf(FState), 0);
  SetLength(FState.Incidents, 0);

  FRngState := ASeed;
  FTelemetryStepMin := Max(1.0, ATelemetryStepMin);
  FTelemetryAccumMin := 0.0;
  FMetricsAccumMin := 0.0;
  FMedSpawnAccumMin := 0.0;
  FEventSafetyBonus := 0.0;
  FEventEfficiencyBonus := 0.0;

  // 1. Jam & Cuaca Awal
  FState.TotalGameMin := FScenario.StartTotalMin;
  SplitTotalGameMin(FState.TotalGameMin, FState.CurrentDay, H, M);
  FState.MinuteOfDay := H * MINUTES_PER_HOUR + M;
  FState.CurrentPhase := ResolvePhase(FState.TotalGameMin);
  FState.CurrentTempC := InterpolateTempC(FState.TotalGameMin);
  FState.HydrationLossEventMult := 1.0;

  // 2. Kontrol & Sumber Daya Awal
  FState.Paused := AStartPaused;
  FState.SpeedMultiplier := SIM_SPEED_1X;
  FState.IsFinished := False;
  FState.ActiveEventIndex := -1;
  FState.HydrationStock := FScenario.InitialHydration;
  FState.PKOStock := FScenario.InitialPKO;
  FState.MururEnabled := FScenario.MururDefaultEnabled;

  // Default seleksi pada Muzdalifah agar panel aksi bawah langsung kontekstual
  FState.SelectionKind := skNode;
  FState.SelectedNode := ndMuzdalifah;
  FState.SelectedCorridor := crZM;
  FState.SelectedMaktab := mkB;

  // 3. Inisialisasi 4 Simpul & 4 Koridor
  for Nd := Low(TNodeID) to High(TNodeID) do
    FState.Nodes[Nd].ID := Nd;

  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    FState.Corridors[Cr].ID := Cr;
    FState.Corridors[Cr].BaseCap := FScenario.Corridors[Cr].ParallelCap;
    FState.Corridors[Cr].EffectiveCap := FScenario.Corridors[Cr].ParallelCap;
    FState.Corridors[Cr].SpeedFactor := 1.0;
  end;

  // 4. Inisialisasi 200 Rombongan sesuai distribusi awal skenario
  GrpIdx := 0;
  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    for Mk := Low(TMaktabID) to High(TMaktabID) do
    begin
      RegCnt := FScenario.InitialDist[Nd, Mk].RegularCount;
      RistiCnt := FScenario.InitialDist[Nd, Mk].RistiCount;

      for K := 1 to RegCnt do
      begin
        if GrpIdx >= TOTAL_GROUPS then Break;
        FState.Groups[GrpIdx].ID := GrpIdx;
        FState.Groups[GrpIdx].Maktab := Mk;
        FState.Groups[GrpIdx].GroupType := gtRegular;
        FState.Groups[GrpIdx].State := gsAtNode;
        FState.Groups[GrpIdx].CurrentNode := Nd;
        FState.Groups[GrpIdx].TargetNode := Nd;
        FState.Groups[GrpIdx].AssignedBusID := -1;
        FState.Groups[GrpIdx].Stamina := FScenario.Maktabs[Mk].InitialStaminaReg;
        FState.Groups[GrpIdx].Hydration := FScenario.Maktabs[Mk].InitialHydration;
        if FScenario.AllWukufValidOnStart then
          FState.Groups[GrpIdx].WukufStatus := rsValid
        else
          FState.Groups[GrpIdx].WukufStatus := rsNone;
        if Nd = ndMina then
          FState.Groups[GrpIdx].MabitStatus := rsValid
        else if Nd = ndMuzdalifah then
          FState.Groups[GrpIdx].MabitStatus := rsInProgress
        else
          FState.Groups[GrpIdx].MabitStatus := rsNone;
        Inc(GrpIdx);
      end;

      for K := 1 to RistiCnt do
      begin
        if GrpIdx >= TOTAL_GROUPS then Break;
        FState.Groups[GrpIdx].ID := GrpIdx;
        FState.Groups[GrpIdx].Maktab := Mk;
        FState.Groups[GrpIdx].GroupType := gtRisti;
        FState.Groups[GrpIdx].State := gsAtNode;
        FState.Groups[GrpIdx].CurrentNode := Nd;
        FState.Groups[GrpIdx].TargetNode := Nd;
        FState.Groups[GrpIdx].AssignedBusID := -1;
        FState.Groups[GrpIdx].Stamina := FScenario.Maktabs[Mk].InitialStaminaRisti;
        FState.Groups[GrpIdx].Hydration := FScenario.Maktabs[Mk].InitialHydration;
        if FScenario.AllWukufValidOnStart then
          FState.Groups[GrpIdx].WukufStatus := rsValid
        else
          FState.Groups[GrpIdx].WukufStatus := rsNone;
        if Nd = ndMina then
          FState.Groups[GrpIdx].MabitStatus := rsValid
        else if Nd = ndMuzdalifah then
          FState.Groups[GrpIdx].MabitStatus := rsInProgress
        else
          FState.Groups[GrpIdx].MabitStatus := rsNone;
        Inc(GrpIdx);
      end;
    end;
  end;

  // Pastikan sisa slot hingga 200 terisi aman bila distribusi JSON kurang
  while GrpIdx < TOTAL_GROUPS do
  begin
    FState.Groups[GrpIdx].ID := GrpIdx;
    FState.Groups[GrpIdx].Maktab := TMaktabID(GrpIdx mod MAKTAB_COUNT);
    FState.Groups[GrpIdx].GroupType := gtRegular;
    FState.Groups[GrpIdx].State := gsAtNode;
    FState.Groups[GrpIdx].CurrentNode := ndArafah;
    FState.Groups[GrpIdx].TargetNode := ndArafah;
    FState.Groups[GrpIdx].AssignedBusID := -1;
    FState.Groups[GrpIdx].Stamina := 80.0;
    FState.Groups[GrpIdx].Hydration := 80.0;
    FState.Groups[GrpIdx].WukufStatus := rsValid;
    Inc(GrpIdx);
  end;

  // 5. Inisialisasi 24 Bus Aktif + 6 Bus Cadangan Pool Sektor
  BusIdx := 0;
  FatiguedLeft := FScenario.FatiguedBusCount;
  for Mk := Low(TMaktabID) to High(TMaktabID) do
  begin
    for K := 1 to FScenario.Maktabs[Mk].InitialBuses do
    begin
      if BusIdx >= INITIAL_ACTIVE_BUSES then Break;
      FState.Buses[BusIdx].ID := BusIdx;
      FState.Buses[BusIdx].Maktab := Mk;
      FState.Buses[BusIdx].IsReserve := False;
      FState.Buses[BusIdx].Active := True;
      FState.Buses[BusIdx].State := bsIdle;
      FState.Buses[BusIdx].CarryingGroupID := -1;

      // Bagi armada awal antara Arafah dan Muzdalifah agar arus langsung hidup
      if (BusIdx mod 2) = 0 then
      begin
        FState.Buses[BusIdx].CurrentNode := ndMuzdalifah;
        FState.Buses[BusIdx].TargetNode := ndMina;
        FState.Buses[BusIdx].CurrentCorridor := crZM;
      end
      else
      begin
        FState.Buses[BusIdx].CurrentNode := ndArafah;
        FState.Buses[BusIdx].TargetNode := ndMuzdalifah;
        FState.Buses[BusIdx].CurrentCorridor := crAZ;
      end;

      // ~30% armada awal agak lelah sesuai skenario Krisis 9 Zulhijjah
      if (FatiguedLeft > 0) and ((BusIdx mod 3) = 0) then
      begin
        FState.Buses[BusIdx].ConditionPct := FScenario.FatiguedCondMin +
          NextRand01 * Max(1, FScenario.FatiguedCondMax - FScenario.FatiguedCondMin);
        FState.Buses[BusIdx].ConsecutiveLoops := FScenario.FatiguedInitLoops;
        FState.Buses[BusIdx].IsFatigued := True;
        Dec(FatiguedLeft);
      end
      else
      begin
        FState.Buses[BusIdx].ConditionPct := FScenario.HealthyCondMin +
          NextRand01 * Max(1, FScenario.HealthyCondMax - FScenario.HealthyCondMin);
        FState.Buses[BusIdx].ConsecutiveLoops := FScenario.HealthyInitLoops;
        FState.Buses[BusIdx].IsFatigued := False;
      end;
      Inc(BusIdx);
    end;
  end;

  for I := INITIAL_ACTIVE_BUSES to MAX_TOTAL_BUSES - 1 do
  begin
    FState.Buses[I].ID := I;
    FState.Buses[I].Maktab := mkB;
    FState.Buses[I].IsReserve := True;
    FState.Buses[I].Active := False;
    FState.Buses[I].State := bsInactive;
    FState.Buses[I].CurrentNode := ndArafah;
    FState.Buses[I].TargetNode := ndMuzdalifah;
    FState.Buses[I].CurrentCorridor := crAZ;
    FState.Buses[I].CarryingGroupID := -1;
    FState.Buses[I].ConditionPct := 100.0;
  end;

  // 6. Unit Pendukung (9 Pengarah Alur, 6+2 Tim Medis, 4 Ambulans)
  for I := 0 to FLOW_MARSHAL_TOTAL - 1 do
  begin
    FState.Marshals[I].ID := I;
    FState.Marshals[I].UnitType := suFlowMarshal;
    FState.Marshals[I].State := ssIdle;
    FState.Marshals[I].AssignedNode := ndArafah;
    FState.Marshals[I].TargetNode := ndArafah;
    FState.Marshals[I].TargetIncidentID := -1;
  end;

  for I := 0 to High(FState.MedicalTeams) do
  begin
    FState.MedicalTeams[I].ID := I;
    FState.MedicalTeams[I].UnitType := suMedicalTeam;
    FState.MedicalTeams[I].State := ssIdle;
    FState.MedicalTeams[I].AssignedNode := ndMuzdalifah;
    FState.MedicalTeams[I].TargetNode := ndMuzdalifah;
    FState.MedicalTeams[I].TargetIncidentID := -1;
    // Slot di atas 6 merupakan tim medis ekstra PKO (belum aktif)
    FState.MedicalTeams[I].IsTemporaryExtra := (I >= MEDICAL_TEAM_TOTAL);
    FState.MedicalTeams[I].TempRemainingMin := 0.0;
  end;

  for I := 0 to AMBULANCE_TOTAL - 1 do
  begin
    FState.Ambulances[I].ID := I;
    FState.Ambulances[I].UnitType := suAmbulance;
    FState.Ambulances[I].State := ssIdle;
    FState.Ambulances[I].AssignedNode := ndMuzdalifah;
    FState.Ambulances[I].TargetNode := ndMuzdalifah;
    FState.Ambulances[I].TargetIncidentID := -1;
  end;

  // 7. Konfigurasi EventDirector & hitung agregat/metrik awal
  FDirector.Configure(AEventsCfg, ASeed);
  RebuildAggregates;
  RecalculateMetrics(FState, FScenario, FEventSafetyBonus, FEventEfficiencyBonus);
  RebuildNotifyCards;
end;

function TSimEngine.FindCorridorBetween(AFrom, ATo: TNodeID): TCorridorID;
begin
  if (AFrom = ndHotelMakkah) and (ATo = ndArafah) then Result := crHA
  else if (AFrom = ndArafah) and (ATo = ndMuzdalifah) then Result := crAZ
  else if (AFrom = ndMuzdalifah) and (ATo = ndMina) then Result := crZM
  else if (AFrom = ndArafah) and (ATo = ndMina) then Result := crZM // Jalur Murur
  else if (AFrom = ndMina) and (ATo = ndHotelMakkah) then Result := crMH
  else if (AFrom = ndMina) and (ATo = ndMuzdalifah) then Result := crZM
  else if (AFrom = ndMuzdalifah) and (ATo = ndArafah) then Result := crAZ
  else Result := crAZ;
end;

function TSimEngine.CountBusesInNodeSlot(ANode: TNodeID): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to MAX_TOTAL_BUSES - 1 do
  begin
    if FState.Buses[I].Active and
       (FState.Buses[I].State in [bsBoarding, bsAlighting]) then
    begin
      if ((FState.Buses[I].State = bsBoarding) and (FState.Buses[I].CurrentNode = ANode)) or
         ((FState.Buses[I].State = bsAlighting) and (FState.Buses[I].TargetNode = ANode)) then
        Inc(Result);
    end;
  end;
end;

function TSimEngine.PickNextGroupForBus(AMaktab: TMaktabID; ANode: TNodeID;
  AAllowMurur: Boolean; out AIsMururTrip: Boolean): Integer;
var
  I, BestIdx: Integer;
  BestWait: Double;
  RestrictReg, PreferRisti, CandidateRisti: Boolean;
begin
  Result := -1;
  AIsMururTrip := False;

  if (FState.Nodes[ANode].HoldDepartureMin > 0.0) or
     (FState.Nodes[ANode].PlatformPauseMin > 0.0) then
    Exit;

  RestrictReg := FState.Nodes[ANode].RestrictRegularBoardMin > 0.0;
  PreferRisti := FState.BoardingPriorityRisti or
                 (AAllowMurur and FState.MururEnabled and (ANode = ndArafah));

  BestIdx := -1;
  BestWait := -1.0;

  // Lintasan 1: Utamakan maktab milik bus sendiri
  for I := 0 to TOTAL_GROUPS - 1 do
  begin
    if (FState.Groups[I].CurrentNode <> ANode) or
       (FState.Groups[I].State <> gsAtNode) or
       (FState.Groups[I].Maktab <> AMaktab) then
      Continue;

    CandidateRisti := FState.Groups[I].GroupType = gtRisti;
    if RestrictReg and (not CandidateRisti) then
      Continue;

    if PreferRisti and CandidateRisti then
    begin
      if (BestIdx < 0) or (FState.Groups[BestIdx].GroupType <> gtRisti) or
         (FState.Groups[I].WaitMinutes > BestWait) then
      begin
        BestIdx := I;
        BestWait := FState.Groups[I].WaitMinutes;
      end;
    end
    else if (BestIdx < 0) or
            ((not (PreferRisti and (FState.Groups[BestIdx].GroupType = gtRisti))) and
             (FState.Groups[I].WaitMinutes > BestWait)) then
    begin
      BestIdx := I;
      BestWait := FState.Groups[I].WaitMinutes;
    end;
  end;

  if BestIdx >= 0 then
  begin
    Result := BestIdx;
    // Jalur Murur aktif dari Arafah khusus rombongan Risti (dalam kuota)
    if AAllowMurur and FState.MururEnabled and (ANode = ndArafah) and
       (FState.Groups[BestIdx].GroupType = gtRisti) then
      AIsMururTrip := True;
  end;
end;

function TSimEngine.ComputeBoardingTime(const AGrp: TGroupData; ANode: TNodeID;
  AIsBoarding: Boolean): Double;
var
  Prof: TGroupProfile;
  HasMarshal: Boolean;
begin
  Prof := FScenario.GroupProfiles[AGrp.GroupType];
  HasMarshal := FState.Nodes[ANode].MarshalCount > 0;

  if AIsBoarding then
  begin
    if HasMarshal then Result := Prof.MarshalBoardingMin
    else Result := Prof.BoardingMin;
  end
  else
  begin
    if HasMarshal then Result := Prof.MarshalAlightingMin
    else Result := Prof.AlightingMin;
  end;

  // 2 Tim Pengarah Alur memberi bonus kecepatan tambahan kecil
  if FState.Nodes[ANode].MarshalCount >= 2 then
    Result := Result * 0.85;

  // Penalti kepadatan Muzdalifah (> 105 rombongan memperlambat naik-turun +40%)
  if (ANode = ndMuzdalifah) and
     (FState.Nodes[ndMuzdalifah].GroupCount > MUZDALIFAH_DRAIN_CAP) then
    Result := Result * MUZDALIFAH_CROWD_MULT;
end;

function TSimEngine.ComputeCorridorTravelMin(ACorr: TCorridorID;
  AMaktab: TMaktabID; AIsMurur, AIsFatigued: Boolean): Double;
var
  Spd: Double;
begin
  if AIsMurur then
    Result := MURUR_CYCLE_MIN * 0.55 // Lintasan langsung Arafah->Mina tanpa turun Muzdalifah
  else
  begin
    Result := FScenario.Corridors[ACorr].TravelMinBase;
    if (ACorr = crHA) and (AMaktab = mkC) then
      Result := Result + FScenario.Maktabs[mkC].HAExtraTravelMin;
  end;

  Spd := Max(0.20, FState.Corridors[ACorr].SpeedFactor);
  if AIsFatigued then
    Spd := Spd * 0.85;

  Result := Result / Spd;
end;

procedure TSimEngine.SpawnAutoMedicalIncident(AGroupIdx: Integer);
var
  Len: Integer;
  Sev: TMedicalSeverity;
begin
  if (AGroupIdx < 0) or (AGroupIdx >= TOTAL_GROUPS) then
    Exit;
  if FState.Groups[AGroupIdx].HasActiveIncident then
    Exit;

  if FState.Groups[AGroupIdx].Stamina < 15.0 then
    Sev := msSevere
  else if FState.Groups[AGroupIdx].Stamina < 25.0 then
    Sev := msModerate
  else
    Sev := msMild;

  FState.Groups[AGroupIdx].HasActiveIncident := True;
  Inc(FState.NextIncidentID);

  Len := Length(FState.Incidents);
  SetLength(FState.Incidents, Len + 1);
  FState.Incidents[Len].ID := FState.NextIncidentID;
  FState.Incidents[Len].GroupID := AGroupIdx;
  FState.Incidents[Len].Maktab := FState.Groups[AGroupIdx].Maktab;
  FState.Incidents[Len].Node := FState.Groups[AGroupIdx].CurrentNode;
  FState.Incidents[Len].Severity := Sev;
  FState.Incidents[Len].State := isActive;
  FState.Incidents[Len].ElapsedMin := 0.0;
  FState.Incidents[Len].DeadlineMin := SEVERE_DEADLINE_MIN;
  FState.Incidents[Len].AssignedUnitID := -1;

  if Sev = msSevere then
    RequestSfx(sfxCritical)
  else
    RequestSfx(sfxCaution);
end;

procedure TSimEngine.UpdatePhaseAndTimers(AStepMin: Double);
var
  H, M, PhaseIdx: Integer;
  NewPhase: TSimPhase;
  Nd: TNodeID;
  Cr: TCorridorID;
  NeedSnap: Boolean;
begin
  FState.TotalGameMin := FState.TotalGameMin + AStepMin;
  SplitTotalGameMin(FState.TotalGameMin, FState.CurrentDay, H, M);
  FState.MinuteOfDay := H * MINUTES_PER_HOUR + M;

  // Timer cuaca
  if FState.WeatherPenaltyTimerMin > 0.0 then
  begin
    FState.WeatherPenaltyTimerMin := Max(0.0, FState.WeatherPenaltyTimerMin - AStepMin);
    if FState.WeatherPenaltyTimerMin <= 0.0 then
    begin
      FState.TempEventDeltaC := 0.0;
      FState.HydrationLossEventMult := 1.0;
    end;
  end;

  FState.CurrentTempC := InterpolateTempC(FState.TotalGameMin) + FState.TempEventDeltaC;

  // Pasokan air terjadwal akhir 10 Zulhijjah (23:00)
  if (not FState.ScheduledResupplyDone) and
     (FState.TotalGameMin >= MakeTotalGameMinFromDayMin(10, 1380)) then
  begin
    FState.ScheduledResupplyDone := True;
    FState.HydrationStock := FState.HydrationStock + HYDRATION_RESUPPLY;
    RequestSfx(sfxRoutine);
  end;

  // Transisi fase
  NewPhase := ResolvePhase(FState.TotalGameMin);
  if NewPhase <> FState.CurrentPhase then
  begin
    FState.CurrentPhase := NewPhase;
    PhaseIdx := FindPhaseIndex(NewPhase);
    NeedSnap := (PhaseIdx >= 0) and FScenario.Phases[PhaseIdx].SnapshotOnEnter;
    RequestSfx(sfxRoutine);
    if Assigned(FOnPhaseChanged) then
      FOnPhaseChanged(Self, NewPhase, NeedSnap);
  end;

  // Countdown timer simpul
  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    if FState.Nodes[Nd].HydrationActiveMin > 0.0 then
      FState.Nodes[Nd].HydrationActiveMin := Max(0.0, FState.Nodes[Nd].HydrationActiveMin - AStepMin);
    if FState.Nodes[Nd].HoldDepartureMin > 0.0 then
      FState.Nodes[Nd].HoldDepartureMin := Max(0.0, FState.Nodes[Nd].HoldDepartureMin - AStepMin);
    if FState.Nodes[Nd].RestrictRegularBoardMin > 0.0 then
      FState.Nodes[Nd].RestrictRegularBoardMin := Max(0.0, FState.Nodes[Nd].RestrictRegularBoardMin - AStepMin);
    if FState.Nodes[Nd].PlatformPauseMin > 0.0 then
      FState.Nodes[Nd].PlatformPauseMin := Max(0.0, FState.Nodes[Nd].PlatformPauseMin - AStepMin);
    if FState.Nodes[Nd].ACFailureMin > 0.0 then
      FState.Nodes[Nd].ACFailureMin := Max(0.0, FState.Nodes[Nd].ACFailureMin - AStepMin);
  end;

  // Countdown timer koridor
  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    if FState.Corridors[Cr].CapOverrideTimerMin > 0.0 then
    begin
      FState.Corridors[Cr].CapOverrideTimerMin :=
        Max(0.0, FState.Corridors[Cr].CapOverrideTimerMin - AStepMin);
      if FState.Corridors[Cr].CapOverrideTimerMin <= 0.0 then
        FState.Corridors[Cr].CapOverride := 0;
    end;
    if FState.Corridors[Cr].PriorityLaneTimerMin > 0.0 then
      FState.Corridors[Cr].PriorityLaneTimerMin :=
        Max(0.0, FState.Corridors[Cr].PriorityLaneTimerMin - AStepMin);
  end;
end;

procedure TSimEngine.UpdateCorridors(AStepMin: Double);
var
  Cr: TCorridorID;
  I, Cap: Integer;
  Dens, Spd: Double;
begin
  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    FState.Corridors[Cr].ActiveBusCount := 0;
    FState.Corridors[Cr].BreakdownCount := 0;
  end;

  for I := 0 to MAX_TOTAL_BUSES - 1 do
  begin
    if not FState.Buses[I].Active then
      Continue;
    Cr := FState.Buses[I].CurrentCorridor;
    if FState.Buses[I].State in [bsMovingLoaded, bsReturningEmpty] then
      Inc(FState.Corridors[Cr].ActiveBusCount)
    else if FState.Buses[I].State = bsBreakdown then
    begin
      Inc(FState.Corridors[Cr].ActiveBusCount);
      Inc(FState.Corridors[Cr].BreakdownCount);
    end;
  end;

  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    if FState.Corridors[Cr].CapOverride > 0 then
      Cap := FState.Corridors[Cr].CapOverride
    else
      Cap := FState.Corridors[Cr].BaseCap;

    // Bus mogok menutup 1 slot paralel
    Cap := Max(1, Cap - FState.Corridors[Cr].BreakdownCount);
    FState.Corridors[Cr].EffectiveCap := Cap;

    Dens := FState.Corridors[Cr].ActiveBusCount / Cap;
    FState.Corridors[Cr].Density01 := Dens;

    // Faktor kecepatan berdasarkan rasio kepadatan & jalur prioritas
    if FState.Corridors[Cr].PriorityLaneTimerMin > 0.0 then
      Spd := 1.15
    else if Dens <= 0.70 then
      Spd := 1.0
    else if Dens <= 1.00 then
      Spd := 1.0 - ((Dens - 0.70) * 1.10)
    else
      Spd := Max(0.22, 0.67 - ((Dens - 1.0) * 0.45));

    FState.Corridors[Cr].SpeedFactor := Spd;
    FState.Corridors[Cr].StatusLevel := RatioToStatusLevel(Dens);

    if Dens >= 1.15 then
      FState.Corridors[Cr].GridlockMinutes :=
        FState.Corridors[Cr].GridlockMinutes + AStepMin;
  end;
end;

procedure TSimEngine.UpdateBuses(AStepMin: Double);
var
  I, GrpIdx, SlotsUsed, MaxSlots: Integer;
  TravelMin, StepProg: Double;
  IsMurur: Boolean;
  NextDest, ReturnDest: TNodeID;
begin
  for I := 0 to MAX_TOTAL_BUSES - 1 do
  begin
    if not FState.Buses[I].Active then
      Continue;

    case FState.Buses[I].State of
      bsIdle:
        begin
          // Tentukan tugas bus di simpul saat ini
          if FState.Buses[I].CurrentNode in [ndArafah, ndMuzdalifah] then
          begin
            MaxSlots := FScenario.Nodes[FState.Buses[I].CurrentNode].ParallelSlots;
            SlotsUsed := CountBusesInNodeSlot(FState.Buses[I].CurrentNode);
            if SlotsUsed < MaxSlots then
            begin
              GrpIdx := PickNextGroupForBus(FState.Buses[I].Maktab,
                FState.Buses[I].CurrentNode, True, IsMurur);
              if GrpIdx >= 0 then
              begin
                if FState.Buses[I].CurrentNode = ndArafah then
                begin
                  if IsMurur then
                    NextDest := ndMina
                  else
                    NextDest := ndMuzdalifah;
                end
                else
                  NextDest := ndMina;

                FState.Buses[I].CarryingGroupID := GrpIdx;
                FState.Buses[I].IsMururTrip := IsMurur;
                FState.Buses[I].TargetNode := NextDest;
                FState.Buses[I].CurrentCorridor :=
                  FindCorridorBetween(FState.Buses[I].CurrentNode, NextDest);
                FState.Buses[I].State := bsBoarding;
                FState.Buses[I].StateTimerMin :=
                  ComputeBoardingTime(FState.Groups[GrpIdx],
                    FState.Buses[I].CurrentNode, True);

                FState.Groups[GrpIdx].State := gsBoarding;
                FState.Groups[GrpIdx].AssignedBusID := I;
                FState.Groups[GrpIdx].TargetNode := NextDest;
                if IsMurur then
                begin
                  FState.Groups[GrpIdx].IsMururTagged := True;
                  Inc(FState.MururQuotaUsed);
                end;
                Continue;
              end;
            end;
          end;

          // Jika tidak ada muatan di simpul ini, kembali kosong ke simpul yang butuh armada
          if (FState.Nodes[ndMuzdalifah].GroupCountByMaktab[FState.Buses[I].Maktab] > 0) and
             ((FState.Nodes[ndMuzdalifah].GroupCount >= 45) or
              (FState.Nodes[ndArafah].GroupCountByMaktab[FState.Buses[I].Maktab] = 0)) then
            ReturnDest := ndMuzdalifah
          else if FState.Nodes[ndArafah].GroupCountByMaktab[FState.Buses[I].Maktab] > 0 then
            ReturnDest := ndArafah
          else if FState.Nodes[ndMuzdalifah].GroupCount > 0 then
            ReturnDest := ndMuzdalifah
          else if FState.Nodes[ndArafah].GroupCount > 0 then
            ReturnDest := ndArafah
          else
            ReturnDest := FState.Buses[I].CurrentNode;

          if ReturnDest <> FState.Buses[I].CurrentNode then
          begin
            FState.Buses[I].TargetNode := ReturnDest;
            FState.Buses[I].CurrentCorridor :=
              FindCorridorBetween(FState.Buses[I].CurrentNode, ReturnDest);
            FState.Buses[I].Progress01 := 0.0;
            FState.Buses[I].IsMururTrip := False;
            FState.Buses[I].State := bsReturningEmpty;
          end;
        end;

      bsBoarding:
        begin
          FState.Buses[I].StateTimerMin := FState.Buses[I].StateTimerMin - AStepMin;
          if FState.Buses[I].StateTimerMin <= 0.0 then
          begin
            FState.Buses[I].State := bsMovingLoaded;
            FState.Buses[I].Progress01 := 0.0;
            GrpIdx := FState.Buses[I].CarryingGroupID;
            if (GrpIdx >= 0) and (GrpIdx < TOTAL_GROUPS) then
              FState.Groups[GrpIdx].State := gsInTransit;
          end;
        end;

      bsMovingLoaded:
        begin
          TravelMin := ComputeCorridorTravelMin(FState.Buses[I].CurrentCorridor,
            FState.Buses[I].Maktab, FState.Buses[I].IsMururTrip,
            FState.Buses[I].IsFatigued);
          StepProg := AStepMin / Max(1.0, TravelMin);
          FState.Buses[I].Progress01 := FState.Buses[I].Progress01 + StepProg;

          if FState.Buses[I].Progress01 >= 1.0 then
          begin
            // Back-pressure: jika Muzdalifah mencapai kapasitas maksimum (130), bus tertahan
            if (FState.Buses[I].TargetNode = ndMuzdalifah) and
               (FState.Nodes[ndMuzdalifah].GroupCount >= MUZDALIFAH_MAX_CAP) then
            begin
              FState.Buses[I].Progress01 := 0.98;
              Continue;
            end;

            FState.Buses[I].Progress01 := 1.0;
            FState.Buses[I].State := bsAlighting;
            GrpIdx := FState.Buses[I].CarryingGroupID;
            if (GrpIdx >= 0) and (GrpIdx < TOTAL_GROUPS) then
            begin
              FState.Groups[GrpIdx].State := gsAlighting;
              FState.Buses[I].StateTimerMin :=
                ComputeBoardingTime(FState.Groups[GrpIdx],
                  FState.Buses[I].TargetNode, False);
            end
            else
              FState.Buses[I].StateTimerMin := 2.0;
          end;
        end;

      bsAlighting:
        begin
          FState.Buses[I].StateTimerMin := FState.Buses[I].StateTimerMin - AStepMin;
          if FState.Buses[I].StateTimerMin <= 0.0 then
          begin
            GrpIdx := FState.Buses[I].CarryingGroupID;
            if (GrpIdx >= 0) and (GrpIdx < TOTAL_GROUPS) then
            begin
              FState.Groups[GrpIdx].CurrentNode := FState.Buses[I].TargetNode;
              FState.Groups[GrpIdx].State := gsAtNode;
              FState.Groups[GrpIdx].AssignedBusID := -1;
              FState.Groups[GrpIdx].WaitMinutes := 0.0;

              if FState.Buses[I].TargetNode = ndMuzdalifah then
                FState.Groups[GrpIdx].MabitStatus := rsInProgress
              else if FState.Buses[I].TargetNode = ndMina then
              begin
                if FState.Buses[I].IsMururTrip then
                  FState.Groups[GrpIdx].MabitStatus := rsMururValid
                else
                  FState.Groups[GrpIdx].MabitStatus := rsValid;
              end
              else if FState.Buses[I].TargetNode = ndHotelMakkah then
                FState.Groups[GrpIdx].State := gsFinalized;
            end;

            FState.Buses[I].CarryingGroupID := -1;
            FState.Buses[I].CurrentNode := FState.Buses[I].TargetNode;
            FState.Buses[I].IsMururTrip := False;
            Inc(FState.Buses[I].ConsecutiveLoops);
            FState.Buses[I].ConditionPct := Max(15.0, FState.Buses[I].ConditionPct - 2.2);
            if FState.Buses[I].ConsecutiveLoops >= BUS_FATIGUE_LOOPS then
              FState.Buses[I].IsFatigued := True;

            FState.Buses[I].State := bsIdle;
          end;
        end;

      bsReturningEmpty:
        begin
          TravelMin := ComputeCorridorTravelMin(FState.Buses[I].CurrentCorridor,
            FState.Buses[I].Maktab, False, FState.Buses[I].IsFatigued) * 0.85;
          StepProg := AStepMin / Max(1.0, TravelMin);
          FState.Buses[I].Progress01 := FState.Buses[I].Progress01 + StepProg;
          if FState.Buses[I].Progress01 >= 1.0 then
          begin
            FState.Buses[I].Progress01 := 0.0;
            FState.Buses[I].CurrentNode := FState.Buses[I].TargetNode;
            FState.Buses[I].State := bsIdle;
          end;
        end;

      bsRepositioning, bsResting:
        begin
          FState.Buses[I].StateTimerMin := FState.Buses[I].StateTimerMin - AStepMin;
          if FState.Buses[I].StateTimerMin <= 0.0 then
          begin
            FState.Buses[I].StateTimerMin := 0.0;
            FState.Buses[I].State := bsIdle;
          end;
        end;

      bsBreakdown:
        begin
          FState.Buses[I].BreakdownRemainingMin :=
            FState.Buses[I].BreakdownRemainingMin - AStepMin;
          if FState.Buses[I].BreakdownRemainingMin <= 0.0 then
          begin
            FState.Buses[I].BreakdownRemainingMin := 0.0;
            FState.Buses[I].ConditionPct := Max(65.0, FState.Buses[I].ConditionPct);
            if FState.Buses[I].CarryingGroupID >= 0 then
              FState.Buses[I].State := bsMovingLoaded
            else
              FState.Buses[I].State := bsIdle;
          end;
        end;
    end;
  end;
end;

procedure TSimEngine.UpdateGroups(AStepMin: Double);
var
  I: Integer;
  HoursDelta, StamDelta, HydDelta, HydMult, HeatFactor: Double;
  Nd: TNodeID;
  Prof: TGroupProfile;
  IsHot, IsCrowdedMuz, IsCrowdedMina, DoMedCheck: Boolean;
begin
  HoursDelta := AStepMin / MINUTES_PER_HOUR;
  IsHot := FState.CurrentTempC >= HEAT_OPEN_THRESHOLD_C;
  IsCrowdedMuz := FState.Nodes[ndMuzdalifah].GroupCount > MUZDALIFAH_DRAIN_CAP;

  FMedSpawnAccumMin := FMedSpawnAccumMin + AStepMin;
  DoMedCheck := FMedSpawnAccumMin >= MED_SPAWN_CHECK_STEP_MIN;
  if DoMedCheck then
    FMedSpawnAccumMin := 0.0;

  for I := 0 to TOTAL_GROUPS - 1 do
  begin
    if FState.Groups[I].State = gsFinalized then
      Continue;

    // Cek batas akhir Wukuf (fajar 10 Zulhijjah)
    if (FState.Groups[I].WukufStatus <> rsValid) and
       (FState.TotalGameMin >= FScenario.WukufFajrCutoffMin) then
      FState.Groups[I].WukufStatus := rsMissed;

    // Timer rombongan terpisah / menunggu verifikasi
    if FState.Groups[I].State = gsWaitingVerify then
    begin
      FState.Groups[I].BlockedMinutes := FState.Groups[I].BlockedMinutes - AStepMin;
      if FState.Groups[I].BlockedMinutes <= 0.0 then
      begin
        FState.Groups[I].BlockedMinutes := 0.0;
        FState.Groups[I].State := gsAtNode;
      end;
    end;

    Nd := FState.Groups[I].CurrentNode;
    Prof := FScenario.GroupProfiles[FState.Groups[I].GroupType];

    // Hitung waktu tunggu di simpul
    if FState.Groups[I].State in [gsAtNode, gsWaitingVerify] then
      FState.Groups[I].WaitMinutes := FState.Groups[I].WaitMinutes + AStepMin;

    // Faktor pengali hidrasi (Unit Hidrasi memperlambat penurunan 50%)
    HydMult := FState.HydrationLossEventMult;
    if FState.Nodes[Nd].HydrationActiveMin > 0.0 then
      HydMult := HydMult * HYDRATION_LOSS_MULT;

    StamDelta := 0.0;
    HydDelta := 0.0;

    case Nd of
      ndHotelMakkah:
        begin
          StamDelta := Prof.TentComfortRecoveryPerHr * 1.2;
          HydDelta := 6.0;
        end;

      ndArafah:
        begin
          HeatFactor := FScenario.Nodes[ndArafah].HeatStaminaFactor;
          if IsHot then
          begin
            StamDelta := -Prof.OpenHeatStaminaLossPerHr * HeatFactor;
            HydDelta := -Prof.OpenHeatHydrationLossPerHr * HeatFactor * HydMult;
          end
          else
          begin
            StamDelta := -Prof.OpenHeatStaminaLossPerHr * 0.12;
            HydDelta := -Prof.OpenHeatHydrationLossPerHr * 0.15 * HydMult;
          end;
        end;

      ndMuzdalifah:
        begin
          if IsHot or IsCrowdedMuz then
          begin
            StamDelta := -Prof.OpenHeatStaminaLossPerHr * (1.0 + Ord(IsCrowdedMuz) * 0.35);
            HydDelta := -Prof.OpenHeatHydrationLossPerHr * HydMult;
            FState.Groups[I].UncomfortableWaitMin :=
              FState.Groups[I].UncomfortableWaitMin + AStepMin;
          end
          else
          begin
            StamDelta := -Prof.OpenHeatStaminaLossPerHr * 0.35;
            HydDelta := -Prof.OpenHeatHydrationLossPerHr * 0.45 * HydMult;
          end;
        end;

      ndMina:
        begin
          IsCrowdedMina := FState.Nodes[ndMina].GroupCountByMaktab[FState.Groups[I].Maktab] >
            FScenario.Maktabs[FState.Groups[I].Maktab].MinaComfortCap;

          if (FState.Nodes[ndMina].ACFailureMin > 0.0) and
             (FState.Nodes[ndMina].ACFailureMaktab = FState.Groups[I].Maktab) then
          begin
            StamDelta := -8.0;
            HydDelta := -Prof.OpenHeatHydrationLossPerHr * HydMult;
            FState.Groups[I].UncomfortableWaitMin :=
              FState.Groups[I].UncomfortableWaitMin + AStepMin;
          end
          else if IsCrowdedMina then
          begin
            StamDelta := Prof.TentComfortRecoveryPerHr * 0.25;
            HydDelta := -Prof.OpenHeatHydrationLossPerHr * 0.35 * HydMult;
            FState.Groups[I].UncomfortableWaitMin :=
              FState.Groups[I].UncomfortableWaitMin + AStepMin * 0.5;
          end
          else
          begin
            StamDelta := Prof.TentComfortRecoveryPerHr;
            HydDelta := -Prof.OpenHeatHydrationLossPerHr * 0.20 * HydMult;
            if FState.Nodes[ndMina].HydrationActiveMin > 0.0 then
              HydDelta := 3.0;
          end;
        end;
    end;

    // Penumpang dalam bus mogok kehilangan stamina lebih cepat
    if (FState.Groups[I].State = gsInTransit) and
       (FState.Groups[I].AssignedBusID >= 0) and
       (FState.Buses[FState.Groups[I].AssignedBusID].State = bsBreakdown) then
      StamDelta := -8.0;

    // Kehadiran Tim Medis di simpul menahan penurunan stamina
    if (StamDelta < 0.0) and (FState.Nodes[Nd].MedicalTeamCount > 0) then
      StamDelta := StamDelta * 0.55;

    FState.Groups[I].Stamina := Max(0.0, Min(100.0,
      FState.Groups[I].Stamina + StamDelta * HoursDelta));
    FState.Groups[I].Hydration := Max(0.0, Min(100.0,
      FState.Groups[I].Hydration + HydDelta * HoursDelta));

    // Evaluasi kemunculan insiden medis organik bila stamina jatuh di bawah ambang
    if DoMedCheck and (not FState.Groups[I].HasActiveIncident) and
       (FState.Groups[I].State in [gsAtNode, gsWaitingVerify]) and
       (FState.Groups[I].Stamina < Prof.MedicalRiskStaminaThreshold) then
    begin
      if NextRand01 < 0.08 then
        SpawnAutoMedicalIncident(I);
    end;
  end;
end;

procedure TSimEngine.UpdateSupportAndMedical(AStepMin: Double);
var
  I, J, IncIdx: Integer;
  AmbActive: Boolean;
  AmbProg: Double;
begin
  // 1. Update Tim Medis Lapangan
  for I := 0 to High(FState.MedicalTeams) do
  begin
    if FState.MedicalTeams[I].IsTemporaryExtra then
    begin
      if FState.MedicalTeams[I].TempRemainingMin <= 0.0 then
        Continue;
      FState.MedicalTeams[I].TempRemainingMin :=
        Max(0.0, FState.MedicalTeams[I].TempRemainingMin - AStepMin);
      if FState.MedicalTeams[I].TempRemainingMin <= 0.0 then
      begin
        FState.MedicalTeams[I].State := ssIdle;
        FState.MedicalTeams[I].TargetIncidentID := -1;
        Continue;
      end;
    end;

    case FState.MedicalTeams[I].State of
      ssInTransit:
        begin
          FState.MedicalTeams[I].TimerMin := FState.MedicalTeams[I].TimerMin - AStepMin;
          if FState.MedicalTeams[I].TimerMin <= 0.0 then
          begin
            FState.MedicalTeams[I].AssignedNode := FState.MedicalTeams[I].TargetNode;
            FState.MedicalTeams[I].State := ssDeployed;
            FState.MedicalTeams[I].TimerMin := 0.0;
          end;
        end;

      ssDeployed:
        begin
          // Otomatis tangani insiden ringan-sedang yang aktif di simpul ini
          for J := 0 to High(FState.Incidents) do
          begin
            if (FState.Incidents[J].State = isActive) and
               (FState.Incidents[J].Node = FState.MedicalTeams[I].AssignedNode) and
               (FState.Incidents[J].Severity in [msMild, msModerate]) then
            begin
              FState.Incidents[J].State := isBeingTreated;
              FState.Incidents[J].AssignedUnitID := I;
              FState.MedicalTeams[I].State := ssTreating;
              FState.MedicalTeams[I].TargetIncidentID := FState.Incidents[J].ID;
              FState.MedicalTeams[I].TimerMin := MEDICAL_TREAT_MIN;
              Break;
            end;
          end;
        end;

      ssTreating:
        begin
          FState.MedicalTeams[I].TimerMin := FState.MedicalTeams[I].TimerMin - AStepMin;
          if FState.MedicalTeams[I].TimerMin <= 0.0 then
          begin
            for J := 0 to High(FState.Incidents) do
            begin
              if FState.Incidents[J].ID = FState.MedicalTeams[I].TargetIncidentID then
              begin
                FState.Incidents[J].State := isResolved;
                IncIdx := FState.Incidents[J].GroupID;
                if (IncIdx >= 0) and (IncIdx < TOTAL_GROUPS) then
                begin
                  FState.Groups[IncIdx].HasActiveIncident := False;
                  FState.Groups[IncIdx].Stamina := Min(100.0, FState.Groups[IncIdx].Stamina + 18.0);
                  FState.Groups[IncIdx].Hydration := Min(100.0, FState.Groups[IncIdx].Hydration + 20.0);
                end;
                Break;
              end;
            end;
            FState.MedicalTeams[I].TargetIncidentID := -1;
            FState.MedicalTeams[I].State := ssDeployed;
            RequestSfx(sfxRoutine);
          end;
        end;
    end;
  end;

  // 2. Update Unit Ambulans Darurat
  AmbActive := False;
  AmbProg := 0.0;
  for I := 0 to AMBULANCE_TOTAL - 1 do
  begin
    if FState.Ambulances[I].State = ssReferring then
    begin
      FState.Ambulances[I].TimerMin := FState.Ambulances[I].TimerMin - AStepMin;
      AmbActive := True;
      AmbProg := 1.0 - (Max(0.0, FState.Ambulances[I].TimerMin) / AMBULANCE_REFERRAL_MIN);

      if FState.Ambulances[I].TimerMin <= 0.0 then
      begin
        for J := 0 to High(FState.Incidents) do
        begin
          if FState.Incidents[J].ID = FState.Ambulances[I].TargetIncidentID then
          begin
            FState.Incidents[J].State := isResolved;
            IncIdx := FState.Incidents[J].GroupID;
            if (IncIdx >= 0) and (IncIdx < TOTAL_GROUPS) then
            begin
              FState.Groups[IncIdx].HasActiveIncident := False;
              FState.Groups[IncIdx].Stamina := Min(100.0, FState.Groups[IncIdx].Stamina + 25.0);
            end;
            Break;
          end;
        end;
        FState.Ambulances[I].TargetIncidentID := -1;
        FState.Ambulances[I].State := ssIdle;
        FState.Ambulances[I].TimerMin := 0.0;
        RequestSfx(sfxRoutine);
      end;
    end;
  end;

  FState.Corridors[crZM].AmbulanceActive := AmbActive;
  FState.Corridors[crZM].AmbulanceProgress01 := AmbProg;

  // 3. Update Timer Insiden Medis Aktif & Cek Eskalasi Batas Tanggap (40 mnt)
  for J := 0 to High(FState.Incidents) do
  begin
    if FState.Incidents[J].State = isActive then
    begin
      FState.Incidents[J].ElapsedMin := FState.Incidents[J].ElapsedMin + AStepMin;
      if FState.Incidents[J].ElapsedMin >= FState.Incidents[J].DeadlineMin then
      begin
        if FState.Incidents[J].Severity = msMild then
        begin
          FState.Incidents[J].Severity := msModerate;
          FState.Incidents[J].ElapsedMin := 0.0;
          FState.Incidents[J].DeadlineMin := SEVERE_DEADLINE_MIN;
          RequestSfx(sfxCaution);
        end
        else
        begin
          FState.Incidents[J].State := isEscalatedDelayed;
          IncIdx := FState.Incidents[J].GroupID;
          if (IncIdx >= 0) and (IncIdx < TOTAL_GROUPS) then
            FState.Groups[IncIdx].HasActiveIncident := False;
          RequestSfx(sfxCritical);
        end;
      end;
    end;
  end;
end;

procedure TSimEngine.RebuildAggregates;
var
  Nd: TNodeID;
  Mk: TMaktabID;
  I, Cap: Integer;
  SumStam, SumHyd: array[TMaktabID] of Double;
  CntMkt: array[TMaktabID] of Integer;
  Ratio: Double;
  H, M: Integer;
begin
  // Reset agregat simpul
  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    FState.Nodes[Nd].GroupCount := 0;
    FState.Nodes[Nd].RistiCount := 0;
    FState.Nodes[Nd].RegularCount := 0;
    FState.Nodes[Nd].MarshalCount := 0;
    FState.Nodes[Nd].MedicalTeamCount := 0;
    FState.Nodes[Nd].MaxWaitMin := 0.0;
    for Mk := Low(TMaktabID) to High(TMaktabID) do
    begin
      FState.Nodes[Nd].GroupCountByMaktab[Mk] := 0;
      FState.Nodes[Nd].RistiCountByMaktab[Mk] := 0;
    end;
  end;

  // Reset agregat maktab
  for Mk := Low(TMaktabID) to High(TMaktabID) do
  begin
    FState.Maktabs[Mk].ID := Mk;
    FState.Maktabs[Mk].ActiveBusCount := 0;
    FState.Maktabs[Mk].TotalGroups := 0;
    FState.Maktabs[Mk].MovedGroups := 0;
    FState.Maktabs[Mk].RistiCount := 0;
    SumStam[Mk] := 0.0;
    SumHyd[Mk] := 0.0;
    CntMkt[Mk] := 0;
  end;

  // Hitung dari 200 rombongan
  for I := 0 to TOTAL_GROUPS - 1 do
  begin
    Mk := FState.Groups[I].Maktab;
    Inc(FState.Maktabs[Mk].TotalGroups);
    Inc(CntMkt[Mk]);
    SumStam[Mk] := SumStam[Mk] + FState.Groups[I].Stamina;
    SumHyd[Mk] := SumHyd[Mk] + FState.Groups[I].Hydration;
    if FState.Groups[I].GroupType = gtRisti then
      Inc(FState.Maktabs[Mk].RistiCount);

    // Dalam mode Krisis 9 Zulhijjah, progres dihitung dari rombongan yang sudah meninggalkan Arafah
    if (FState.Groups[I].CurrentNode in [ndMuzdalifah, ndMina, ndHotelMakkah]) or
       (FState.Groups[I].State = gsFinalized) then
      Inc(FState.Maktabs[Mk].MovedGroups);

    if FState.Groups[I].State in [gsAtNode, gsBoarding, gsAlighting, gsWaitingVerify, gsFinalized] then
    begin
      Nd := FState.Groups[I].CurrentNode;
      Inc(FState.Nodes[Nd].GroupCount);
      Inc(FState.Nodes[Nd].GroupCountByMaktab[Mk]);
      if FState.Groups[I].GroupType = gtRisti then
      begin
        Inc(FState.Nodes[Nd].RistiCount);
        Inc(FState.Nodes[Nd].RistiCountByMaktab[Mk]);
      end
      else
        Inc(FState.Nodes[Nd].RegularCount);

      if FState.Groups[I].WaitMinutes > FState.Nodes[Nd].MaxWaitMin then
        FState.Nodes[Nd].MaxWaitMin := FState.Groups[I].WaitMinutes;
    end;
  end;

  // Hitung bus aktif per maktab
  for I := 0 to MAX_TOTAL_BUSES - 1 do
    if FState.Buses[I].Active and (FState.Buses[I].State <> bsInactive) then
      Inc(FState.Maktabs[FState.Buses[I].Maktab].ActiveBusCount);

  // Hitung Pengarah Alur & Tim Medis di simpul
  for I := 0 to FLOW_MARSHAL_TOTAL - 1 do
    if FState.Marshals[I].State = ssDeployed then
      Inc(FState.Nodes[FState.Marshals[I].AssignedNode].MarshalCount);

  for I := 0 to High(FState.MedicalTeams) do
  begin
    if FState.MedicalTeams[I].IsTemporaryExtra and
       (FState.MedicalTeams[I].TempRemainingMin <= 0.0) then
      Continue;
    if FState.MedicalTeams[I].State in [ssDeployed, ssTreating] then
      Inc(FState.Nodes[FState.MedicalTeams[I].AssignedNode].MedicalTeamCount);
  end;

  // Status level tiap simpul & puncak antrean Muzdalifah
  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    if FState.Nodes[Nd].GroupCount > FState.Nodes[Nd].PeakQueueCount then
      FState.Nodes[Nd].PeakQueueCount := FState.Nodes[Nd].GroupCount;

    Cap := Max(1, FScenario.Nodes[Nd].ComfortCap);
    Ratio := FState.Nodes[Nd].GroupCount / Cap;

    if Nd = ndMuzdalifah then
    begin
      if FState.Nodes[Nd].GroupCount >= MUZDALIFAH_MAX_CAP then
        FState.Nodes[Nd].StatusLevel := slEmergency
      else if FState.Nodes[Nd].GroupCount >= MUZDALIFAH_DRAIN_CAP then
        FState.Nodes[Nd].StatusLevel := slEmergency
      else if FState.Nodes[Nd].GroupCount >= MUZDALIFAH_COMFORT_CAP then
        FState.Nodes[Nd].StatusLevel := slCritical
      else
        FState.Nodes[Nd].StatusLevel := RatioToStatusLevel(Ratio);

      // Rekam momen kritis utama bila puncak Muzdalifah melampaui ambang padat
      if (FState.Nodes[Nd].GroupCount >= MUZDALIFAH_DRAIN_CAP) and
         (FState.Nodes[Nd].GroupCount >= FState.Metrics.PeakMuzdalifahQueue) then
      begin
        FState.TurningPointGameMin := FState.TotalGameMin;
        SplitTotalGameMin(FState.TotalGameMin, Cap, H, M);
        FState.TurningPointText := Format('Muzdalifah: %d (%s)',
          [FState.Nodes[Nd].GroupCount, FormatGameClock(H, M)]);
      end;
    end
    else if (Nd = ndMina) and (FState.Nodes[Nd].ACFailureMin > 0.0) then
      FState.Nodes[Nd].StatusLevel := slCritical
    else
      FState.Nodes[Nd].StatusLevel := RatioToStatusLevel(Ratio);
  end;

  // Rerata stamina & status tiap maktab
  for Mk := Low(TMaktabID) to High(TMaktabID) do
  begin
    if CntMkt[Mk] > 0 then
    begin
      FState.Maktabs[Mk].AvgStamina := SumStam[Mk] / CntMkt[Mk];
      FState.Maktabs[Mk].AvgHydration := SumHyd[Mk] / CntMkt[Mk];
    end;

    if FState.Maktabs[Mk].AvgStamina < 40.0 then
      FState.Maktabs[Mk].StatusLevel := slEmergency
    else if FState.Maktabs[Mk].AvgStamina < 58.0 then
      FState.Maktabs[Mk].StatusLevel := slCritical
    else if FState.Maktabs[Mk].AvgStamina < 75.0 then
      FState.Maktabs[Mk].StatusLevel := slCaution
    else
      FState.Maktabs[Mk].StatusLevel := slSafe;
  end;
end;

procedure TSimEngine.RebuildNotifyCards;
var
  Slot, ActiveMed, I: Integer;
  WorstMk: TMaktabID;
  WorstRisti: Integer;
  Mk: TMaktabID;

  procedure PushCard(const AID, AText: string; ASev: TStatusLevel;
    AKind: TSelectionKind; ANode: TNodeID; ACorr: TCorridorID; AMk: TMaktabID);
  begin
    if Slot >= MAX_NOTIFY_CARDS then Exit;
    FState.NotifyCards[Slot].Active := True;
    FState.NotifyCards[Slot].ID := AID;
    FState.NotifyCards[Slot].Severity := ASev;
    FState.NotifyCards[Slot].DisplayText := AText;
    FState.NotifyCards[Slot].TargetKind := AKind;
    FState.NotifyCards[Slot].TargetNode := ANode;
    FState.NotifyCards[Slot].TargetCorridor := ACorr;
    FState.NotifyCards[Slot].TargetMaktab := AMk;
    FState.NotifyCards[Slot].CreatedGameMin := FState.TotalGameMin;
    Inc(Slot);
  end;

begin
  for I := 0 to MAX_NOTIFY_CARDS - 1 do
  begin
    FState.NotifyCards[I].Active := False;
    FState.NotifyCards[I].DisplayText := '';
  end;
  Slot := 0;

  // Prioritas 1: Insiden medis aktif
  ActiveMed := 0;
  for I := 0 to High(FState.Incidents) do
    if FState.Incidents[I].State = isActive then
      Inc(ActiveMed);
  if ActiveMed > 0 then
    PushCard('med', TrFmtSafe('notify.medical_active_fmt', [ActiveMed]),
      slEmergency, skNode, ndMuzdalifah, crZM, mkB);

  // Prioritas 2: Kepadatan Muzdalifah
  if FState.Nodes[ndMuzdalifah].GroupCount >= MUZDALIFAH_MAX_CAP then
    PushCard('muz_max', TrSafe('notify.muzdalifah_full'),
      slEmergency, skNode, ndMuzdalifah, crZM, mkB)
  else if FState.Nodes[ndMuzdalifah].GroupCount >= MUZDALIFAH_COMFORT_CAP then
    PushCard('muz_crowd', TrSafe('notify.muzdalifah_crowded'),
      slEmergency, skNode, ndMuzdalifah, crZM, mkB);

  // Prioritas 3: Antrean Risti terbanyak di Maktab
  WorstMk := mkB;
  WorstRisti := 0;
  for Mk := Low(TMaktabID) to High(TMaktabID) do
  begin
    I := FState.Nodes[ndArafah].RistiCountByMaktab[Mk] +
         FState.Nodes[ndMuzdalifah].RistiCountByMaktab[Mk];
    if I > WorstRisti then
    begin
      WorstRisti := I;
      WorstMk := Mk;
    end;
  end;
  if WorstRisti >= 6 then
    PushCard('risti_q', TrFmtSafe('notify.maktab_risti_queue_fmt',
      [TrSafe(FScenario.Maktabs[WorstMk].NameKey)]),
      slCritical, skMaktab, ndMuzdalifah, crZM, WorstMk);

  // Prioritas 4: Kepadatan koridor Z-M
  if FState.Corridors[crZM].Density01 >= STATUS_CAUTION_RATIO then
    PushCard('zm_slow', TrFmtSafe('notify.corridor_slow_fmt',
      [TrSafe(FScenario.Corridors[crZM].LabelKey)]),
      slCaution, skCorridor, ndMuzdalifah, crZM, mkB);

  // Prioritas 5: Stok air / PKO rendah
  if FState.HydrationStock <= 24 then
    PushCard('water_low', TrFmtSafe('notify.water_low_fmt', [FState.HydrationStock]),
      slCaution, skNode, ndMina, crZM, mkB);
end;

procedure TSimEngine.CheckEndCondition;
var
  DoneByCritical, DoneByTime, AllInMina: Boolean;
begin
  if FState.IsFinished then
    Exit;

  DoneByCritical := IsCriticalFailureTriggered(FState.Metrics);
  DoneByTime := FState.TotalGameMin >= FScenario.EndTotalMin;
  AllInMina := (FState.Nodes[ndArafah].GroupCount = 0) and
               (FState.Nodes[ndMuzdalifah].GroupCount = 0) and
               (FState.Nodes[ndMina].GroupCount + FState.Nodes[ndHotelMakkah].GroupCount >= MINA_ALL_ARRIVED_GRACE);

  if DoneByCritical or DoneByTime or AllInMina then
  begin
    FState.IsFinished := True;
    FState.Paused := True;
    FState.CurrentPhase := phCompleted;
    RecalculateMetrics(FState, FScenario, FEventSafetyBonus, FEventEfficiencyBonus);
    if Assigned(FOnSimFinished) then
      FOnSimFinished(Self, FState.Metrics.Outcome);
  end;
end;

procedure TSimEngine.Step(AStepGameMin: Double);
var
  EvtIdx: Integer;
begin
  if FState.Paused or FState.IsFinished or (FState.ActiveEventIndex >= 0) then
    Exit;
  if AStepGameMin <= 0.0 then
    Exit;

  UpdatePhaseAndTimers(AStepGameMin);
  UpdateCorridors(AStepGameMin);
  UpdateBuses(AStepGameMin);
  UpdateGroups(AStepGameMin);
  UpdateSupportAndMedical(AStepGameMin);
  RebuildAggregates;

  // Evaluasi metrik berkala tiap 1 menit game
  FMetricsAccumMin := FMetricsAccumMin + AStepGameMin;
  if FMetricsAccumMin >= METRICS_UPDATE_STEP_MIN then
  begin
    FMetricsAccumMin := 0.0;
    RecalculateMetrics(FState, FScenario, FEventSafetyBonus, FEventEfficiencyBonus);
    RebuildNotifyCards;
  end;

  // Evaluasi Sutradara Gangguan Dinamis
  EvtIdx := FDirector.EvaluateTick(FState, FScenario, AStepGameMin);
  if EvtIdx >= 0 then
  begin
    RequestSfx(sfxCritical);
    if Assigned(FOnEventTriggered) then
      FOnEventTriggered(Self, EvtIdx);
  end;

  // Sampel telemetri untuk SQLite / TAChart
  FTelemetryAccumMin := FTelemetryAccumMin + AStepGameMin;
  if FTelemetryAccumMin >= FTelemetryStepMin then
  begin
    FTelemetryAccumMin := 0.0;
    if Assigned(FOnTelemetryReady) then
      FOnTelemetryReady(Self, BuildTelemetryPoint(FState));
  end;

  CheckEndCondition;
end;

procedure TSimEngine.SetPaused(APaused: Boolean);
begin
  if FState.IsFinished then
    FState.Paused := True
  else
    FState.Paused := APaused;
end;

procedure TSimEngine.TogglePause;
begin
  if FState.ActiveEventIndex >= 0 then
    Exit;
  SetPaused(not FState.Paused);
  RequestSfx(sfxClick);
end;

procedure TSimEngine.SetSpeed(ASpeed: Integer);
begin
  if ASpeed < SIM_SPEED_1X then ASpeed := SIM_SPEED_1X
  else if ASpeed > SIM_SPEED_4X then ASpeed := SIM_SPEED_4X;
  FState.SpeedMultiplier := ASpeed;
  RequestSfx(sfxClick);
end;

procedure TSimEngine.SelectNode(ANode: TNodeID);
begin
  FState.SelectionKind := skNode;
  FState.SelectedNode := ANode;
  RequestSfx(sfxClick);
end;

procedure TSimEngine.SelectCorridor(ACorridor: TCorridorID);
begin
  FState.SelectionKind := skCorridor;
  FState.SelectedCorridor := ACorridor;
  RequestSfx(sfxClick);
end;

procedure TSimEngine.SelectMaktab(AMaktab: TMaktabID);
begin
  FState.SelectionKind := skMaktab;
  FState.SelectedMaktab := AMaktab;
  RequestSfx(sfxClick);
end;

procedure TSimEngine.ClearSelection;
var
  Mk: TMaktabID;
begin
  FState.SelectionKind := skNode;
  FState.SelectedNode := ndMuzdalifah;
  FState.FilterRistiOnly := False;
  for Mk := Low(TMaktabID) to High(TMaktabID) do
    FState.Maktabs[Mk].HighlightRisti := False;
  RequestSfx(sfxClick);
end;

procedure TSimEngine.ToggleHighlightRisti(AMaktab: TMaktabID);
begin
  FState.Maktabs[AMaktab].HighlightRisti := not FState.Maktabs[AMaktab].HighlightRisti;
  RequestSfx(sfxClick);
end;

procedure TSimEngine.ToggleFilterRisti;
begin
  FState.FilterRistiOnly := not FState.FilterRistiOnly;
  RequestSfx(sfxClick);
end;

function TSimEngine.ReassignBus(ASourceMaktab, ATargetMaktab: TMaktabID;
  out AMsgKey: string): Boolean;
var
  I, BestBus: Integer;
begin
  Result := False;
  AMsgKey := 'error.no_bus_available';
  if ASourceMaktab = ATargetMaktab then
    Exit;

  BestBus := -1;
  // Utamakan bus yang sedang idle atau kembali kosong
  for I := 0 to MAX_TOTAL_BUSES - 1 do
  begin
    if FState.Buses[I].Active and (FState.Buses[I].Maktab = ASourceMaktab) and
       (FState.Buses[I].State in [bsIdle, bsReturningEmpty]) then
    begin
      BestBus := I;
      Break;
    end;
  end;

  if BestBus < 0 then
    Exit;

  FState.Buses[BestBus].Maktab := ATargetMaktab;
  FState.Buses[BestBus].State := bsRepositioning;
  FState.Buses[BestBus].StateTimerMin := BUS_REPOSITION_MIN;
  FState.Buses[BestBus].CarryingGroupID := -1;

  RebuildAggregates;
  RequestSfx(sfxRoutine);
  AMsgKey := 'actionbar.msg_bus_assigned_fmt';
  Result := True;
end;

function TSimEngine.AutoAddBusToSelected(out ASrcMaktab, ADstMaktab: TMaktabID;
  out AMsgKey: string): Boolean;
var
  Mk: TMaktabID;
  BestSrc: TMaktabID;
  BestQueueRatio, QRatio: Double;
begin
  if FState.SelectionKind = skMaktab then
    ADstMaktab := FState.SelectedMaktab
  else
    ADstMaktab := mkB;

  BestSrc := ADstMaktab;
  BestQueueRatio := 999999.0;

  for Mk := Low(TMaktabID) to High(TMaktabID) do
  begin
    if (Mk = ADstMaktab) or (FState.Maktabs[Mk].ActiveBusCount <= 2) then
      Continue;
    QRatio := (FState.Nodes[ndArafah].GroupCountByMaktab[Mk] +
               FState.Nodes[ndMuzdalifah].GroupCountByMaktab[Mk]) /
              Max(1, FState.Maktabs[Mk].ActiveBusCount);
    if QRatio < BestQueueRatio then
    begin
      BestQueueRatio := QRatio;
      BestSrc := Mk;
    end;
  end;

  ASrcMaktab := BestSrc;
  if BestSrc = ADstMaktab then
  begin
    AMsgKey := 'error.no_bus_available';
    Exit(False);
  end;

  Result := ReassignBus(BestSrc, ADstMaktab, AMsgKey);
end;

function TSimEngine.SetMururEnabled(AEnabled: Boolean; out AMsgKey: string): Boolean;
begin
  FState.MururEnabled := AEnabled;
  if AEnabled then
    AMsgKey := 'actionbar.msg_murur_on'
  else
    AMsgKey := 'actionbar.msg_murur_off';
  RequestSfx(sfxClick);
  Result := True;
end;

function TSimEngine.DeployFlowMarshal(ATargetNode: TNodeID;
  out AMsgKey: string): Boolean;
var
  I, FreeIdx: Integer;
begin
  Result := False;
  AMsgKey := 'error.no_unit_available';

  if FState.Nodes[ATargetNode].MarshalCount >= FLOW_MARSHAL_MAX_NODE then
    Exit;

  FreeIdx := -1;
  for I := 0 to FLOW_MARSHAL_TOTAL - 1 do
    if FState.Marshals[I].State = ssIdle then
    begin
      FreeIdx := I;
      Break;
    end;

  // Jika semua bertugas, relokasi 1 tim dari simpul lain yang sedang lengang
  if FreeIdx < 0 then
  begin
    for I := 0 to FLOW_MARSHAL_TOTAL - 1 do
      if (FState.Marshals[I].State = ssDeployed) and
         (FState.Marshals[I].AssignedNode <> ATargetNode) then
      begin
        FreeIdx := I;
        Break;
      end;
  end;

  if FreeIdx < 0 then
    Exit;

  FState.Marshals[FreeIdx].State := ssDeployed;
  FState.Marshals[FreeIdx].AssignedNode := ATargetNode;
  FState.Marshals[FreeIdx].TargetNode := ATargetNode;

  RebuildAggregates;
  RequestSfx(sfxRoutine);
  AMsgKey := 'actionbar.msg_marshal_deployed_fmt';
  Result := True;
end;

function TSimEngine.DeployMedicalTeam(ATargetNode: TNodeID;
  out AMsgKey: string): Boolean;
var
  I, FreeIdx: Integer;
begin
  Result := False;
  AMsgKey := 'error.no_unit_available';
  FreeIdx := -1;

  for I := 0 to High(FState.MedicalTeams) do
  begin
    if FState.MedicalTeams[I].IsTemporaryExtra and
       (FState.MedicalTeams[I].TempRemainingMin <= 0.0) then
      Continue;
    if FState.MedicalTeams[I].State = ssIdle then
    begin
      FreeIdx := I;
      Break;
    end;
  end;

  if FreeIdx < 0 then
  begin
    for I := 0 to High(FState.MedicalTeams) do
    begin
      if FState.MedicalTeams[I].IsTemporaryExtra and
         (FState.MedicalTeams[I].TempRemainingMin <= 0.0) then
        Continue;
      if (FState.MedicalTeams[I].State = ssDeployed) and
         (FState.MedicalTeams[I].AssignedNode <> ATargetNode) then
      begin
        FreeIdx := I;
        Break;
      end;
    end;
  end;

  if FreeIdx < 0 then
    Exit;

  FState.MedicalTeams[FreeIdx].State := ssInTransit;
  FState.MedicalTeams[FreeIdx].TargetNode := ATargetNode;
  FState.MedicalTeams[FreeIdx].TimerMin := MEDICAL_TRANSIT_MIN;

  RequestSfx(sfxRoutine);
  AMsgKey := 'actionbar.msg_medical_deployed_fmt';
  Result := True;
end;

function TSimEngine.DispatchAmbulance(ATargetNode: TNodeID; out AETAMin: Integer;
  out AMsgKey: string): Boolean;
var
  I, AmbIdx, IncIdx: Integer;
begin
  Result := False;
  AETAMin := 0;
  AMsgKey := 'error.no_unit_available';

  AmbIdx := -1;
  for I := 0 to AMBULANCE_TOTAL - 1 do
    if FState.Ambulances[I].State = ssIdle then
    begin
      AmbIdx := I;
      Break;
    end;

  if AmbIdx < 0 then
    Exit;

  // Cari insiden paling parah di simpul target (atau insiden aktif mana pun)
  IncIdx := -1;
  for I := 0 to High(FState.Incidents) do
  begin
    if FState.Incidents[I].State = isActive then
    begin
      if (FState.Incidents[I].Node = ATargetNode) and
         ((IncIdx < 0) or (FState.Incidents[I].Severity > FState.Incidents[IncIdx].Severity)) then
        IncIdx := I;
    end;
  end;

  FState.Ambulances[AmbIdx].State := ssReferring;
  FState.Ambulances[AmbIdx].TargetNode := ATargetNode;
  FState.Ambulances[AmbIdx].TimerMin := AMBULANCE_REFERRAL_MIN;
  AETAMin := Round(AMBULANCE_REFERRAL_MIN);

  if IncIdx >= 0 then
  begin
    FState.Incidents[IncIdx].State := isBeingTreated;
    FState.Incidents[IncIdx].AssignedUnitID := AmbIdx;
    FState.Ambulances[AmbIdx].TargetIncidentID := FState.Incidents[IncIdx].ID;
  end
  else
    FState.Ambulances[AmbIdx].TargetIncidentID := -1;

  RequestSfx(sfxRoutine);
  AMsgKey := 'actionbar.msg_ambulance_dispatched_fmt';
  Result := True;
end;

function TSimEngine.ActivateHydration(ATargetNode: TNodeID;
  out AMsgKey: string): Boolean;
begin
  Result := False;
  if FState.HydrationStock < HYDRATION_ACT_COST then
  begin
    AMsgKey := 'error.insufficient_water';
    Exit;
  end;

  Dec(FState.HydrationStock, HYDRATION_ACT_COST);
  FState.Nodes[ATargetNode].HydrationActiveMin := HYDRATION_DUR_MIN;
  RequestSfx(sfxRoutine);
  AMsgKey := 'actionbar.msg_hydration_active_fmt';
  Result := True;
end;

function TSimEngine.ExecutePKOAction(AAction: TPKOActionType;
  out AMsgKey: string): Boolean;
var
  I, Cnt: Integer;
  TargetCorr: TCorridorID;
begin
  Result := False;
  AMsgKey := 'error.insufficient_pko';

  case AAction of
    pkoReserveBus:
      begin
        if FState.ReserveBusesUsed >= MAX_RESERVE_BUSES then
        begin
          AMsgKey := 'error.max_reserve_bus';
          Exit;
        end;
        if FState.PKOStock < PKO_COST_RESERVE_BUS then
          Exit;

        for I := INITIAL_ACTIVE_BUSES to MAX_TOTAL_BUSES - 1 do
          if not FState.Buses[I].Active then
          begin
            Dec(FState.PKOStock, PKO_COST_RESERVE_BUS);
            FState.Buses[I].Active := True;
            FState.Buses[I].State := bsIdle;
            if FState.SelectionKind = skMaktab then
              FState.Buses[I].Maktab := FState.SelectedMaktab
            else
              FState.Buses[I].Maktab := mkB;
            FState.Buses[I].CurrentNode := ndArafah;
            FState.Buses[I].ConditionPct := 100.0;
            FState.Buses[I].ConsecutiveLoops := 0;
            FState.Buses[I].IsFatigued := False;
            Inc(FState.ReserveBusesUsed);
            RebuildAggregates;
            RequestSfx(sfxRoutine);
            AMsgKey := 'actionbar.msg_reserve_bus_fmt';
            Exit(True);
          end;
      end;

    pkoPriorityLane:
      begin
        if FState.PKOStock < PKO_COST_PRIORITY_LANE then
          Exit;
        if FState.SelectionKind = skCorridor then
          TargetCorr := FState.SelectedCorridor
        else
          TargetCorr := crZM;
        Dec(FState.PKOStock, PKO_COST_PRIORITY_LANE);
        FState.Corridors[TargetCorr].PriorityLaneTimerMin := PKO_PRIORITY_DUR_MIN;
        FState.Corridors[TargetCorr].CapOverride := 0;
        FState.Corridors[TargetCorr].CapOverrideTimerMin := 0.0;
        RequestSfx(sfxRoutine);
        AMsgKey := 'actionbar.msg_priority_lane_fmt';
        Exit(True);
      end;

    pkoEmergencyWater:
      begin
        if FState.PKOStock < PKO_COST_EMERG_WATER then
          Exit;
        Dec(FState.PKOStock, PKO_COST_EMERG_WATER);
        Inc(FState.HydrationStock, PKO_EMERG_WATER_GAIN);
        RequestSfx(sfxRoutine);
        AMsgKey := 'actionbar.msg_hydration_active_fmt';
        Exit(True);
      end;

    pkoExtraMedical:
      begin
        if FState.ExtraMedicalUsed >= PKO_EXTRA_MED_MAX_USE then
        begin
          AMsgKey := 'error.no_unit_available';
          Exit;
        end;
        if FState.PKOStock < PKO_COST_EXTRA_MED then
          Exit;
        I := MEDICAL_TEAM_TOTAL + FState.ExtraMedicalUsed;
        if I <= High(FState.MedicalTeams) then
        begin
          Dec(FState.PKOStock, PKO_COST_EXTRA_MED);
          FState.MedicalTeams[I].TempRemainingMin := PKO_EXTRA_MED_DUR_MIN;
          FState.MedicalTeams[I].State := ssDeployed;
          FState.MedicalTeams[I].AssignedNode := ndMuzdalifah;
          Inc(FState.ExtraMedicalUsed);
          RebuildAggregates;
          RequestSfx(sfxRoutine);
          AMsgKey := 'actionbar.msg_medical_deployed_fmt';
          Exit(True);
        end;
      end;

    pkoTanazulWave:
      begin
        if FState.PKOStock < PKO_COST_TANAZUL then
          Exit;
        Cnt := 0;
        for I := 0 to TOTAL_GROUPS - 1 do
        begin
          if (FState.Groups[I].GroupType = gtRisti) and
             (FState.Groups[I].CurrentNode = ndMina) and
             (FState.Groups[I].State = gsAtNode) and
             (FState.Groups[I].Stamina < TANAZUL_STAMINA_TRIG) then
          begin
            FState.Groups[I].IsTanazulTagged := True;
            FState.Groups[I].NafarPlan := npTanazul;
            FState.Groups[I].CurrentNode := ndHotelMakkah;
            FState.Groups[I].State := gsFinalized;
            Inc(Cnt);
            if Cnt >= TANAZUL_MAX_GROUPS then
              Break;
          end;
        end;
        if Cnt > 0 then
        begin
          Dec(FState.PKOStock, PKO_COST_TANAZUL);
          RebuildAggregates;
          RequestSfx(sfxRoutine);
          AMsgKey := 'actionbar.msg_tanazul_done_fmt';
          Exit(True);
        end
        else
          AMsgKey := 'error.no_unit_available';
      end;

    pkoQuickTow:
      begin
        if FState.PKOStock < PKO_COST_QUICK_TOW then
          Exit;
        for I := 0 to MAX_TOTAL_BUSES - 1 do
          if FState.Buses[I].Active and (FState.Buses[I].State = bsBreakdown) then
          begin
            Dec(FState.PKOStock, PKO_COST_QUICK_TOW);
            FState.Buses[I].BreakdownRemainingMin :=
              Min(FState.Buses[I].BreakdownRemainingMin, BUS_REPAIR_TOW_MIN);
            FState.Buses[I].ConditionPct := Max(70.0, FState.Buses[I].ConditionPct);
            RequestSfx(sfxRoutine);
            AMsgKey := 'actionbar.msg_tow_dispatched_fmt';
            Exit(True);
          end;
        AMsgKey := 'error.no_bus_available';
      end;
  end;
end;

function TSimEngine.CanResolveEventChoice(AChoiceIdx: Integer;
  out AErrorKey: string): Boolean;
begin
  Result := FDirector.CanSelectChoice(FState, FState.ActiveEventIndex,
    AChoiceIdx, AErrorKey);
end;

function TSimEngine.ResolveActiveEvent(AChoiceIdx: Integer;
  out APKODelta, AWaterDelta: Integer): Boolean;
var
  SafDelta, EffDelta: Double;
begin
  Result := False;
  APKODelta := 0;
  AWaterDelta := 0;
  if FState.ActiveEventIndex < 0 then
    Exit;

  Result := FDirector.ApplyChoice(FState, FScenario, FState.ActiveEventIndex,
    AChoiceIdx, APKODelta, AWaterDelta, SafDelta, EffDelta);
  if Result then
  begin
    FEventSafetyBonus := FEventSafetyBonus + SafDelta;
    FEventEfficiencyBonus := FEventEfficiencyBonus + EffDelta;
    RebuildAggregates;
    RecalculateMetrics(FState, FScenario, FEventSafetyBonus, FEventEfficiencyBonus);
    RebuildNotifyCards;
    RequestSfx(sfxClick);
  end;
end;

function TSimEngine.ExportSnapshotJSON: string;
begin
  Result := SerializeSimSnapshot(FState, FDirector);
end;

function TSimEngine.RestoreSnapshotJSON(const AJSON: string): Boolean;
begin
  Result := DeserializeSimSnapshot(AJSON, FState, FDirector);
  if Result then
  begin
    FTelemetryAccumMin := 0.0;
    FMetricsAccumMin := 0.0;
    FMedSpawnAccumMin := 0.0;
    RebuildAggregates;
    RecalculateMetrics(FState, FScenario, FEventSafetyBonus, FEventEfficiencyBonus);
    RebuildNotifyCards;
    RequestSfx(sfxRoutine);
  end;
end;

function TSimEngine.GetAvailableSupportCount(AType: TSupportUnitType;
  out ATotal: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  ATotal := 0;
  case AType of
    suFlowMarshal:
      begin
        ATotal := FLOW_MARSHAL_TOTAL;
        for I := 0 to FLOW_MARSHAL_TOTAL - 1 do
          if FState.Marshals[I].State = ssIdle then
            Inc(Result);
      end;
    suMedicalTeam:
      begin
        for I := 0 to High(FState.MedicalTeams) do
        begin
          if FState.MedicalTeams[I].IsTemporaryExtra and
             (FState.MedicalTeams[I].TempRemainingMin <= 0.0) then
            Continue;
          Inc(ATotal);
          if FState.MedicalTeams[I].State = ssIdle then
            Inc(Result);
        end;
      end;
    suAmbulance:
      begin
        ATotal := AMBULANCE_TOTAL;
        for I := 0 to AMBULANCE_TOTAL - 1 do
          if FState.Ambulances[I].State = ssIdle then
            Inc(Result);
      end;
  end;
end;

function TSimEngine.GetActiveEventDef(out ADef: TEventDef): Boolean;
begin
  Result := FDirector.GetEventDef(FState.ActiveEventIndex, ADef);
end;

procedure TSimEngine.RefreshLocalizedText;
begin
  RebuildNotifyCards;
end;

end.

