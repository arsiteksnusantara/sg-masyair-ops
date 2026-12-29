unit uFormDebrief;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  Buttons, LCLType, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

type
  TDebriefAction = (
    daClose,
    daRestart,
    daRewind
  );

  TFormDebrief = class(TForm)
    btnClose: TSpeedButton;
    btnRestart: TSpeedButton;
    btnRewind: TSpeedButton;
    lblChartTitle: TLabel;
    lblEfficiencyTitle: TLabel;
    lblEfficiencyVal: TLabel;
    lblFinalScore: TLabel;
    lblFinalScoreTitle: TLabel;
    lblOutcomeBadge: TLabel;
    lblSafetyTitle: TLabel;
    lblSafetyVal: TLabel;
    lblStatGridlockTitle: TLabel;
    lblStatGridlockVal: TLabel;
    lblStatMedTitle: TLabel;
    lblStatMedVal: TLabel;
    lblStatMururTitle: TLabel;
    lblStatMururVal: TLabel;
    lblStatMuzPeakTitle: TLabel;
    lblStatMuzPeakVal: TLabel;
    lblStatRistiTitle: TLabel;
    lblStatRistiVal: TLabel;
    lblStatWukufTitle: TLabel;
    lblStatWukufVal: TLabel;
    lblTitle: TLabel;
    lblTurningPointTitle: TLabel;
    lblTurningPointVal: TLabel;
    lblWorshipTitle: TLabel;
    lblWorshipVal: TLabel;
    pbTrend: TPaintBox;
    pnlChartBorder: TPanel;
    pnlChartHost: TPanel;
    pnlFooter: TPanel;
    pnlHeader: TPanel;
    pnlHeaderAccent: TPanel;
    pnlRoot: TPanel;
    pnlScores: TPanel;
    pnlStats: TPanel;
    pnlStatsBorder: TPanel;
    shpEfficiencyBg: TShape;
    shpEfficiencyFill: TShape;
    shpFooterSep: TShape;
    shpHeaderSep: TShape;
    shpSafetyBg: TShape;
    shpSafetyFill: TShape;
    shpWorshipBg: TShape;
    shpWorshipFill: TShape;
    procedure btnCloseClick(Sender: TObject);
    procedure btnRestartClick(Sender: TObject);
    procedure btnRewindClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure pbTrendPaint(Sender: TObject);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;
    FAction: TDebriefAction;
    FTelemetry: array of TTelemetryPoint;

    function TrSafe(const AKey, AFallback: string): string; inline;
    function OutcomeToColor(AOutcome: TOutcomeGrade): TColor; inline;
    function OutcomeToTitle(AOutcome: TOutcomeGrade): string;
    function OutcomeToBadge(AOutcome: TOutcomeGrade): string;
    procedure UpdateMetricBar(AValLabel: TLabel; ATrack, AFill: TShape;
      AValue: Double);
  public
    procedure SetupDebrief(const AState: TSimState;
      const ATelemetry: array of TTelemetryPoint; ACanRewind: Boolean;
      ALocale: TLocaleManager; const AConfig: TAppConfig);
    procedure ApplyTheme;

    property Action: TDebriefAction read FAction;
  end;

function ShowDebriefModal(AOwner: TComponent; const AState: TSimState;
  const ATelemetry: array of TTelemetryPoint; ACanRewind: Boolean;
  ALocale: TLocaleManager; const AConfig: TAppConfig): TDebriefAction;

implementation

{$R *.lfm}

function ShowDebriefModal(AOwner: TComponent; const AState: TSimState;
  const ATelemetry: array of TTelemetryPoint; ACanRewind: Boolean;
  ALocale: TLocaleManager; const AConfig: TAppConfig): TDebriefAction;
var
  Dlg: TFormDebrief;
begin
  Result := daClose;
  Dlg := TFormDebrief.Create(AOwner);
  try
    Dlg.SetupDebrief(AState, ATelemetry, ACanRewind, ALocale, AConfig);
    Dlg.ShowModal;
    Result := Dlg.Action;
  finally
    Dlg.Free;
  end;
end;

procedure TFormDebrief.FormCreate(Sender: TObject);
begin
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FAction := daClose;
  SetLength(FTelemetry, 0);
  KeyPreview := True;
end;

function TFormDebrief.TrSafe(const AKey, AFallback: string): string;
begin
  if (FLocale <> nil) and (AKey <> '') and FLocale.HasKey(AKey) then
    Result := FLocale.Tr(AKey)
  else
    Result := AFallback;
end;

function TFormDebrief.OutcomeToColor(AOutcome: TOutcomeGrade): TColor;
begin
  case AOutcome of
    ogOptimal:         Result := CL_STATUS_SAFE;
    ogPartial:         Result := CL_STATUS_CAUTION;
    ogCriticalFailure: Result := CL_STATUS_EMERGENCY;
  else
    Result := CL_BORDER_SLATE;
  end;
end;

function TFormDebrief.OutcomeToBadge(AOutcome: TOutcomeGrade): string;
begin
  case AOutcome of
    ogOptimal:         Result := TrSafe('debrief.badge_optimal', 'OPERASI OPTIMAL');
    ogPartial:         Result := TrSafe('debrief.badge_partial', 'OPERASI TERSIMPUL SEBAGIAN');
    ogCriticalFailure: Result := TrSafe('debrief.badge_critical', 'KEGAGALAN KRITIS');
  else
    Result := TrSafe('debrief.badge_done', 'SESI SELESAI');
  end;
end;

function TFormDebrief.OutcomeToTitle(AOutcome: TOutcomeGrade): string;
begin
  case AOutcome of
    ogOptimal:
      Result := TrSafe('debrief.title_optimal', 'Seluruh Rombongan Terkendali & Ibadah Sah');
    ogPartial:
      Result := TrSafe('debrief.title_partial', 'Operasi Selesai dengan Catatan Lapangan');
    ogCriticalFailure:
      Result := TrSafe('debrief.title_critical', 'Batas Keselamatan atau Ibadah Terlampaui');
  else
    Result := TrSafe('debrief.title_default', 'Evaluasi Akhir Operasi Armuzna');
  end;
end;

procedure TFormDebrief.UpdateMetricBar(AValLabel: TLabel; ATrack, AFill: TShape;
  AValue: Double);
var
  Clamped, NewW: Integer;
  BarCol: TColor;
begin
  Clamped := EnsureRange(Round(AValue), 0, 100);
  AValLabel.Caption := IntToStr(Clamped);

  BarCol := MetricToColor(Clamped);
  AFill.Brush.Color := BarCol;
  AFill.Pen.Color := BarCol;

  NewW := Round((ATrack.Width * Clamped) / 100.0);
  if (Clamped > 0) and (NewW < 2) then
    NewW := 2;
  AFill.Width := NewW;
end;

procedure TFormDebrief.ApplyTheme;
  procedure StyleTrack(ATrack, AFill: TShape);
  begin
    ATrack.Brush.Color := CL_TRACK_EMPTY;
    ATrack.Pen.Style := psClear;
    AFill.Pen.Style := psClear;
  end;
begin
  Color := CL_PANEL_BG;
  pnlRoot.Color := CL_PANEL_BG;
  pnlHeader.Color := CL_CARD_BG;
  pnlScores.Color := CL_PANEL_BG;
  pnlStatsBorder.Color := CL_BORDER_SUBTLE;
  pnlStats.Color := CL_CARD_BG;
  pnlChartBorder.Color := CL_BORDER_SUBTLE;
  pnlChartHost.Color := CL_CARD_BG;
  pnlFooter.Color := CL_PANEL_BG;

  shpHeaderSep.Brush.Color := CL_BORDER_SUBTLE;
  shpHeaderSep.Pen.Color := CL_BORDER_SUBTLE;
  shpFooterSep.Brush.Color := CL_BORDER_SUBTLE;
  shpFooterSep.Pen.Color := CL_BORDER_SUBTLE;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblTitle.Font.Name := FFontName;
  lblTitle.Font.Color := CL_TEXT_PRIMARY;
  lblFinalScoreTitle.Font.Color := CL_TEXT_SECONDARY;
  lblFinalScore.Font.Name := FFontMono;

  lblWorshipTitle.Font.Color := CL_TEXT_SECONDARY;
  lblSafetyTitle.Font.Color := CL_TEXT_SECONDARY;
  lblEfficiencyTitle.Font.Color := CL_TEXT_SECONDARY;

  lblWorshipVal.Font.Name := FFontMono;
  lblSafetyVal.Font.Name := FFontMono;
  lblEfficiencyVal.Font.Name := FFontMono;

  lblStatWukufTitle.Font.Color := CL_TEXT_SECONDARY;
  lblStatRistiTitle.Font.Color := CL_TEXT_SECONDARY;
  lblStatMedTitle.Font.Color := CL_TEXT_SECONDARY;
  lblStatMururTitle.Font.Color := CL_TEXT_SECONDARY;
  lblStatMuzPeakTitle.Font.Color := CL_TEXT_SECONDARY;
  lblStatGridlockTitle.Font.Color := CL_TEXT_SECONDARY;
  lblTurningPointTitle.Font.Color := CL_TEXT_SECONDARY;

  lblStatWukufVal.Font.Name := FFontMono;
  lblStatRistiVal.Font.Name := FFontMono;
  lblStatMedVal.Font.Name := FFontMono;
  lblStatMururVal.Font.Name := FFontMono;
  lblStatMuzPeakVal.Font.Name := FFontMono;
  lblStatGridlockVal.Font.Name := FFontMono;
  lblTurningPointVal.Font.Name := FFontName;

  lblChartTitle.Font.Color := CL_TEXT_SECONDARY;

  StyleTrack(shpWorshipBg, shpWorshipFill);
  StyleTrack(shpSafetyBg, shpSafetyFill);
  StyleTrack(shpEfficiencyBg, shpEfficiencyFill);
end;

procedure TFormDebrief.SetupDebrief(const AState: TSimState;
  const ATelemetry: array of TTelemetryPoint; ACanRewind: Boolean;
  ALocale: TLocaleManager; const AConfig: TAppConfig);
var
  I: Integer;
  OutCol: TColor;
  Met: TSectorMetrics;
begin
  FLocale := ALocale;
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono;

  FAction := daClose;
  SetLength(FTelemetry, Length(ATelemetry));
  for I := 0 to High(ATelemetry) do
    FTelemetry[I] := ATelemetry[I];

  ApplyTheme;

  Met := AState.Metrics;
  OutCol := OutcomeToColor(Met.Outcome);

  Caption := TrSafe('debrief.window_title', 'Evaluasi Operasi Armuzna');
  pnlHeaderAccent.Color := OutCol;
  lblOutcomeBadge.Caption := OutcomeToBadge(Met.Outcome);
  lblOutcomeBadge.Font.Color := OutCol;
  lblTitle.Caption := OutcomeToTitle(Met.Outcome);

  lblFinalScoreTitle.Caption := TrSafe('debrief.final_score', 'SKOR AKHIR');
  lblFinalScore.Caption := Format('%.1f', [Met.FinalScore]);
  lblFinalScore.Font.Color := OutCol;

  // 3 Indeks Utama
  lblWorshipTitle.Caption := TrSafe('topbar.worship', 'Ketepatan Ibadah');
  lblSafetyTitle.Caption := TrSafe('topbar.safety', 'Keselamatan');
  lblEfficiencyTitle.Caption := TrSafe('topbar.efficiency', 'Efisiensi');

  UpdateMetricBar(lblWorshipVal, shpWorshipBg, shpWorshipFill, Met.WorshipIndex);
  UpdateMetricBar(lblSafetyVal, shpSafetyBg, shpSafetyFill, Met.SafetyIndex);
  UpdateMetricBar(lblEfficiencyVal, shpEfficiencyBg, shpEfficiencyFill, Met.EfficiencyIndex);

  // Statistik Operasional Kunci
  lblStatWukufTitle.Caption := TrSafe('debrief.stat_wukuf', 'Wukuf Sah / Terlewat');
  lblStatWukufVal.Caption := Format('%d / %d', [Met.ValidWukufCount, Met.MissedWukufCount]);
  if Met.MissedWukufCount > 0 then
    lblStatWukufVal.Font.Color := CL_STATUS_EMERGENCY
  else
    lblStatWukufVal.Font.Color := CL_STATUS_SAFE;

  lblStatRistiTitle.Caption := TrSafe('debrief.stat_risti', 'Risti Terlindungi');
  lblStatRistiVal.Caption := IntToStr(Met.RistiProtectedCount);
  lblStatRistiVal.Font.Color := CL_TEXT_PRIMARY;

  lblStatMedTitle.Caption := TrSafe('debrief.stat_medical', 'Medis Ditangani / Tertunda');
  lblStatMedVal.Caption := Format('%d / %d', [Met.MedicalHandledCount, Met.MedicalDelayedCount]);
  if Met.MedicalDelayedCount > 0 then
    lblStatMedVal.Font.Color := CL_STATUS_EMERGENCY
  else
    lblStatMedVal.Font.Color := CL_STATUS_SAFE;

  lblStatMururTitle.Caption := TrSafe('debrief.stat_murur', 'Murur / Pelanggaran');
  lblStatMururVal.Caption := Format('%d / %d', [Met.MururUsedCount, Met.MururViolationCount]);
  if Met.MururViolationCount > 0 then
    lblStatMururVal.Font.Color := CL_STATUS_CRITICAL
  else
    lblStatMururVal.Font.Color := CL_TEXT_PRIMARY;

  lblStatMuzPeakTitle.Caption := TrSafe('debrief.stat_muz_peak', 'Puncak Antrean Muzdalifah');
  lblStatMuzPeakVal.Caption := IntToStr(Met.PeakMuzdalifahQueue);
  if Met.PeakMuzdalifahQueue >= MUZDALIFAH_DRAIN_CAP then
    lblStatMuzPeakVal.Font.Color := CL_STATUS_EMERGENCY
  else if Met.PeakMuzdalifahQueue >= MUZDALIFAH_COMFORT_CAP then
    lblStatMuzPeakVal.Font.Color := CL_STATUS_CRITICAL
  else
    lblStatMuzPeakVal.Font.Color := CL_STATUS_SAFE;

  lblStatGridlockTitle.Caption := TrSafe('debrief.stat_gridlock', 'Total Kemacetan Koridor');
  lblStatGridlockVal.Caption := Format('%.0f %s', [
    Met.TotalGridlockMin, TrSafe('common.min_short', 'mnt')]);
  if Met.TotalGridlockMin > GRIDLOCK_GRACE_MIN then
    lblStatGridlockVal.Font.Color := CL_STATUS_CRITICAL
  else
    lblStatGridlockVal.Font.Color := CL_TEXT_PRIMARY;

  lblTurningPointTitle.Caption := TrSafe('debrief.turning_point', 'Titik Kritis Utama');
  if AState.TurningPointText <> '' then
    lblTurningPointVal.Caption := AState.TurningPointText
  else
    lblTurningPointVal.Caption := TrSafe('debrief.turning_point_none', 'Tidak ada eskalasi kritis');

  // Grafik & Tombol Aksi
  lblChartTitle.Caption := TrSafe('debrief.chart_title',
    'Tren Indeks (Ibadah / Keselamatan / Efisiensi)');

  btnRewind.Caption := TrSafe('debrief.btn_rewind', 'Ulang dari Titik Krisis');
  btnRewind.Enabled := ACanRewind;
  btnRewind.Visible := ACanRewind;

  btnRestart.Caption := TrSafe('debrief.btn_restart', 'Mulai Sesi Baru');
  btnClose.Caption := TrSafe('debrief.btn_close', 'Tutup');

  pbTrend.Invalidate;
end;

procedure TFormDebrief.pbTrendPaint(Sender: TObject);
var
  C: TCanvas;
  W, H, PadL, PadR, PadT, PadB, PlotW, PlotH, N, I: Integer;
  X, Y: Integer;

  procedure DrawSeries(AColor: TColor; AKind: Integer);
  var
    K: Integer;
    Val: Double;
  begin
    C.Pen.Color := AColor;
    C.Pen.Width := 2;
    C.Pen.Style := psSolid;
    for K := 0 to N - 1 do
    begin
      case AKind of
        0: Val := FTelemetry[K].WorshipIndex;
        1: Val := FTelemetry[K].SafetyIndex;
      else
        Val := FTelemetry[K].EfficiencyIndex;
      end;
      Val := EnsureRange(Val, 0.0, 100.0);
      X := PadL + Round((PlotW * K) / Max(1, N - 1));
      Y := PadT + PlotH - Round((PlotH * Val) / 100.0);
      if K = 0 then
        C.MoveTo(X, Y)
      else
        C.LineTo(X, Y);
    end;
  end;

begin
  C := pbTrend.Canvas;
  W := pbTrend.Width;
  H := pbTrend.Height;

  C.Brush.Color := CL_CARD_BG;
  C.FillRect(0, 0, W, H);

  PadL := 28;
  PadR := 10;
  PadT := 8;
  PadB := 14;
  PlotW := Max(10, W - PadL - PadR);
  PlotH := Max(10, H - PadT - PadB);

  // Garis kisi horizontal (0, 50, 100)
  C.Pen.Color := CL_BORDER_SUBTLE;
  C.Pen.Width := 1;
  C.Pen.Style := psDot;
  C.Font.Name := FFontMono;
  C.Font.Size := 7;
  C.Font.Color := CL_TEXT_MUTED;

  for I := 0 to 2 do
  begin
    Y := PadT + Round((PlotH * I) / 2.0);
    C.MoveTo(PadL, Y);
    C.LineTo(PadL + PlotW, Y);
    C.TextOut(2, Y - 5, IntToStr(100 - I * 50));
  end;

  N := Length(FTelemetry);
  if N < 2 then
  begin
    C.Font.Name := FFontName;
    C.Font.Size := 8;
    C.TextOut(PadL + 12, PadT + (PlotH div 2) - 6,
      TrSafe('debrief.chart_nodata', 'Data telemetri belum mencukupi'));
    Exit;
  end;

  // 3 Kurva Indeks: Ibadah (Sage), Keselamatan (Biru Maktab A), Efisiensi (Oker)
  DrawSeries(CL_STATUS_SAFE, 0);
  DrawSeries(CL_MAKTAB_A, 1);
  DrawSeries(CL_STATUS_CAUTION, 2);
end;

procedure TFormDebrief.btnRewindClick(Sender: TObject);
begin
  FAction := daRewind;
  ModalResult := mrOk;
end;

procedure TFormDebrief.btnRestartClick(Sender: TObject);
begin
  FAction := daRestart;
  ModalResult := mrOk;
end;

procedure TFormDebrief.btnCloseClick(Sender: TObject);
begin
  FAction := daClose;
  ModalResult := mrCancel;
end;

procedure TFormDebrief.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Shift = []) and (Key = VK_ESCAPE) then
  begin
    FAction := daClose;
    ModalResult := mrCancel;
    Key := 0;
  end;
end;

end.

