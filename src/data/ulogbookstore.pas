unit uLogbookStore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, uMasyairTypes;

const
  MAX_LOGBOOK_RECORDS = 100;

type
  TLogbookRecord = record
    TimestampISO: string;
    ScenarioID: string;
    Outcome: TOutcomeGrade;
    FinalScore: Double;
    WorshipIndex: Double;
    SafetyIndex: Double;
    EfficiencyIndex: Double;
    PeakMuzdalifah: Integer;
    MissedWukuf: Integer;
    MedicalHandled: Integer;
    MedicalDelayed: Integer;
    MururUsed: Integer;
    PKORemaining: Integer;
    WaterRemaining: Integer;
  end;

  TLogbookRecordArray = array of TLogbookRecord;

  TLogbookBadges = record
    ZeroMissedWukuf: Boolean;
    RistiGuardian: Boolean;
    HeatSurvivor: Boolean;
    CrisisMaster: Boolean;
    OptimalCommander: Boolean;
  end;

  // =========================================================================
  // Penyimpanan Lokal Buku Catatan Operasi & Rekor Terbaik (JSON Ringan)
  // Menyimpan riwayat sesi di <BaseDir>/data/logbook.json tanpa membebani
  // loop simulasi 30 FPS (hanya I/O saat startup & saat sesi selesai).
  // =========================================================================
  TLogbookStore = class
  private
    FFilePath: string;
    FRecords: TLogbookRecordArray;

    function OutcomeToStr(AOutcome: TOutcomeGrade): string;
    function StrToOutcome(const AStr: string): TOutcomeGrade;
    procedure EnsureDataDir;
  public
    constructor Create(const ABaseDir: string);

    procedure Load;
    procedure Save;
    procedure ClearAll;

    procedure AppendFromState(const AScenarioID: string; const AState: TSimState);
    function GetBestForScenario(const AScenarioID: string;
      out ARec: TLogbookRecord): Boolean;
    function ComputeBadges: TLogbookBadges;
    function Count: Integer; inline;

    property Records: TLogbookRecordArray read FRecords;
    property FilePath: string read FFilePath;
  end;

implementation

constructor TLogbookStore.Create(const ABaseDir: string);
var
  DataDir: string;
begin
  inherited Create;
  DataDir := IncludeTrailingPathDelimiter(ABaseDir) + 'data';
  FFilePath := IncludeTrailingPathDelimiter(DataDir) + 'logbook.json';
  SetLength(FRecords, 0);
  Load;
end;

function TLogbookStore.OutcomeToStr(AOutcome: TOutcomeGrade): string;
begin
  case AOutcome of
    ogOptimal:         Result := 'optimal';
    ogPartial:         Result := 'partial';
    ogCriticalFailure: Result := 'critical_failure';
  else
    Result := 'none';
  end;
end;

function TLogbookStore.StrToOutcome(const AStr: string): TOutcomeGrade;
var
  S: string;
begin
  S := LowerCase(Trim(AStr));
  if S = 'optimal' then
    Result := ogOptimal
  else if S = 'partial' then
    Result := ogPartial
  else if S = 'critical_failure' then
    Result := ogCriticalFailure
  else
    Result := ogNone;
end;

procedure TLogbookStore.EnsureDataDir;
var
  Dir: string;
begin
  Dir := ExtractFileDir(FFilePath);
  if (Dir <> '') and (not DirectoryExists(Dir)) then
    ForceDirectories(Dir);
end;

procedure TLogbookStore.Load;
var
  SL: TStringList;
  RootData: TJSONData;
  Arr: TJSONArray;
  Obj: TJSONObject;
  I, N: Integer;
begin
  SetLength(FRecords, 0);
  if not FileExists(FFilePath) then
    Exit;

  SL := TStringList.Create;
  RootData := nil;
  try
    SL.LoadFromFile(FFilePath);
    if Trim(SL.Text) = '' then
      Exit;

    try
      RootData := GetJSON(SL.Text);
    except
      Exit;
    end;

    if not (RootData is TJSONArray) then
      Exit;

    Arr := TJSONArray(RootData);
    N := Arr.Count;
    if N > MAX_LOGBOOK_RECORDS then
      N := MAX_LOGBOOK_RECORDS;

    SetLength(FRecords, N);
    for I := 0 to N - 1 do
    begin
      if not (Arr.Items[I] is TJSONObject) then
        Continue;
      Obj := TJSONObject(Arr.Items[I]);
      FRecords[I].TimestampISO    := Obj.Get('timestamp', '');
      FRecords[I].ScenarioID      := Obj.Get('scenario_id', 'standard');
      FRecords[I].Outcome         := StrToOutcome(Obj.Get('outcome', 'none'));
      FRecords[I].FinalScore      := Obj.Get('final_score', 0.0);
      FRecords[I].WorshipIndex    := Obj.Get('worship_index', 0.0);
      FRecords[I].SafetyIndex     := Obj.Get('safety_index', 0.0);
      FRecords[I].EfficiencyIndex := Obj.Get('efficiency_index', 0.0);
      FRecords[I].PeakMuzdalifah  := Obj.Get('peak_muzdalifah', 0);
      FRecords[I].MissedWukuf     := Obj.Get('missed_wukuf', 0);
      FRecords[I].MedicalHandled  := Obj.Get('medical_handled', 0);
      FRecords[I].MedicalDelayed  := Obj.Get('medical_delayed', 0);
      FRecords[I].MururUsed       := Obj.Get('murur_used', 0);
      FRecords[I].PKORemaining    := Obj.Get('pko_remaining', 0);
      FRecords[I].WaterRemaining  := Obj.Get('water_remaining', 0);
    end;
  finally
    RootData.Free;
    SL.Free;
  end;
end;

procedure TLogbookStore.Save;
var
  Arr: TJSONArray;
  Obj: TJSONObject;
  SL: TStringList;
  I: Integer;
begin
  EnsureDataDir;
  Arr := TJSONArray.Create;
  SL := TStringList.Create;
  try
    for I := 0 to High(FRecords) do
    begin
      Obj := TJSONObject.Create;
      Obj.Add('timestamp', FRecords[I].TimestampISO);
      Obj.Add('scenario_id', FRecords[I].ScenarioID);
      Obj.Add('outcome', OutcomeToStr(FRecords[I].Outcome));
      Obj.Add('final_score', FRecords[I].FinalScore);
      Obj.Add('worship_index', FRecords[I].WorshipIndex);
      Obj.Add('safety_index', FRecords[I].SafetyIndex);
      Obj.Add('efficiency_index', FRecords[I].EfficiencyIndex);
      Obj.Add('peak_muzdalifah', FRecords[I].PeakMuzdalifah);
      Obj.Add('missed_wukuf', FRecords[I].MissedWukuf);
      Obj.Add('medical_handled', FRecords[I].MedicalHandled);
      Obj.Add('medical_delayed', FRecords[I].MedicalDelayed);
      Obj.Add('murur_used', FRecords[I].MururUsed);
      Obj.Add('pko_remaining', FRecords[I].PKORemaining);
      Obj.Add('water_remaining', FRecords[I].WaterRemaining);
      Arr.Add(Obj);
    end;

    SL.Text := Arr.FormatJSON();
    SL.SaveToFile(FFilePath);
  finally
    SL.Free;
    Arr.Free;
  end;
end;

procedure TLogbookStore.ClearAll;
begin
  SetLength(FRecords, 0);
  Save;
end;

procedure TLogbookStore.AppendFromState(const AScenarioID: string;
  const AState: TSimState);
var
  NewRec: TLogbookRecord;
  I, NewLen: Integer;
begin
  NewRec.TimestampISO    := FormatDateTime('yyyy-mm-dd hh:nn', Now);
  NewRec.ScenarioID      := AScenarioID;
  NewRec.Outcome         := AState.Metrics.Outcome;
  NewRec.FinalScore      := AState.Metrics.FinalScore;
  NewRec.WorshipIndex    := AState.Metrics.WorshipIndex;
  NewRec.SafetyIndex     := AState.Metrics.SafetyIndex;
  NewRec.EfficiencyIndex := AState.Metrics.EfficiencyIndex;
  NewRec.PeakMuzdalifah  := AState.Metrics.PeakMuzdalifahQueue;
  NewRec.MissedWukuf     := AState.Metrics.MissedWukufCount;
  NewRec.MedicalHandled  := AState.Metrics.MedicalHandledCount;
  NewRec.MedicalDelayed  := AState.Metrics.MedicalDelayedCount;
  NewRec.MururUsed       := AState.Metrics.MururUsedCount;
  NewRec.PKORemaining    := AState.PKOStock;
  NewRec.WaterRemaining  := AState.HydrationStock;

  // Sisipkan di indeks 0 (terbaru di atas), batasi maksimal MAX_LOGBOOK_RECORDS
  NewLen := Length(FRecords) + 1;
  if NewLen > MAX_LOGBOOK_RECORDS then
    NewLen := MAX_LOGBOOK_RECORDS;
  SetLength(FRecords, NewLen);

  for I := NewLen - 1 downto 1 do
    FRecords[I] := FRecords[I - 1];
  FRecords[0] := NewRec;

  Save;
end;

function TLogbookStore.GetBestForScenario(const AScenarioID: string;
  out ARec: TLogbookRecord): Boolean;
var
  I: Integer;
begin
  Result := False;
  FillChar(ARec, SizeOf(ARec), 0);

  for I := 0 to High(FRecords) do
  begin
    if SameText(FRecords[I].ScenarioID, AScenarioID) then
    begin
      if (not Result) or (FRecords[I].FinalScore > ARec.FinalScore) then
      begin
        ARec := FRecords[I];
        Result := True;
      end;
    end;
  end;
end;

function TLogbookStore.ComputeBadges: TLogbookBadges;
var
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);

  for I := 0 to High(FRecords) do
  begin
    if (FRecords[I].MissedWukuf = 0) and
       (FRecords[I].Outcome in [ogOptimal, ogPartial]) then
      Result.ZeroMissedWukuf := True;

    if (FRecords[I].MedicalDelayed = 0) and
       (FRecords[I].Outcome in [ogOptimal, ogPartial]) then
      Result.RistiGuardian := True;

    if SameText(FRecords[I].ScenarioID, 'extreme_heat') and
       (FRecords[I].FinalScore >= 75.0) then
      Result.HeatSurvivor := True;

    if SameText(FRecords[I].ScenarioID, 'fleet_crisis') and
       (FRecords[I].FinalScore >= 75.0) then
      Result.CrisisMaster := True;

    if FRecords[I].Outcome = ogOptimal then
      Result.OptimalCommander := True;
  end;
end;

function TLogbookStore.Count: Integer;
begin
  Result := Length(FRecords);
end;

end.
