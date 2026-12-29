unit uSchemaSQLite;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, uMasyairConst, uMasyairTypes;

const
  DB_SCHEMA_VERSION = 1;

  // =========================================================================
  // DDL Tabel Inti Masyair Ops (SQLite3)
  // =========================================================================

  SQL_CREATE_APP_META =
    'CREATE TABLE IF NOT EXISTS app_meta (' +
    '  meta_key   TEXT PRIMARY KEY,' +
    '  meta_value TEXT NOT NULL' +
    ');';

  SQL_CREATE_SCENARIOS =
    'CREATE TABLE IF NOT EXISTS scenarios (' +
    '  scenario_id     TEXT PRIMARY KEY,' +
    '  mode            TEXT NOT NULL,' +
    '  title_id        TEXT NOT NULL,' +
    '  title_en        TEXT NOT NULL,' +
    '  config_rel_path TEXT NOT NULL,' +
    '  is_unlocked     INTEGER NOT NULL DEFAULT 1,' +
    '  best_score      REAL NOT NULL DEFAULT 0.0,' +
    '  best_outcome    INTEGER NOT NULL DEFAULT 0,' +
    '  play_count      INTEGER NOT NULL DEFAULT 0' +
    ');';

  SQL_CREATE_SESSIONS =
    'CREATE TABLE IF NOT EXISTS sessions (' +
    '  id                 INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  scenario_id        TEXT NOT NULL,' +
    '  lang               TEXT NOT NULL DEFAULT ''id'',' +
    '  started_at         TEXT NOT NULL,' +
    '  ended_at           TEXT,' +
    '  outcome            INTEGER NOT NULL DEFAULT 0,' +
    '  final_score        REAL NOT NULL DEFAULT 0.0,' +
    '  worship_index      REAL NOT NULL DEFAULT 100.0,' +
    '  safety_index       REAL NOT NULL DEFAULT 100.0,' +
    '  efficiency_index   REAL NOT NULL DEFAULT 100.0,' +
    '  peak_muzdalifah    INTEGER NOT NULL DEFAULT 0,' +
    '  medical_handled    INTEGER NOT NULL DEFAULT 0,' +
    '  medical_delayed    INTEGER NOT NULL DEFAULT 0,' +
    '  murur_used         INTEGER NOT NULL DEFAULT 0,' +
    '  pko_remaining      INTEGER NOT NULL DEFAULT 100,' +
    '  water_remaining    INTEGER NOT NULL DEFAULT 96,' +
    '  turning_point_min  REAL NOT NULL DEFAULT 0.0,' +
    '  turning_point_text TEXT NOT NULL DEFAULT '''',' +
    '  FOREIGN KEY (scenario_id) REFERENCES scenarios(scenario_id) ON DELETE RESTRICT' +
    ');';

  SQL_CREATE_TELEMETRY =
    'CREATE TABLE IF NOT EXISTS telemetry (' +
    '  id                   INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  session_id           INTEGER NOT NULL,' +
    '  game_total_min       REAL NOT NULL,' +
    '  day                  INTEGER NOT NULL,' +
    '  minute_of_day        INTEGER NOT NULL,' +
    '  temp_c               REAL NOT NULL,' +
    '  hotel_count          INTEGER NOT NULL,' +
    '  arafah_count         INTEGER NOT NULL,' +
    '  muzdalifah_count     INTEGER NOT NULL,' +
    '  mina_count           INTEGER NOT NULL,' +
    '  avg_stamina          REAL NOT NULL,' +
    '  worship_index        REAL NOT NULL,' +
    '  safety_index         REAL NOT NULL,' +
    '  efficiency_index     REAL NOT NULL,' +
    '  water_stock          INTEGER NOT NULL,' +
    '  pko_stock            INTEGER NOT NULL,' +
    '  active_medical_count INTEGER NOT NULL,' +
    '  FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE' +
    ');';

  SQL_CREATE_PHASE_SNAPSHOTS =
    'CREATE TABLE IF NOT EXISTS phase_snapshots (' +
    '  id             INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  session_id     INTEGER NOT NULL,' +
    '  phase_id       TEXT NOT NULL,' +
    '  game_total_min REAL NOT NULL,' +
    '  created_at     TEXT NOT NULL,' +
    '  state_json     TEXT NOT NULL,' +
    '  FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE' +
    ');';

  SQL_CREATE_EVENT_LOGS =
    'CREATE TABLE IF NOT EXISTS event_logs (' +
    '  id             INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  session_id     INTEGER NOT NULL,' +
    '  game_total_min REAL NOT NULL,' +
    '  event_id       TEXT NOT NULL,' +
    '  choice_id      TEXT NOT NULL,' +
    '  pko_delta      INTEGER NOT NULL DEFAULT 0,' +
    '  water_delta    INTEGER NOT NULL DEFAULT 0,' +
    '  FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE' +
    ');';

  // =========================================================================
  // Indeks untuk Query Cepat Grafik Evaluasi & Histori Sesi
  // =========================================================================
  SQL_IDX_SESSIONS_SCENARIO =
    'CREATE INDEX IF NOT EXISTS idx_sessions_scenario ON sessions(scenario_id, started_at DESC);';

  SQL_IDX_TELEMETRY_SESSION =
    'CREATE INDEX IF NOT EXISTS idx_telemetry_session ON telemetry(session_id, game_total_min);';

  SQL_IDX_SNAPSHOTS_SESSION =
    'CREATE INDEX IF NOT EXISTS idx_snapshots_session ON phase_snapshots(session_id, game_total_min DESC);';

  SQL_IDX_EVENT_LOGS_SESSION =
    'CREATE INDEX IF NOT EXISTS idx_event_logs_session ON event_logs(session_id, game_total_min);';

  // =========================================================================
  // Seed Awal Idempoten (INSERT OR IGNORE)
  // =========================================================================
  SQL_SEED_META_VERSION =
    'INSERT OR IGNORE INTO app_meta (meta_key, meta_value) VALUES (''schema_version'', ''1'');';

  SQL_SEED_META_APPVER =
    'INSERT OR IGNORE INTO app_meta (meta_key, meta_value) VALUES (''app_version'', ''' + APP_VERSION + ''');';

  SQL_SEED_SCENARIO_MVP =
    'INSERT OR IGNORE INTO scenarios ' +
    '(scenario_id, mode, title_id, title_en, config_rel_path, is_unlocked) VALUES (' +
    '''mvp_9zulhijjah_crisis'', ''vertical_slice_crisis'', ' +
    '''Mode Krisis Terfokus: Malam 9 Zulhijjah'', ' +
    '''Focused Crisis Mode: Night of 9 Dhulhijjah'', ' +
    '''' + PATH_SCENARIO_MVP + ''', 1);';

  // =========================================================================
  // Query Parameterized Standar (Dipakai oleh uRepoSQLite)
  // =========================================================================
  SQL_INSERT_SESSION =
    'INSERT INTO sessions (scenario_id, lang, started_at, pko_remaining, water_remaining) ' +
    'VALUES (:scenario_id, :lang, :started_at, :pko, :water);';

  SQL_UPDATE_SESSION_FINISH =
    'UPDATE sessions SET ' +
    '  ended_at = :ended_at, outcome = :outcome, final_score = :final_score, ' +
    '  worship_index = :worship, safety_index = :safety, efficiency_index = :efficiency, ' +
    '  peak_muzdalifah = :peak_muz, medical_handled = :med_ok, medical_delayed = :med_delay, ' +
    '  murur_used = :murur, pko_remaining = :pko, water_remaining = :water, ' +
    '  turning_point_min = :tp_min, turning_point_text = :tp_text ' +
    'WHERE id = :id;';

  SQL_UPDATE_SCENARIO_STATS =
    'UPDATE scenarios SET ' +
    '  play_count = play_count + 1, ' +
    '  best_score = CASE WHEN :score > best_score THEN :score ELSE best_score END, ' +
    '  best_outcome = CASE WHEN :outcome > best_outcome AND :outcome < 3 THEN :outcome ELSE best_outcome END ' +
    'WHERE scenario_id = :scenario_id;';

  SQL_INSERT_TELEMETRY =
    'INSERT INTO telemetry (' +
    '  session_id, game_total_min, day, minute_of_day, temp_c, ' +
    '  hotel_count, arafah_count, muzdalifah_count, mina_count, ' +
    '  avg_stamina, worship_index, safety_index, efficiency_index, ' +
    '  water_stock, pko_stock, active_medical_count' +
    ') VALUES (' +
    '  :sid, :gmin, :day, :mod, :temp, ' +
    '  :hotel, :arafah, :muz, :mina, ' +
    '  :stamina, :worship, :safety, :eff, ' +
    '  :water, :pko, :med' +
    ');';

  SQL_INSERT_SNAPSHOT =
    'INSERT INTO phase_snapshots (session_id, phase_id, game_total_min, created_at, state_json) ' +
    'VALUES (:sid, :phase_id, :gmin, :created_at, :state_json);';

  SQL_SELECT_LATEST_SNAPSHOT =
    'SELECT state_json FROM phase_snapshots ' +
    'WHERE session_id = :sid ' +
    'ORDER BY game_total_min DESC, id DESC LIMIT 1;';

  SQL_INSERT_EVENT_LOG =
    'INSERT INTO event_logs (session_id, game_total_min, event_id, choice_id, pko_delta, water_delta) ' +
    'VALUES (:sid, :gmin, :event_id, :choice_id, :pko_delta, :water_delta);';

  SQL_SELECT_TELEMETRY_BY_SESSION =
    'SELECT game_total_min, day, minute_of_day, temp_c, ' +
    '  hotel_count, arafah_count, muzdalifah_count, mina_count, ' +
    '  avg_stamina, worship_index, safety_index, efficiency_index, ' +
    '  water_stock, pko_stock, active_medical_count ' +
    'FROM telemetry WHERE session_id = :sid ORDER BY game_total_min ASC;';

  SQL_PRUNE_OLD_SESSIONS =
    'DELETE FROM sessions WHERE id NOT IN (' +
    '  SELECT id FROM sessions ORDER BY id DESC LIMIT :max_keep' +
    ');';

function GetPragmaStatements(const AConfig: TAppConfig): TStringArray;
function GetDDLStatements: TStringArray;
function GetSeedStatements: TStringArray;

implementation

function SanitizePragmaToken(const AValue, AFallback: string): string;
var
  S: string;
begin
  S := UpperCase(Trim(AValue));
  if (S = 'WAL') or (S = 'DELETE') or (S = 'TRUNCATE') or (S = 'MEMORY') or
     (S = 'OFF') or (S = 'NORMAL') or (S = 'FULL') then
    Result := S
  else
    Result := AFallback;
end;

function GetPragmaStatements(const AConfig: TAppConfig): TStringArray;
var
  JournalMode, SyncMode: string;
  CacheKB: Integer;
begin
  JournalMode := SanitizePragmaToken(AConfig.DBJournalMode, 'WAL');
  SyncMode := SanitizePragmaToken(AConfig.DBSynchronous, 'NORMAL');
  CacheKB := AConfig.DBCacheSizeKB;
  if CacheKB < 512 then
    CacheKB := 2048;

  // Nilai negatif pada cache_size menetapkan batas memori dalam KiB (hemat RAM Win32)
  SetLength(Result, 5);
  Result[0] := 'PRAGMA foreign_keys = ON;';
  Result[1] := 'PRAGMA journal_mode = ' + JournalMode + ';';
  Result[2] := 'PRAGMA synchronous = ' + SyncMode + ';';
  Result[3] := 'PRAGMA temp_store = MEMORY;';
  Result[4] := 'PRAGMA cache_size = -' + IntToStr(CacheKB) + ';';
end;

function GetDDLStatements: TStringArray;
begin
  SetLength(Result, 10);
  Result[0] := SQL_CREATE_APP_META;
  Result[1] := SQL_CREATE_SCENARIOS;
  Result[2] := SQL_CREATE_SESSIONS;
  Result[3] := SQL_CREATE_TELEMETRY;
  Result[4] := SQL_CREATE_PHASE_SNAPSHOTS;
  Result[5] := SQL_CREATE_EVENT_LOGS;
  Result[6] := SQL_IDX_SESSIONS_SCENARIO;
  Result[7] := SQL_IDX_TELEMETRY_SESSION;
  Result[8] := SQL_IDX_SNAPSHOTS_SESSION;
  Result[9] := SQL_IDX_EVENT_LOGS_SESSION;
end;

function GetSeedStatements: TStringArray;
begin
  SetLength(Result, 3);
  Result[0] := SQL_SEED_META_VERSION;
  Result[1] := SQL_SEED_META_APPVER;
  Result[2] := SQL_SEED_SCENARIO_MVP;
end;

end.

