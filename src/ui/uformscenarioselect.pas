unit uFormScenarioSelect;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  Buttons, LCLType, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

type
  TScenarioPreset = (spStandard, spExtremeHeat, spFleetCrisis);

  TFormScenarioSelect = class(TForm)
    btnCancel: TButton;
    btnStart: TButton;
    lblBadge0: TLabel;
    lblBadge1: TLabel;
    lblBadge2: TLabel;
    lblDesc0: TLabel;
    lblDesc1: TLabel;
    lblDesc2: TLabel;
    lblHeaderSub: TLabel;
    lblHeaderTitle: TLabel;
    lblName0: TLabel;
    lblName1: TLabel;
    lblName2: TLabel;
    pnlAccent0: TPanel;
    pnlAccent1: TPanel;
    pnlAccent2: TPanel;
    pnlBorder0: TPanel;
    pnlBorder1: TPanel;
    pnlBorder2: TPanel;
    pnlCard0: TPanel;
    pnlCard1: TPanel;
    pnlCard2: TPanel;
    pnlFooter: TPanel;
    pnlHeader: TPanel;
    shpFooterTop: TShape;
    shpHeaderBot: TShape;
    procedure btnCancelClick(Sender: TObject);
    procedure btnStartClick(Sender: TObject);
    procedure CardClick(Sender: TObject);
    procedure CardDblClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;
    FSelected: TScenarioPreset;

    function IsID: Boolean; inline;
    procedure ApplyTheme;
    procedure RefreshLocale;
    procedure UpdateSelectionVisuals;
    procedure SelectPreset(APreset: TScenarioPreset);
  public
    procedure Initialize(ACurrentPreset: TScenarioPreset;
      ALocale: TLocaleManager; const AConfig: TAppConfig);
    property SelectedPreset: TScenarioPreset read FSelected;
  end;

function ShowScenarioSelectModal(AOwner: TComponent;
  ACurrentPreset: TScenarioPreset; ALocale: TLocaleManager;
  const AConfig: TAppConfig; out ASelectedPreset: TScenarioPreset): Boolean;

function ScenarioPresetToName(APreset: TScenarioPreset;
  AIsID: Boolean = True): string;

implementation

{$R *.lfm}

function ScenarioPresetToName(APreset: TScenarioPreset;
  AIsID: Boolean): string;
begin
  if AIsID then
  begin
    case APreset of
      spStandard:    Result := 'Operasi Standar Armuzna';
      spExtremeHeat: Result := 'Cuaca Ekstrem (Gelombang Panas)';
      spFleetCrisis: Result := 'Krisis Armada & Kepadatan';
    else
      Result := 'Operasi Standar Armuzna';
    end;
  end
  else
  begin
    case APreset of
      spStandard:    Result := 'Standard Armuzna Operations';
      spExtremeHeat: Result := 'Extreme Heatwave';
      spFleetCrisis: Result := 'Fleet & Congestion Crisis';
    else
      Result := 'Standard Armuzna Operations';
    end;
  end;
end;

function ShowScenarioSelectModal(AOwner: TComponent;
  ACurrentPreset: TScenarioPreset; ALocale: TLocaleManager;
  const AConfig: TAppConfig; out ASelectedPreset: TScenarioPreset): Boolean;
var
  Dlg: TFormScenarioSelect;
begin
  Result := False;
  ASelectedPreset := ACurrentPreset;

  Dlg := TFormScenarioSelect.Create(AOwner);
  try
    Dlg.Initialize(ACurrentPreset, ALocale, AConfig);
    if Dlg.ShowModal = mrOK then
    begin
      ASelectedPreset := Dlg.SelectedPreset;
      Result := True;
    end;
  finally
    Dlg.Free;
  end;
end;

function TFormScenarioSelect.IsID: Boolean;
begin
  Result := (FLocale = nil) or FLocale.IsIndonesian;
end;

procedure TFormScenarioSelect.Initialize(ACurrentPreset: TScenarioPreset;
  ALocale: TLocaleManager; const AConfig: TAppConfig);
begin
  FLocale := ALocale;
  FSelected := ACurrentPreset;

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
  UpdateSelectionVisuals;
end;

procedure TFormScenarioSelect.ApplyTheme;
begin
  Color := CL_PANEL_BG;
  pnlHeader.Color := CL_CARD_BG;
  pnlFooter.Color := CL_PANEL_BG;

  shpHeaderBot.Brush.Color := CL_BORDER_SUBTLE;
  shpHeaderBot.Pen.Color := CL_BORDER_SUBTLE;
  shpFooterTop.Brush.Color := CL_BORDER_SUBTLE;
  shpFooterTop.Pen.Color := CL_BORDER_SUBTLE;

  pnlAccent0.Color := CL_STATUS_SAFE;
  pnlAccent1.Color := CL_STATUS_CRITICAL;
  pnlAccent2.Color := CL_STATUS_EMERGENCY;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblHeaderTitle.Font.Name := FFontName;
  lblHeaderTitle.Font.Color := CL_TEXT_PRIMARY;
  lblHeaderSub.Font.Name := FFontName;
  lblHeaderSub.Font.Color := CL_TEXT_SECONDARY;

  lblName0.Font.Name := FFontName;
  lblName1.Font.Name := FFontName;
  lblName2.Font.Name := FFontName;
  lblName0.Font.Color := CL_TEXT_PRIMARY;
  lblName1.Font.Color := CL_TEXT_PRIMARY;
  lblName2.Font.Color := CL_TEXT_PRIMARY;

  lblBadge0.Font.Name := FFontMono;
  lblBadge1.Font.Name := FFontMono;
  lblBadge2.Font.Name := FFontMono;
  lblBadge0.Font.Color := CL_STATUS_SAFE;
  lblBadge1.Font.Color := CL_STATUS_CRITICAL;
  lblBadge2.Font.Color := CL_STATUS_EMERGENCY;

  lblDesc0.Font.Name := FFontName;
  lblDesc1.Font.Name := FFontName;
  lblDesc2.Font.Name := FFontName;
  lblDesc0.Font.Color := CL_TEXT_SECONDARY;
  lblDesc1.Font.Color := CL_TEXT_SECONDARY;
  lblDesc2.Font.Color := CL_TEXT_SECONDARY;
end;

procedure TFormScenarioSelect.RefreshLocale;
begin
  if IsID then
  begin
    Caption := 'Pilih Skenario Operasi Armuzna';
    lblHeaderTitle.Caption := 'PEMILIH SKENARIO OPERASI';
    lblHeaderSub.Caption := 'Pilih tingkat tantangan lapangan. Memulai skenario baru akan mereset sesi saat ini.';

    lblName0.Caption := '1. Operasi Standar Armuzna';
    lblBadge0.Caption := 'NORMAL';
    lblDesc0.Caption := 'Kondisi cuaca, armada bus, stok air, dan PKO seimbang. Cocok untuk latihan alur standar Arafah - Muzdalifah - Mina.';

    lblName1.Caption := '2. Cuaca Ekstrem (Gelombang Panas)';
    lblBadge1.Caption := 'SULIT';
    lblDesc1.Caption := 'Suhu gurun melonjak lebih terik dengan stok Air awal lebih ketat. Stamina jemaah cepat turun; utamakan Hidrasi & Tim Medis.';

    lblName2.Caption := '3. Krisis Armada & Kepadatan';
    lblBadge2.Caption := 'EKSTREM';
    lblDesc2.Caption := 'Tekanan antrean lebih tinggi dengan kapasitas kenyamanan ketat & PKO terbatas. Wajib optimalkan Murur Risti & realokasi bus.';

    btnCancel.Caption := 'Batal';
    btnStart.Caption := 'Mulai Skenario';
  end
  else
  begin
    Caption := 'Select Armuzna Operation Scenario';
    lblHeaderTitle.Caption := 'SCENARIO SELECTOR';
    lblHeaderSub.Caption := 'Choose field difficulty. Starting a scenario will reset the current session.';

    lblName0.Caption := '1. Standard Armuzna Operations';
    lblBadge0.Caption := 'NORMAL';
    lblDesc0.Caption := 'Balanced weather, bus fleet, water supply, and PKO reserves. Ideal for standard Arafah - Muzdalifah - Mina operations.';

    lblName1.Caption := '2. Extreme Heatwave';
    lblBadge1.Caption := 'HARD';
    lblDesc1.Caption := 'Harsher desert heat with tighter initial Water reserves. Pilgrim stamina drains faster; prioritize Hydration & Medical Teams.';

    lblName2.Caption := '3. Fleet & Congestion Crisis';
    lblBadge2.Caption := 'EXTREME';
    lblDesc2.Caption := 'Heavier queue pressure with tighter comfort capacity & limited PKO. Master Murur Risti & active bus reallocation.';

    btnCancel.Caption := 'Cancel';
    btnStart.Caption := 'Start Scenario';
  end;
end;

procedure TFormScenarioSelect.UpdateSelectionVisuals;
var
  Borders: array[TScenarioPreset] of TPanel;
  Cards: array[TScenarioPreset] of TPanel;
  P: TScenarioPreset;
begin
  Borders[spStandard]    := pnlBorder0;
  Borders[spExtremeHeat] := pnlBorder1;
  Borders[spFleetCrisis] := pnlBorder2;

  Cards[spStandard]    := pnlCard0;
  Cards[spExtremeHeat] := pnlCard1;
  Cards[spFleetCrisis] := pnlCard2;

  for P := Low(TScenarioPreset) to High(TScenarioPreset) do
  begin
    if P = FSelected then
    begin
      Borders[P].Color := CL_BORDER_FOCUS;
      Borders[P].BorderWidth := 2;
      Cards[P].Color := CL_CARD_SELECTED_BG;
    end
    else
    begin
      Borders[P].Color := CL_BORDER_SUBTLE;
      Borders[P].BorderWidth := 1;
      Cards[P].Color := CL_CARD_BG;
    end;
  end;
end;

procedure TFormScenarioSelect.SelectPreset(APreset: TScenarioPreset);
begin
  if FSelected <> APreset then
  begin
    FSelected := APreset;
    UpdateSelectionVisuals;
  end;
end;

procedure TFormScenarioSelect.CardClick(Sender: TObject);
var
  TagVal: PtrInt;
begin
  if Sender is TComponent then
  begin
    TagVal := TComponent(Sender).Tag;
    if (TagVal >= Ord(Low(TScenarioPreset))) and
       (TagVal <= Ord(High(TScenarioPreset))) then
      SelectPreset(TScenarioPreset(TagVal));
  end;
end;

procedure TFormScenarioSelect.CardDblClick(Sender: TObject);
begin
  CardClick(Sender);
  ModalResult := mrOK;
end;

procedure TFormScenarioSelect.btnStartClick(Sender: TObject);
begin
  ModalResult := mrOK;
end;

procedure TFormScenarioSelect.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TFormScenarioSelect.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Shift <> [] then
    Exit;

  case Key of
    VK_1:
      begin
        SelectPreset(spStandard);
        Key := 0;
      end;
    VK_2:
      begin
        SelectPreset(spExtremeHeat);
        Key := 0;
      end;
    VK_3:
      begin
        SelectPreset(spFleetCrisis);
        Key := 0;
      end;
    VK_RETURN:
      begin
        ModalResult := mrOK;
        Key := 0;
      end;
    VK_ESCAPE:
      begin
        ModalResult := mrCancel;
        Key := 0;
      end;
  end;
end;

end.
