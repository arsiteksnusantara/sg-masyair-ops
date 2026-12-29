unit uFrameDispatchLog;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  Buttons, LCLType, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

const
  MAX_DISPATCH_ENTRIES = 120;

type
  TDispatchLogEntry = record
    Day: Integer;
    MinuteOfDay: Integer;
    TimeStampStr: string;
    Severity: TStatusLevel;
    MessageText: string;
    TargetKind: TSelectionKind;
    TargetNode: TNodeID;
    TargetCorridor: TCorridorID;
    TargetMaktab: TMaktabID;
  end;

  TDispatchEntryClickEvent = procedure(Sender: TObject;
    const AEntry: TDispatchLogEntry) of object;

  TFrameDispatchLog = class(TFrame)
    btnAlertsOnly: TSpeedButton;
    btnClose: TSpeedButton;
    btnExport: TSpeedButton;
    lblCount: TLabel;
    lblTitle: TLabel;
    lbEntries: TListBox;
    pnlBorder: TPanel;
    pnlHeader: TPanel;
    pnlRoot: TPanel;
    shpHeaderSep: TShape;
    procedure btnAlertsOnlyClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure btnExportClick(Sender: TObject);
    procedure lbEntriesClick(Sender: TObject);
    procedure lbEntriesDrawItem(Control: TWinControl; Index: Integer;
      ARect: TRect; State: TOwnerDrawState);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;

    // Ring buffer statis (zero-allocation saat simulasi berjalan)
    FEntries: array[0..MAX_DISPATCH_ENTRIES - 1] of TDispatchLogEntry;
    FWriteIdx: Integer;
    FCount: Integer;
    FAlertsOnly: Boolean;

    FOnEntryClick: TDispatchEntryClickEvent;
    FOnExportRequest: TNotifyEvent;
    FOnCloseRequest: TNotifyEvent;

    function IsID: Boolean; inline;
    function FormatTimeStamp(ADay, AMinuteOfDay: Integer): string;
    function SeverityTag(ASev: TStatusLevel): string; inline;
    function MatchesFilter(const AEntry: TDispatchLogEntry): Boolean; inline;
    procedure RebuildList;
    procedure UpdateCounterCaption;
  public
    constructor Create(AOwner: TComponent); override;

    procedure Initialize(ALocale: TLocaleManager; const AConfig: TAppConfig);
    procedure ApplyTheme;
    procedure RefreshLocale;

    procedure ClearEntries;
    procedure AddEntry(ADay, AMinuteOfDay: Integer; ASeverity: TStatusLevel;
      const AMessage: string; ATargetKind: TSelectionKind = skNone;
      ANode: TNodeID = ndMuzdalifah; ACorr: TCorridorID = crZM;
      AMaktab: TMaktabID = mkA);

    function ExportToFile(const AFileName: string): Boolean;

    property EntryCount: Integer read FCount;
    property OnEntryClick: TDispatchEntryClickEvent read FOnEntryClick write FOnEntryClick;
    property OnExportRequest: TNotifyEvent read FOnExportRequest write FOnExportRequest;
    property OnCloseRequest: TNotifyEvent read FOnCloseRequest write FOnCloseRequest;
  end;

implementation

{$R *.lfm}

constructor TFrameDispatchLog.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FWriteIdx := 0;
  FCount := 0;
  FAlertsOnly := False;
  DoubleBuffered := True;
  lbEntries.DoubleBuffered := True;
end;

function TFrameDispatchLog.IsID: Boolean;
begin
  Result := (FLocale = nil) or FLocale.IsIndonesian;
end;

function TFrameDispatchLog.FormatTimeStamp(ADay, AMinuteOfDay: Integer): string;
var
  M, H, Min: Integer;
begin
  M := AMinuteOfDay mod 1440;
  if M < 0 then
    Inc(M, 1440);
  H := M div 60;
  Min := M mod 60;
  Result := Format('%dZ %0.2d:%0.2d', [ADay, H, Min]);
end;

function TFrameDispatchLog.SeverityTag(ASev: TStatusLevel): string;
begin
  case ASev of
    slSafe:      Result := 'OK';
    slCaution:   Result := 'WARN';
    slCritical:  Result := 'CRIT';
    slEmergency: Result := 'EMRG';
  else
    Result := 'INFO';
  end;
end;

function TFrameDispatchLog.MatchesFilter(const AEntry: TDispatchLogEntry): Boolean;
begin
  if not FAlertsOnly then
    Result := True
  else
    Result := AEntry.Severity in [slCaution, slCritical, slEmergency];
end;

procedure TFrameDispatchLog.Initialize(ALocale: TLocaleManager;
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

procedure TFrameDispatchLog.ApplyTheme;
begin
  Color := CL_PANEL_BG;
  pnlBorder.Color := CL_BORDER_SUBTLE;
  pnlRoot.Color := CL_CARD_BG;
  pnlHeader.Color := CL_PANEL_BG;
  lbEntries.Color := CL_CARD_BG;

  shpHeaderSep.Brush.Color := CL_BORDER_SUBTLE;
  shpHeaderSep.Pen.Color := CL_BORDER_SUBTLE;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblTitle.Font.Name := FFontName;
  lblTitle.Font.Color := CL_TEXT_PRIMARY;

  lblCount.Font.Name := FFontMono;
  lblCount.Font.Color := CL_TEXT_MUTED;

  btnAlertsOnly.Font.Name := FFontName;
  btnAlertsOnly.Font.Color := CL_TEXT_SECONDARY;

  btnExport.Font.Name := FFontName;
  btnExport.Font.Color := CL_TEXT_SECONDARY;

  btnClose.Font.Name := FFontName;
  btnClose.Font.Color := CL_TEXT_SECONDARY;
end;

procedure TFrameDispatchLog.RefreshLocale;
begin
  if IsID then
  begin
    lblTitle.Caption := 'RADIO LAPANGAN & LOG KRONOLOGI';
    btnAlertsOnly.Caption := 'Peringatan Saja';
    btnExport.Caption := 'Ekspor .TXT';
    btnClose.Hint := 'Tutup Log (L)';
  end
  else
  begin
    lblTitle.Caption := 'FIELD RADIO & DISPATCH LOG';
    btnAlertsOnly.Caption := 'Alerts Only';
    btnExport.Caption := 'Export .TXT';
    btnClose.Hint := 'Close Log (L)';
  end;
  UpdateCounterCaption;
end;

procedure TFrameDispatchLog.UpdateCounterCaption;
begin
  lblCount.Caption := Format('(%d/%d)', [lbEntries.Items.Count, FCount]);
end;

procedure TFrameDispatchLog.RebuildList;
var
  I, SlotIdx: Integer;
begin
  lbEntries.Items.BeginUpdate;
  try
    lbEntries.Items.Clear;
    for I := 0 to FCount - 1 do
    begin
      SlotIdx := (FWriteIdx - 1 - I + MAX_DISPATCH_ENTRIES) mod MAX_DISPATCH_ENTRIES;
      if MatchesFilter(FEntries[SlotIdx]) then
        lbEntries.Items.AddObject('', TObject(PtrInt(SlotIdx)));
    end;
  finally
    lbEntries.Items.EndUpdate;
  end;
  UpdateCounterCaption;
end;

procedure TFrameDispatchLog.ClearEntries;
begin
  FWriteIdx := 0;
  FCount := 0;
  lbEntries.Items.Clear;
  UpdateCounterCaption;
end;

procedure TFrameDispatchLog.AddEntry(ADay, AMinuteOfDay: Integer;
  ASeverity: TStatusLevel; const AMessage: string; ATargetKind: TSelectionKind;
  ANode: TNodeID; ACorr: TCorridorID; AMaktab: TMaktabID);
var
  SlotIdx: Integer;
begin
  if Trim(AMessage) = '' then
    Exit;

  SlotIdx := FWriteIdx;
  FEntries[SlotIdx].Day            := ADay;
  FEntries[SlotIdx].MinuteOfDay    := AMinuteOfDay;
  FEntries[SlotIdx].TimeStampStr   := FormatTimeStamp(ADay, AMinuteOfDay);
  FEntries[SlotIdx].Severity       := ASeverity;
  FEntries[SlotIdx].MessageText    := AMessage;
  FEntries[SlotIdx].TargetKind     := ATargetKind;
  FEntries[SlotIdx].TargetNode     := ANode;
  FEntries[SlotIdx].TargetCorridor := ACorr;
  FEntries[SlotIdx].TargetMaktab   := AMaktab;

  FWriteIdx := (FWriteIdx + 1) mod MAX_DISPATCH_ENTRIES;
  if FCount < MAX_DISPATCH_ENTRIES then
    Inc(FCount);

  if MatchesFilter(FEntries[SlotIdx]) then
  begin
    lbEntries.Items.BeginUpdate;
    try
      lbEntries.Items.InsertObject(0, '', TObject(PtrInt(SlotIdx)));
      if lbEntries.Items.Count > MAX_DISPATCH_ENTRIES then
        lbEntries.Items.Delete(lbEntries.Items.Count - 1);
    finally
      lbEntries.Items.EndUpdate;
    end;
  end;
  UpdateCounterCaption;
end;

function TFrameDispatchLog.ExportToFile(const AFileName: string): Boolean;
var
  SL: TStringList;
  I, SlotIdx: Integer;
  E: TDispatchLogEntry;
begin
  Result := False;
  if AFileName = '' then
    Exit;

  SL := TStringList.Create;
  try
    SL.Add('=== MASYAIR OPS - DISPATCH LOG ===');
    // Ekspor urut kronologis (dari entri terlama ke terbaru)
    for I := FCount - 1 downto 0 do
    begin
      SlotIdx := (FWriteIdx - 1 - I + MAX_DISPATCH_ENTRIES) mod MAX_DISPATCH_ENTRIES;
      E := FEntries[SlotIdx];
      SL.Add(Format('[%s] [%s] %s', [
        E.TimeStampStr, SeverityTag(E.Severity), E.MessageText]));
    end;
    SL.SaveToFile(AFileName);
    Result := True;
  finally
    SL.Free;
  end;
end;

procedure TFrameDispatchLog.lbEntriesDrawItem(Control: TWinControl;
  Index: Integer; ARect: TRect; State: TOwnerDrawState);
var
  C: TCanvas;
  SlotIdx, TextY: Integer;
  E: TDispatchLogEntry;
  SevCol: TColor;
begin
  if (Index < 0) or (Index >= lbEntries.Items.Count) then
    Exit;

  SlotIdx := PtrInt(lbEntries.Items.Objects[Index]);
  if (SlotIdx < 0) or (SlotIdx >= MAX_DISPATCH_ENTRIES) then
    Exit;

  E := FEntries[SlotIdx];
  SevCol := StatusToColor(E.Severity);
  C := lbEntries.Canvas;

  // Latar baris (selang-seling sangat halus atau sorotan terpilih)
  if odSelected in State then
    C.Brush.Color := CL_CARD_SELECTED_BG
  else if (Index and 1) = 1 then
    C.Brush.Color := CL_PANEL_BG
  else
    C.Brush.Color := CL_CARD_BG;
  C.FillRect(ARect);

  // Garis aksen warna tingkat keparahan di tepi kiri baris
  C.Brush.Color := SevCol;
  C.FillRect(Rect(ARect.Left + 4, ARect.Top + 3, ARect.Left + 8, ARect.Bottom - 3));

  C.Brush.Style := bsClear;

  // Stempel waktu monospace
  C.Font.Name := FFontMono;
  C.Font.Size := 8;
  C.Font.Style := [fsBold];
  C.Font.Color := CL_TEXT_MUTED;
  TextY := ARect.Top + ((ARect.Bottom - ARect.Top - C.TextHeight('Ag')) div 2);
  C.TextOut(ARect.Left + 14, TextY, '[' + E.TimeStampStr + ']');

  // Pesan laporan radio
  C.Font.Name := FFontName;
  C.Font.Size := 9;
  if E.Severity in [slCritical, slEmergency] then
  begin
    C.Font.Style := [fsBold];
    C.Font.Color := SevCol;
  end
  else
  begin
    C.Font.Style := [];
    C.Font.Color := CL_TEXT_PRIMARY;
  end;
  TextY := ARect.Top + ((ARect.Bottom - ARect.Top - C.TextHeight('Ag')) div 2);
  C.TextOut(ARect.Left + 92, TextY, E.MessageText);

  // Penanda kecil di kanan jika baris bisa diklik untuk lompat ke lokasi
  if E.TargetKind <> skNone then
  begin
    C.Font.Name := FFontMono;
    C.Font.Size := 8;
    C.Font.Style := [fsBold];
    C.Font.Color := CL_TEXT_MUTED;
    C.TextOut(ARect.Right - 18, TextY, '>');
  end;
end;

procedure TFrameDispatchLog.lbEntriesClick(Sender: TObject);
var
  Idx, SlotIdx: Integer;
begin
  Idx := lbEntries.ItemIndex;
  if (Idx < 0) or (Idx >= lbEntries.Items.Count) then
    Exit;

  SlotIdx := PtrInt(lbEntries.Items.Objects[Idx]);
  if (SlotIdx >= 0) and (SlotIdx < MAX_DISPATCH_ENTRIES) and
     Assigned(FOnEntryClick) then
    FOnEntryClick(Self, FEntries[SlotIdx]);
end;

procedure TFrameDispatchLog.btnAlertsOnlyClick(Sender: TObject);
begin
  FAlertsOnly := btnAlertsOnly.Down;
  RebuildList;
end;

procedure TFrameDispatchLog.btnExportClick(Sender: TObject);
begin
  if Assigned(FOnExportRequest) then
    FOnExportRequest(Self);
end;

procedure TFrameDispatchLog.btnCloseClick(Sender: TObject);
begin
  Visible := False;
  if Assigned(FOnCloseRequest) then
    FOnCloseRequest(Self);
end;

end.
