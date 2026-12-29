unit uSnapshotJSON;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Math, fpjson, jsonparser,
  uMasyairConst, uMasyairTypes, uEventDirector;

const
  SNAPSHOT_SCHEMA_VERSION = 1;

// Serialisasi penuh state simulasi (+ state runtime EventDirector) ke JSON ringkas
// untuk disimpan di tabel phase_snapshots SQLite (fitur Rewind Titik Krisis).
function SerializeSimSnapshot(const AState: TSimState;
  ADirector: TEventDirector = nil): string;

// Deserialisasi JSON snapshot kembali ke TSimState (+ opsional TEventDirector).
// Mengembalikan False secara aman bila JSON rusak atau versi tidak kompatibel.
function DeserializeSimSnapshot(const AJSON: string; var AState: TSimState;
  ADirector: TEventDirector = nil): Boolean;

implementation

function ClampOrd(AVal, AMin, AMax, AFallback: Integer): Integer; inline;
begin
  if (AVal >= AMin) and (AVal <= AMax) then
    Result := AVal
  else
    Result := AFallback;
end;

function ArrInt(AArr: TJSONArray; AIdx, ADef: Integer): Integer; inline;
begin
  if (AArr <> nil) and (AIdx >= 0) and (AIdx < AArr.Count) and
     (AArr.Items[AIdx].JSONType = jtNumber) then
    Result := AArr.Items[AIdx].AsInteger
  else
    Result := ADef;
end;

function ArrFloat(AArr: TJSONArray; AIdx: Integer; ADef: Double): Double; inline;
begin
  if (AArr <> nil) and (AIdx >= 0) and (AIdx < AArr.Count) and
     (AArr.Items[AIdx].JSONType = jtNumber) then
    Result := AArr.Items[AIdx].AsFloat
  else
    Result := ADef;
end;

function ArrBool(AArr: TJSONArray; AIdx: Integer; ADef: Boolean): Boolean; inline;
begin
  if (AArr <> nil) and (AIdx >= 0) and (AIdx < AArr.Count) then
  begin
    if AArr.Items[AIdx].JSONType = jtBoolean then
      Result := AArr.Items[AIdx].AsBoolean
    else if AArr.Items[AIdx].JSONType = jtNumber then
      Result := AArr.Items[AIdx].AsInteger <> 0
    else
      Result := ADef;
  end
  else
    Result := ADef;
end;

function ArrStr(AArr: TJSONArray; AIdx: Integer; const ADef: string = ''): string; inline;
begin
  if (AArr <> nil) and (AIdx >= 0) and (AIdx < AArr.Count) and
     (AArr.Items[AIdx].JSONType = jtString) then
    Result := AArr.Items[AIdx].AsString
  else
    Result := ADef;
end;

// ===========================================================================
// Helper Serialisasi Sub-Struktur (Format Array Posisional untuk Hemat RAM)
// ===========================================================================

function EncodeSupportUnit(const U: TSupportUnit): TJSONArray;
begin
  Result := TJSONArray.Create;
  Result.Add(U.ID);
  Result.Add(Ord(U.UnitType));
  Result.Add(Ord(U.State));
  Result.Add(Ord(U.AssignedNode));
  Result.Add(Ord(U.TargetNode));
  Result.Add(U.TargetIncidentID);
  Result.Add(U.TimerMin);
  Result.Add(Ord(U.IsTemporaryExtra));
  Result.Add(U.TempRemainingMin);
end;

procedure DecodeSupportUnit(AArr: TJSONArray; var U: TSupportUnit);
begin
  if AArr = nil then Exit;
  U.ID := ArrInt(AArr, 0, U.ID);
  U.UnitType := TSupportUnitType(ClampOrd(ArrInt(AArr, 1, Ord(U.UnitType)),
    Ord(Low(TSupportUnitType)), Ord(High(TSupportUnitType)), Ord(suFlowMarshal)));
  U.State := TSupportUnitState(ClampOrd(ArrInt(AArr, 2, Ord(ssIdle)),
    Ord(Low(TSupportUnitState)), Ord(High(TSupportUnitState)), Ord(ssIdle)));
  U.AssignedNode := TNodeID(ClampOrd(ArrInt(AArr, 3, Ord(ndArafah)),
    Ord(Low(TNodeID)), Ord(High(TNodeID)), Ord(ndArafah)));
  U.TargetNode := TNodeID(ClampOrd(ArrInt(AArr, 4, Ord(ndArafah)),
    Ord(Low(TNodeID)), Ord(High(TNodeID)), Ord(ndArafah)));
  U.TargetIncidentID := ArrInt(AArr, 5, -1);
  U.TimerMin := ArrFloat(AArr, 6, 0.0);
  U.IsTemporaryExtra := ArrBool(AArr, 7, False);
  U.TempRemainingMin := ArrFloat(AArr, 8, 0.0);
end;

function SerializeSimSnapshot(const AState: TSimState;
  ADirector: TEventDirector): string;
var
  Root, SimObj, MetObj, DirObj: TJSONObject;
  Arr, Row, SubArr: TJSONArray;
  I: Integer;
  Mk: TMaktabID;
  Nd: TNodeID;
  Cr: TCorridorID;
  OccArr: TLongIntArray;
  LastTrigArr: TDoubleArray;
  RngState: LongWord;
begin
  Result := '';
  Root := TJSONObject.Create;
  try
    Root.Add('v', SNAPSHOT_SCHEMA_VERSION);

    // 1. State Global Simulasi
    SimObj := TJSONObject.Create;
    SimObj.Add('tmin', AState.TotalGameMin);
    SimObj.Add('day', AState.CurrentDay);
    SimObj.Add('mod', AState.MinuteOfDay);
    SimObj.Add('phase', Ord(AState.CurrentPhase));
    SimObj.Add('temp', AState.CurrentTempC);
    SimObj.Add('tdelta', AState.TempEventDeltaC);
    SimObj.Add('wtimer', AState.WeatherPenaltyTimerMin);
    SimObj.Add('hmult', AState.HydrationLossEventMult);
    SimObj.Add('spd', AState.SpeedMultiplier);
    SimObj.Add('evcnt', AState.TotalEventsTriggered);
    SimObj.Add('evlast', AState.LastEventGameMin);
    SimObj.Add('nxtinc', AState.NextIncidentID);
    SimObj.Add('hyd', AState.HydrationStock);
    SimObj.Add('pko', AState.PKOStock);
    SimObj.Add('resbus', AState.ReserveBusesUsed);
    SimObj.Add('extmed', AState.ExtraMedicalUsed);
    SimObj.Add('resup', AState.ScheduledResupplyDone);
    SimObj.Add('murur', AState.MururEnabled);
    SimObj.Add('mquota', AState.MururQuotaUsed);
    SimObj.Add('pristi', AState.BoardingPriorityRisti);
    SimObj.Add('tpmin', AState.TurningPointGameMin);
    SimObj.Add('tptxt', AState.TurningPointText);
    Root.Add('sim', SimObj);

    // 2. Metrik Kumulatif
    MetObj := TJSONObject.Create;
    MetObj.Add('w', AState.Metrics.WorshipIndex);
    MetObj.Add('s', AState.Metrics.SafetyIndex);
    MetObj.Add('e', AState.Metrics.EfficiencyIndex);
    MetObj.Add('f', AState.Metrics.FinalScore);
    MetObj.Add('late', AState.Metrics.LateNafarAwalCount);
    MetObj.Add('peakm', AState.Metrics.PeakMuzdalifahQueue);
    MetObj.Add('grid', AState.Metrics.TotalGridlockMin);
    Root.Add('metrics', MetObj);

    // 3. Maktab Runtime
    Arr := TJSONArray.Create;
    for Mk := Low(TMaktabID) to High(TMaktabID) do
    begin
      Row := TJSONArray.Create;
      Row.Add(AState.Maktabs[Mk].ActiveBusCount);
      Row.Add(AState.Maktabs[Mk].TotalGroups);
      Row.Add(AState.Maktabs[Mk].MovedGroups);
      Row.Add(AState.Maktabs[Mk].RistiCount);
      Row.Add(AState.Maktabs[Mk].AvgStamina);
      Row.Add(AState.Maktabs[Mk].AvgHydration);
      Row.Add(Ord(AState.Maktabs[Mk].HighlightRisti));
      Row.Add(Ord(AState.Maktabs[Mk].StatusLevel));
      Arr.Add(Row);
    end;
    Root.Add('maktabs', Arr);

    // 4. Node Runtime
    Arr := TJSONArray.Create;
    for Nd := Low(TNodeID) to High(TNodeID) do
    begin
      Row := TJSONArray.Create;
      Row.Add(AState.Nodes[Nd].MarshalCount);
      Row.Add(AState.Nodes[Nd].MedicalTeamCount);
      Row.Add(AState.Nodes[Nd].HydrationActiveMin);
      Row.Add(AState.Nodes[Nd].HoldDepartureMin);
      Row.Add(AState.Nodes[Nd].RestrictRegularBoardMin);
      Row.Add(AState.Nodes[Nd].PlatformPauseMin);
      Row.Add(AState.Nodes[Nd].ACFailureMin);
      Row.Add(Ord(AState.Nodes[Nd].ACFailureMaktab));
      Row.Add(AState.Nodes[Nd].MaxWaitMin);
      Row.Add(AState.Nodes[Nd].PeakQueueCount);
      Row.Add(Ord(AState.Nodes[Nd].StatusLevel));
      Arr.Add(Row);
    end;
    Root.Add('nodes', Arr);

    // 5. Corridor Runtime
    Arr := TJSONArray.Create;
    for Cr := Low(TCorridorID) to High(TCorridorID) do
    begin
      Row := TJSONArray.Create;
      Row.Add(AState.Corridors[Cr].BaseCap);
      Row.Add(AState.Corridors[Cr].EffectiveCap);
      Row.Add(AState.Corridors[Cr].CapOverride);
      Row.Add(AState.Corridors[Cr].CapOverrideTimerMin);
      Row.Add(AState.Corridors[Cr].PriorityLaneTimerMin);
      Row.Add(AState.Corridors[Cr].SpeedFactor);
      Row.Add(AState.Corridors[Cr].Density01);
      Row.Add(AState.Corridors[Cr].GridlockMinutes);
      Row.Add(Ord(AState.Corridors[Cr].StatusLevel));
      Row.Add(Ord(AState.Corridors[Cr].AmbulanceActive));
      Row.Add(AState.Corridors[Cr].AmbulanceProgress01);
      Arr.Add(Row);
    end;
    Root.Add('corridors', Arr);

    // 6. 200 Rombongan (Format array posisional ringkas)
    Arr := TJSONArray.Create;
    for I := 0 to TOTAL_GROUPS - 1 do
    begin
      Row := TJSONArray.Create;
      Row.Add(Ord(AState.Groups[I].Maktab));
      Row.Add(Ord(AState.Groups[I].GroupType));
      Row.Add(Ord(AState.Groups[I].State));
      Row.Add(Ord(AState.Groups[I].CurrentNode));
      Row.Add(Ord(AState.Groups[I].TargetNode));
      Row.Add(AState.Groups[I].AssignedBusID);
      Row.Add(AState.Groups[I].Stamina);
      Row.Add(AState.Groups[I].Hydration);
      Row.Add(Ord(AState.Groups[I].WukufStatus));
      Row.Add(Ord(AState.Groups[I].MabitStatus));
      Row.Add(Ord(AState.Groups[I].NafarPlan));
      Row.Add(AState.Groups[I].WaitMinutes);
      Row.Add(AState.Groups[I].UncomfortableWaitMin);
      Row.Add(AState.Groups[I].BlockedMinutes);
      Row.Add(Ord(AState.Groups[I].IsMururTagged));
      Row.Add(Ord(AState.Groups[I].IsTanazulTagged));
      Row.Add(Ord(AState.Groups[I].HasActiveIncident));
      Arr.Add(Row);
    end;
    Root.Add('groups', Arr);

    // 7. 30 Armada Bus
    Arr := TJSONArray.Create;
    for I := 0 to MAX_TOTAL_BUSES - 1 do
    begin
      Row := TJSONArray.Create;
      Row.Add(Ord(AState.Buses[I].Maktab));
      Row.Add(Ord(AState.Buses[I].IsReserve));
      Row.Add(Ord(AState.Buses[I].Active));
      Row.Add(Ord(AState.Buses[I].State));
      Row.Add(Ord(AState.Buses[I].CurrentNode));
      Row.Add(Ord(AState.Buses[I].TargetNode));
      Row.Add(Ord(AState.Buses[I].CurrentCorridor));
      Row.Add(AState.Buses[I].Progress01);
      Row.Add(AState.Buses[I].StateTimerMin);
      Row.Add(AState.Buses[I].CarryingGroupID);
      Row.Add(Ord(AState.Buses[I].IsMururTrip));
      Row.Add(AState.Buses[I].ConditionPct);
      Row.Add(AState.Buses[I].ConsecutiveLoops);
      Row.Add(Ord(AState.Buses[I].IsFatigued));
      Row.Add(AState.Buses[I].BreakdownRemainingMin);
      Arr.Add(Row);
    end;
    Root.Add('buses', Arr);

    // 8. Unit Pendukung (Pengarah Alur, Tim Medis, Ambulans)
    Arr := TJSONArray.Create;
    for I := 0 to High(AState.Marshals) do
      Arr.Add(EncodeSupportUnit(AState.Marshals[I]));
    Root.Add('marshals', Arr);

    Arr := TJSONArray.Create;
    for I := 0 to High(AState.MedicalTeams) do
      Arr.Add(EncodeSupportUnit(AState.MedicalTeams[I]));
    Root.Add('medicals', Arr);

    Arr := TJSONArray.Create;
    for I := 0 to High(AState.Ambulances) do
      Arr.Add(EncodeSupportUnit(AState.Ambulances[I]));
    Root.Add('ambulances', Arr);

    // 9. Daftar Insiden Medis
    Arr := TJSONArray.Create;
    for I := 0 to High(AState.Incidents) do
    begin
      Row := TJSONArray.Create;
      Row.Add(AState.Incidents[I].ID);
      Row.Add(AState.Incidents[I].GroupID);
      Row.Add(Ord(AState.Incidents[I].Maktab));
      Row.Add(Ord(AState.Incidents[I].Node));
      Row.Add(Ord(AState.Incidents[I].Severity));
      Row.Add(Ord(AState.Incidents[I].State));
      Row.Add(AState.Incidents[I].ElapsedMin);
      Row.Add(AState.Incidents[I].DeadlineMin);
      Row.Add(AState.Incidents[I].AssignedUnitID);
      Arr.Add(Row);
    end;
    Root.Add('incidents', Arr);

    // 10. State Runtime EventDirector (untuk konsistensi PRNG & cooldown pasca-rewind)
    if ADirector <> nil then
    begin
      ADirector.ExportRuntimeState(OccArr, LastTrigArr, RngState);
      DirObj := TJSONObject.Create;
      DirObj.Add('rng', Int64(RngState));

      SubArr := TJSONArray.Create;
      for I := 0 to High(OccArr) do
        SubArr.Add(OccArr[I]);
      DirObj.Add('occ', SubArr);

      SubArr := TJSONArray.Create;
      for I := 0 to High(LastTrigArr) do
        SubArr.Add(LastTrigArr[I]);
      DirObj.Add('last', SubArr);

      Root.Add('director', DirObj);
    end;

    // Gunakan AsJSON tanpa spasi berlebih agar ukuran SQLite tetap kecil
    Result := Root.AsJSON;
  finally
    Root.Free;
  end;
end;

function DeserializeSimSnapshot(const AJSON: string; var AState: TSimState;
  ADirector: TEventDirector): Boolean;
var
  RootData: TJSONData;
  Root, SimObj, MetObj, DirObj: TJSONObject;
  Arr, Row, OccJson, LastJson: TJSONArray;
  I, Lim: Integer;
  Mk: TMaktabID;
  Nd: TNodeID;
  Cr: TCorridorID;
  OccArr: TLongIntArray;
  LastTrigArr: TDoubleArray;
  RngState: LongWord;
begin
  Result := False;
  if AJSON = '' then
    Exit;

  RootData := nil;
  try
    try
      RootData := GetJSON(AJSON);
      if (RootData = nil) or (RootData.JSONType <> jtObject) then
        Exit;
      Root := TJSONObject(RootData);

      if Root.Get('v', 0) <> SNAPSHOT_SCHEMA_VERSION then
        Exit;

      // 1. State Global Simulasi
      SimObj := Root.Find('sim', jtObject) as TJSONObject;
      if SimObj = nil then
        Exit;

      AState.TotalGameMin := SimObj.Get('tmin', AState.TotalGameMin);
      AState.CurrentDay := SimObj.Get('day', AState.CurrentDay);
      AState.MinuteOfDay := SimObj.Get('mod', AState.MinuteOfDay);
      AState.CurrentPhase := TSimPhase(ClampOrd(SimObj.Get('phase', Ord(phMuzdalifahMina)),
        Ord(Low(TSimPhase)), Ord(High(TSimPhase)), Ord(phMuzdalifahMina)));
      AState.CurrentTempC := SimObj.Get('temp', 34.0);
      AState.TempEventDeltaC := SimObj.Get('tdelta', 0.0);
      AState.WeatherPenaltyTimerMin := SimObj.Get('wtimer', 0.0);
      AState.HydrationLossEventMult := SimObj.Get('hmult', 1.0);
      AState.SpeedMultiplier := ClampOrd(SimObj.Get('spd', 1), SIM_SPEED_1X, SIM_SPEED_4X, 1);
      AState.TotalEventsTriggered := SimObj.Get('evcnt', 0);
      AState.LastEventGameMin := SimObj.Get('evlast', 0.0);
      AState.NextIncidentID := SimObj.Get('nxtinc', 0);
      AState.HydrationStock := SimObj.Get('hyd', HYDRATION_INIT_MVP);
      AState.PKOStock := SimObj.Get('pko', PKO_INITIAL);
      AState.ReserveBusesUsed := SimObj.Get('resbus', 0);
      AState.ExtraMedicalUsed := SimObj.Get('extmed', 0);
      AState.ScheduledResupplyDone := SimObj.Get('resup', False);
      AState.MururEnabled := SimObj.Get('murur', False);
      AState.MururQuotaUsed := SimObj.Get('mquota', 0);
      AState.BoardingPriorityRisti := SimObj.Get('pristi', False);
      AState.TurningPointGameMin := SimObj.Get('tpmin', 0.0);
      AState.TurningPointText := SimObj.Get('tptxt', '');

      // Pasca-rewind selalu mulai dalam keadaan jeda taktis & tidak selesai
      AState.Paused := True;
      AState.IsFinished := False;
      AState.ActiveEventIndex := -1;

      // 2. Metrik
      MetObj := Root.Find('metrics', jtObject) as TJSONObject;
      if MetObj <> nil then
      begin
        AState.Metrics.WorshipIndex := MetObj.Get('w', 100.0);
        AState.Metrics.SafetyIndex := MetObj.Get('s', 100.0);
        AState.Metrics.EfficiencyIndex := MetObj.Get('e', 100.0);
        AState.Metrics.FinalScore := MetObj.Get('f', 100.0);
        AState.Metrics.LateNafarAwalCount := MetObj.Get('late', 0);
        AState.Metrics.PeakMuzdalifahQueue := MetObj.Get('peakm', 0);
        AState.Metrics.TotalGridlockMin := MetObj.Get('grid', 0.0);
        AState.Metrics.Outcome := ogNone;
      end;

      // 3. Maktab Runtime
      Arr := Root.Find('maktabs', jtArray) as TJSONArray;
      if Arr <> nil then
      begin
        for Mk := Low(TMaktabID) to High(TMaktabID) do
        begin
          if Ord(Mk) >= Arr.Count then Break;
          if Arr.Items[Ord(Mk)].JSONType <> jtArray then Continue;
          Row := TJSONArray(Arr.Items[Ord(Mk)]);
          AState.Maktabs[Mk].ID := Mk;
          AState.Maktabs[Mk].ActiveBusCount := ArrInt(Row, 0, 0);
          AState.Maktabs[Mk].TotalGroups := ArrInt(Row, 1, 0);
          AState.Maktabs[Mk].MovedGroups := ArrInt(Row, 2, 0);
          AState.Maktabs[Mk].RistiCount := ArrInt(Row, 3, 0);
          AState.Maktabs[Mk].AvgStamina := ArrFloat(Row, 4, 80.0);
          AState.Maktabs[Mk].AvgHydration := ArrFloat(Row, 5, 80.0);
          AState.Maktabs[Mk].HighlightRisti := ArrBool(Row, 6, False);
          AState.Maktabs[Mk].StatusLevel := TStatusLevel(ClampOrd(ArrInt(Row, 7, 0),
            Ord(Low(TStatusLevel)), Ord(High(TStatusLevel)), Ord(slSafe)));
        end;
      end;

      // 4. Node Runtime
      Arr := Root.Find('nodes', jtArray) as TJSONArray;
      if Arr <> nil then
      begin
        for Nd := Low(TNodeID) to High(TNodeID) do
        begin
          if Ord(Nd) >= Arr.Count then Break;
          if Arr.Items[Ord(Nd)].JSONType <> jtArray then Continue;
          Row := TJSONArray(Arr.Items[Ord(Nd)]);
          AState.Nodes[Nd].ID := Nd;
          AState.Nodes[Nd].MarshalCount := ArrInt(Row, 0, 0);
          AState.Nodes[Nd].MedicalTeamCount := ArrInt(Row, 1, 0);
          AState.Nodes[Nd].HydrationActiveMin := ArrFloat(Row, 2, 0.0);
          AState.Nodes[Nd].HoldDepartureMin := ArrFloat(Row, 3, 0.0);
          AState.Nodes[Nd].RestrictRegularBoardMin := ArrFloat(Row, 4, 0.0);
          AState.Nodes[Nd].PlatformPauseMin := ArrFloat(Row, 5, 0.0);
          AState.Nodes[Nd].ACFailureMin := ArrFloat(Row, 6, 0.0);
          AState.Nodes[Nd].ACFailureMaktab := TMaktabID(ClampOrd(ArrInt(Row, 7, Ord(mkB)),
            Ord(Low(TMaktabID)), Ord(High(TMaktabID)), Ord(mkB)));
          AState.Nodes[Nd].MaxWaitMin := ArrFloat(Row, 8, 0.0);
          AState.Nodes[Nd].PeakQueueCount := ArrInt(Row, 9, 0);
          AState.Nodes[Nd].StatusLevel := TStatusLevel(ClampOrd(ArrInt(Row, 10, 0),
            Ord(Low(TStatusLevel)), Ord(High(TStatusLevel)), Ord(slSafe)));
        end;
      end;

      // 5. Corridor Runtime
      Arr := Root.Find('corridors', jtArray) as TJSONArray;
      if Arr <> nil then
      begin
        for Cr := Low(TCorridorID) to High(TCorridorID) do
        begin
          if Ord(Cr) >= Arr.Count then Break;
          if Arr.Items[Ord(Cr)].JSONType <> jtArray then Continue;
          Row := TJSONArray(Arr.Items[Ord(Cr)]);
          AState.Corridors[Cr].ID := Cr;
          AState.Corridors[Cr].BaseCap := ArrInt(Row, 0, 6);
          AState.Corridors[Cr].EffectiveCap := ArrInt(Row, 1, 6);
          AState.Corridors[Cr].CapOverride := ArrInt(Row, 2, 0);
          AState.Corridors[Cr].CapOverrideTimerMin := ArrFloat(Row, 3, 0.0);
          AState.Corridors[Cr].PriorityLaneTimerMin := ArrFloat(Row, 4, 0.0);
          AState.Corridors[Cr].SpeedFactor := ArrFloat(Row, 5, 1.0);
          AState.Corridors[Cr].Density01 := ArrFloat(Row, 6, 0.0);
          AState.Corridors[Cr].GridlockMinutes := ArrFloat(Row, 7, 0.0);
          AState.Corridors[Cr].StatusLevel := TStatusLevel(ClampOrd(ArrInt(Row, 8, 0),
            Ord(Low(TStatusLevel)), Ord(High(TStatusLevel)), Ord(slSafe)));
          AState.Corridors[Cr].AmbulanceActive := ArrBool(Row, 9, False);
          AState.Corridors[Cr].AmbulanceProgress01 := ArrFloat(Row, 10, 0.0);
        end;
      end;

      // 6. 200 Rombongan
      Arr := Root.Find('groups', jtArray) as TJSONArray;
      if (Arr = nil) or (Arr.Count < TOTAL_GROUPS) then
        Exit;

      for I := 0 to TOTAL_GROUPS - 1 do
      begin
        if Arr.Items[I].JSONType <> jtArray then Continue;
        Row := TJSONArray(Arr.Items[I]);
        AState.Groups[I].ID := I;
        AState.Groups[I].Maktab := TMaktabID(ClampOrd(ArrInt(Row, 0, 0),
          Ord(Low(TMaktabID)), Ord(High(TMaktabID)), Ord(mkA)));
        AState.Groups[I].GroupType := TGroupType(ClampOrd(ArrInt(Row, 1, 0),
          Ord(Low(TGroupType)), Ord(High(TGroupType)), Ord(gtRegular)));
        AState.Groups[I].State := TGroupState(ClampOrd(ArrInt(Row, 2, 0),
          Ord(Low(TGroupState)), Ord(High(TGroupState)), Ord(gsAtNode)));
        AState.Groups[I].CurrentNode := TNodeID(ClampOrd(ArrInt(Row, 3, 0),
          Ord(Low(TNodeID)), Ord(High(TNodeID)), Ord(ndArafah)));
        AState.Groups[I].TargetNode := TNodeID(ClampOrd(ArrInt(Row, 4, 0),
          Ord(Low(TNodeID)), Ord(High(TNodeID)), Ord(ndMuzdalifah)));
        AState.Groups[I].AssignedBusID := ArrInt(Row, 5, -1);
        AState.Groups[I].Stamina := ArrFloat(Row, 6, 80.0);
        AState.Groups[I].Hydration := ArrFloat(Row, 7, 80.0);
        AState.Groups[I].WukufStatus := TRiteStatus(ClampOrd(ArrInt(Row, 8, 0),
          Ord(Low(TRiteStatus)), Ord(High(TRiteStatus)), Ord(rsValid)));
        AState.Groups[I].MabitStatus := TRiteStatus(ClampOrd(ArrInt(Row, 9, 0),
          Ord(Low(TRiteStatus)), Ord(High(TRiteStatus)), Ord(rsNone)));
        AState.Groups[I].NafarPlan := TNafarPlan(ClampOrd(ArrInt(Row, 10, 0),
          Ord(Low(TNafarPlan)), Ord(High(TNafarPlan)), Ord(npUnset)));
        AState.Groups[I].WaitMinutes := ArrFloat(Row, 11, 0.0);
        AState.Groups[I].UncomfortableWaitMin := ArrFloat(Row, 12, 0.0);
        AState.Groups[I].BlockedMinutes := ArrFloat(Row, 13, 0.0);
        AState.Groups[I].IsMururTagged := ArrBool(Row, 14, False);
        AState.Groups[I].IsTanazulTagged := ArrBool(Row, 15, False);
        AState.Groups[I].HasActiveIncident := ArrBool(Row, 16, False);
      end;

      // 7. 30 Armada Bus
      Arr := Root.Find('buses', jtArray) as TJSONArray;
      if (Arr = nil) or (Arr.Count < MAX_TOTAL_BUSES) then
        Exit;

      for I := 0 to MAX_TOTAL_BUSES - 1 do
      begin
        if Arr.Items[I].JSONType <> jtArray then Continue;
        Row := TJSONArray(Arr.Items[I]);
        AState.Buses[I].ID := I;
        AState.Buses[I].Maktab := TMaktabID(ClampOrd(ArrInt(Row, 0, 0),
          Ord(Low(TMaktabID)), Ord(High(TMaktabID)), Ord(mkA)));
        AState.Buses[I].IsReserve := ArrBool(Row, 1, False);
        AState.Buses[I].Active := ArrBool(Row, 2, False);
        AState.Buses[I].State := TBusState(ClampOrd(ArrInt(Row, 3, 0),
          Ord(Low(TBusState)), Ord(High(TBusState)), Ord(bsInactive)));
        AState.Buses[I].CurrentNode := TNodeID(ClampOrd(ArrInt(Row, 4, 0),
          Ord(Low(TNodeID)), Ord(High(TNodeID)), Ord(ndArafah)));
        AState.Buses[I].TargetNode := TNodeID(ClampOrd(ArrInt(Row, 5, 0),
          Ord(Low(TNodeID)), Ord(High(TNodeID)), Ord(ndMuzdalifah)));
        AState.Buses[I].CurrentCorridor := TCorridorID(ClampOrd(ArrInt(Row, 6, 0),
          Ord(Low(TCorridorID)), Ord(High(TCorridorID)), Ord(crAZ)));
        AState.Buses[I].Progress01 := ArrFloat(Row, 7, 0.0);
        AState.Buses[I].StateTimerMin := ArrFloat(Row, 8, 0.0);
        AState.Buses[I].CarryingGroupID := ArrInt(Row, 9, -1);
        AState.Buses[I].IsMururTrip := ArrBool(Row, 10, False);
        AState.Buses[I].ConditionPct := ArrFloat(Row, 11, 90.0);
        AState.Buses[I].ConsecutiveLoops := ArrInt(Row, 12, 0);
        AState.Buses[I].IsFatigued := ArrBool(Row, 13, False);
        AState.Buses[I].BreakdownRemainingMin := ArrFloat(Row, 14, 0.0);
      end;

      // 8. Unit Pendukung
      Arr := Root.Find('marshals', jtArray) as TJSONArray;
      if Arr <> nil then
      begin
        Lim := Min(Length(AState.Marshals), Arr.Count);
        for I := 0 to Lim - 1 do
          if Arr.Items[I].JSONType = jtArray then
            DecodeSupportUnit(TJSONArray(Arr.Items[I]), AState.Marshals[I]);
      end;

      Arr := Root.Find('medicals', jtArray) as TJSONArray;
      if Arr <> nil then
      begin
        Lim := Min(Length(AState.MedicalTeams), Arr.Count);
        for I := 0 to Lim - 1 do
          if Arr.Items[I].JSONType = jtArray then
            DecodeSupportUnit(TJSONArray(Arr.Items[I]), AState.MedicalTeams[I]);
      end;

      Arr := Root.Find('ambulances', jtArray) as TJSONArray;
      if Arr <> nil then
      begin
        Lim := Min(Length(AState.Ambulances), Arr.Count);
        for I := 0 to Lim - 1 do
          if Arr.Items[I].JSONType = jtArray then
            DecodeSupportUnit(TJSONArray(Arr.Items[I]), AState.Ambulances[I]);
      end;

      // 9. Insiden Medis
      Arr := Root.Find('incidents', jtArray) as TJSONArray;
      if Arr <> nil then
      begin
        SetLength(AState.Incidents, Arr.Count);
        for I := 0 to Arr.Count - 1 do
        begin
          if Arr.Items[I].JSONType <> jtArray then Continue;
          Row := TJSONArray(Arr.Items[I]);
          AState.Incidents[I].ID := ArrInt(Row, 0, I + 1);
          AState.Incidents[I].GroupID := ArrInt(Row, 1, -1);
          AState.Incidents[I].Maktab := TMaktabID(ClampOrd(ArrInt(Row, 2, 0),
            Ord(Low(TMaktabID)), Ord(High(TMaktabID)), Ord(mkA)));
          AState.Incidents[I].Node := TNodeID(ClampOrd(ArrInt(Row, 3, 0),
            Ord(Low(TNodeID)), Ord(High(TNodeID)), Ord(ndMuzdalifah)));
          AState.Incidents[I].Severity := TMedicalSeverity(ClampOrd(ArrInt(Row, 4, 0),
            Ord(Low(TMedicalSeverity)), Ord(High(TMedicalSeverity)), Ord(msMild)));
          AState.Incidents[I].State := TIncidentState(ClampOrd(ArrInt(Row, 5, 0),
            Ord(Low(TIncidentState)), Ord(High(TIncidentState)), Ord(isActive)));
          AState.Incidents[I].ElapsedMin := ArrFloat(Row, 6, 0.0);
          AState.Incidents[I].DeadlineMin := ArrFloat(Row, 7, SEVERE_DEADLINE_MIN);
          AState.Incidents[I].AssignedUnitID := ArrInt(Row, 8, -1);
        end;
      end
      else
        SetLength(AState.Incidents, 0);

      // 10. EventDirector Runtime State
      if ADirector <> nil then
      begin
        DirObj := Root.Find('director', jtObject) as TJSONObject;
        if DirObj <> nil then
        begin
          RngState := LongWord(DirObj.Get('rng', Int64(20260909)));
          OccJson := DirObj.Find('occ', jtArray) as TJSONArray;
          LastJson := DirObj.Find('last', jtArray) as TJSONArray;

          if OccJson <> nil then
          begin
            SetLength(OccArr, OccJson.Count);
            for I := 0 to OccJson.Count - 1 do
              OccArr[I] := ArrInt(OccJson, I, 0);
          end
          else
            SetLength(OccArr, 0);

          if LastJson <> nil then
          begin
            SetLength(LastTrigArr, LastJson.Count);
            for I := 0 to LastJson.Count - 1 do
              LastTrigArr[I] := ArrFloat(LastJson, I, -9999.0);
          end
          else
            SetLength(LastTrigArr, 0);

          ADirector.ImportRuntimeState(OccArr, LastTrigArr, RngState);
        end;
      end;

      // Bersihkan kartu notifikasi lama; akan dihitung ulang oleh mesin simulasi
      for I := 0 to MAX_NOTIFY_CARDS - 1 do
      begin
        AState.NotifyCards[I].Active := False;
        AState.NotifyCards[I].DisplayText := '';
      end;

      Result := True;
    except
      Result := False;
    end;
  finally
    RootData.Free;
  end;
end;

end.

