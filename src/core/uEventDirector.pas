unit uEventDirector;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Math, fpjson, jsonparser,
  uMasyairConst, uMasyairTypes;

type
  TLongIntArray = array of LongInt;
  TDoubleArray  = array of Double;

  // Hasil pra-parsing kondisi pemicu agar evaluasi tiap interval tidak perlu parsing JSON ulang
  TParsedTrigger = record
    HasCorridorDensity: Boolean;
    CorridorID: TCorridorID;
    CorridorDensityGte: Double;

    HasTempGte: Boolean;
    TempCGte: Double;

    HasNodeGroups: Boolean;
    HasMaxWait: Boolean;
    HasNodeOccupancy: Boolean;
    NodeID: TNodeID;
    NodeGroupsGte: Integer;
    MaxWaitMinGte: Double;
    NodeOccupancyGte: Double;
    RequiresNoMarshal: Boolean;

    HasAnyBusCondLt: Boolean;
    AnyBusCondLt: Double;

    HasMaktabOcc: Boolean;
    MaktabID: TMaktabID;
    MaktabOccGte: Double;

    HasFatiguedRatio: Boolean;
    FatiguedRatioGte: Double;
    LoopThreshold: Integer;
  end;

  // =========================================================================
  // Sutradara Gangguan Dinamis (Event Director)
  // Memicu skenario gangguan berbasis fase, ambang sistemik, & PRNG deterministik.
  // =========================================================================
  TEventDirector = class
  private
    FConfig: TEventDirectorConfig;
    FTriggers: array of TParsedTrigger;
    FRngState: LongWord;
    FCheckAccumMin: Double;
    FLastAffectedBusIdx: Integer;
    FLastAffectedNode: TNodeID;
    FLastAffectedCorridor: TCorridorID;

    function NextRandom01: Double; inline;
    function ParseJsonObj(const AJSON: string): TJSONObject;
    function JsonFloatDef(AObj: TJSONObject; const AKey: string; ADef: Double): Double;
    function JsonIntDef(AObj: TJSONObject; const AKey: string; ADef: Integer): Integer;
    function JsonBoolDef(AObj: TJSONObject; const AKey: string; ADef: Boolean): Boolean;
    function JsonStrDef(AObj: TJSONObject; const AKey: string; const ADef: string = ''): string;

    procedure PreParseTriggers;
    function CheckTriggerCondition(AIdx: Integer; const AState: TSimState;
      const AScenario: TScenarioConfig; out AResolvedNode: TNodeID;
      out AResolvedCorridor: TCorridorID; out AResolvedBusIdx: Integer): Boolean;

    procedure SpawnMedicalIncident(var AState: TSimState; ANode: TNodeID;
      ASeverity: TMedicalSeverity; ADeadlineMin: Double);
    procedure ApplyDirectEffects(AIdx: Integer; var AState: TSimState;
      const AScenario: TScenarioConfig);
  public
    constructor Create;
    destructor Destroy; override;

    // Muat definisi event dari TEventDirectorConfig dan pra-parsing trigger
    procedure Configure(const AConfig: TEventDirectorConfig;
      ASeed: LongWord = 20260909);

    // Atur ulang penghitung kemunculan, cooldown, dan PRNG untuk sesi baru
    procedure Reset(ASeed: LongWord = 20260909);

    // Evaluasi pemicu event secara berkala; mengembalikan indeks event atau -1
    function EvaluateTick(var AState: TSimState;
      const AScenario: TScenarioConfig; AStepGameMin: Double): Integer;

    // Validasi ketersediaan PKO, Air, atau Pengarah Alur sebelum pilihan dieksekusi
    function CanSelectChoice(const AState: TSimState;
      AEventIdx, AChoiceIdx: Integer; out AErrorKey: string): Boolean;

    // Terapkan efek pilihan respon pemain dan kembalikan delta biaya & indeks
    function ApplyChoice(var AState: TSimState; const AScenario: TScenarioConfig;
      AEventIdx, AChoiceIdx: Integer;
      out APKODelta, AWaterDelta: Integer;
      out ASafetyDelta, AEfficiencyDelta: Double): Boolean;

    // Akses metadata event untuk UI dialog
    function GetEventCount: Integer; inline;
    function GetEventDef(AIdx: Integer; out ADef: TEventDef): Boolean;

    // Akses state kemunculan untuk dukungan snapshot/rewind
    procedure ExportRuntimeState(out AOccurrences: TLongIntArray;
      out ALastTriggered: TDoubleArray; out ARngState: LongWord);
    procedure ImportRuntimeState(const AOccurrences: TLongIntArray;
      const ALastTriggered: TDoubleArray; ARngState: LongWord);

    property Enabled: Boolean read FConfig.Enabled write FConfig.Enabled;
    property AutoPauseOnEvent: Boolean read FConfig.AutoPauseOnEvent;
  end;

implementation

const
  EVENT_CHECK_INTERVAL_GAME_MIN = 5.0; // Cek pemicu tiap 5 menit waktu game

constructor TEventDirector.Create;
begin
  inherited Create;
  FillChar(FConfig, SizeOf(FConfig), 0);
  SetLength(FTriggers, 0);
  FRngState := 20260909;
  FCheckAccumMin := 0.0;
  FLastAffectedBusIdx := -1;
  FLastAffectedNode := ndMuzdalifah;
  FLastAffectedCorridor := crZM;
end;

destructor TEventDirector.Destroy;
begin
  SetLength(FTriggers, 0);
  SetLength(FConfig.Events, 0);
  inherited Destroy;
end;

// XorShift32 deterministik ringan (tanpa menyentuh RandSeed global)
function TEventDirector.NextRandom01: Double;
var
  X: LongWord;
begin
  X := FRngState;
  if X = 0 then
    X := 2463534242;
  X := X xor (X shl 13);
  X := X xor (X shr 17);
  X := X xor (X shl 5);
  FRngState := X;
  Result := (X and $00FFFFFF) / 16777216.0;
end;

function TEventDirector.ParseJsonObj(const AJSON: string): TJSONObject;
var
  Data: TJSONData;
begin
  Result := nil;
  if AJSON = '' then
    Exit;
  try
    Data := GetJSON(AJSON);
    if (Data <> nil) and (Data.JSONType = jtObject) then
      Result := TJSONObject(Data)
    else
      Data.Free;
  except
    Result := nil;
  end;
end;

function TEventDirector.JsonFloatDef(AObj: TJSONObject; const AKey: string;
  ADef: Double): Double;
var
  D: TJSONData;
begin
  Result := ADef;
  if AObj = nil then Exit;
  D := AObj.Find(AKey);
  if (D <> nil) and (D.JSONType = jtNumber) then
    Result := D.AsFloat;
end;

function TEventDirector.JsonIntDef(AObj: TJSONObject; const AKey: string;
  ADef: Integer): Integer;
var
  D: TJSONData;
begin
  Result := ADef;
  if AObj = nil then Exit;
  D := AObj.Find(AKey);
  if (D <> nil) and (D.JSONType = jtNumber) then
    Result := D.AsInteger;
end;

function TEventDirector.JsonBoolDef(AObj: TJSONObject; const AKey: string;
  ADef: Boolean): Boolean;
var
  D: TJSONData;
begin
  Result := ADef;
  if AObj = nil then Exit;
  D := AObj.Find(AKey);
  if (D <> nil) and (D.JSONType = jtBoolean) then
    Result := D.AsBoolean;
end;

function TEventDirector.JsonStrDef(AObj: TJSONObject; const AKey: string;
  const ADef: string): string;
var
  D: TJSONData;
begin
  Result := ADef;
  if AObj = nil then Exit;
  D := AObj.Find(AKey);
  if (D <> nil) and (D.JSONType = jtString) then
    Result := D.AsString;
end;

procedure TEventDirector.PreParseTriggers;
var
  I: Integer;
  Obj: TJSONObject;
  TmpCorr: TCorridorID;
  TmpNode: TNodeID;
  TmpMkt: TMaktabID;
begin
  SetLength(FTriggers, Length(FConfig.Events));
  for I := 0 to High(FConfig.Events) do
  begin
    FillChar(FTriggers[I], SizeOf(TParsedTrigger), 0);
    Obj := ParseJsonObj(FConfig.Events[I].TriggerJSON);
    if Obj = nil then
      Continue;
    try
      if Obj.Find('corridor_density_gte') <> nil then
      begin
        FTriggers[I].HasCorridorDensity := True;
        if not StrToCorridorID(JsonStrDef(Obj, 'corridor_id', 'zm'), TmpCorr) then
          TmpCorr := crZM;
        FTriggers[I].CorridorID := TmpCorr;
        FTriggers[I].CorridorDensityGte := JsonFloatDef(Obj, 'corridor_density_gte', 0.80);
      end;

      if Obj.Find('temp_c_gte') <> nil then
      begin
        FTriggers[I].HasTempGte := True;
        FTriggers[I].TempCGte := JsonFloatDef(Obj, 'temp_c_gte', 40.0);
      end;

      if not StrToNodeID(JsonStrDef(Obj, 'node_id', 'muzdalifah'), TmpNode) then
        TmpNode := ndMuzdalifah;
      FTriggers[I].NodeID := TmpNode;

      if Obj.Find('node_groups_gte') <> nil then
      begin
        FTriggers[I].HasNodeGroups := True;
        FTriggers[I].NodeGroupsGte := JsonIntDef(Obj, 'node_groups_gte', 40);
      end;

      if Obj.Find('max_wait_min_gte') <> nil then
      begin
        FTriggers[I].HasMaxWait := True;
        FTriggers[I].MaxWaitMinGte := JsonFloatDef(Obj, 'max_wait_min_gte', 90.0);
      end;

      if Obj.Find('node_occupancy_ratio_gte') <> nil then
      begin
        FTriggers[I].HasNodeOccupancy := True;
        FTriggers[I].NodeOccupancyGte := JsonFloatDef(Obj, 'node_occupancy_ratio_gte', 0.70);
      end;

      FTriggers[I].RequiresNoMarshal := JsonBoolDef(Obj, 'requires_no_marshal_at_target', False);

      if Obj.Find('any_bus_condition_lt') <> nil then
      begin
        FTriggers[I].HasAnyBusCondLt := True;
        FTriggers[I].AnyBusCondLt := JsonFloatDef(Obj, 'any_bus_condition_lt', BUS_BREAKDOWN_COND);
      end;

      if Obj.Find('maktab_occupancy_ratio_gte') <> nil then
      begin
        FTriggers[I].HasMaktabOcc := True;
        if not StrToMaktabID(JsonStrDef(Obj, 'maktab_id', 'B'), TmpMkt) then
          TmpMkt := mkB;
        FTriggers[I].MaktabID := TmpMkt;
        FTriggers[I].MaktabOccGte := JsonFloatDef(Obj, 'maktab_occupancy_ratio_gte', 0.90);
      end;

      if Obj.Find('fatigued_bus_ratio_gte') <> nil then
      begin
        FTriggers[I].HasFatiguedRatio := True;
        FTriggers[I].FatiguedRatioGte := JsonFloatDef(Obj, 'fatigued_bus_ratio_gte', 0.50);
        FTriggers[I].LoopThreshold := JsonIntDef(Obj, 'loop_threshold', BUS_FATIGUE_LOOPS);
      end;
    finally
      Obj.Free;
    end;
  end;
end;

procedure TEventDirector.Configure(const AConfig: TEventDirectorConfig;
  ASeed: LongWord);
begin
  FConfig := AConfig;
  PreParseTriggers;
  Reset(ASeed);
end;

procedure TEventDirector.Reset(ASeed: LongWord);
var
  I: Integer;
begin
  if FConfig.SeedDeterministic then
    FRngState := ASeed
  else
    FRngState := LongWord(GetTickCount64 and $FFFFFFFF) xor ASeed;

  FCheckAccumMin := 0.0;
  FLastAffectedBusIdx := -1;
  FLastAffectedNode := ndMuzdalifah;
  FLastAffectedCorridor := crZM;

  for I := 0 to High(FConfig.Events) do
  begin
    FConfig.Events[I].Occurrences := 0;
    FConfig.Events[I].LastTriggeredMin := -9999.0;
  end;
end;

function TEventDirector.CheckTriggerCondition(AIdx: Integer;
  const AState: TSimState; const AScenario: TScenarioConfig;
  out AResolvedNode: TNodeID; out AResolvedCorridor: TCorridorID;
  out AResolvedBusIdx: Integer): Boolean;
var
  Trg: TParsedTrigger;
  Evt: TEventDef;
  I, ActiveBuses, FatiguedCount, Cap: Integer;
  OccRatio, BestRatio: Double;
  Nd: TNodeID;
  FoundNode: Boolean;
begin
  Result := False;
  Evt := FConfig.Events[AIdx];
  Trg := FTriggers[AIdx];

  AResolvedNode := Trg.NodeID;
  AResolvedCorridor := Trg.CorridorID;
  AResolvedBusIdx := -1;

  // Cek jendela waktu & batas kemunculan
  if (not Evt.Enabled) or (Evt.Occurrences >= Evt.MaxOccurrences) then
    Exit;
  if (AState.TotalGameMin < Evt.WindowStartMin) or
     (AState.TotalGameMin > Evt.WindowEndMin) then
    Exit;
  if (AState.TotalGameMin - Evt.LastTriggeredMin) < Evt.CooldownGameMin then
    Exit;

  // 1. Kepadatan koridor
  if Trg.HasCorridorDensity then
  begin
    if AState.Corridors[Trg.CorridorID].Density01 < Trg.CorridorDensityGte then
      Exit;
    AResolvedCorridor := Trg.CorridorID;
  end;

  // 2. Suhu lingkungan
  if Trg.HasTempGte and (AState.CurrentTempC < Trg.TempCGte) then
    Exit;

  // 3. Jumlah rombongan di simpul
  if Trg.HasNodeGroups and
     (AState.Nodes[Trg.NodeID].GroupCount < Trg.NodeGroupsGte) then
    Exit;

  // 4. Waktu tunggu maksimum di simpul
  if Trg.HasMaxWait and
     (AState.Nodes[Trg.NodeID].MaxWaitMin < Trg.MaxWaitMinGte) then
    Exit;

  // 5. Kondisi mekanis bus rawan mogok
  if Trg.HasAnyBusCondLt then
  begin
    for I := 0 to MAX_TOTAL_BUSES - 1 do
    begin
      if AState.Buses[I].Active and
         (AState.Buses[I].State in [bsMovingLoaded, bsReturningEmpty]) and
         (AState.Buses[I].ConditionPct < Trg.AnyBusCondLt) then
      begin
        AResolvedBusIdx := I;
        AResolvedCorridor := AState.Buses[I].CurrentCorridor;
        Break;
      end;
    end;
    if AResolvedBusIdx < 0 then
      Exit;
  end;

  // 6. Hunian tenda Maktab di Mina
  if Trg.HasMaktabOcc then
  begin
    Cap := AScenario.Maktabs[Trg.MaktabID].MinaComfortCap;
    if Cap <= 0 then
      Exit;
    OccRatio := AState.Nodes[ndMina].GroupCountByMaktab[Trg.MaktabID] / Cap;
    if OccRatio < Trg.MaktabOccGte then
      Exit;
    AResolvedNode := ndMina;
  end;

  // 7. Rasio kelelahan kru armada
  if Trg.HasFatiguedRatio then
  begin
    ActiveBuses := 0;
    FatiguedCount := 0;
    for I := 0 to MAX_TOTAL_BUSES - 1 do
    begin
      if AState.Buses[I].Active and (AState.Buses[I].State <> bsInactive) then
      begin
        Inc(ActiveBuses);
        if AState.Buses[I].IsFatigued or
           (AState.Buses[I].ConsecutiveLoops >= Trg.LoopThreshold) then
          Inc(FatiguedCount);
      end;
    end;
    if (ActiveBuses = 0) or ((FatiguedCount / ActiveBuses) < Trg.FatiguedRatioGte) then
      Exit;
  end;

  // 8. Kepadatan simpul dinamis tanpa Pengarah Alur (mis. rombongan terpisah)
  if Trg.HasNodeOccupancy then
  begin
    FoundNode := False;
    BestRatio := 0.0;
    for Nd := ndArafah to ndMina do
    begin
      Cap := AScenario.Nodes[Nd].ComfortCap;
      if Cap <= 0 then Continue;
      OccRatio := AState.Nodes[Nd].GroupCount / Cap;
      if (OccRatio >= Trg.NodeOccupancyGte) and
         ((not Trg.RequiresNoMarshal) or (AState.Nodes[Nd].MarshalCount = 0)) and
         (OccRatio > BestRatio) then
      begin
        BestRatio := OccRatio;
        AResolvedNode := Nd;
        FoundNode := True;
      end;
    end;
    if not FoundNode then
      Exit;
  end;

  Result := True;
end;

procedure TEventDirector.SpawnMedicalIncident(var AState: TSimState;
  ANode: TNodeID; ASeverity: TMedicalSeverity; ADeadlineMin: Double);
var
  I, TargetGrp, Len: Integer;
begin
  TargetGrp := -1;
  // Prioritaskan rombongan Risti yang berada di simpul target
  for I := 0 to TOTAL_GROUPS - 1 do
  begin
    if (AState.Groups[I].CurrentNode = ANode) and
       (AState.Groups[I].State = gsAtNode) and
       (not AState.Groups[I].HasActiveIncident) then
    begin
      if (TargetGrp < 0) or (AState.Groups[I].GroupType = gtRisti) then
      begin
        TargetGrp := I;
        if AState.Groups[I].GroupType = gtRisti then
          Break;
      end;
    end;
  end;

  if TargetGrp < 0 then
    Exit;

  AState.Groups[TargetGrp].HasActiveIncident := True;
  Inc(AState.NextIncidentID);

  Len := Length(AState.Incidents);
  SetLength(AState.Incidents, Len + 1);
  AState.Incidents[Len].ID := AState.NextIncidentID;
  AState.Incidents[Len].GroupID := TargetGrp;
  AState.Incidents[Len].Maktab := AState.Groups[TargetGrp].Maktab;
  AState.Incidents[Len].Node := ANode;
  AState.Incidents[Len].Severity := ASeverity;
  AState.Incidents[Len].State := isActive;
  AState.Incidents[Len].ElapsedMin := 0.0;
  AState.Incidents[Len].DeadlineMin := ADeadlineMin;
  AState.Incidents[Len].AssignedUnitID := -1;
end;

procedure TEventDirector.ApplyDirectEffects(AIdx: Integer;
  var AState: TSimState; const AScenario: TScenarioConfig);
var
  Obj: TJSONObject;
  CorrID: TCorridorID;
  NdID: TNodeID;
  MkID: TMaktabID;
  DurMin, TempDelta, HydMult, DeadlineMin: Double;
  CapOverride, MildCnt, ModCnt, I, BlockedCnt: Integer;
begin
  Obj := ParseJsonObj(FConfig.Events[AIdx].DirectEffectsJSON);
  if Obj = nil then
    Exit;
  try
    DurMin := JsonFloatDef(Obj, 'duration_game_min', 90.0);

    // 1. Pembatasan kapasitas koridor (mis. penutupan lajur Z-M)
    CapOverride := JsonIntDef(Obj, 'corridor_parallel_cap_override', 0);
    if CapOverride > 0 then
    begin
      if not StrToCorridorID(JsonStrDef(Obj, 'corridor_id', ''), CorrID) then
        CorrID := FLastAffectedCorridor;
      AState.Corridors[CorrID].CapOverride := CapOverride;
      AState.Corridors[CorrID].CapOverrideTimerMin := DurMin;
    end;

    // 2. Perubahan suhu & pengali hidrasi (Gelombang panas / angin dingin)
    TempDelta := JsonFloatDef(Obj, 'temp_spike_delta_c', 0.0);
    if TempDelta <> 0.0 then
    begin
      AState.TempEventDeltaC := TempDelta;
      AState.WeatherPenaltyTimerMin := Max(AState.WeatherPenaltyTimerMin, DurMin);
    end;

    HydMult := JsonFloatDef(Obj, 'hydration_loss_multiplier', 1.0);
    if HydMult > 1.0 then
    begin
      AState.HydrationLossEventMult := HydMult;
      AState.WeatherPenaltyTimerMin := Max(AState.WeatherPenaltyTimerMin, DurMin);
    end;

    // 3. Bus mogok di koridor
    if JsonIntDef(Obj, 'breakdown_bus_count', 0) > 0 then
    begin
      if (FLastAffectedBusIdx >= 0) and (FLastAffectedBusIdx < MAX_TOTAL_BUSES) then
      begin
        AState.Buses[FLastAffectedBusIdx].State := bsBreakdown;
        AState.Buses[FLastAffectedBusIdx].BreakdownRemainingMin :=
          JsonFloatDef(Obj, 'block_duration_min', BUS_REPAIR_REGULAR_MIN);
      end;
    end;

    // 4. Gangguan AC tenda Maktab di Mina
    if (Obj.Find('affected_groups_count') <> nil) and
       (Obj.Find('maktab_id') <> nil) then
    begin
      if not StrToMaktabID(JsonStrDef(Obj, 'maktab_id', 'B'), MkID) then
        MkID := mkB;
      AState.Nodes[ndMina].ACFailureMin := DurMin;
      AState.Nodes[ndMina].ACFailureMaktab := MkID;
    end;

    // 5. Klaster insiden medis
    MildCnt := JsonIntDef(Obj, 'spawn_medical_mild', 0);
    ModCnt := JsonIntDef(Obj, 'spawn_medical_moderate', 0);
    if (MildCnt > 0) or (ModCnt > 0) then
    begin
      if not StrToNodeID(JsonStrDef(Obj, 'node_id', 'muzdalifah'), NdID) then
        NdID := FLastAffectedNode;
      DeadlineMin := JsonFloatDef(Obj, 'escalate_deadline_min', 30.0);
      for I := 1 to MildCnt do
        SpawnMedicalIncident(AState, NdID, msMild, SEVERE_DEADLINE_MIN);
      for I := 1 to ModCnt do
        SpawnMedicalIncident(AState, NdID, msModerate, DeadlineMin);
    end;

    // 6. Rombongan terpisah / menunggu verifikasi
    BlockedCnt := JsonIntDef(Obj, 'blocked_group_count', 0);
    if BlockedCnt > 0 then
    begin
      DurMin := JsonFloatDef(Obj, 'block_duration_min', 45.0);
      for I := 0 to TOTAL_GROUPS - 1 do
      begin
        if (AState.Groups[I].CurrentNode = FLastAffectedNode) and
           (AState.Groups[I].State = gsAtNode) and
           (AState.Groups[I].BlockedMinutes <= 0.0) then
        begin
          AState.Groups[I].State := gsWaitingVerify;
          AState.Groups[I].BlockedMinutes := DurMin;
          Dec(BlockedCnt);
          if BlockedCnt <= 0 then
            Break;
        end;
      end;
    end;
  finally
    Obj.Free;
  end;

  // Gunakan parameter skenario agar bebas warning compiler
  if AScenario.ScenarioID = '' then
    Exit;
end;

function TEventDirector.EvaluateTick(var AState: TSimState;
  const AScenario: TScenarioConfig; AStepGameMin: Double): Integer;
var
  I, BestIdx, BestPriority: Integer;
  ResNode, BestNode: TNodeID;
  ResCorr, BestCorr: TCorridorID;
  ResBus, BestBus: Integer;
begin
  Result := -1;

  if (not FConfig.Enabled) or (Length(FConfig.Events) = 0) then
    Exit;
  if (AState.ActiveEventIndex >= 0) or AState.IsFinished then
    Exit;
  if AState.TotalEventsTriggered >= FConfig.MaxEventsPerSession then
    Exit;

  // Grace period awal agar pemain punya waktu membaca peta
  if (AState.TotalGameMin - AScenario.StartTotalMin) < FConfig.GracePeriodStartGameMin then
    Exit;

  // Jeda minimum antar-event
  if (AState.TotalEventsTriggered > 0) and
     ((AState.TotalGameMin - AState.LastEventGameMin) < FConfig.MinIntervalGameMin) then
    Exit;

  FCheckAccumMin := FCheckAccumMin + AStepGameMin;
  if FCheckAccumMin < EVENT_CHECK_INTERVAL_GAME_MIN then
    Exit;
  FCheckAccumMin := 0.0;

  BestIdx := -1;
  BestPriority := -1;
  BestNode := ndMuzdalifah;
  BestCorr := crZM;
  BestBus := -1;

  for I := 0 to High(FConfig.Events) do
  begin
    if CheckTriggerCondition(I, AState, AScenario, ResNode, ResCorr, ResBus) then
    begin
      if (FConfig.Events[I].Priority > BestPriority) and
         (NextRandom01 <= FConfig.Events[I].Probability) then
      begin
        BestPriority := FConfig.Events[I].Priority;
        BestIdx := I;
        BestNode := ResNode;
        BestCorr := ResCorr;
        BestBus := ResBus;
      end;
    end;
  end;

  if BestIdx < 0 then
    Exit;

  FLastAffectedNode := BestNode;
  FLastAffectedCorridor := BestCorr;
  FLastAffectedBusIdx := BestBus;

  Inc(FConfig.Events[BestIdx].Occurrences);
  FConfig.Events[BestIdx].LastTriggeredMin := AState.TotalGameMin;

  Inc(AState.TotalEventsTriggered);
  AState.LastEventGameMin := AState.TotalGameMin;
  AState.ActiveEventIndex := BestIdx;

  ApplyDirectEffects(BestIdx, AState, AScenario);

  if FConfig.AutoPauseOnEvent then
    AState.Paused := True;

  Result := BestIdx;
end;

function TEventDirector.CanSelectChoice(const AState: TSimState;
  AEventIdx, AChoiceIdx: Integer; out AErrorKey: string): Boolean;
var
  Choice: TEventChoiceDef;
  I, FreeMarshals: Integer;
begin
  Result := False;
  AErrorKey := '';

  if (AEventIdx < 0) or (AEventIdx > High(FConfig.Events)) then
    Exit;
  if (AChoiceIdx < 0) or (AChoiceIdx >= FConfig.Events[AEventIdx].ChoiceCount) then
    Exit;

  Choice := FConfig.Events[AEventIdx].Choices[AChoiceIdx];

  if AState.PKOStock < Choice.CostPKO then
  begin
    AErrorKey := 'error.insufficient_pko';
    Exit;
  end;

  if AState.HydrationStock < Choice.CostWater then
  begin
    AErrorKey := 'error.insufficient_water';
    Exit;
  end;

  if Choice.RequiresMarshal then
  begin
    FreeMarshals := 0;
    for I := 0 to FLOW_MARSHAL_TOTAL - 1 do
      if AState.Marshals[I].State = ssIdle then
        Inc(FreeMarshals);
    if FreeMarshals = 0 then
    begin
      AErrorKey := 'error.no_unit_available';
      Exit;
    end;
  end;

  Result := True;
end;

function TEventDirector.ApplyChoice(var AState: TSimState;
  const AScenario: TScenarioConfig; AEventIdx, AChoiceIdx: Integer;
  out APKODelta, AWaterDelta: Integer;
  out ASafetyDelta, AEfficiencyDelta: Double): Boolean;
var
  Choice: TEventChoiceDef;
  ErrKey: string;
  Obj: TJSONObject;
  CorrID: TCorridorID;
  NdID: TNodeID;
  MkFrom, MkTo: TMaktabID;
  I, Cnt, RestTarget, SpawnCnt: Integer;
  DurMin, StamDelta, RestRatio: Double;
begin
  Result := False;
  APKODelta := 0;
  AWaterDelta := 0;
  ASafetyDelta := 0.0;
  AEfficiencyDelta := 0.0;

  if not CanSelectChoice(AState, AEventIdx, AChoiceIdx, ErrKey) then
    Exit;

  Choice := FConfig.Events[AEventIdx].Choices[AChoiceIdx];

  // Potong biaya sumber daya
  if Choice.CostPKO > 0 then
  begin
    AState.PKOStock := Max(0, AState.PKOStock - Choice.CostPKO);
    APKODelta := -Choice.CostPKO;
  end;

  if Choice.CostWater > 0 then
  begin
    AState.HydrationStock := Max(0, AState.HydrationStock - Choice.CostWater);
    AWaterDelta := -Choice.CostWater;
  end;

  Obj := ParseJsonObj(Choice.EffectsJSON);
  if Obj <> nil then
  begin
    try
      // Delta indeks langsung (opsional)
      ASafetyDelta := JsonFloatDef(Obj, 'safety_delta', 0.0);
      AEfficiencyDelta := JsonFloatDef(Obj, 'efficiency_delta', 0.0);

      // Jalur pengawalan prioritas & pembatalan penutupan koridor
      if Obj.Find('activate_priority_lane_corridor') <> nil then
      begin
        if not StrToCorridorID(JsonStrDef(Obj, 'activate_priority_lane_corridor', 'zm'), CorrID) then
          CorrID := FLastAffectedCorridor;
        AState.Corridors[CorrID].PriorityLaneTimerMin :=
          JsonFloatDef(Obj, 'priority_lane_duration_min', PKO_PRIORITY_DUR_MIN);
        if JsonBoolDef(Obj, 'override_cap_cancel', False) then
        begin
          AState.Corridors[CorrID].CapOverride := 0;
          AState.Corridors[CorrID].CapOverrideTimerMin := 0.0;
        end;
      end;

      // Tahan pelepasan di simpul (mis. Arafah)
      if Obj.Find('hold_departure_node') <> nil then
      begin
        if StrToNodeID(JsonStrDef(Obj, 'hold_departure_node'), NdID) then
          AState.Nodes[NdID].HoldDepartureMin := JsonFloatDef(Obj, 'hold_duration_min', 45.0);
      end;

      // Aktifkan Murur & batasi boarding reguler sementara
      if JsonBoolDef(Obj, 'enable_murur_risti', False) then
        AState.MururEnabled := True;

      if Obj.Find('restrict_regular_boarding_node') <> nil then
      begin
        if StrToNodeID(JsonStrDef(Obj, 'restrict_regular_boarding_node'), NdID) then
          AState.Nodes[NdID].RestrictRegularBoardMin :=
            JsonFloatDef(Obj, 'restrict_duration_min', 60.0);
      end;

      if SameText(JsonStrDef(Obj, 'boarding_priority'), 'risti') then
        AState.BoardingPriorityRisti := True;

      // Hidrasi masif & pembatalan penalti cuaca
      if JsonBoolDef(Obj, 'hydrate_all_maktabs', False) then
      begin
        DurMin := JsonFloatDef(Obj, 'hydration_duration_min', 240.0);
        for NdID := ndArafah to ndMina do
          AState.Nodes[NdID].HydrationActiveMin := Max(AState.Nodes[NdID].HydrationActiveMin, DurMin);
      end;

      if JsonBoolDef(Obj, 'cancel_weather_penalty', False) or
         JsonBoolDef(Obj, 'cancel_weather_penalty_for_risti', False) then
      begin
        AState.TempEventDeltaC := 0.0;
        AState.HydrationLossEventMult := 1.0;
        AState.WeatherPenaltyTimerMin := 0.0;
      end;

      // Penyesuaian stamina maktab A & C (pilihan fokus pendingin Maktab B)
      StamDelta := JsonFloatDef(Obj, 'stamina_delta_maktab_a', 0.0);
      if StamDelta <> 0.0 then
        for I := 0 to TOTAL_GROUPS - 1 do
          if AState.Groups[I].Maktab = mkA then
            AState.Groups[I].Stamina := Max(0.0, Min(100.0, AState.Groups[I].Stamina + StamDelta));

      StamDelta := JsonFloatDef(Obj, 'stamina_delta_maktab_c', 0.0);
      if StamDelta <> 0.0 then
        for I := 0 to TOTAL_GROUPS - 1 do
          if AState.Groups[I].Maktab = mkC then
            AState.Groups[I].Stamina := Max(0.0, Min(100.0, AState.Groups[I].Stamina + StamDelta));

      // Penanganan bus mogok (derek cepat / transfer penumpang / tunggu mekanik)
      if (FLastAffectedBusIdx >= 0) and (FLastAffectedBusIdx < MAX_TOTAL_BUSES) and
         (AState.Buses[FLastAffectedBusIdx].State = bsBreakdown) then
      begin
        if Obj.Find('block_duration_override_min') <> nil then
          AState.Buses[FLastAffectedBusIdx].BreakdownRemainingMin :=
            JsonFloatDef(Obj, 'block_duration_override_min', BUS_REPAIR_TOW_MIN);

        if Obj.Find('restore_bus_condition_to') <> nil then
          AState.Buses[FLastAffectedBusIdx].ConditionPct :=
            JsonFloatDef(Obj, 'restore_bus_condition_to', 70.0);

        if JsonBoolDef(Obj, 'rescue_onboard_immediately', False) then
        begin
          Cnt := AState.Buses[FLastAffectedBusIdx].CarryingGroupID;
          if (Cnt >= 0) and (Cnt < TOTAL_GROUPS) then
          begin
            AState.Groups[Cnt].State := gsAtNode;
            AState.Groups[Cnt].CurrentNode := AState.Buses[FLastAffectedBusIdx].TargetNode;
            AState.Groups[Cnt].AssignedBusID := -1;
            AState.Buses[FLastAffectedBusIdx].CarryingGroupID := -1;
          end;
        end;

        StamDelta := JsonFloatDef(Obj, 'onboard_stamina_delta', 0.0);
        if StamDelta <> 0.0 then
        begin
          Cnt := AState.Buses[FLastAffectedBusIdx].CarryingGroupID;
          if (Cnt >= 0) and (Cnt < TOTAL_GROUPS) then
            AState.Groups[Cnt].Stamina := Max(0.0, AState.Groups[Cnt].Stamina + StamDelta);
        end;
      end;

      // Pembatalan gangguan AC tenda & Tanazul awal / relokasi tenda
      if JsonBoolDef(Obj, 'cancel_ac_penalty', False) then
        AState.Nodes[ndMina].ACFailureMin := 0.0;

      Cnt := JsonIntDef(Obj, 'trigger_tanazul_groups', 0);
      if Cnt > 0 then
      begin
        if not StrToMaktabID(JsonStrDef(Obj, 'target_maktab', 'B'), MkFrom) then
          MkFrom := mkB;
        for I := 0 to TOTAL_GROUPS - 1 do
        begin
          if (AState.Groups[I].Maktab = MkFrom) and
             (AState.Groups[I].GroupType = gtRisti) and
             (AState.Groups[I].CurrentNode = ndMina) and
             (AState.Groups[I].State = gsAtNode) then
          begin
            AState.Groups[I].IsTanazulTagged := True;
            AState.Groups[I].NafarPlan := npTanazul;
            AState.Groups[I].CurrentNode := ndHotelMakkah;
            AState.Groups[I].State := gsFinalized;
            Dec(Cnt);
            if Cnt <= 0 then
              Break;
          end;
        end;
      end;

      Cnt := JsonIntDef(Obj, 'relocate_groups_count', 0);
      if Cnt > 0 then
      begin
        if not StrToMaktabID(JsonStrDef(Obj, 'from_maktab', 'B'), MkFrom) then
          MkFrom := mkB;
        if not StrToMaktabID(JsonStrDef(Obj, 'to_maktab', 'A'), MkTo) then
          MkTo := mkA;
        for I := 0 to TOTAL_GROUPS - 1 do
        begin
          if (AState.Groups[I].Maktab = MkFrom) and
             (AState.Groups[I].CurrentNode = ndMina) and
             (AState.Groups[I].State = gsAtNode) then
          begin
            AState.Groups[I].Maktab := MkTo;
            Dec(Cnt);
            if Cnt <= 0 then
              Break;
          end;
        end;
      end;

      // Rotasi istirahat kru & aktivasi bus cadangan pengganti
      RestRatio := JsonFloatDef(Obj, 'rest_fleet_ratio', 0.0);
      if RestRatio > 0.0 then
      begin
        RestTarget := Max(1, Round(INITIAL_ACTIVE_BUSES * RestRatio));
        DurMin := JsonFloatDef(Obj, 'rest_duration_min', BUS_CREW_REST_MIN);
        for I := 0 to MAX_TOTAL_BUSES - 1 do
        begin
          if AState.Buses[I].Active and
             (AState.Buses[I].State in [bsIdle, bsReturningEmpty]) then
          begin
            AState.Buses[I].State := bsResting;
            AState.Buses[I].StateTimerMin := DurMin;
            AState.Buses[I].ConsecutiveLoops := 0;
            AState.Buses[I].IsFatigued := False;
            AState.Buses[I].ConditionPct := Min(100.0, AState.Buses[I].ConditionPct + 25.0);
            Dec(RestTarget);
            if RestTarget <= 0 then
              Break;
          end;
        end;
      end;

      SpawnCnt := JsonIntDef(Obj, 'spawn_reserve_buses', 0);
      for I := INITIAL_ACTIVE_BUSES to MAX_TOTAL_BUSES - 1 do
      begin
        if (SpawnCnt > 0) and (not AState.Buses[I].Active) and
           (AState.ReserveBusesUsed < MAX_RESERVE_BUSES) then
        begin
          AState.Buses[I].Active := True;
          AState.Buses[I].State := bsIdle;
          AState.Buses[I].CurrentNode := ndArafah;
          AState.Buses[I].ConditionPct := 100.0;
          AState.Buses[I].ConsecutiveLoops := 0;
          AState.Buses[I].IsFatigued := False;
          Inc(AState.ReserveBusesUsed);
          Dec(SpawnCnt);
        end;
      end;

      StamDelta := JsonFloatDef(Obj, 'fleet_condition_delta', 0.0);
      if StamDelta <> 0.0 then
        for I := 0 to MAX_TOTAL_BUSES - 1 do
          if AState.Buses[I].Active then
            AState.Buses[I].ConditionPct :=
              Max(15.0, Min(100.0, AState.Buses[I].ConditionPct + StamDelta));

      // Pengerahan cepat tim medis / ambulans / pengarah alur dari dialog event
      Cnt := JsonIntDef(Obj, 'deploy_medical_teams_count',
        JsonIntDef(Obj, 'dispatch_medical_teams', 0));
      if Cnt > 0 then
      begin
        if not StrToNodeID(JsonStrDef(Obj, 'deploy_target_node', ''), NdID) then
          NdID := FLastAffectedNode;
        for I := 0 to High(AState.MedicalTeams) do
        begin
          if AState.MedicalTeams[I].State = ssIdle then
          begin
            AState.MedicalTeams[I].State := ssInTransit;
            AState.MedicalTeams[I].TargetNode := NdID;
            AState.MedicalTeams[I].TimerMin := MEDICAL_TRANSIT_MIN;
            Dec(Cnt);
            if Cnt <= 0 then
              Break;
          end;
        end;
      end;

      Cnt := JsonIntDef(Obj, 'dispatch_ambulances', 0);
      if Cnt > 0 then
      begin
        for I := 0 to High(AState.Ambulances) do
        begin
          if AState.Ambulances[I].State = ssIdle then
          begin
            AState.Ambulances[I].State := ssReferring;
            AState.Ambulances[I].TargetNode := FLastAffectedNode;
            AState.Ambulances[I].TimerMin := AMBULANCE_REFERRAL_MIN;
            Dec(Cnt);
            if Cnt <= 0 then
              Break;
          end;
        end;
      end;

      if JsonBoolDef(Obj, 'resolve_incidents_quickly', False) then
      begin
        for I := 0 to High(AState.Incidents) do
        begin
          if (AState.Incidents[I].Node = FLastAffectedNode) and
             (AState.Incidents[I].State = isActive) then
          begin
            AState.Incidents[I].State := isResolved;
            if (AState.Incidents[I].GroupID >= 0) and
               (AState.Incidents[I].GroupID < TOTAL_GROUPS) then
              AState.Groups[AState.Incidents[I].GroupID].HasActiveIncident := False;
          end;
        end;
      end;

      // Rombongan terpisah: kerahkan Pengarah Alur, lewati antrean, atau jeda peron
      Cnt := JsonIntDef(Obj, 'deploy_marshal_count', 0);
      if Cnt > 0 then
      begin
        for I := 0 to FLOW_MARSHAL_TOTAL - 1 do
        begin
          if AState.Marshals[I].State = ssIdle then
          begin
            AState.Marshals[I].State := ssDeployed;
            AState.Marshals[I].AssignedNode := FLastAffectedNode;
            AState.Marshals[I].TargetNode := FLastAffectedNode;
            Dec(Cnt);
            if Cnt <= 0 then
              Break;
          end;
        end;
      end;

      if JsonBoolDef(Obj, 'platform_unblock_now', False) then
      begin
        StamDelta := JsonFloatDef(Obj, 'group_stamina_delta', -10.0);
        for I := 0 to TOTAL_GROUPS - 1 do
        begin
          if (AState.Groups[I].CurrentNode = FLastAffectedNode) and
             (AState.Groups[I].State = gsWaitingVerify) then
          begin
            AState.Groups[I].State := gsAtNode;
            AState.Groups[I].BlockedMinutes := 0.0;
            AState.Groups[I].Stamina := Max(0.0, AState.Groups[I].Stamina + StamDelta);
          end;
        end;
      end
      else if (Obj.Find('block_duration_override_min') <> nil) and
              (FConfig.Events[AEventIdx].Category = ecHuman) then
      begin
        DurMin := JsonFloatDef(Obj, 'block_duration_override_min', 15.0);
        for I := 0 to TOTAL_GROUPS - 1 do
          if (AState.Groups[I].CurrentNode = FLastAffectedNode) and
             (AState.Groups[I].State = gsWaitingVerify) then
            AState.Groups[I].BlockedMinutes := DurMin;
      end;

      DurMin := JsonFloatDef(Obj, 'pause_maktab_platform_min', 0.0);
      if DurMin > 0.0 then
        AState.Nodes[FLastAffectedNode].PlatformPauseMin := DurMin;
    finally
      Obj.Free;
    end;
  end;

  // Tutup status dialog event aktif
  AState.ActiveEventIndex := -1;
  Result := True;

  if AScenario.ScenarioID = '' then
    Exit;
end;

function TEventDirector.GetEventCount: Integer;
begin
  Result := Length(FConfig.Events);
end;

function TEventDirector.GetEventDef(AIdx: Integer; out ADef: TEventDef): Boolean;
begin
  Result := (AIdx >= 0) and (AIdx <= High(FConfig.Events));
  if Result then
    ADef := FConfig.Events[AIdx]
  else
    FillChar(ADef, SizeOf(ADef), 0);
end;

procedure TEventDirector.ExportRuntimeState(out AOccurrences: TLongIntArray;
  out ALastTriggered: TDoubleArray; out ARngState: LongWord);
var
  I: Integer;
begin
  SetLength(AOccurrences, Length(FConfig.Events));
  SetLength(ALastTriggered, Length(FConfig.Events));
  for I := 0 to High(FConfig.Events) do
  begin
    AOccurrences[I] := FConfig.Events[I].Occurrences;
    ALastTriggered[I] := FConfig.Events[I].LastTriggeredMin;
  end;
  ARngState := FRngState;
end;

procedure TEventDirector.ImportRuntimeState(const AOccurrences: TLongIntArray;
  const ALastTriggered: TDoubleArray; ARngState: LongWord);
var
  I, Lim: Integer;
begin
  Lim := Min(Length(FConfig.Events), Length(AOccurrences));
  for I := 0 to Lim - 1 do
    FConfig.Events[I].Occurrences := AOccurrences[I];

  Lim := Min(Length(FConfig.Events), Length(ALastTriggered));
  for I := 0 to Lim - 1 do
    FConfig.Events[I].LastTriggeredMin := ALastTriggered[I];

  if ARngState <> 0 then
    FRngState := ARngState;
end;

end.
