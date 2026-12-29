unit uMetricsCalculator;

{$mode objfpc}{$H+}

interface

uses
  Math, uMasyairConst, uMasyairTypes;

// Hitung ulang 3 Indeks Utama HUD, Skor Akhir, dan statistik agregat sektor
// dalam satu lintasan efisien tanpa alokasi heap tambahan.
procedure RecalculateMetrics(var AState: TSimState;
  const AScenario: TScenarioConfig;
  AEventSafetyDelta: Double = 0.0;
  AEventEfficiencyDelta: Double = 0.0);

// Tentukan kategori hasil akhir (Optimal / Partial / Critical Failure)
function EvaluateOutcome(const AMetrics: TSectorMetrics;
  AIsFinished: Boolean): TOutcomeGrade;

// Periksa apakah kondisi kegagalan kritis terjadi di tengah sesi
function IsCriticalFailureTriggered(const AMetrics: TSectorMetrics): Boolean; inline;

// Susun satu titik telemetri time-series dari state simulasi aktif
function BuildTelemetryPoint(const AState: TSimState): TTelemetryPoint;

// Konversi rasio beban (0.0..1.0+) ke 4 tingkat warna status visual
function RatioToStatusLevel(ARatio: Double): TStatusLevel; inline;

implementation

function Clamp100(AValue: Double): Double; inline;
begin
  if AValue < 0.0 then
    Result := 0.0
  else if AValue > 100.0 then
    Result := 100.0
  else
    Result := AValue;
end;

function RatioToStatusLevel(ARatio: Double): TStatusLevel;
begin
  if ARatio >= STATUS_EMERGENCY_RATIO then
    Result := slEmergency
  else if ARatio >= STATUS_CRITICAL_RATIO then
    Result := slCritical
  else if ARatio >= STATUS_CAUTION_RATIO then
    Result := slCaution
  else
    Result := slSafe;
end;

function IsCriticalFailureTriggered(const AMetrics: TSectorMetrics): Boolean;
begin
  Result := (AMetrics.MissedWukufCount >= 1) or
            (AMetrics.MedicalDelayedCount > CRITICAL_SEVERE_MAX) or
            (AMetrics.SafetyIndex < CRITICAL_SAFETY_MIN);
end;

function EvaluateOutcome(const AMetrics: TSectorMetrics;
  AIsFinished: Boolean): TOutcomeGrade;
begin
  if IsCriticalFailureTriggered(AMetrics) then
    Exit(ogCriticalFailure);

  if not AIsFinished then
    Exit(ogNone);

  // Syarat Optimal Completion: 100% Wukuf sah, 0 insiden berat tertunda,
  // 0 pelanggaran Murur non-Risti, skor >= 85, dan tiap indeks >= 75
  if (AMetrics.MissedWukufCount = 0) and
     (AMetrics.MedicalDelayedCount = 0) and
     (AMetrics.MururViolationCount = 0) and
     (AMetrics.FinalScore >= SCORE_OPTIMAL_MIN) and
     (AMetrics.WorshipIndex >= SCORE_OPTIMAL_EACH_MIN) and
     (AMetrics.SafetyIndex >= SCORE_OPTIMAL_EACH_MIN) and
     (AMetrics.EfficiencyIndex >= SCORE_OPTIMAL_EACH_MIN) then
    Result := ogOptimal
  else if (AMetrics.MissedWukufCount = 0) and
          (AMetrics.FinalScore >= SCORE_PARTIAL_MIN) then
    Result := ogPartial
  else
    Result := ogCriticalFailure;
end;

procedure RecalculateMetrics(var AState: TSimState;
  const AScenario: TScenarioConfig;
  AEventSafetyDelta: Double;
  AEventEfficiencyDelta: Double);
var
  I: Integer;
  CrID: TCorridorID;
  ValidWukuf, MissedWukuf, MissedMabit: Integer;
  MururUsed, MururViolations, RistiProtected: Integer;
  MedHandled, MedDelayed, ActiveSevere: Integer;
  Weight, TotalWeight, WeightedStamina, WeightedHydration: Double;
  TotalUncomfortWait, AvgUncomfortWait: Double;
  GridlockTotal, GridlockExcess: Double;
  WorshipScore, SafetyScore, EfficiencyScore: Double;
  MinaOver, MuzPeak: Integer;
begin
  ValidWukuf := 0;
  MissedWukuf := 0;
  MissedMabit := 0;
  MururUsed := 0;
  MururViolations := 0;
  RistiProtected := 0;

  TotalWeight := 0.0;
  WeightedStamina := 0.0;
  WeightedHydration := 0.0;
  TotalUncomfortWait := 0.0;

  // 1. Lintasan tunggal seluruh 200 rombongan
  for I := 0 to TOTAL_GROUPS - 1 do
  begin
    if AState.Groups[I].WukufStatus = rsValid then
      Inc(ValidWukuf)
    else if AState.Groups[I].WukufStatus = rsMissed then
      Inc(MissedWukuf);

    if AState.Groups[I].MabitStatus = rsMissed then
      Inc(MissedMabit);

    if AState.Groups[I].IsMururTagged or
       (AState.Groups[I].MabitStatus = rsMururValid) then
    begin
      Inc(MururUsed);
      if AState.Groups[I].GroupType = gtRegular then
        Inc(MururViolations);
    end;

    // Rombongan Risti diberi bobot lebih tinggi (1.5x) pada Indeks Keselamatan
    if AState.Groups[I].GroupType = gtRisti then
    begin
      Weight := 1.5;
      if (AState.Groups[I].Stamina >= RISTI_MED_THRESHOLD) and
         (not AState.Groups[I].HasActiveIncident) then
        Inc(RistiProtected);
    end
    else
      Weight := 1.0;

    TotalWeight := TotalWeight + Weight;
    WeightedStamina := WeightedStamina + (AState.Groups[I].Stamina * Weight);
    WeightedHydration := WeightedHydration + (AState.Groups[I].Hydration * Weight);
    TotalUncomfortWait := TotalUncomfortWait + AState.Groups[I].UncomfortableWaitMin;
  end;

  // 2. Agregasi insiden medis
  MedHandled := 0;
  MedDelayed := 0;
  ActiveSevere := 0;
  for I := 0 to High(AState.Incidents) do
  begin
    case AState.Incidents[I].State of
      isResolved:
        Inc(MedHandled);
      isEscalatedDelayed:
        Inc(MedDelayed);
      isActive, isBeingTreated:
        if AState.Incidents[I].Severity = msSevere then
          Inc(ActiveSevere);
    end;
  end;

  // 3. Agregasi waktu gridlock lintas koridor & puncak Muzdalifah
  GridlockTotal := 0.0;
  for CrID := Low(TCorridorID) to High(TCorridorID) do
    GridlockTotal := GridlockTotal + AState.Corridors[CrID].GridlockMinutes;

  MuzPeak := Max(AState.Metrics.PeakMuzdalifahQueue,
                 AState.Nodes[ndMuzdalifah].PeakQueueCount);

  // 4. Indeks Ketepatan Ibadah (Bobot 45%)
  WorshipScore := 100.0
    - (MissedWukuf * PENALTY_MISS_WUKUF)
    - (MururViolations * MURUR_VIOLATION_PENALTY)
    - (AState.Metrics.LateNafarAwalCount * PENALTY_LATE_NAFAR)
    - (MissedMabit * 2.5);
  WorshipScore := Clamp100(WorshipScore);

  // 5. Indeks Keselamatan & Layanan Jemaah (Bobot 35%)
  if TotalWeight > 0.0 then
    SafetyScore := ((WeightedStamina / TotalWeight) * 0.65) +
                   ((WeightedHydration / TotalWeight) * 0.35)
  else
    SafetyScore := 100.0;

  AvgUncomfortWait := TotalUncomfortWait / TOTAL_GROUPS;
  SafetyScore := SafetyScore
    - (MedDelayed * PENALTY_SEVERE_DELAYED)
    - (ActiveSevere * 1.5)
    - Min(20.0, AvgUncomfortWait * 0.12)
    + AEventSafetyDelta;
  SafetyScore := Clamp100(SafetyScore);

  // 6. Indeks Efisiensi Operasional (Bobot 20%)
  EfficiencyScore := 100.0;

  if GridlockTotal > GRIDLOCK_GRACE_MIN then
  begin
    GridlockExcess := GridlockTotal - GRIDLOCK_GRACE_MIN;
    EfficiencyScore := EfficiencyScore -
      ((GridlockExcess / 10.0) * GRIDLOCK_PENALTY_10MIN);
  end;

  MinaOver := AState.Nodes[ndMina].GroupCount - AScenario.Nodes[ndMina].ComfortCap;
  if MinaOver > 0 then
    EfficiencyScore := EfficiencyScore - Min(15.0, MinaOver * 0.50);

  if MuzPeak > MUZDALIFAH_DRAIN_CAP then
    EfficiencyScore := EfficiencyScore -
      Min(12.0, (MuzPeak - MUZDALIFAH_DRAIN_CAP) * 0.35);

  // Disiplin cadangan PKO: sisakan >= 10 PKO tanpa mengorbankan keselamatan
  if AState.PKOStock < PKO_EFFICIENCY_RESERVE then
    EfficiencyScore := EfficiencyScore -
      ((PKO_EFFICIENCY_RESERVE - AState.PKOStock) * 0.40)
  else if SafetyScore >= 70.0 then
    EfficiencyScore := EfficiencyScore + 2.0;

  EfficiencyScore := Clamp100(EfficiencyScore + AEventEfficiencyDelta);

  // 7. Simpan seluruh hasil ke AState.Metrics
  AState.Metrics.ValidWukufCount := ValidWukuf;
  AState.Metrics.MissedWukufCount := MissedWukuf;
  AState.Metrics.RistiProtectedCount := RistiProtected;
  AState.Metrics.MedicalHandledCount := MedHandled;
  AState.Metrics.MedicalDelayedCount := MedDelayed;
  AState.Metrics.MururUsedCount := MururUsed;
  AState.Metrics.MururViolationCount := MururViolations;
  AState.Metrics.PeakMuzdalifahQueue := MuzPeak;
  AState.Metrics.TotalGridlockMin := GridlockTotal;

  AState.Metrics.WorshipIndex := WorshipScore;
  AState.Metrics.SafetyIndex := SafetyScore;
  AState.Metrics.EfficiencyIndex := EfficiencyScore;
  AState.Metrics.FinalScore := Clamp100(
    (WEIGHT_WORSHIP * WorshipScore) +
    (WEIGHT_SAFETY * SafetyScore) +
    (WEIGHT_EFFICIENCY * EfficiencyScore)
  );

  AState.Metrics.Outcome := EvaluateOutcome(AState.Metrics, AState.IsFinished);
end;

function BuildTelemetryPoint(const AState: TSimState): TTelemetryPoint;
var
  I, ActiveMed: Integer;
  SumStamina: Double;
begin
  SumStamina := 0.0;
  for I := 0 to TOTAL_GROUPS - 1 do
    SumStamina := SumStamina + AState.Groups[I].Stamina;

  ActiveMed := 0;
  for I := 0 to High(AState.Incidents) do
    if AState.Incidents[I].State in [isActive, isBeingTreated] then
      Inc(ActiveMed);

  Result.GameTotalMin := AState.TotalGameMin;
  Result.Day := AState.CurrentDay;
  Result.MinuteOfDay := AState.MinuteOfDay;
  Result.TempC := AState.CurrentTempC;
  Result.HotelCount := AState.Nodes[ndHotelMakkah].GroupCount;
  Result.ArafahCount := AState.Nodes[ndArafah].GroupCount;
  Result.MuzdalifahCount := AState.Nodes[ndMuzdalifah].GroupCount;
  Result.MinaCount := AState.Nodes[ndMina].GroupCount;
  Result.AvgStamina := SumStamina / TOTAL_GROUPS;
  Result.WorshipIndex := AState.Metrics.WorshipIndex;
  Result.SafetyIndex := AState.Metrics.SafetyIndex;
  Result.EfficiencyIndex := AState.Metrics.EfficiencyIndex;
  Result.WaterStock := AState.HydrationStock;
  Result.PKOStock := AState.PKOStock;
  Result.ActiveMedicalCount := ActiveMed;
end;

end.

