unit uFormEventDialog;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  LCLType, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette,
  uSimEngine;

const
  EVENT_UI_MAX_CHOICES = 3;

type
  TFormEventDialog = class(TForm)
    lblCategory: TLabel;
    lblChoiceCost0: TLabel;
    lblChoiceCost1: TLabel;
    lblChoiceCost2: TLabel;
    lblChoiceDesc0: TLabel;
    lblChoiceDesc1: TLabel;
    lblChoiceDesc2: TLabel;
    lblChoiceKey0: TLabel;
    lblChoiceKey1: TLabel;
    lblChoiceKey2: TLabel;
    lblChoiceTitle0: TLabel;
    lblChoiceTitle1: TLabel;
    lblChoiceTitle2: TLabel;
    lblClockBadge: TLabel;
    lblDesc: TLabel;
    lblFooterNote: TLabel;
    lblTitle: TLabel;
    pnlChoice0: TPanel;
    pnlChoice1: TPanel;
    pnlChoice2: TPanel;
    pnlChoiceBorder0: TPanel;
    pnlChoiceBorder1: TPanel;
    pnlChoiceBorder2: TPanel;
    pnlChoicesHost: TPanel;
    pnlHeader: TPanel;
    pnlHeaderAccent: TPanel;
    pnlRoot: TPanel;
    shpFooterSep: TShape;
    shpHeaderSep: TShape;
    procedure ChoiceClick(Sender: TObject);
    procedure ChoiceMouseEnter(Sender: TObject);
    procedure ChoiceMouseLeave(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;
    FSelectedChoice: Integer;
    FChoiceCount: Integer;

    FBorders: array[0..EVENT_UI_MAX_CHOICES - 1] of TPanel;
    FCards: array[0..EVENT_UI_MAX_CHOICES - 1] of TPanel;
    FKeys: array[0..EVENT_UI_MAX_CHOICES - 1] of TLabel;
    FTitles: array[0..EVENT_UI_MAX_CHOICES - 1] of TLabel;
    FCosts: array[0..EVENT_UI_MAX_CHOICES - 1] of TLabel;
    FDescs: array[0..EVENT_UI_MAX_CHOICES - 1] of TLabel;
    FEnabled: array[0..EVENT_UI_MAX_CHOICES - 1] of Boolean;

    function TrSafe(const AKey, AFallback: string): string; inline;
    function PickLocText(const ATextID, ATextEN, AFallback: string): string; inline;
    function CategoryToColor(ACat: TEventCategory): TColor; inline;
    function CategoryToText(ACat: TEventCategory): string;
    function FormatChoiceCost(const AChoice: TEventChoiceDef): string;
    procedure BindSlotControls;
    procedure SetChoiceHover(AIdx: Integer; AHovered: Boolean);
    procedure SelectChoice(AIdx: Integer);
  public
    procedure SetupEvent(const AEvent: TEventDef; const AState: TSimState;
      AEngine: TSimEngine; ALocale: TLocaleManager; const AConfig: TAppConfig);
    procedure ApplyTheme;

    property SelectedChoice: Integer read FSelectedChoice;
  end;

function ShowEventDialogModal(AOwner: TComponent; const AEvent: TEventDef;
  const AState: TSimState; AEngine: TSimEngine; ALocale: TLocaleManager;
  const AConfig: TAppConfig): Integer;

implementation

{$R *.lfm}

const
  CHOICE_CARD_H   = 78;
  CHOICE_CARD_GAP = 8;

function ShowEventDialogModal(AOwner: TComponent; const AEvent: TEventDef;
  const AState: TSimState; AEngine: TSimEngine; ALocale: TLocaleManager;
  const AConfig: TAppConfig): Integer;
var
  Dlg: TFormEventDialog;
begin
  Result := -1;
  Dlg := TFormEventDialog.Create(AOwner);
  try
    Dlg.SetupEvent(AEvent, AState, AEngine, ALocale, AConfig);
    if Dlg.ShowModal = mrOk then
      Result := Dlg.SelectedChoice;
  finally
    Dlg.Free;
  end;
end;

procedure TFormEventDialog.FormCreate(Sender: TObject);
begin
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FSelectedChoice := -1;
  FChoiceCount := 0;
  KeyPreview := True;
  BindSlotControls;
end;

procedure TFormEventDialog.BindSlotControls;
var
  I: Integer;
begin
  FBorders[0] := pnlChoiceBorder0;
  FBorders[1] := pnlChoiceBorder1;
  FBorders[2] := pnlChoiceBorder2;

  FCards[0] := pnlChoice0;
  FCards[1] := pnlChoice1;
  FCards[2] := pnlChoice2;

  FKeys[0] := lblChoiceKey0;
  FKeys[1] := lblChoiceKey1;
  FKeys[2] := lblChoiceKey2;

  FTitles[0] := lblChoiceTitle0;
  FTitles[1] := lblChoiceTitle1;
  FTitles[2] := lblChoiceTitle2;

  FCosts[0] := lblChoiceCost0;
  FCosts[1] := lblChoiceCost1;
  FCosts[2] := lblChoiceCost2;

  FDescs[0] := lblChoiceDesc0;
  FDescs[1] := lblChoiceDesc1;
  FDescs[2] := lblChoiceDesc2;

  for I := 0 to EVENT_UI_MAX_CHOICES - 1 do
  begin
    FEnabled[I] := False;
    FBorders[I].Tag := I;
    FCards[I].Tag := I;
    FKeys[I].Tag := I;
    FTitles[I].Tag := I;
    FCosts[I].Tag := I;
    FDescs[I].Tag := I;
  end;
end;

function TFormEventDialog.TrSafe(const AKey, AFallback: string): string;
begin
  if (FLocale <> nil) and (AKey <> '') and FLocale.HasKey(AKey) then
    Result := FLocale.Tr(AKey)
  else if AFallback <> '' then
    Result := AFallback
  else
    Result := AKey;
end;

function TFormEventDialog.PickLocText(const ATextID, ATextEN,
  AFallback: string): string;
begin
  if (FLocale <> nil) and (not FLocale.IsIndonesian) then
  begin
    if ATextEN <> '' then
      Result := ATextEN
    else if ATextID <> '' then
      Result := ATextID
    else
      Result := AFallback;
  end
  else
  begin
    if ATextID <> '' then
      Result := ATextID
    else if ATextEN <> '' then
      Result := ATextEN
    else
      Result := AFallback;
  end;
end;

function TFormEventDialog.CategoryToColor(ACat: TEventCategory): TColor;
begin
  case ACat of
    ecTraffic: Result := CL_STATUS_CRITICAL;
    ecWeather: Result := CL_STATUS_CAUTION;
    ecFleet:   Result := CL_STATUS_CRITICAL;
    ecHuman:   Result := CL_STATUS_EMERGENCY;
  else
    Result := CL_STATUS_CRITICAL;
  end;
end;

function TFormEventDialog.CategoryToText(ACat: TEventCategory): string;
begin
  case ACat of
    ecTraffic: Result := TrSafe('event.cat_traffic', 'LALU LINTAS & KORIDOR');
    ecWeather: Result := TrSafe('event.cat_weather', 'CUACA & LINGKUNGAN');
    ecFleet:   Result := TrSafe('event.cat_fleet', 'ARMADA TARADDUDI');
    ecHuman:   Result := TrSafe('event.cat_human', 'DINAMIKA & MEDIS JEMAAH');
  else
    Result := TrSafe('event.cat_general', 'GANGGUAN OPERASIONAL');
  end;
end;

function TFormEventDialog.FormatChoiceCost(const AChoice: TEventChoiceDef): string;
var
  Parts: string;
begin
  Parts := '';
  if AChoice.CostPKO > 0 then
    Parts := Format('-%d PKO', [AChoice.CostPKO]);

  if AChoice.CostWater > 0 then
  begin
    if Parts <> '' then
      Parts := Parts + ' | ';
    Parts := Parts + Format('-%d %s', [AChoice.CostWater, TrSafe('topbar.water', 'Air')]);
  end;

  if AChoice.RequiresMarshal then
  begin
    if Parts <> '' then
      Parts := Parts + ' | ';
    Parts := Parts + TrSafe('event.req_marshal', '1 Pengarah Alur');
  end;

  if Parts = '' then
    Result := TrSafe('event.cost_free', 'Tanpa Biaya Sumber Daya')
  else
    Result := Parts;
end;

procedure TFormEventDialog.ApplyTheme;
var
  I: Integer;
begin
  Color := CL_PANEL_BG;
  pnlRoot.Color := CL_PANEL_BG;
  pnlHeader.Color := CL_CARD_BG;
  pnlChoicesHost.Color := CL_PANEL_BG;

  shpHeaderSep.Brush.Color := CL_BORDER_SUBTLE;
  shpHeaderSep.Pen.Color := CL_BORDER_SUBTLE;
  shpFooterSep.Brush.Color := CL_BORDER_SUBTLE;
  shpFooterSep.Pen.Color := CL_BORDER_SUBTLE;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblCategory.Font.Name := FFontName;
  lblTitle.Font.Name := FFontName;
  lblTitle.Font.Color := CL_TEXT_PRIMARY;

  lblClockBadge.Font.Name := FFontMono;
  lblClockBadge.Font.Color := CL_TEXT_SECONDARY;

  lblDesc.Font.Name := FFontName;
  lblDesc.Font.Color := CL_TEXT_SECONDARY;

  lblFooterNote.Font.Name := FFontName;
  lblFooterNote.Font.Color := CL_TEXT_MUTED;

  for I := 0 to EVENT_UI_MAX_CHOICES - 1 do
  begin
    FKeys[I].Font.Name := FFontMono;
    FTitles[I].Font.Name := FFontName;
    FCosts[I].Font.Name := FFontMono;
    FDescs[I].Font.Name := FFontName;
  end;
end;

procedure TFormEventDialog.SetChoiceHover(AIdx: Integer; AHovered: Boolean);
begin
  if (AIdx < 0) or (AIdx >= EVENT_UI_MAX_CHOICES) then
    Exit;
  if not FEnabled[AIdx] then
    Exit;

  if AHovered then
  begin
    FBorders[AIdx].Color := CL_BORDER_FOCUS;
    FCards[AIdx].Color := CL_CARD_SELECTED_BG;
  end
  else
  begin
    FBorders[AIdx].Color := CL_BORDER_SUBTLE;
    FCards[AIdx].Color := CL_CARD_BG;
  end;
end;

procedure TFormEventDialog.SelectChoice(AIdx: Integer);
begin
  if (AIdx < 0) or (AIdx >= FChoiceCount) then
    Exit;
  if not FEnabled[AIdx] then
    Exit;

  FSelectedChoice := AIdx;
  ModalResult := mrOk;
end;

procedure TFormEventDialog.SetupEvent(const AEvent: TEventDef;
  const AState: TSimState; AEngine: TSimEngine; ALocale: TLocaleManager;
  const AConfig: TAppConfig);
var
  I, H, M, CurTop: Integer;
  CatCol: TColor;
  CanUse: Boolean;
  ErrKey, CostTxt, DescTxt: string;
  Choice: TEventChoiceDef;
begin
  FLocale := ALocale;
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono;

  FSelectedChoice := -1;
  FChoiceCount := Min(EVENT_UI_MAX_CHOICES, Max(0, AEvent.ChoiceCount));

  ApplyTheme;

  Caption := TrSafe('event.dialog_title', 'Laporan Gangguan Lapangan');

  CatCol := CategoryToColor(AEvent.Category);
  pnlHeaderAccent.Color := CatCol;
  lblCategory.Caption := CategoryToText(AEvent.Category);
  lblCategory.Font.Color := CatCol;

  H := AState.MinuteOfDay div MINUTES_PER_HOUR;
  M := AState.MinuteOfDay mod MINUTES_PER_HOUR;
  lblClockBadge.Caption := Format('%d %s %s', [
    AState.CurrentDay,
    TrSafe('topbar.dhulhijjah', 'Zulhijjah'),
    FormatGameClock(H, M)
  ]);

  lblTitle.Caption := PickLocText(AEvent.TitleID, AEvent.TitleEN, AEvent.ID);
  lblDesc.Caption := PickLocText(AEvent.DescID, AEvent.DescEN, '');

  CurTop := 0;
  for I := 0 to EVENT_UI_MAX_CHOICES - 1 do
  begin
    if I < FChoiceCount then
    begin
      Choice := AEvent.Choices[I];
      ErrKey := '';
      if AEngine <> nil then
        CanUse := AEngine.CanResolveEventChoice(I, ErrKey)
      else
        CanUse := (AState.PKOStock >= Choice.CostPKO) and
                  (AState.HydrationStock >= Choice.CostWater);

      FEnabled[I] := CanUse;
      FBorders[I].Visible := True;
      FBorders[I].Top := CurTop;
      FBorders[I].Height := CHOICE_CARD_H;
      CurTop := CurTop + CHOICE_CARD_H + CHOICE_CARD_GAP;

      FKeys[I].Caption := Format('[%d]', [I + 1]);
      FTitles[I].Caption := PickLocText(Choice.LabelID, Choice.LabelEN,
        Format('Opsi %d', [I + 1]));

      CostTxt := FormatChoiceCost(Choice);
      DescTxt := PickLocText(Choice.TradeoffID, Choice.TradeoffEN, '');

      if CanUse then
      begin
        FBorders[I].Color := CL_BORDER_SUBTLE;
        FCards[I].Color := CL_CARD_BG;
        FCards[I].Cursor := crHandPoint;
        FKeys[I].Cursor := crHandPoint;
        FTitles[I].Cursor := crHandPoint;
        FCosts[I].Cursor := crHandPoint;
        FDescs[I].Cursor := crHandPoint;

        FKeys[I].Font.Color := CL_BORDER_FOCUS;
        FTitles[I].Font.Color := CL_TEXT_PRIMARY;
        if (Choice.CostPKO > 0) or (Choice.CostWater > 0) or Choice.RequiresMarshal then
          FCosts[I].Font.Color := CL_STATUS_CRITICAL
        else
          FCosts[I].Font.Color := CL_STATUS_SAFE;
        FCosts[I].Caption := CostTxt;
        FDescs[I].Font.Color := CL_TEXT_SECONDARY;
        FDescs[I].Caption := DescTxt;
      end
      else
      begin
        FBorders[I].Color := CL_BORDER_SUBTLE;
        FCards[I].Color := CL_BTN_BG;
        FCards[I].Cursor := crNo;
        FKeys[I].Cursor := crNo;
        FTitles[I].Cursor := crNo;
        FCosts[I].Cursor := crNo;
        FDescs[I].Cursor := crNo;

        FKeys[I].Font.Color := CL_TEXT_MUTED;
        FTitles[I].Font.Color := CL_TEXT_MUTED;
        FCosts[I].Font.Color := CL_STATUS_EMERGENCY;
        FCosts[I].Caption := TrSafe(ErrKey, TrSafe('event.unavailable', 'Tidak Tersedia'));
        FDescs[I].Font.Color := CL_TEXT_MUTED;
        FDescs[I].Caption := DescTxt;
      end;
    end
    else
    begin
      FEnabled[I] := False;
      FBorders[I].Visible := False;
    end;
  end;

  lblFooterNote.Caption := TrSafe('event.footer_note',
    'Simulasi dijeda sementara. Klik salah satu tindakan atau tekan tombol 1 - 3.');
end;

procedure TFormEventDialog.ChoiceClick(Sender: TObject);
begin
  if Sender is TControl then
    SelectChoice(TControl(Sender).Tag);
end;

procedure TFormEventDialog.ChoiceMouseEnter(Sender: TObject);
begin
  if Sender is TControl then
    SetChoiceHover(TControl(Sender).Tag, True);
end;

procedure TFormEventDialog.ChoiceMouseLeave(Sender: TObject);
begin
  if Sender is TControl then
    SetChoiceHover(TControl(Sender).Tag, False);
end;

procedure TFormEventDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Shift <> [] then
    Exit;

  case Key of
    VK_1, VK_NUMPAD1:
      begin
        SelectChoice(0);
        Key := 0;
      end;
    VK_2, VK_NUMPAD2:
      begin
        SelectChoice(1);
        Key := 0;
      end;
    VK_3, VK_NUMPAD3:
      begin
        SelectChoice(2);
        Key := 0;
      end;
  end;
end;

procedure TFormEventDialog.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  // Operator wajib memilih respon sebelum melanjutkan simulasi
  CanClose := (FSelectedChoice >= 0) or (FChoiceCount = 0);
end;

end.
