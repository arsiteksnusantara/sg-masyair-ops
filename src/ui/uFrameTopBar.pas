unit uFrameTopBar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  Buttons, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

type
  TOnSpeedSelected = procedure(Sender: TObject; ASpeed: Integer) of object;

  TFrameTopBar = class(TFrame)
    bvlSep1: TBevel;
    bvlSep2: TBevel;
    btnGlossary: TSpeedButton;
    btnLang: TSpeedButton;
    btnMute: TSpeedButton;
    btnPause: TSpeedButton;
    btnSpeed1x: TSpeedButton;
    btnSpeed2x: TSpeedButton;
    btnSpeed4x: TSpeedButton;
    lblClock: TLabel;
    lblEfficiencyTitle: TLabel;
    lblEfficiencyVal: TLabel;
    lblPhase: TLabel;
    lblPKO: TLabel;
    lblSafetyTitle: TLabel;
    lblSafetyVal: TLabel;
    lblTemp: TLabel;
    lblWater: TLabel;
    lblWorshipTitle: TLabel;
    lblWorshipVal: TLabel;
    pnlEfficiency: TPanel;
    pnlPhaseBadge: TPanel;
    pnlRoot: TPanel;
    pnlSafety: TPanel;
    pnlSpeedGroup: TPanel;
    pnlWorship: TPanel;
    shpBottomLine: TShape;
    shpEfficiencyBg: TShape;
    shpEfficiencyFill: TShape;
    shpSafetyBg: TShape;
    shpSafetyFill: TShape;
    shpWorshipBg: TShape;
    shpWorshipFill: TShape;
    procedure btnGlossaryClick(Sender: TObject);
    procedure btnLangClick(Sender: TObject);
    procedure btnMuteClick(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure btnSpeedClick(Sender: TObject);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;

    // Cache nilai terakhir untuk mencegah repaint/invalidasi LCL berlebihan
    FFirstSync: Boolean;
    FLastDay: Integer;
    FLastMinuteOfDay: Integer;
    FLastPhase: TSimPhase;
    FLastPaused: Boolean;
    FLastSpeed: Integer;
    FLastWorship: Integer;
    FLastSafety: Integer;
    FLastEfficiency: Integer;
    FLastTemp: Integer;
    FLastWater: Integer;
    FLastPKO: Integer;
    FLastMuted: Boolean;

    FOnTogglePause: TNotifyEvent;
    FOnSpeedSelected: TOnSpeedSelected;
    FOnToggleMute: TNotifyEvent;
    FOnToggleLang: TNotifyEvent;
    FOnOpenGlossary: TNotifyEvent;

    function TrSafe(const AKey, AFallback: string): string; inline;
    procedure UpdatePauseVisual(APaused: Boolean);
    procedure UpdateSpeedVisual(ASpeed: Integer);
    procedure UpdateMuteVisual(AMuted: Boolean);
    procedure UpdateMetricBar(AValLabel: TLabel; ATrack, AFill: TShape;
      AValue: Integer);
  public
    constructor Create(AOwner: TComponent); override;

    procedure Initialize(ALocale: TLocaleManager; const AConfig: TAppConfig);
    procedure ApplyTheme;
    procedure RefreshLocale;
    procedure UpdateFromState(const AState: TSimState; AMuted: Boolean = False;
      AForce: Boolean = False);

    property OnTogglePause: TNotifyEvent read FOnTogglePause write FOnTogglePause;
    property OnSpeedSelected: TOnSpeedSelected read FOnSpeedSelected write FOnSpeedSelected;
    property OnToggleMute: TNotifyEvent read FOnToggleMute write FOnToggleMute;
    property OnToggleLang: TNotifyEvent read FOnToggleLang write FOnToggleLang;
    property OnOpenGlossary: TNotifyEvent read FOnOpenGlossary write FOnOpenGlossary;
  end;

implementation

{$R *.lfm}

constructor TFrameTopBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FFirstSync := True;
  FLastDay := -1;
  FLastMinuteOfDay := -1;
  FLastPhase := phTarwiyah;
  FLastPaused := True;
  FLastSpeed := SIM_SPEED_1X;
  FLastWorship := -1;
  FLastSafety := -1;
  FLastEfficiency := -1;
  FLastTemp := -999;
  FLastWater := -1;
  FLastPKO := -1;
  FLastMuted := False;
end;

function TFrameTopBar.TrSafe(const AKey, AFallback: string): string;
begin
  if (FLocale <> nil) and FLocale.HasKey(AKey) then
    Result := FLocale.Tr(AKey)
  else
    Result := AFallback;
end;

procedure TFrameTopBar.Initialize(ALocale: TLocaleManager;
  const AConfig: TAppConfig);
begin
  FLocale := ALocale;
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono;

  btnSpeed1x.Tag := SIM_SPEED_1X;
  btnSpeed2x.Tag := SIM_SPEED_2X;
  btnSpeed4x.Tag := SIM_SPEED_4X;

  ApplyTheme;
  RefreshLocale;
end;

procedure TFrameTopBar.ApplyTheme;
  procedure StyleBarTrack(ATrack, AFill: TShape);
  begin
    ATrack.Brush.Color := CL_TRACK_EMPTY;
    ATrack.Pen.Style := psClear;
    AFill.Pen.Style := psClear;
  end;
begin
  Color := CL_PANEL_BG;
  pnlRoot.Color := CL_PANEL_BG;
  pnlPhaseBadge.Color := CL_BTN_BG;
  pnlSpeedGroup.Color := CL_BTN_BG;
  pnlWorship.Color := CL_PANEL_BG;
  pnlSafety.Color := CL_PANEL_BG;
  pnlEfficiency.Color := CL_PANEL_BG;

  shpBottomLine.Brush.Color := CL_BORDER_SUBTLE;
  shpBottomLine.Pen.Color := CL_BORDER_SUBTLE;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblClock.Font.Name := FFontName;
  lblClock.Font.Color := CL_TEXT_PRIMARY;
  lblPhase.Font.Name := FFontName;
  lblPhase.Font.Color := CL_TEXT_PRIMARY;

  lblWorshipTitle.Font.Color := CL_TEXT_SECONDARY;
  lblSafetyTitle.Font.Color := CL_TEXT_SECONDARY;
  lblEfficiencyTitle.Font.Color := CL_TEXT_SECONDARY;

  lblWorshipVal.Font.Name := FFontMono;
  lblWorshipVal.Font.Color := CL_TEXT_PRIMARY;
  lblSafetyVal.Font.Name := FFontMono;
  lblSafetyVal.Font.Color := CL_TEXT_PRIMARY;
  lblEfficiencyVal.Font.Name := FFontMono;
  lblEfficiencyVal.Font.Color := CL_TEXT_PRIMARY;

  lblTemp.Font.Name := FFontMono;
  lblTemp.Font.Color := CL_TEXT_PRIMARY;
  lblWater.Font.Name := FFontMono;
  lblWater.Font.Color := CL_TEXT_PRIMARY;
  lblPKO.Font.Name := FFontMono;
  lblPKO.Font.Color := CL_TEXT_PRIMARY;

  StyleBarTrack(shpWorshipBg, shpWorshipFill);
  StyleBarTrack(shpSafetyBg, shpSafetyFill);
  StyleBarTrack(shpEfficiencyBg, shpEfficiencyFill);
end;

procedure TFrameTopBar.RefreshLocale;
begin
  lblWorshipTitle.Caption := TrSafe('topbar.worship', 'Ketepatan Ibadah');
  lblSafetyTitle.Caption := TrSafe('topbar.safety', 'Keselamatan');
  lblEfficiencyTitle.Caption := TrSafe('topbar.efficiency', 'Efisiensi');

  btnSpeed1x.Caption := TrSafe('topbar.speed_1x', '1x');
  btnSpeed2x.Caption := TrSafe('topbar.speed_2x', '2x');
  btnSpeed4x.Caption := TrSafe('topbar.speed_4x', '4x');

  btnGlossary.Caption := '?';
  btnGlossary.Hint := TrSafe('topbar.glossary_hint', 'Glosarium Operasional (F1)');
  if (FLocale <> nil) and (not FLocale.IsIndonesian) then
    btnLang.Caption := 'EN'
  else
    btnLang.Caption := 'ID';
  btnLang.Hint := TrSafe('topbar.lang_hint', 'Ganti Bahasa (ID / EN)');

  UpdatePauseVisual(FLastPaused);
  UpdateMuteVisual(FLastMuted);
  FFirstSync := True;
end;

procedure TFrameTopBar.UpdatePauseVisual(APaused: Boolean);
begin
  if APaused then
  begin
    btnPause.Caption := '> ' + TrSafe('topbar.resume', 'Lanjut');
    btnPause.Down := True;
  end
  else
  begin
    btnPause.Caption := '|| ' + TrSafe('topbar.pause', 'Pause');
    btnPause.Down := False;
  end;
end;

procedure TFrameTopBar.UpdateSpeedVisual(ASpeed: Integer);
begin
  btnSpeed1x.Down := (ASpeed = SIM_SPEED_1X);
  btnSpeed2x.Down := (ASpeed = SIM_SPEED_2X);
  btnSpeed4x.Down := (ASpeed = SIM_SPEED_4X);
end;

procedure TFrameTopBar.UpdateMuteVisual(AMuted: Boolean);
begin
  btnMute.Down := AMuted;
  if AMuted then
    btnMute.Caption := 'M'
  else
    btnMute.Caption := 'A';
  btnMute.Hint := TrSafe('topbar.mute_hint', 'Bisu / Aktifkan Audio');
end;

procedure TFrameTopBar.UpdateMetricBar(AValLabel: TLabel; ATrack, AFill: TShape;
  AValue: Integer);
var
  Clamped, NewW: Integer;
  BarCol: TColor;
begin
  Clamped := EnsureRange(AValue, 0, 100);
  AValLabel.Caption := IntToStr(Clamped);

  BarCol := MetricToColor(Clamped);
  AFill.Brush.Color := BarCol;
  AFill.Pen.Color := BarCol;

  NewW := Round((ATrack.Width * Clamped) / 100.0);
  if (Clamped > 0) and (NewW < 2) then
    NewW := 2;
  AFill.Width := NewW;
end;

procedure TFrameTopBar.UpdateFromState(const AState: TSimState;
  AMuted: Boolean; AForce: Boolean);
var
  H, M, ValW, ValS, ValE, TempI: Integer;
  PhaseKey: string;
begin
  if AForce then
    FFirstSync := True;

  // 1. Jam & Tanggal Zulhijjah
  if FFirstSync or (AState.CurrentDay <> FLastDay) or
     (AState.MinuteOfDay <> FLastMinuteOfDay) then
  begin
    FLastDay := AState.CurrentDay;
    FLastMinuteOfDay := AState.MinuteOfDay;
    H := AState.MinuteOfDay div MINUTES_PER_HOUR;
    M := AState.MinuteOfDay mod MINUTES_PER_HOUR;
    lblClock.Caption := Format('%d %s %s', [
      AState.CurrentDay,
      TrSafe('topbar.dhulhijjah', 'Zulhijjah'),
      FormatGameClock(H, M)
    ]);
  end;

  // 2. Fase Aktif
  if FFirstSync or (AState.CurrentPhase <> FLastPhase) then
  begin
    FLastPhase := AState.CurrentPhase;
    PhaseKey := 'phase.' + SimPhaseToStr(AState.CurrentPhase);
    lblPhase.Caption := TrSafe(PhaseKey, SimPhaseToStr(AState.CurrentPhase));
  end;

  // 3. Tombol Pause & Kecepatan
  if FFirstSync or (AState.Paused <> FLastPaused) then
  begin
    FLastPaused := AState.Paused;
    UpdatePauseVisual(AState.Paused);
  end;

  if FFirstSync or (AState.SpeedMultiplier <> FLastSpeed) then
  begin
    FLastSpeed := AState.SpeedMultiplier;
    UpdateSpeedVisual(AState.SpeedMultiplier);
  end;

  // 4. Tiga Indeks Utama
  ValW := Round(AState.Metrics.WorshipIndex);
  if FFirstSync or (ValW <> FLastWorship) then
  begin
    FLastWorship := ValW;
    UpdateMetricBar(lblWorshipVal, shpWorshipBg, shpWorshipFill, ValW);
  end;

  ValS := Round(AState.Metrics.SafetyIndex);
  if FFirstSync or (ValS <> FLastSafety) then
  begin
    FLastSafety := ValS;
    UpdateMetricBar(lblSafetyVal, shpSafetyBg, shpSafetyFill, ValS);
  end;

  ValE := Round(AState.Metrics.EfficiencyIndex);
  if FFirstSync or (ValE <> FLastEfficiency) then
  begin
    FLastEfficiency := ValE;
    UpdateMetricBar(lblEfficiencyVal, shpEfficiencyBg, shpEfficiencyFill, ValE);
  end;

  // 5. Suhu, Air, & PKO
  TempI := Round(AState.CurrentTempC);
  if FFirstSync or (TempI <> FLastTemp) then
  begin
    FLastTemp := TempI;
    lblTemp.Caption := Format('%d°C', [TempI]);
    if TempI >= 44 then
      lblTemp.Font.Color := CL_STATUS_EMERGENCY
    else if TempI >= 40 then
      lblTemp.Font.Color := CL_STATUS_CRITICAL
    else
      lblTemp.Font.Color := CL_TEXT_PRIMARY;
  end;

  if FFirstSync or (AState.HydrationStock <> FLastWater) then
  begin
    FLastWater := AState.HydrationStock;
    lblWater.Caption := Format('%s: %d', [
      TrSafe('topbar.water', 'Air'),
      AState.HydrationStock
    ]);
    if AState.HydrationStock <= 15 then
      lblWater.Font.Color := CL_STATUS_EMERGENCY
    else if AState.HydrationStock <= 30 then
      lblWater.Font.Color := CL_STATUS_CRITICAL
    else
      lblWater.Font.Color := CL_TEXT_PRIMARY;
  end;

  if FFirstSync or (AState.PKOStock <> FLastPKO) then
  begin
    FLastPKO := AState.PKOStock;
    lblPKO.Caption := Format('%s: %d', [
      TrSafe('topbar.pko', 'PKO'),
      AState.PKOStock
    ]);
    if AState.PKOStock < PKO_EFFICIENCY_RESERVE then
      lblPKO.Font.Color := CL_STATUS_CRITICAL
    else
      lblPKO.Font.Color := CL_TEXT_PRIMARY;
  end;

  // 6. Status Mute Audio
  if FFirstSync or (AMuted <> FLastMuted) then
  begin
    FLastMuted := AMuted;
    UpdateMuteVisual(AMuted);
  end;

  FFirstSync := False;
end;

procedure TFrameTopBar.btnPauseClick(Sender: TObject);
begin
  if Assigned(FOnTogglePause) then
    FOnTogglePause(Self);
end;

procedure TFrameTopBar.btnSpeedClick(Sender: TObject);
var
  Spd: Integer;
begin
  if Sender is TControl then
  begin
    Spd := TControl(Sender).Tag;
    if Assigned(FOnSpeedSelected) then
      FOnSpeedSelected(Self, Spd);
  end;
end;

procedure TFrameTopBar.btnMuteClick(Sender: TObject);
begin
  if Assigned(FOnToggleMute) then
    FOnToggleMute(Self);
end;

procedure TFrameTopBar.btnLangClick(Sender: TObject);
begin
  if Assigned(FOnToggleLang) then
    FOnToggleLang(Self);
end;

procedure TFrameTopBar.btnGlossaryClick(Sender: TObject);
begin
  if Assigned(FOnOpenGlossary) then
    FOnOpenGlossary(Self);
end;

end.

