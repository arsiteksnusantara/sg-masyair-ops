unit uFrameNotifyStack;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  uMasyairConst, uMasyairTypes, uThemePalette;

const
  NOTIFY_UI_SLOTS = 3;

type
  TOnNotifyCardClick = procedure(Sender: TObject;
    const ACard: TNotifyCard) of object;

  TFrameNotifyStack = class(TFrame)
    lblText0: TLabel;
    lblText1: TLabel;
    lblText2: TLabel;
    pnlAccent0: TPanel;
    pnlAccent1: TPanel;
    pnlAccent2: TPanel;
    pnlCard0: TPanel;
    pnlCard1: TPanel;
    pnlCard2: TPanel;
    pnlCardBorder0: TPanel;
    pnlCardBorder1: TPanel;
    pnlCardBorder2: TPanel;
    procedure CardClick(Sender: TObject);
  private
    FFontName: string;
    FFirstSync: Boolean;
    FBorders: array[0..NOTIFY_UI_SLOTS - 1] of TPanel;
    FCards: array[0..NOTIFY_UI_SLOTS - 1] of TPanel;
    FAccents: array[0..NOTIFY_UI_SLOTS - 1] of TPanel;
    FLabels: array[0..NOTIFY_UI_SLOTS - 1] of TLabel;
    FLastCards: array[0..NOTIFY_UI_SLOTS - 1] of TNotifyCard;
    FOnNotifyClick: TOnNotifyCardClick;

    procedure BindSlotControls;
    procedure RepositionVisibleCards;
  public
    constructor Create(AOwner: TComponent); override;

    procedure Initialize(const AConfig: TAppConfig);
    procedure ApplyTheme;
    procedure UpdateFromState(const AState: TSimState; AForce: Boolean = False);

    property OnNotifyClick: TOnNotifyCardClick read FOnNotifyClick write FOnNotifyClick;
  end;

implementation

{$R *.lfm}

const
  CARD_HEIGHT_PX = 36;
  CARD_GAP_PX    = 6;

constructor TFrameNotifyStack.Create(AOwner: TComponent);
var
  I: Integer;
begin
  inherited Create(AOwner);
  FFontName := 'Segoe UI';
  FFirstSync := True;
  for I := 0 to NOTIFY_UI_SLOTS - 1 do
    FillChar(FLastCards[I], SizeOf(TNotifyCard), 0);
  BindSlotControls;
end;

procedure TFrameNotifyStack.BindSlotControls;
var
  I: Integer;
begin
  FBorders[0] := pnlCardBorder0;
  FBorders[1] := pnlCardBorder1;
  FBorders[2] := pnlCardBorder2;

  FCards[0] := pnlCard0;
  FCards[1] := pnlCard1;
  FCards[2] := pnlCard2;

  FAccents[0] := pnlAccent0;
  FAccents[1] := pnlAccent1;
  FAccents[2] := pnlAccent2;

  FLabels[0] := lblText0;
  FLabels[1] := lblText1;
  FLabels[2] := lblText2;

  for I := 0 to NOTIFY_UI_SLOTS - 1 do
  begin
    if FBorders[I] <> nil then FBorders[I].Tag := I;
    if FCards[I] <> nil then FCards[I].Tag := I;
    if FAccents[I] <> nil then FAccents[I].Tag := I;
    if FLabels[I] <> nil then FLabels[I].Tag := I;
  end;
end;

procedure TFrameNotifyStack.Initialize(const AConfig: TAppConfig);
begin
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  BindSlotControls;
  ApplyTheme;
  FFirstSync := True;
end;

procedure TFrameNotifyStack.ApplyTheme;
var
  I: Integer;
begin
  Color := CL_MAP_BG;
  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  for I := 0 to NOTIFY_UI_SLOTS - 1 do
  begin
    if FBorders[I] <> nil then
      FBorders[I].Color := CL_BORDER_SUBTLE;
    if FCards[I] <> nil then
      FCards[I].Color := CL_CARD_BG;
    if FLabels[I] <> nil then
    begin
      FLabels[I].Font.Name := FFontName;
      FLabels[I].Font.Color := CL_TEXT_PRIMARY;
    end;
  end;
end;

procedure TFrameNotifyStack.RepositionVisibleCards;
var
  I, CurTop, VisCount: Integer;
begin
  CurTop := 0;
  VisCount := 0;

  for I := 0 to NOTIFY_UI_SLOTS - 1 do
  begin
    if (FBorders[I] <> nil) and FBorders[I].Visible then
    begin
      FBorders[I].Top := CurTop;
      FBorders[I].Height := CARD_HEIGHT_PX;
      CurTop := CurTop + CARD_HEIGHT_PX + CARD_GAP_PX;
      Inc(VisCount);
    end;
  end;

  if VisCount = 0 then
    Visible := False
  else
  begin
    Height := CurTop - CARD_GAP_PX;
    Visible := True;
  end;
end;

procedure TFrameNotifyStack.UpdateFromState(const AState: TSimState;
  AForce: Boolean);
var
  I, Lim: Integer;
  Card: TNotifyCard;
  AChanged, LayoutDirty: Boolean;
begin
  if AForce then
    FFirstSync := True;

  Lim := Min(NOTIFY_UI_SLOTS, MAX_NOTIFY_CARDS);
  LayoutDirty := False;

  for I := 0 to Lim - 1 do
  begin
    Card := AState.NotifyCards[I];
    AChanged := FFirstSync or
               (Card.Active <> FLastCards[I].Active) or
               (Card.Severity <> FLastCards[I].Severity) or
               (Card.DisplayText <> FLastCards[I].DisplayText) or
               (Card.ID <> FLastCards[I].ID);

    if AChanged then
    begin
      if (FBorders[I] <> nil) and (FBorders[I].Visible <> Card.Active) then
      begin
        FBorders[I].Visible := Card.Active;
        LayoutDirty := True;
      end;

      if Card.Active then
      begin
        if FAccents[I] <> nil then
          FAccents[I].Color := StatusToColor(Card.Severity);
        if FLabels[I] <> nil then
          FLabels[I].Caption := Card.DisplayText;
      end;

      FLastCards[I] := Card;
    end;
  end;

  for I := Lim to NOTIFY_UI_SLOTS - 1 do
    if (FBorders[I] <> nil) and FBorders[I].Visible then
    begin
      FBorders[I].Visible := False;
      LayoutDirty := True;
    end;

  if FFirstSync or LayoutDirty then
    RepositionVisibleCards;

  FFirstSync := False;
end;

procedure TFrameNotifyStack.CardClick(Sender: TObject);
var
  Idx: Integer;
begin
  if not (Sender is TControl) then
    Exit;

  Idx := TControl(Sender).Tag;
  if (Idx >= 0) and (Idx < NOTIFY_UI_SLOTS) and
     FLastCards[Idx].Active and Assigned(FOnNotifyClick) then
    FOnNotifyClick(Self, FLastCards[Idx]);
end;

end.

