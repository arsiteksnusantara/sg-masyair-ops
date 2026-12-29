unit uFormLogbook;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  Grids, LCLType, uMasyairTypes, uLocaleManager, uThemePalette, uLogbookStore;

type

  { TFormLogbook }

  TFormLogbook = class(TForm)
    btnClear: TButton;
    btnClose: TButton;
    lblBadgesTitle: TLabel;
    lblBadgeText0: TLabel;
    lblBadgeText1: TLabel;
    lblBadgeText2: TLabel;
    lblBadgeText3: TLabel;
    lblBadgeText4: TLabel;
    lblBestName0: TLabel;
    lblBestName1: TLabel;
    lblBestName2: TLabel;
    lblBestOutcome0: TLabel;
    lblBestOutcome1: TLabel;
    lblBestOutcome2: TLabel;
    lblBestScore0: TLabel;
    lblBestScore1: TLabel;
    lblBestScore2: TLabel;
    lblBestStats0: TLabel;
    lblBestStats1: TLabel;
    lblBestStats2: TLabel;
    lblBestTitle: TLabel;
    lblEmptyHint: TLabel;
    lblHeaderSub: TLabel;
    lblHeaderTitle: TLabel;
    lblHistoryTitle: TLabel;
    pnlBadge0: TPanel;
    pnlBadge1: TPanel;
    pnlBadge2: TPanel;
    pnlBadge3: TPanel;
    pnlBadge4: TPanel;
    pnlBadgeBorder0: TPanel;
    pnlBadgeBorder1: TPanel;
    pnlBadgeBorder2: TPanel;
    pnlBadgeBorder3: TPanel;
    pnlBadgeBorder4: TPanel;
    pnlBestAccent0: TPanel;
    pnlBestAccent1: TPanel;
    pnlBestAccent2: TPanel;
    pnlBestBorder0: TPanel;
    pnlBestBorder1: TPanel;
    pnlBestBorder2: TPanel;
    pnlBestCard0: TPanel;
    pnlBestCard1: TPanel;
    pnlBestCard2: TPanel;
    pnlBody: TPanel;
    pnlFooter: TPanel;
    pnlHeader: TPanel;
    pnlHistoryBorder: TPanel;
    sgHistory: TStringGrid;
    shpBadgeDot0: TShape;
    shpBadgeDot1: TShape;
    shpBadgeDot2: TShape;
    shpBadgeDot3: TShape;
    shpBadgeDot4: TShape;
    shpFooterTop: TShape;
    shpHeaderBot: TShape;
    procedure btnClearClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure sgHistoryPrepareCanvas(sender: TObject; aCol, aRow: Integer;
      aState: TGridDrawState);
  private
    FStore: TLogbookStore;
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;

    function IsID: Boolean; inline;
    function ScenarioLabel(const AScenarioID: string; AShort: Boolean = False): string;
    function OutcomeLabel(AOutcome: TOutcomeGrade): string;
    function OutcomeColor(AOutcome: TOutcomeGrade): TColor; inline;

    procedure ApplyTheme;
    procedure RefreshLocale;
    procedure SetupGridHeaders;
    procedure RefreshBestCards;
    procedure RefreshBadges;
    procedure RefreshHistoryGrid;
    procedure RefreshAll;
  public
    procedure Initialize(AStore: TLogbookStore; ALocale: TLocaleManager;
      const AConfig: TAppConfig);
  end;

procedure ShowLogbookModal(AOwner: TComponent; AStore: TLogbookStore;
  ALocale: TLocaleManager; const AConfig: TAppConfig);

implementation

{$R *.lfm}

procedure ShowLogbookModal(AOwner: TComponent; AStore: TLogbookStore;
  ALocale: TLocaleManager; const AConfig: TAppConfig);
var
  Dlg: TFormLogbook;
begin
  if AStore = nil then
    Exit;

  Dlg := TFormLogbook.Create(AOwner);
  try
    Dlg.Initialize(AStore, ALocale, AConfig);
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

function TFormLogbook.IsID: Boolean;
begin
  Result := (FLocale = nil) or FLocale.IsIndonesian;
end;

function TFormLogbook.ScenarioLabel(const AScenarioID: string;
  AShort: Boolean): string;
var
  S: string;
begin
  S := LowerCase(Trim(AScenarioID));
  if IsID then
  begin
    if S = 'extreme_heat' then
    begin
      if AShort then Result := 'Cuaca Ekstrem'
      else Result := '2. Cuaca Ekstrem';
    end
    else if S = 'fleet_crisis' then
    begin
      if AShort then Result := 'Krisis Armada'
      else Result := '3. Krisis Armada';
    end
    else
    begin
      if AShort then Result := 'Standar'
      else Result := '1. Operasi Standar';
    end;
  end
  else
  begin
    if S = 'extreme_heat' then
    begin
      if AShort then Result := 'Extreme Heat'
      else Result := '2. Extreme Heat';
    end
    else if S = 'fleet_crisis' then
    begin
      if AShort then Result := 'Fleet Crisis'
      else Result := '3. Fleet Crisis';
    end
    else
    begin
      if AShort then Result := 'Standard'
      else Result := '1. Standard Ops';
    end;
  end;
end;

function TFormLogbook.OutcomeLabel(AOutcome: TOutcomeGrade): string;
begin
  if IsID then
  begin
    case AOutcome of
      ogOptimal:         Result := 'OPTIMAL';
      ogPartial:         Result := 'SEBAGIAN';
      ogCriticalFailure: Result := 'KRITIS';
    else
      Result := '-';
    end;
  end
  else
  begin
    case AOutcome of
      ogOptimal:         Result := 'OPTIMAL';
      ogPartial:         Result := 'PARTIAL';
      ogCriticalFailure: Result := 'CRITICAL';
    else
      Result := '-';
    end;
  end;
end;

function TFormLogbook.OutcomeColor(AOutcome: TOutcomeGrade): TColor;
begin
  case AOutcome of
    ogOptimal:         Result := CL_STATUS_SAFE;
    ogPartial:         Result := CL_STATUS_CAUTION;
    ogCriticalFailure: Result := CL_STATUS_EMERGENCY;
  else
    Result := CL_TEXT_MUTED;
  end;
end;

procedure TFormLogbook.Initialize(AStore: TLogbookStore;
  ALocale: TLocaleManager; const AConfig: TAppConfig);
begin
  FStore := AStore;
  FLocale := ALocale;

  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName
  else
    FFontName := 'Segoe UI';

  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono
  else
    FFontMono := 'Consolas';

  ApplyTheme;
  RefreshLocale;
  RefreshAll;
end;

procedure TFormLogbook.ApplyTheme;
var
  BestBorders, BestCards: array[0..2] of TPanel;
  BestNames, BestStats: array[0..2] of TLabel;
  BestScores, BestOutcomes: array[0..2] of TLabel;
  I: Integer;
begin
  Color := CL_PANEL_BG;
  pnlHeader.Color := CL_CARD_BG;
  pnlBody.Color := CL_PANEL_BG;
  pnlFooter.Color := CL_PANEL_BG;
  pnlHistoryBorder.Color := CL_BORDER_SUBTLE;

  shpHeaderBot.Brush.Color := CL_BORDER_SUBTLE;
  shpHeaderBot.Pen.Color := CL_BORDER_SUBTLE;
  shpFooterTop.Brush.Color := CL_BORDER_SUBTLE;
  shpFooterTop.Pen.Color := CL_BORDER_SUBTLE;

  pnlBestAccent0.Color := CL_STATUS_SAFE;
  pnlBestAccent1.Color := CL_STATUS_CRITICAL;
  pnlBestAccent2.Color := CL_STATUS_EMERGENCY;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblHeaderTitle.Font.Name := FFontName;
  lblHeaderTitle.Font.Color := CL_TEXT_PRIMARY;
  lblHeaderTitle.ShowAccelChar := False;

  lblHeaderSub.Font.Name := FFontName;
  lblHeaderSub.Font.Color := CL_TEXT_SECONDARY;
  lblHeaderSub.ShowAccelChar := False;

  lblBestTitle.Font.Name := FFontName;
  lblBestTitle.Font.Color := CL_TEXT_SECONDARY;
  lblBestTitle.ShowAccelChar := False;

  lblBadgesTitle.Font.Name := FFontName;
  lblBadgesTitle.Font.Color := CL_TEXT_SECONDARY;
  lblBadgesTitle.ShowAccelChar := False;

  lblHistoryTitle.Font.Name := FFontName;
  lblHistoryTitle.Font.Color := CL_TEXT_SECONDARY;
  lblHistoryTitle.ShowAccelChar := False;

  lblEmptyHint.Font.Name := FFontName;
  lblEmptyHint.Font.Color := CL_TEXT_MUTED;
  lblEmptyHint.Color := CL_CARD_BG;

  BestBorders[0] := pnlBestBorder0; BestBorders[1] := pnlBestBorder1; BestBorders[2] := pnlBestBorder2;
  BestCards[0]   := pnlBestCard0;   BestCards[1]   := pnlBestCard1;   BestCards[2]   := pnlBestCard2;
  BestNames[0]   := lblBestName0;   BestNames[1]   := lblBestName1;   BestNames[2]   := lblBestName2;
  BestScores[0]  := lblBestScore0;  BestScores[1]  := lblBestScore1;  BestScores[2]  := lblBestScore2;
  BestOutcomes[0]:= lblBestOutcome0;BestOutcomes[1]:= lblBestOutcome1;BestOutcomes[2]:= lblBestOutcome2;
  BestStats[0]   := lblBestStats0;  BestStats[1]   := lblBestStats1;  BestStats[2]   := lblBestStats2;

  for I := 0 to 2 do
  begin
    BestBorders[I].Color := CL_BORDER_SUBTLE;
    BestCards[I].Color := CL_CARD_BG;
    BestNames[I].Font.Name := FFontName;
    BestNames[I].Font.Color := CL_TEXT_PRIMARY;
    BestNames[I].ShowAccelChar := False;
    BestScores[I].Font.Name := FFontMono;
    BestOutcomes[I].Font.Name := FFontMono;
    BestStats[I].Font.Name := FFontName;
    BestStats[I].Font.Color := CL_TEXT_SECONDARY;
  end;

  sgHistory.Color := CL_CARD_BG;
  sgHistory.FixedColor := CL_PANEL_BG;
  sgHistory.AlternateColor := CL_PANEL_BG;
  sgHistory.GridLineColor := CL_BORDER_SUBTLE;
  sgHistory.Font.Name := FFontName;
  sgHistory.Font.Color := CL_TEXT_PRIMARY;
  sgHistory.Font.Size := 8;
end;

procedure TFormLogbook.RefreshLocale;
begin
  if IsID then
  begin
    Caption := 'Buku Catatan Operasi & Rekor Terbaik';
    lblHeaderTitle.Caption := 'BUKU CATATAN OPERASI & REKOR TERBAIK';
    lblBestTitle.Caption := 'REKOR TERTINGGI PER SKENARIO';
    lblBadgesTitle.Caption := 'LENCANA PENCAPAIAN OPERATOR';
    lblHistoryTitle.Caption := 'RIWAYAT SESI OPERASI';
    lblEmptyHint.Caption := 'Belum ada sesi selesai yang tercatat. Selesaikan satu simulasi untuk melihat rekor Anda.';
    btnClear.Caption := 'Hapus Riwayat';
    btnClose.Caption := 'Tutup';
  end
  else
  begin
    Caption := 'Operations Logbook & Best Records';
    lblHeaderTitle.Caption := 'OPERATIONS LOGBOOK & BEST RECORDS';
    lblBestTitle.Caption := 'BEST RECORD BY SCENARIO';
    lblBadgesTitle.Caption := 'OPERATOR ACHIEVEMENT BADGES';
    lblHistoryTitle.Caption := 'SESSION HISTORY';
    lblEmptyHint.Caption := 'No completed sessions recorded yet. Finish a simulation run to build your logbook.';
    btnClear.Caption := 'Clear History';
    btnClose.Caption := 'Close';
  end;

  lblBestName0.Caption := ScenarioLabel('standard', False);
  lblBestName1.Caption := ScenarioLabel('extreme_heat', False);
  lblBestName2.Caption := ScenarioLabel('fleet_crisis', False);

  SetupGridHeaders;
end;

procedure TFormLogbook.SetupGridHeaders;
const
  COL_WIDTHS: array[0..9] of Integer = (
    114, 118, 82, 56, 58, 54, 56, 54, 48, 48
  );
var
  I: Integer;
begin
  sgHistory.ColCount := 10;
  sgHistory.FixedCols := 0;
  sgHistory.FixedRows := 1;

  for I := 0 to 9 do
    sgHistory.ColWidths[I] := COL_WIDTHS[I];

  if IsID then
  begin
    sgHistory.Cells[0, 0] := 'Waktu';
    sgHistory.Cells[1, 0] := 'Skenario';
    sgHistory.Cells[2, 0] := 'Predikat';
    sgHistory.Cells[3, 0] := 'Skor';
    sgHistory.Cells[4, 0] := 'Ibadah';
    sgHistory.Cells[5, 0] := 'Aman';
    sgHistory.Cells[6, 0] := 'Efisien';
    sgHistory.Cells[7, 0] := 'Muzd.';
    sgHistory.Cells[8, 0] := 'PKO';
    sgHistory.Cells[9, 0] := 'Air';
  end
  else
  begin
    sgHistory.Cells[0, 0] := 'Timestamp';
    sgHistory.Cells[1, 0] := 'Scenario';
    sgHistory.Cells[2, 0] := 'Outcome';
    sgHistory.Cells[3, 0] := 'Score';
    sgHistory.Cells[4, 0] := 'Worship';
    sgHistory.Cells[5, 0] := 'Safety';
    sgHistory.Cells[6, 0] := 'Effic.';
    sgHistory.Cells[7, 0] := 'Peak';
    sgHistory.Cells[8, 0] := 'PKO';
    sgHistory.Cells[9, 0] := 'Water';
  end;
end;

procedure TFormLogbook.RefreshBestCards;
const
  SCENARIO_IDS: array[0..2] of string = ('standard', 'extreme_heat', 'fleet_crisis');
var
  BestScores, BestOutcomes, BestStats: array[0..2] of TLabel;
  Rec: TLogbookRecord;
  I: Integer;
begin
  BestScores[0]   := lblBestScore0;   BestScores[1]   := lblBestScore1;   BestScores[2]   := lblBestScore2;
  BestOutcomes[0] := lblBestOutcome0; BestOutcomes[1] := lblBestOutcome1; BestOutcomes[2] := lblBestOutcome2;
  BestStats[0]    := lblBestStats0;   BestStats[1]    := lblBestStats1;   BestStats[2]    := lblBestStats2;

  for I := 0 to 2 do
  begin
    if (FStore <> nil) and FStore.GetBestForScenario(SCENARIO_IDS[I], Rec) then
    begin
      BestScores[I].Caption := Format('%.1f', [Rec.FinalScore]);
      BestScores[I].Font.Color := MetricToColor(Rec.FinalScore);

      BestOutcomes[I].Caption := OutcomeLabel(Rec.Outcome);
      BestOutcomes[I].Font.Color := OutcomeColor(Rec.Outcome);

      if IsID then
        BestStats[I].Caption := Format('Ibd: %.0f | Amn: %.0f | Ef: %.0f',
          [Rec.WorshipIndex, Rec.SafetyIndex, Rec.EfficiencyIndex])
      else
        BestStats[I].Caption := Format('Wor: %.0f | Saf: %.0f | Ef: %.0f',
          [Rec.WorshipIndex, Rec.SafetyIndex, Rec.EfficiencyIndex]);
    end
    else
    begin
      BestScores[I].Caption := '--';
      BestScores[I].Font.Color := CL_TEXT_MUTED;

      if IsID then
      begin
        BestOutcomes[I].Caption := 'BELUM ADA';
        BestStats[I].Caption := 'Belum ada catatan rekor';
      end
      else
      begin
        BestOutcomes[I].Caption := 'NO RECORD';
        BestStats[I].Caption := 'No completed run yet';
      end;
      BestOutcomes[I].Font.Color := CL_TEXT_MUTED;
    end;
  end;
end;

procedure TFormLogbook.RefreshBadges;
var
  Badges: TLogbookBadges;
  Unlocked: array[0..4] of Boolean;
  Borders, Cards: array[0..4] of TPanel;
  Dots: array[0..4] of TShape;
  Labels: array[0..4] of TLabel;
  AccentColors: array[0..4] of TColor;
  I: Integer;
begin
  if FStore <> nil then
    Badges := FStore.ComputeBadges
  else
    FillChar(Badges, SizeOf(Badges), 0);

  Unlocked[0] := Badges.ZeroMissedWukuf;
  Unlocked[1] := Badges.RistiGuardian;
  Unlocked[2] := Badges.HeatSurvivor;
  Unlocked[3] := Badges.CrisisMaster;
  Unlocked[4] := Badges.OptimalCommander;

  Borders[0] := pnlBadgeBorder0; Borders[1] := pnlBadgeBorder1; Borders[2] := pnlBadgeBorder2;
  Borders[3] := pnlBadgeBorder3; Borders[4] := pnlBadgeBorder4;

  Cards[0] := pnlBadge0; Cards[1] := pnlBadge1; Cards[2] := pnlBadge2;
  Cards[3] := pnlBadge3; Cards[4] := pnlBadge4;

  Dots[0] := shpBadgeDot0; Dots[1] := shpBadgeDot1; Dots[2] := shpBadgeDot2;
  Dots[3] := shpBadgeDot3; Dots[4] := shpBadgeDot4;

  Labels[0] := lblBadgeText0; Labels[1] := lblBadgeText1; Labels[2] := lblBadgeText2;
  Labels[3] := lblBadgeText3; Labels[4] := lblBadgeText4;

  AccentColors[0] := CL_PRIORITY_BLUE;
  AccentColors[1] := CL_MURUR_TEAL;
  AccentColors[2] := CL_STATUS_CRITICAL;
  AccentColors[3] := CL_STATUS_EMERGENCY;
  AccentColors[4] := CL_GOLD_VALID;

  if IsID then
  begin
    Labels[0].Caption := 'Zero Missed Wukuf';
    Labels[1].Caption := 'Penjaga Risti';
    Labels[2].Caption := 'Penakluk Panas';
    Labels[3].Caption := 'Penakluk Krisis Armada';
    Labels[4].Caption := 'Komandan Optimal';
  end
  else
  begin
    Labels[0].Caption := 'Zero Missed Wukuf';
    Labels[1].Caption := 'Risti Guardian';
    Labels[2].Caption := 'Heat Survivor';
    Labels[3].Caption := 'Fleet Crisis Master';
    Labels[4].Caption := 'Optimal Commander';
  end;

  for I := 0 to 4 do
  begin
    Labels[I].Font.Name := FFontName;
    Labels[I].ShowAccelChar := False;

    if Unlocked[I] then
    begin
      Borders[I].Color := AccentColors[I];
      Cards[I].Color := CL_CARD_BG;
      Dots[I].Brush.Color := AccentColors[I];
      Dots[I].Pen.Color := AccentColors[I];
      Labels[I].Font.Color := CL_TEXT_PRIMARY;
      Labels[I].Font.Style := [fsBold];
    end
    else
    begin
      Borders[I].Color := CL_BORDER_SUBTLE;
      Cards[I].Color := CL_PANEL_BG;
      Dots[I].Brush.Color := CL_TRACK_EMPTY;
      Dots[I].Pen.Color := CL_BORDER_SUBTLE;
      Labels[I].Font.Color := CL_TEXT_MUTED;
      Labels[I].Font.Style := [];
    end;
  end;
end;

procedure TFormLogbook.RefreshHistoryGrid;
var
  I, Row, Total: Integer;
  Rec: TLogbookRecord;
begin
  if FStore = nil then
    Total := 0
  else
    Total := FStore.Count;

  if Total = 0 then
  begin
    sgHistory.Visible := False;
    lblEmptyHint.Visible := True;
    lblEmptyHint.BringToFront;
    btnClear.Enabled := False;
    Exit;
  end;

  lblEmptyHint.Visible := False;
  sgHistory.Visible := True;
  btnClear.Enabled := True;

  sgHistory.BeginUpdate;
  try
    sgHistory.RowCount := Total + 1;
    for I := 0 to Total - 1 do
    begin
      Rec := FStore.Records[I];
      Row := I + 1;
      sgHistory.Cells[0, Row] := Rec.TimestampISO;
      sgHistory.Cells[1, Row] := ScenarioLabel(Rec.ScenarioID, True);
      sgHistory.Cells[2, Row] := OutcomeLabel(Rec.Outcome);
      sgHistory.Cells[3, Row] := Format('%.1f', [Rec.FinalScore]);
      sgHistory.Cells[4, Row] := Format('%.0f', [Rec.WorshipIndex]);
      sgHistory.Cells[5, Row] := Format('%.0f', [Rec.SafetyIndex]);
      sgHistory.Cells[6, Row] := Format('%.0f', [Rec.EfficiencyIndex]);
      sgHistory.Cells[7, Row] := IntToStr(Rec.PeakMuzdalifah);
      sgHistory.Cells[8, Row] := IntToStr(Rec.PKORemaining);
      sgHistory.Cells[9, Row] := IntToStr(Rec.WaterRemaining);
    end;
  finally
    sgHistory.EndUpdate;
  end;
end;

procedure TFormLogbook.RefreshAll;
var
  Cnt: Integer;
begin
  if FStore <> nil then
    Cnt := FStore.Count
  else
    Cnt := 0;

  if IsID then
    lblHeaderSub.Caption := Format(
      'Total sesi tercatat: %d  |  Tersimpan lokal di data/logbook.json', [Cnt])
  else
    lblHeaderSub.Caption := Format(
      'Recorded sessions: %d  |  Stored locally in data/logbook.json', [Cnt]);

  RefreshBestCards;
  RefreshBadges;
  RefreshHistoryGrid;
end;

procedure TFormLogbook.sgHistoryPrepareCanvas(sender: TObject; aCol,
  aRow: Integer; aState: TGridDrawState);
var
  TS: TTextStyle;
  Idx: Integer;
  Rec: TLogbookRecord;
begin
  TS := sgHistory.Canvas.TextStyle;
  if aCol >= 2 then
    TS.Alignment := taCenter
  else
    TS.Alignment := taLeftJustify;
  TS.Layout := tlCenter;
  sgHistory.Canvas.TextStyle := TS;

  if aRow = 0 then
  begin
    sgHistory.Canvas.Brush.Color := CL_PANEL_BG;
    sgHistory.Canvas.Font.Color := CL_TEXT_PRIMARY;
    sgHistory.Canvas.Font.Style := [fsBold];
    Exit;
  end;

  if gdSelected in aState then
    sgHistory.Canvas.Brush.Color := CL_CARD_SELECTED_BG
  else if (aRow and 1) = 0 then
    sgHistory.Canvas.Brush.Color := CL_PANEL_BG
  else
    sgHistory.Canvas.Brush.Color := CL_CARD_BG;

  sgHistory.Canvas.Font.Color := CL_TEXT_PRIMARY;
  sgHistory.Canvas.Font.Style := [];

  if FStore = nil then
    Exit;

  Idx := aRow - 1;
  if (Idx >= 0) and (Idx < FStore.Count) then
  begin
    Rec := FStore.Records[Idx];
    if aCol = 2 then
    begin
      sgHistory.Canvas.Font.Color := OutcomeColor(Rec.Outcome);
      sgHistory.Canvas.Font.Style := [fsBold];
    end
    else if aCol = 3 then
    begin
      sgHistory.Canvas.Font.Color := MetricToColor(Rec.FinalScore);
      sgHistory.Canvas.Font.Style := [fsBold];
    end;
  end;
end;

procedure TFormLogbook.btnClearClick(Sender: TObject);
var
  TitleTxt, PromptTxt: string;
begin
  if (FStore = nil) or (FStore.Count = 0) then
    Exit;

  if IsID then
  begin
    TitleTxt := 'Hapus Riwayat Operasi';
    PromptTxt := 'Hapus seluruh riwayat sesi dan rekor terbaik dari Buku Catatan Operasi?';
  end
  else
  begin
    TitleTxt := 'Clear Logbook History';
    PromptTxt := 'Delete all recorded sessions and best records from the Operations Logbook?';
  end;

  if MessageDlg(TitleTxt, PromptTxt, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    FStore.ClearAll;
    RefreshAll;
  end;
end;

procedure TFormLogbook.btnCloseClick(Sender: TObject);
begin
  ModalResult := mrOK;
end;

procedure TFormLogbook.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Shift = []) and (Key = VK_ESCAPE) then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end;
end;

end.
