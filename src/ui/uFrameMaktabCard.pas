unit uFrameMaktabCard;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  Buttons, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

type
  TOnMaktabCardEvent = procedure(Sender: TObject; AMaktab: TMaktabID) of object;

  TFrameMaktabCard = class(TFrame)
    btnHighlightRisti: TSpeedButton;
    lblBusCount: TLabel;
    lblGroupProgress: TLabel;
    lblMaktabName: TLabel;
    lblStaminaTitle: TLabel;
    lblStaminaVal: TLabel;
    pnlAccent: TPanel;
    pnlBorder: TPanel;
    pnlCard: TPanel;
    shpStaminaBg: TShape;
    shpStaminaFill: TShape;
    procedure btnHighlightRistiClick(Sender: TObject);
    procedure CardClick(Sender: TObject);
  private
    FMaktabID: TMaktabID;
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;

    // Cache nilai terakhir agar tidak memicu repaint LCL berlebihan
    FFirstSync: Boolean;
    FLastBusCount: Integer;
    FLastMovedGroups: Integer;
    FLastTotalGroups: Integer;
    FLastStamina: Integer;
    FLastHighlightRisti: Boolean;
    FLastSelected: Boolean;

    FOnSelectMaktab: TOnMaktabCardEvent;
    FOnToggleHighlightRisti: TOnMaktabCardEvent;

    function TrSafe(const AKey, AFallback: string): string; inline;
    function GetMaktabNameKey: string; inline;
    function GetMaktabFallbackName: string; inline;
    procedure UpdateSelectionVisual(ASelected: Boolean);
    procedure UpdateStaminaVisual(AStaminaPct: Integer);
  public
    constructor Create(AOwner: TComponent); override;

    procedure Initialize(AMaktab: TMaktabID; ALocale: TLocaleManager;
      const AConfig: TAppConfig);
    procedure ApplyTheme;
    procedure RefreshLocale;
    procedure UpdateFromState(const AState: TSimState; AForce: Boolean = False);

    property MaktabID: TMaktabID read FMaktabID;
    property OnSelectMaktab: TOnMaktabCardEvent read FOnSelectMaktab write FOnSelectMaktab;
    property OnToggleHighlightRisti: TOnMaktabCardEvent read FOnToggleHighlightRisti write FOnToggleHighlightRisti;
  end;

implementation

{$R *.lfm}

constructor TFrameMaktabCard.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMaktabID := mkA;
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FFirstSync := True;
  FLastBusCount := -1;
  FLastMovedGroups := -1;
  FLastTotalGroups := -1;
  FLastStamina := -1;
  FLastHighlightRisti := False;
  FLastSelected := False;
end;

function TFrameMaktabCard.TrSafe(const AKey, AFallback: string): string;
begin
  if (FLocale <> nil) and FLocale.HasKey(AKey) then
    Result := FLocale.Tr(AKey)
  else
    Result := AFallback;
end;

function TFrameMaktabCard.GetMaktabNameKey: string;
const
  KEYS: array[TMaktabID] of string = (
    'sidebar.maktab_a',
    'sidebar.maktab_b',
    'sidebar.maktab_c'
  );
begin
  Result := KEYS[FMaktabID];
end;

function TFrameMaktabCard.GetMaktabFallbackName: string;
const
  NAMES: array[TMaktabID] of string = (
    'Maktab A',
    'Maktab B',
    'Maktab C'
  );
begin
  Result := NAMES[FMaktabID];
end;

procedure TFrameMaktabCard.Initialize(AMaktab: TMaktabID;
  ALocale: TLocaleManager; const AConfig: TAppConfig);
begin
  FMaktabID := AMaktab;
  FLocale := ALocale;
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono;

  ApplyTheme;
  RefreshLocale;
end;

procedure TFrameMaktabCard.ApplyTheme;
begin
  Color := CL_PANEL_BG;
  pnlBorder.Color := CL_BORDER_SUBTLE;
  pnlCard.Color := CL_CARD_BG;
  pnlAccent.Color := MaktabToColor(FMaktabID);

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblMaktabName.Font.Name := FFontName;
  lblMaktabName.Font.Color := CL_TEXT_PRIMARY;

  lblBusCount.Font.Name := FFontName;
  lblBusCount.Font.Color := CL_TEXT_SECONDARY;

  lblGroupProgress.Font.Name := FFontMono;
  lblGroupProgress.Font.Color := CL_TEXT_SECONDARY;

  lblStaminaTitle.Font.Name := FFontName;
  lblStaminaTitle.Font.Color := CL_TEXT_SECONDARY;

  lblStaminaVal.Font.Name := FFontMono;
  lblStaminaVal.Font.Color := CL_TEXT_PRIMARY;

  shpStaminaBg.Brush.Color := CL_TRACK_EMPTY;
  shpStaminaBg.Pen.Style := psClear;
  shpStaminaFill.Pen.Style := psClear;

  btnHighlightRisti.Font.Name := FFontName;
  btnHighlightRisti.Font.Color := CL_TEXT_PRIMARY;
end;

procedure TFrameMaktabCard.RefreshLocale;
begin
  lblMaktabName.Caption := TrSafe(GetMaktabNameKey, GetMaktabFallbackName);
  lblStaminaTitle.Caption := TrSafe('sidebar.stamina', 'Stamina');
  btnHighlightRisti.Caption := TrSafe('sidebar.highlight_risti', 'Sorot Risti');
  FFirstSync := True;
end;

procedure TFrameMaktabCard.UpdateSelectionVisual(ASelected: Boolean);
begin
  if ASelected then
  begin
    pnlBorder.Color := CL_BORDER_FOCUS;
    pnlCard.Color := CL_CARD_SELECTED_BG;
  end
  else
  begin
    pnlBorder.Color := CL_BORDER_SUBTLE;
    pnlCard.Color := CL_CARD_BG;
  end;
end;

procedure TFrameMaktabCard.UpdateStaminaVisual(AStaminaPct: Integer);
var
  Clamped, NewW: Integer;
  BarCol: TColor;
begin
  Clamped := EnsureRange(AStaminaPct, 0, 100);
  lblStaminaVal.Caption := IntToStr(Clamped) + '%';

  BarCol := StaminaToColor(Clamped);
  shpStaminaFill.Brush.Color := BarCol;
  shpStaminaFill.Pen.Color := BarCol;

  if Clamped < 45 then
    lblStaminaVal.Font.Color := CL_STATUS_EMERGENCY
  else if Clamped < 60 then
    lblStaminaVal.Font.Color := CL_STATUS_CRITICAL
  else
    lblStaminaVal.Font.Color := CL_TEXT_PRIMARY;

  NewW := Round((shpStaminaBg.Width * Clamped) / 100.0);
  if (Clamped > 0) and (NewW < 2) then
    NewW := 2;
  shpStaminaFill.Width := NewW;
end;

procedure TFrameMaktabCard.UpdateFromState(const AState: TSimState;
  AForce: Boolean);
var
  Mk: TMaktabRuntime;
  StamI: Integer;
  IsSelected: Boolean;
begin
  if AForce then
    FFirstSync := True;

  Mk := AState.Maktabs[FMaktabID];

  if FFirstSync or (Mk.ActiveBusCount <> FLastBusCount) then
  begin
    FLastBusCount := Mk.ActiveBusCount;
    lblBusCount.Caption := Format('%s: %d', [
      TrSafe('sidebar.bus', 'Bus'),
      Mk.ActiveBusCount
    ]);
  end;

  if FFirstSync or (Mk.MovedGroups <> FLastMovedGroups) or
     (Mk.TotalGroups <> FLastTotalGroups) then
  begin
    FLastMovedGroups := Mk.MovedGroups;
    FLastTotalGroups := Mk.TotalGroups;
    lblGroupProgress.Caption := Format('%d/%d', [Mk.MovedGroups, Mk.TotalGroups]);
  end;

  StamI := Round(Mk.AvgStamina);
  if FFirstSync or (StamI <> FLastStamina) then
  begin
    FLastStamina := StamI;
    UpdateStaminaVisual(StamI);
  end;

  if FFirstSync or (Mk.HighlightRisti <> FLastHighlightRisti) then
  begin
    FLastHighlightRisti := Mk.HighlightRisti;
    btnHighlightRisti.Down := Mk.HighlightRisti;
  end;

  IsSelected := (AState.SelectionKind = skMaktab) and
                (AState.SelectedMaktab = FMaktabID);
  if FFirstSync or (IsSelected <> FLastSelected) then
  begin
    FLastSelected := IsSelected;
    UpdateSelectionVisual(IsSelected);
  end;

  FFirstSync := False;
end;

procedure TFrameMaktabCard.CardClick(Sender: TObject);
begin
  if Assigned(FOnSelectMaktab) then
    FOnSelectMaktab(Self, FMaktabID);
end;

procedure TFrameMaktabCard.btnHighlightRistiClick(Sender: TObject);
begin
  if Assigned(FOnToggleHighlightRisti) then
    FOnToggleHighlightRisti(Self, FMaktabID);
end;

end.

