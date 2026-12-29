unit uRepoSQLite;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, DB, SQLDB, SQLite3Conn, sqlite3dyn, Generics.Collections,
  uMasyairConst, uMasyairTypes, uConfigLoader, uSchemaSQLite;

type
  TTelemetryBuffer = specialize TList<TTelemetryPoint>;
  TSessionSummaryArray = array of TSessionSummary;

  // =========================================================================
  // Repositori SQLite3 (Optimasi Win32: WAL, Batch Telemetry, Graceful Fallback)
  // =========================================================================
  TRepoSQLite = class
  private
    FBaseDir: string;
    FConfig: TAppConfig;
    FConn: TSQLite3Connection;
    FTrans: TSQLTransaction;
    FQuery: TSQLQuery;
    FTelemetryQuery: TSQLQuery;
    FTelemetryBuffer: TTelemetryBuffer;
    FCurrentSessionID: Int64;
    FElapsedSinceFlushSec: Double;
    FIsConnected: Boolean;
    FLastError: string;

    function NowISO8601: string; inline;
    procedure EnsureParentDir(const AFilePath: string);
    procedure ApplyPragmas;
    procedure InitSchemaAndSeed;
    procedure PrepareTelemetryQuery;
    procedure PruneOldSessions;
  public
    constructor Create(const ABaseDir: string);
    destructor Destroy; override;

    // Buka koneksi database (mengembalikan False tanpa crash jika DLL/file bermasalah)
    function Open(const AConfig: TAppConfig): Boolean;
    procedure Close;

    // Siklus hidup sesi simulasi
    function StartSession(const AScenarioID, ALang: string;
      AInitPKO, AInitWater: Integer): Int64;
    function FinishSession(ASessionID: Int64; const AScenarioID: string;
      const AMetrics: TSectorMetrics; APKO, AWater: Integer;
      ATurningPointMin: Double; const ATurningPointText: string): Boolean;

    // Telemetri bertahap (batch transaction untuk mencegah stutter disk I/O)
    procedure QueueTelemetry(const APoint: TTelemetryPoint);
    function FlushTelemetry: Boolean;
    procedure UpdateFlushTimer(ARealDeltaSec: Double);

    // Snapshot fase untuk fitur Rewind / Tinjau Ulang Titik Krisis
    function SavePhaseSnapshot(ASessionID: Int64; APhase: TSimPhase;
      AGameTotalMin: Double; const AStateJSON: string): Boolean;
    function LoadLatestSnapshot(ASessionID: Int64;
      out AStateJSON: string): Boolean;

    // Log keputusan gangguan dinamis
    function LogEventChoice(ASessionID: Int64; AGameTotalMin: Double;
      const AEventID, AChoiceID: string;
      APKODelta, AWaterDelta: Integer): Boolean;

    // Pembacaan data untuk laporan evaluasi (Debrief) & grafik TAChart
    function LoadSessionTelemetry(ASessionID: Int64): TTelemetryArray;
    function LoadRecentSessions(ALimit: Integer = 10): TSessionSummaryArray;

    property IsConnected: Boolean read FIsConnected;
    property CurrentSessionID: Int64 read FCurrentSessionID;
    property LastError: string read FLastError;
  end;

implementation

constructor TRepoSQLite.Create(const ABaseDir: string);
begin
  inherited Create;
  FBaseDir := IncludeTrailingPathDelimiter(ABaseDir);
  InitDefaultAppConfig(FConfig);

  FConn := nil;
  FTrans := nil;
  FQuery := nil;
  FTelemetryQuery := nil;

  // Pre-alokasi buffer telemetri agar tidak sering realokasi memori di Win32
  FTelemetryBuffer := TTelemetryBuffer.Create;
  FTelemetryBuffer.Capacity := 64;

  FCurrentSessionID := 0;
  FElapsedSinceFlushSec := 0.0;
  FIsConnected := False;
  FLastError := '';
end;

destructor TRepoSQLite.Destroy;
begin
  Close;
  FTelemetryBuffer.Free;
  inherited Destroy;
end;

function TRepoSQLite.NowISO8601: string;
begin
  Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now);
end;

procedure TRepoSQLite.EnsureParentDir(const AFilePath: string);
var
  DirPath: string;
begin
  DirPath := ExtractFileDir(AFilePath);
  if (DirPath <> '') and (not DirectoryExists(DirPath)) then
    ForceDirectories(DirPath);
end;

procedure TRepoSQLite.ApplyPragmas;
var
  Stmts: TStringArray;
  I: Integer;
begin
  if (FConn = nil) or (not FConn.Connected) then
    Exit;

  // Gunakan transaksi implisit sementara agar PRAGMA journal_mode = WAL
  // tidak dijalankan di dalam blok BEGIN...COMMIT
  if FTrans.Active then
    FTrans.Commit;
  FTrans.Options := [stoUseImplicit];
  try
    Stmts := GetPragmaStatements(FConfig);
    for I := 0 to High(Stmts) do
    begin
      try
        FConn.ExecuteDirect(Stmts[I]);
      except
        // Abaikan jika build SQLite tertentu tidak mendukung PRAGMA spesifik
      end;
    end;
  finally
    if FTrans.Active then
      FTrans.Commit;
    FTrans.Options := [];
  end;
end;

procedure TRepoSQLite.InitSchemaAndSeed;
var
  Stmts: TStringArray;
  I: Integer;
begin
  if not FTrans.Active then
    FTrans.StartTransaction;
  try
    Stmts := GetDDLStatements;
    for I := 0 to High(Stmts) do
      FConn.ExecuteDirect(Stmts[I]);

    Stmts := GetSeedStatements;
    for I := 0 to High(Stmts) do
      FConn.ExecuteDirect(Stmts[I]);

    FTrans.Commit;
  except
    if FTrans.Active then
      FTrans.Rollback;
    raise;
  end;
end;

procedure TRepoSQLite.PrepareTelemetryQuery;
begin
  if FTelemetryQuery = nil then
    Exit;
  FTelemetryQuery.Close;
  FTelemetryQuery.SQL.Text := SQL_INSERT_TELEMETRY;
  if not FTelemetryQuery.Prepared then
    FTelemetryQuery.Prepare;
end;

function TRepoSQLite.Open(const AConfig: TAppConfig): Boolean;
var
  LibPath, DBPath: string;
begin
  Close;
  FConfig := AConfig;
  FLastError := '';
  Result := False;

  LibPath := ResolveAssetPath(FBaseDir, FConfig.DBLibraryFile);
  DBPath := ResolveAssetPath(FBaseDir, FConfig.DatabasePath);

  if (LibPath <> '') and FileExists(LibPath) then
    SQLiteDefaultLibrary := LibPath;

  EnsureParentDir(DBPath);

  try
    FConn := TSQLite3Connection.Create(nil);
    FTrans := TSQLTransaction.Create(nil);
    FQuery := TSQLQuery.Create(nil);
    FTelemetryQuery := TSQLQuery.Create(nil);

    FConn.Transaction := FTrans;
    FTrans.DataBase := FConn;

    FQuery.DataBase := FConn;
    FQuery.Transaction := FTrans;
    FQuery.UsePrimaryKeyAsKey := False;

    FTelemetryQuery.DataBase := FConn;
    FTelemetryQuery.Transaction := FTrans;
    FTelemetryQuery.UsePrimaryKeyAsKey := False;

    FConn.DatabaseName := DBPath;
    FConn.CharSet := 'UTF8';
    FConn.Connected := True;

    ApplyPragmas;
    InitSchemaAndSeed;
    PrepareTelemetryQuery;

    FIsConnected := True;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      Close;
      Result := False;
    end;
  end;
end;

procedure TRepoSQLite.Close;
begin
  if FIsConnected and (FTelemetryBuffer.Count > 0) then
  begin
    try
      FlushTelemetry;
    except
      // Jangan blokir penutupan aplikasi saat flush akhir gagal
    end;
  end;

  FTelemetryBuffer.Clear;
  FIsConnected := False;
  FCurrentSessionID := 0;
  FElapsedSinceFlushSec := 0.0;

  if FTelemetryQuery <> nil then
  begin
    try
      if FTelemetryQuery.Prepared then
        FTelemetryQuery.UnPrepare;
      FTelemetryQuery.Close;
    except
    end;
    FreeAndNil(FTelemetryQuery);
  end;

  if FQuery <> nil then
  begin
    try
      FQuery.Close;
    except
    end;
    FreeAndNil(FQuery);
  end;

  if FTrans <> nil then
  begin
    try
      if FTrans.Active then
        FTrans.Commit;
    except
    end;
    FreeAndNil(FTrans);
  end;

  if FConn <> nil then
  begin
    try
      if FConn.Connected then
        FConn.Connected := False;
    except
    end;
    FreeAndNil(FConn);
  end;
end;

function TRepoSQLite.StartSession(const AScenarioID, ALang: string;
  AInitPKO, AInitWater: Integer): Int64;
begin
  Result := 0;
  FCurrentSessionID := 0;
  FTelemetryBuffer.Clear;
  FElapsedSinceFlushSec := 0.0;

  if not FIsConnected then
    Exit;

  try
    if not FTrans.Active then
      FTrans.StartTransaction;

    FQuery.Close;
    FQuery.SQL.Text := SQL_INSERT_SESSION;
    FQuery.ParamByName('scenario_id').AsString := AScenarioID;
    FQuery.ParamByName('lang').AsString := ALang;
    FQuery.ParamByName('started_at').AsString := NowISO8601;
    FQuery.ParamByName('pko').AsInteger := AInitPKO;
    FQuery.ParamByName('water').AsInteger := AInitWater;
    FQuery.ExecSQL;

    // Ambil ID autoincrement pada koneksi yang sama sebelum commit
    FQuery.Close;
    FQuery.SQL.Text := 'SELECT last_insert_rowid() AS last_id;';
    FQuery.Open;
    if not FQuery.EOF then
      Result := FQuery.FieldByName('last_id').AsLargeInt;
    FQuery.Close;

    FTrans.Commit;
    FCurrentSessionID := Result;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      if FTrans.Active then
        FTrans.Rollback;
      Result := 0;
    end;
  end;
end;

function TRepoSQLite.FinishSession(ASessionID: Int64; const AScenarioID: string;
  const AMetrics: TSectorMetrics; APKO, AWater: Integer;
  ATurningPointMin: Double; const ATurningPointText: string): Boolean;
begin
  Result := False;
  if (not FIsConnected) or (ASessionID <= 0) then
    Exit;

  // Pastikan seluruh telemetri tersimpan sebelum merangkum sesi
  FlushTelemetry;

  try
    if not FTrans.Active then
      FTrans.StartTransaction;

    FQuery.Close;
    FQuery.SQL.Text := SQL_UPDATE_SESSION_FINISH;
    FQuery.ParamByName('ended_at').AsString := NowISO8601;
    FQuery.ParamByName('outcome').AsInteger := Ord(AMetrics.Outcome);
    FQuery.ParamByName('final_score').AsFloat := AMetrics.FinalScore;
    FQuery.ParamByName('worship').AsFloat := AMetrics.WorshipIndex;
    FQuery.ParamByName('safety').AsFloat := AMetrics.SafetyIndex;
    FQuery.ParamByName('efficiency').AsFloat := AMetrics.EfficiencyIndex;
    FQuery.ParamByName('peak_muz').AsInteger := AMetrics.PeakMuzdalifahQueue;
    FQuery.ParamByName('med_ok').AsInteger := AMetrics.MedicalHandledCount;
    FQuery.ParamByName('med_delay').AsInteger := AMetrics.MedicalDelayedCount;
    FQuery.ParamByName('murur').AsInteger := AMetrics.MururUsedCount;
    FQuery.ParamByName('pko').AsInteger := APKO;
    FQuery.ParamByName('water').AsInteger := AWater;
    FQuery.ParamByName('tp_min').AsFloat := ATurningPointMin;
    FQuery.ParamByName('tp_text').AsString := ATurningPointText;
    FQuery.ParamByName('id').AsLargeInt := ASessionID;
    FQuery.ExecSQL;

    FQuery.Close;
    FQuery.SQL.Text := SQL_UPDATE_SCENARIO_STATS;
    FQuery.ParamByName('score').AsFloat := AMetrics.FinalScore;
    FQuery.ParamByName('outcome').AsInteger := Ord(AMetrics.Outcome);
    FQuery.ParamByName('scenario_id').AsString := AScenarioID;
    FQuery.ExecSQL;

    FTrans.Commit;
    PruneOldSessions;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      if FTrans.Active then
        FTrans.Rollback;
      Result := False;
    end;
  end;
end;

procedure TRepoSQLite.QueueTelemetry(const APoint: TTelemetryPoint);
begin
  if (not FIsConnected) or (not FConfig.DBLogTelemetry) or (FCurrentSessionID <= 0) then
    Exit;

  FTelemetryBuffer.Add(APoint);

  // Flush darurat bila buffer membesar di kecepatan 4x
  if FTelemetryBuffer.Count >= 48 then
    FlushTelemetry;
end;

function TRepoSQLite.FlushTelemetry: Boolean;
var
  I: Integer;
  Pt: TTelemetryPoint;
begin
  Result := True;
  FElapsedSinceFlushSec := 0.0;

  if (not FIsConnected) or (FCurrentSessionID <= 0) or (FTelemetryBuffer.Count = 0) then
    Exit;

  try
    if not FTrans.Active then
      FTrans.StartTransaction;

    if not FTelemetryQuery.Prepared then
      PrepareTelemetryQuery;

    for I := 0 to FTelemetryBuffer.Count - 1 do
    begin
      Pt := FTelemetryBuffer[I];
      FTelemetryQuery.ParamByName('sid').AsLargeInt := FCurrentSessionID;
      FTelemetryQuery.ParamByName('gmin').AsFloat := Pt.GameTotalMin;
      FTelemetryQuery.ParamByName('day').AsInteger := Pt.Day;
      FTelemetryQuery.ParamByName('mod').AsInteger := Pt.MinuteOfDay;
      FTelemetryQuery.ParamByName('temp').AsFloat := Pt.TempC;
      FTelemetryQuery.ParamByName('hotel').AsInteger := Pt.HotelCount;
      FTelemetryQuery.ParamByName('arafah').AsInteger := Pt.ArafahCount;
      FTelemetryQuery.ParamByName('muz').AsInteger := Pt.MuzdalifahCount;
      FTelemetryQuery.ParamByName('mina').AsInteger := Pt.MinaCount;
      FTelemetryQuery.ParamByName('stamina').AsFloat := Pt.AvgStamina;
      FTelemetryQuery.ParamByName('worship').AsFloat := Pt.WorshipIndex;
      FTelemetryQuery.ParamByName('safety').AsFloat := Pt.SafetyIndex;
      FTelemetryQuery.ParamByName('eff').AsFloat := Pt.EfficiencyIndex;
      FTelemetryQuery.ParamByName('water').AsInteger := Pt.WaterStock;
      FTelemetryQuery.ParamByName('pko').AsInteger := Pt.PKOStock;
      FTelemetryQuery.ParamByName('med').AsInteger := Pt.ActiveMedicalCount;
      FTelemetryQuery.ExecSQL;
    end;

    FTrans.Commit;
    FTelemetryBuffer.Clear;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      if FTrans.Active then
        FTrans.Rollback;
      Result := False;
    end;
  end;
end;

procedure TRepoSQLite.UpdateFlushTimer(ARealDeltaSec: Double);
var
  IntervalSec: Double;
begin
  if (not FIsConnected) or (FTelemetryBuffer.Count = 0) then
    Exit;

  FElapsedSinceFlushSec := FElapsedSinceFlushSec + ARealDeltaSec;
  IntervalSec := FConfig.DBFlushIntervalSec;
  if IntervalSec < 2.0 then
    IntervalSec := DEFAULT_DB_FLUSH_SEC;

  if FElapsedSinceFlushSec >= IntervalSec then
    FlushTelemetry;
end;

function TRepoSQLite.SavePhaseSnapshot(ASessionID: Int64; APhase: TSimPhase;
  AGameTotalMin: Double; const AStateJSON: string): Boolean;
begin
  Result := False;
  if (not FIsConnected) or (ASessionID <= 0) or (AStateJSON = '') then
    Exit;

  try
    if not FTrans.Active then
      FTrans.StartTransaction;

    FQuery.Close;
    FQuery.SQL.Text := SQL_INSERT_SNAPSHOT;
    FQuery.ParamByName('sid').AsLargeInt := ASessionID;
    FQuery.ParamByName('phase_id').AsString := SimPhaseToStr(APhase);
    FQuery.ParamByName('gmin').AsFloat := AGameTotalMin;
    FQuery.ParamByName('created_at').AsString := NowISO8601;
    FQuery.ParamByName('state_json').AsString := AStateJSON;
    FQuery.ExecSQL;

    FTrans.Commit;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      if FTrans.Active then
        FTrans.Rollback;
      Result := False;
    end;
  end;
end;

function TRepoSQLite.LoadLatestSnapshot(ASessionID: Int64;
  out AStateJSON: string): Boolean;
begin
  Result := False;
  AStateJSON := '';
  if (not FIsConnected) or (ASessionID <= 0) then
    Exit;

  try
    FQuery.Close;
    FQuery.SQL.Text := SQL_SELECT_LATEST_SNAPSHOT;
    FQuery.ParamByName('sid').AsLargeInt := ASessionID;
    FQuery.Open;
    if not FQuery.EOF then
    begin
      AStateJSON := FQuery.FieldByName('state_json').AsString;
      Result := AStateJSON <> '';
    end;
    FQuery.Close;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      Result := False;
    end;
  end;
end;

function TRepoSQLite.LogEventChoice(ASessionID: Int64; AGameTotalMin: Double;
  const AEventID, AChoiceID: string; APKODelta, AWaterDelta: Integer): Boolean;
begin
  Result := False;
  if (not FIsConnected) or (ASessionID <= 0) then
    Exit;

  try
    if not FTrans.Active then
      FTrans.StartTransaction;

    FQuery.Close;
    FQuery.SQL.Text := SQL_INSERT_EVENT_LOG;
    FQuery.ParamByName('sid').AsLargeInt := ASessionID;
    FQuery.ParamByName('gmin').AsFloat := AGameTotalMin;
    FQuery.ParamByName('event_id').AsString := AEventID;
    FQuery.ParamByName('choice_id').AsString := AChoiceID;
    FQuery.ParamByName('pko_delta').AsInteger := APKODelta;
    FQuery.ParamByName('water_delta').AsInteger := AWaterDelta;
    FQuery.ExecSQL;

    FTrans.Commit;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      if FTrans.Active then
        FTrans.Rollback;
      Result := False;
    end;
  end;
end;

function TRepoSQLite.LoadSessionTelemetry(ASessionID: Int64): TTelemetryArray;
var
  Count, Cap: Integer;
begin
  SetLength(Result, 0);
  if (not FIsConnected) or (ASessionID <= 0) then
    Exit;

  // Pastikan data terbaru di RAM ikut terbaca pada grafik evaluasi
  if ASessionID = FCurrentSessionID then
    FlushTelemetry;

  Count := 0;
  Cap := 64;
  SetLength(Result, Cap);

  try
    FQuery.Close;
    FQuery.SQL.Text := SQL_SELECT_TELEMETRY_BY_SESSION;
    FQuery.ParamByName('sid').AsLargeInt := ASessionID;
    FQuery.Open;
    while not FQuery.EOF do
    begin
      if Count >= Cap then
      begin
        Cap := Cap * 2;
        SetLength(Result, Cap);
      end;

      Result[Count].GameTotalMin := FQuery.FieldByName('game_total_min').AsFloat;
      Result[Count].Day := FQuery.FieldByName('day').AsInteger;
      Result[Count].MinuteOfDay := FQuery.FieldByName('minute_of_day').AsInteger;
      Result[Count].TempC := FQuery.FieldByName('temp_c').AsFloat;
      Result[Count].HotelCount := FQuery.FieldByName('hotel_count').AsInteger;
      Result[Count].ArafahCount := FQuery.FieldByName('arafah_count').AsInteger;
      Result[Count].MuzdalifahCount := FQuery.FieldByName('muzdalifah_count').AsInteger;
      Result[Count].MinaCount := FQuery.FieldByName('mina_count').AsInteger;
      Result[Count].AvgStamina := FQuery.FieldByName('avg_stamina').AsFloat;
      Result[Count].WorshipIndex := FQuery.FieldByName('worship_index').AsFloat;
      Result[Count].SafetyIndex := FQuery.FieldByName('safety_index').AsFloat;
      Result[Count].EfficiencyIndex := FQuery.FieldByName('efficiency_index').AsFloat;
      Result[Count].WaterStock := FQuery.FieldByName('water_stock').AsInteger;
      Result[Count].PKOStock := FQuery.FieldByName('pko_stock').AsInteger;
      Result[Count].ActiveMedicalCount := FQuery.FieldByName('active_medical_count').AsInteger;

      Inc(Count);
      FQuery.Next;
    end;
    FQuery.Close;
    SetLength(Result, Count);
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      SetLength(Result, 0);
    end;
  end;
end;

function TRepoSQLite.LoadRecentSessions(ALimit: Integer): TSessionSummaryArray;
var
  Count, OutOrd: Integer;
begin
  SetLength(Result, 0);
  if (not FIsConnected) or (ALimit <= 0) then
    Exit;

  Count := 0;
  SetLength(Result, ALimit);

  try
    FQuery.Close;
    FQuery.SQL.Text :=
      'SELECT id, scenario_id, started_at, COALESCE(ended_at, '''') AS ended_at, ' +
      '  outcome, final_score, worship_index, safety_index, efficiency_index, ' +
      '  peak_muzdalifah, medical_handled, medical_delayed, murur_used, ' +
      '  pko_remaining, water_remaining, turning_point_min, turning_point_text ' +
      'FROM sessions ORDER BY id DESC LIMIT :lim;';
    FQuery.ParamByName('lim').AsInteger := ALimit;
    FQuery.Open;

    while (not FQuery.EOF) and (Count < ALimit) do
    begin
      Result[Count].SessionID := FQuery.FieldByName('id').AsLargeInt;
      Result[Count].ScenarioID := FQuery.FieldByName('scenario_id').AsString;
      Result[Count].StartedAtISO := FQuery.FieldByName('started_at').AsString;
      Result[Count].EndedAtISO := FQuery.FieldByName('ended_at').AsString;

      OutOrd := FQuery.FieldByName('outcome').AsInteger;
      if (OutOrd >= Ord(Low(TOutcomeGrade))) and (OutOrd <= Ord(High(TOutcomeGrade))) then
        Result[Count].Outcome := TOutcomeGrade(OutOrd)
      else
        Result[Count].Outcome := ogNone;

      Result[Count].FinalScore := FQuery.FieldByName('final_score').AsFloat;
      Result[Count].WorshipIndex := FQuery.FieldByName('worship_index').AsFloat;
      Result[Count].SafetyIndex := FQuery.FieldByName('safety_index').AsFloat;
      Result[Count].EfficiencyIndex := FQuery.FieldByName('efficiency_index').AsFloat;
      Result[Count].PeakMuzdalifah := FQuery.FieldByName('peak_muzdalifah').AsInteger;
      Result[Count].MedicalHandled := FQuery.FieldByName('medical_handled').AsInteger;
      Result[Count].MedicalDelayed := FQuery.FieldByName('medical_delayed').AsInteger;
      Result[Count].MururUsed := FQuery.FieldByName('murur_used').AsInteger;
      Result[Count].PKORemaining := FQuery.FieldByName('pko_remaining').AsInteger;
      Result[Count].WaterRemaining := FQuery.FieldByName('water_remaining').AsInteger;
      Result[Count].TurningPointGameMin := FQuery.FieldByName('turning_point_min').AsFloat;
      Result[Count].TurningPointText := FQuery.FieldByName('turning_point_text').AsString;

      Inc(Count);
      FQuery.Next;
    end;
    FQuery.Close;
    SetLength(Result, Count);
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      SetLength(Result, 0);
    end;
  end;
end;

procedure TRepoSQLite.PruneOldSessions;
var
  MaxKeep: Integer;
begin
  MaxKeep := FConfig.DBMaxHistorySessions;
  if (not FIsConnected) or (MaxKeep <= 0) then
    Exit;

  try
    if not FTrans.Active then
      FTrans.StartTransaction;

    FQuery.Close;
    FQuery.SQL.Text := SQL_PRUNE_OLD_SESSIONS;
    FQuery.ParamByName('max_keep').AsInteger := MaxKeep;
    FQuery.ExecSQL;

    FTrans.Commit;
  except
    if FTrans.Active then
      FTrans.Rollback;
  end;
end;

end.

