unit uFrameQualityChart;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

const
  MAX_QUALITY_SAMPLES = 90;

type
  TQualitySample = record
    Worship: Single;
    Safety: Single;
    Efficiency: Single;
  end;

  TFrameQualityChart = class(TFrame)
    lblLegendEff: TLabel;
    lblLegendSaf: TLabel;
    lblLegendWor: TLabel;
    lblScore: TLabel;
    lblTitle: TLabel;
    pbChart: TPaintBox;
    pnlBorder: TPanel;
    pnlCard: TPanel;
    pnlLegend: TPanel;
    shpLegEff: TShape;
    shpLegSaf: TShape;
    shpLegWor: TShape;
    procedure pbChartPaint(Sender: TObject);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;

    // Ring buffer statis (zero-allocation saat simulasi berjalan)
    FSamples: array[0..MAX_QUALITY_SAMPLES - 1] of TQualitySample;
    FWriteIdx: Integer;
    FCount: Integer;
    FLastScoreInt: Integer;

    function IsID: Boolean; inline;
    function GetSampleOrdered(AIndex: Integer): TQualitySample; inline;
    procedure DrawMetricSeries(ACanvas: TCanvas; const APlot: TRect;
      ASeriesIdx: Integer; AColor: TColor);
  public
    constructor Create(AOwner: TComponent); override;

    procedure Initialize(ALocale: TLocaleManager; const AConfig: TAppConfig);
    procedure ApplyTheme;
    procedure RefreshLocale;

    procedure ClearSamples;
    procedure AddSample(AWorship, ASafety, AEfficiency: Double);
    procedure AddTelemetryPoint(const APoint: TTelemetryPoint);
    procedure UpdateFromState(const AState: TSimState; AForce: Boolean = False);
  end;

implementation

{$R *.lfm}

constructor TFrameQualityChart.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FWriteIdx := 0;
  FCount := 0;
  FLastScoreInt := -1;
  DoubleBuffered := True;
end;

function TFrameQualityChart.IsID: Boolean;
begin
  Result := (FLocale = nil) or FLocale.IsIndonesian;
end;

function TFrameQualityChart.GetSampleOrdered(AIndex: Integer): TQualitySample;
var
  StartIdx, SlotIdx: Integer;
begin
  if FCount < MAX_QUALITY_SAMPLES then
    StartIdx := 0
  else
    StartIdx := FWriteIdx;
  SlotIdx := (StartIdx + AIndex) mod MAX_QUALITY_SAMPLES;
  Result := FSamples[SlotIdx];
end;

procedure TFrameQualityChart.Initialize(ALocale: TLocaleManager;
  const AConfig: TAppConfig);
begin
  FLocale := ALocale;
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono;

  ApplyTheme;
  RefreshLocale;
end;

procedure TFrameQualityChart.ApplyTheme;
begin
  Color := CL_PANEL_BG;
  pnlBorder.Color := CL_BORDER_SUBTLE;
  pnlCard.Color := CL_CARD_BG;
  pnlLegend.Color := CL_CARD_BG;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblTitle.Font.Name := FFontName;
  lblTitle.Font.Color := CL_TEXT_PRIMARY;

  lblScore.Font.Name := FFontMono;
  lblScore.Font.Color := CL_STATUS_SAFE;

  lblLegendWor.Font.Name := FFontName;
  lblLegendWor.Font.Color := CL_TEXT_SECONDARY;
  lblLegendSaf.Font.Name := FFontName;
  lblLegendSaf.Font.Color := CL_TEXT_SECONDARY;
  lblLegendEff.Font.Name := FFontName;
  lblLegendEff.Font.Color := CL_TEXT_SECONDARY;

  shpLegWor.Brush.Color := CL_PRIORITY_BLUE;
  shpLegWor.Pen.Color   := CL_PRIORITY_BLUE;
  shpLegSaf.Brush.Color := CL_STATUS_SAFE;
  shpLegSaf.Pen.Color   := CL_STATUS_SAFE;
  shpLegEff.Brush.Color := CL_GOLD_VALID;
  shpLegEff.Pen.Color   := CL_GOLD_VALID;
end;

procedure TFrameQualityChart.RefreshLocale;
begin
  if IsID then
  begin
    lblTitle.Caption     := 'TREN KUALITAS';
    lblLegendWor.Caption := 'Ibadah';
    lblLegendSaf.Caption := 'Aman';
    lblLegendEff.Caption := 'Efisien';
  end
  else
  begin
    lblTitle.Caption     := 'QUALITY TREND';
    lblLegendWor.Caption := 'Worship';
    lblLegendSaf.Caption := 'Safety';
    lblLegendEff.Caption := 'Effic.';
  end;
  pbChart.Invalidate;
end;

procedure TFrameQualityChart.ClearSamples;
begin
  FWriteIdx := 0;
  FCount := 0;
  FLastScoreInt := -1;
  pbChart.Invalidate;
end;

procedure TFrameQualityChart.AddSample(AWorship, ASafety, AEfficiency: Double);
begin
  FSamples[FWriteIdx].Worship    := EnsureRange(AWorship, 0.0, 100.0);
  FSamples[FWriteIdx].Safety     := EnsureRange(ASafety, 0.0, 100.0);
  FSamples[FWriteIdx].Efficiency := EnsureRange(AEfficiency, 0.0, 100.0);

  FWriteIdx := (FWriteIdx + 1) mod MAX_QUALITY_SAMPLES;
  if FCount < MAX_QUALITY_SAMPLES then
    Inc(FCount);

  pbChart.Invalidate;
end;

procedure TFrameQualityChart.AddTelemetryPoint(const APoint: TTelemetryPoint);
begin
  AddSample(APoint.WorshipIndex, APoint.SafetyIndex, APoint.EfficiencyIndex);
end;

procedure TFrameQualityChart.UpdateFromState(const AState: TSimState;
  AForce: Boolean);
var
  ScoreInt: Integer;
begin
  // Seed titik awal agar grafik langsung tampil saat sesi dimulai
  if FCount = 0 then
    AddSample(AState.Metrics.WorshipIndex,
              AState.Metrics.SafetyIndex,
              AState.Metrics.EfficiencyIndex);

  ScoreInt := Round(AState.Metrics.FinalScore);
  if AForce or (ScoreInt <> FLastScoreInt) then
  begin
    FLastScoreInt := ScoreInt;
    lblScore.Caption := IntToStr(ScoreInt);
    lblScore.Font.Color := MetricToColor(AState.Metrics.FinalScore);
  end;
end;

procedure TFrameQualityChart.DrawMetricSeries(ACanvas: TCanvas;
  const APlot: TRect; ASeriesIdx: Integer; AColor: TColor);
var
  I, PlotW, PlotH, Px, Py, PrevX, PrevY: Integer;
  S: TQualitySample;
  Val: Single;
  Denom: Single;
begin
  if FCount <= 0 then
    Exit;

  PlotW := APlot.Right - APlot.Left;
  PlotH := APlot.Bottom - APlot.Top;
  if (PlotW <= 4) or (PlotH <= 4) then
    Exit;

  ACanvas.Pen.Color := AColor;
  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := 2;

  if FCount = 1 then
  begin
    S := GetSampleOrdered(0);
    case ASeriesIdx of
      0: Val := S.Worship;
      1: Val := S.Safety;
    else
      Val := S.Efficiency;
    end;
    Py := APlot.Bottom - Round((Val / 100.0) * PlotH);
    ACanvas.Line(APlot.Left, Py, APlot.Right, Py);
    Exit;
  end;

  Denom := FCount - 1;
  PrevX := APlot.Left;
  PrevY := APlot.Bottom;

  for I := 0 to FCount - 1 do
  begin
    S := GetSampleOrdered(I);
    case ASeriesIdx of
      0: Val := S.Worship;
      1: Val := S.Safety;
    else
      Val := S.Efficiency;
    end;

    Px := APlot.Left + Round((I / Denom) * PlotW);
    Py := APlot.Bottom - Round((Val / 100.0) * PlotH);

    if I > 0 then
      ACanvas.Line(PrevX, PrevY, Px, Py);

    PrevX := Px;
    PrevY := Py;
  end;

  // Titik penanda nilai terkini di ujung kanan kurva
  ACanvas.Brush.Color := AColor;
  ACanvas.Pen.Width := 1;
  ACanvas.Ellipse(PrevX - 2, PrevY - 2, PrevX + 3, PrevY + 3);
end;

procedure TFrameQualityChart.pbChartPaint(Sender: TObject);
var
  C: TCanvas;
  R, Plot: TRect;
  Y50, Y75, Y25: Integer;
begin
  C := pbChart.Canvas;
  R := pbChart.ClientRect;

  // Latar area grafik
  C.Brush.Color := CL_PANEL_BG;
  C.FillRect(R);
  C.Pen.Color := CL_BORDER_SUBTLE;
  C.Pen.Style := psSolid;
  C.Pen.Width := 1;
  C.Rectangle(R);

  Plot := Rect(R.Left + 6, R.Top + 6, R.Right - 6, R.Bottom - 6);
  if (Plot.Right <= Plot.Left + 4) or (Plot.Bottom <= Plot.Top + 4) then
    Exit;

  // Garis bantu horizontal 75%, 50% (ambang waspada), & 25%
  Y75 := Plot.Bottom - Round((Plot.Bottom - Plot.Top) * 0.75);
  Y50 := Plot.Bottom - Round((Plot.Bottom - Plot.Top) * 0.50);
  Y25 := Plot.Bottom - Round((Plot.Bottom - Plot.Top) * 0.25);

  C.Pen.Color := CL_BORDER_SUBTLE;
  C.Pen.Style := psDot;
  C.Line(Plot.Left, Y75, Plot.Right, Y75);
  C.Line(Plot.Left, Y25, Plot.Right, Y25);

  C.Pen.Color := CL_STATUS_CAUTION;
  C.Pen.Style := psDot;
  C.Line(Plot.Left, Y50, Plot.Right, Y50);

  // Gambar 3 kurva kualitas: Efisiensi, Keselamatan, lalu Ketepatan Ibadah
  DrawMetricSeries(C, Plot, 2, CL_GOLD_VALID);
  DrawMetricSeries(C, Plot, 1, CL_STATUS_SAFE);
  DrawMetricSeries(C, Plot, 0, CL_PRIORITY_BLUE);
end;

end.
