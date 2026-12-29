unit uFrameActionBar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  Buttons, Menus, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

type
  TOnPKOActionSelected = procedure(Sender: TObject;
    AAction: TPKOActionType) of object;

  TFrameActionBar = class(TFrame)
    btnAddBus: TSpeedButton;
    btnAmbulance: TSpeedButton;
    btnFlowMarshal: TSpeedButton;
    btnHydration: TSpeedButton;
    btnMedicalTeam: TSpeedButton;
    btnMururRisti: TSpeedButton;
    btnPKOEmergency: TSpeedButton;
    lblContextTitle: TLabel;
    lblFeedback: TLabel;
    miPKOEmergWater: TMenuItem;
    miPKOExtraMed: TMenuItem;
    miPKOPriorityLane: TMenuItem;
    miPKOQuickTow: TMenuItem;
    miPKOReserveBus: TMenuItem;
    miPKOTanazul: TMenuItem;
    pmPKO: TPopupMenu;
    pnlBorder: TPanel;
    pnlCard: TPanel;
    shpMururDot: TShape;
    procedure btnAddBusClick(Sender: TObject);
    procedure btnAmbulanceClick(Sender: TObject);
    procedure btnFlowMarshalClick(Sender: TObject);
    procedure btnHydrationClick(Sender: TObject);
    procedure btnMedicalTeamClick(Sender: TObject);
    procedure btnMururRistiClick(Sender: TObject);
    procedure btnPKOEmergencyClick(Sender: TObject);
    procedure miPKOItemClick(Sender: TObject);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;

    // Cache state terakhir untuk mencegah repaint LCL berlebihan
    FFirstSync: Boolean;
    FLastSelKind: TSelectionKind;
    FLastNode: TNodeID;
    FLastCorridor: TCorridorID;
    FLastMaktab: TMaktabID;
    FLastMurur: Boolean;
    FLastWater: Integer;
    FLastPKO: Integer;
    FLastFreeMarshal: Integer;
    FLastTotalMarshal: Integer;
    FLastFreeMed: Integer;
    FLastTotalMed: Integer;
    FLastFreeAmb: Integer;
    FLastTotalAmb: Integer;
    FLastReserveUsed: Integer;
    FLastExtraMedUsed: Integer;
    FLastFinished: Boolean;
    FFeedbackTimerSec: Double;

    FOnAddBus: TNotifyEvent;
    FOnToggleMurur: TNotifyEvent;
    FOnDeployMarshal: TNotifyEvent;
    FOnDeployMedical: TNotifyEvent;
    FOnDispatchAmbulance: TNotifyEvent;
    FOnActivateHydration: TNotifyEvent;
    FOnPKOAction: TOnPKOActionSelected;

    function IsID: Boolean; inline;
    function TrSafe(const AKey, AFallback: string): string; overload; inline;
    function TrSafe(const AKey, AFallbackID, AFallbackEN: string): string; overload;
    procedure UpdateMururVisual(AEnabled: Boolean);
    procedure UpdateContextLabel(const AState: TSimState;
      const AScenario: TScenarioConfig);
    procedure UpdatePKOMenuState(APKO, AReserveUsed, AExtraMedUsed: Integer;
      AIsFinished: Boolean);
  public
    constructor Create(AOwner: TComponent); override;

    procedure Initialize(ALocale: TLocaleManager; const AConfig: TAppConfig);
    procedure ApplyTheme;
    procedure RefreshLocale;

    procedure UpdateFromState(const AState: TSimState;
      const AScenario: TScenarioConfig;
      AFreeMarshal, ATotalMarshal, AFreeMed, ATotalMed,
      AFreeAmb, ATotalAmb: Integer; AForce: Boolean = False);

    procedure ShowFeedback(const AMsg: string; AIsError: Boolean = False;
      ADurationSec: Double = 4.5);
    procedure TickFeedback(ARealDeltaSec: Double);

    property OnAddBus: TNotifyEvent read FOnAddBus write FOnAddBus;
    property OnToggleMurur: TNotifyEvent read FOnToggleMurur write FOnToggleMurur;
    property OnDeployMarshal: TNotifyEvent read FOnDeployMarshal write FOnDeployMarshal;
    property OnDeployMedical: TNotifyEvent read FOnDeployMedical write FOnDeployMedical;
    property OnDispatchAmbulance: TNotifyEvent read FOnDispatchAmbulance write FOnDispatchAmbulance;
    property OnActivateHydration: TNotifyEvent read FOnActivateHydration write FOnActivateHydration;
    property OnPKOAction: TOnPKOActionSelected read FOnPKOAction write FOnPKOAction;
  end;

implementation

{$R *.lfm}

constructor TFrameActionBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FFirstSync := True;
  FLastSelKind := skNone;
  FLastNode := ndMuzdalifah;
  FLastCorridor := crZM;
  FLastMaktab := mkB;
  FLastMurur := False;
  FLastWater := -1;
  FLastPKO := -1;
  FLastFreeMarshal := -1;
  FLastTotalMarshal := -1;
  FLastFreeMed := -1;
  FLastTotalMed := -1;
  FLastFreeAmb := -1;
  FLastTotalAmb := -1;
  FLastReserveUsed := -1;
  FLastExtraMedUsed := -1;
  FLastFinished := False;
  FFeedbackTimerSec := 0.0;
end;

function TFrameActionBar.IsID: Boolean;
begin
  Result := (FLocale = nil) or FLocale.IsIndonesian;
end;

function TFrameActionBar.TrSafe(const AKey, AFallback: string): string;
begin
  Result := TrSafe(AKey, AFallback, AFallback);
end;

function TFrameActionBar.TrSafe(const AKey, AFallbackID,
  AFallbackEN: string): string;
var
  Val: string;
begin
  if (FLocale <> nil) and FLocale.HasKey(AKey) then
  begin
    Val := FLocale.Tr(AKey);
    // Jika mode EN aktif tetapi nilai dari kamus masih identik dengan teks ID
    // (misalnya akibat fallback bahasa default) atau masih berupa nama key mentah,
    // gunakan fallback bahasa Inggris.
    if (not IsID) and (SameText(Val, AFallbackID) or SameText(Val, AKey)) then
      Result := AFallbackEN
    else if IsID and SameText(Val, AKey) then
      Result := AFallbackID
    else
      Result := Val;
  end
  else if IsID then
    Result := AFallbackID
  else
    Result := AFallbackEN;
end;

procedure TFrameActionBar.Initialize(ALocale: TLocaleManager;
  const AConfig: TAppConfig);
begin
  FLocale := ALocale;
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono;

  miPKOReserveBus.Tag   := Ord(pkoReserveBus);
  miPKOPriorityLane.Tag := Ord(pkoPriorityLane);
  miPKOEmergWater.Tag   := Ord(pkoEmergencyWater);
  miPKOExtraMed.Tag     := Ord(pkoExtraMedical);
  miPKOTanazul.Tag      := Ord(pkoTanazulWave);
  miPKOQuickTow.Tag     := Ord(pkoQuickTow);

  ApplyTheme;
  RefreshLocale;
end;

procedure TFrameActionBar.ApplyTheme;
begin
  Color := CL_PANEL_BG;
  pnlBorder.Color := CL_BORDER_SUBTLE;
  pnlCard.Color := CL_CARD_BG;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblContextTitle.Font.Name := FFontName;
  lblContextTitle.Font.Color := CL_TEXT_PRIMARY;

  lblFeedback.Font.Name := FFontName;
  lblFeedback.Font.Color := CL_TEXT_SECONDARY;

  shpMururDot.Pen.Color := CL_BORDER_SLATE;
  UpdateMururVisual(FLastMurur);
end;

procedure TFrameActionBar.RefreshLocale;
begin
  btnAddBus.Caption := TrSafe('actionbar.add_bus', '+1 Bus', '+1 Bus');
  btnAddBus.Hint := TrSafe('actionbar.add_bus_hint',
    'Alihkan 1 bus dari maktab paling longgar',
    'Reassign 1 bus from the least-loaded maktab');

  btnMururRisti.Caption := '   ' + TrSafe('actionbar.murur_risti',
    'Murur Risti', 'Murur Risti');
  btnMururRisti.Hint := TrSafe('actionbar.murur_hint',
    'Aktifkan jalur bypass Murur khusus Risti',
    'Toggle the Murur bypass lane for high-risk pilgrims');

  btnFlowMarshal.Hint := TrSafe('actionbar.marshal_hint',
    'Kerahkan Tim Pengarah Alur ke simpul terpilih',
    'Deploy Flow Marshal team to the selected node');
  btnMedicalTeam.Hint := TrSafe('actionbar.medical_hint',
    'Kerahkan Tim Medis Lapangan ke simpul terpilih',
    'Deploy Field Medical Team to the selected node');
  btnAmbulance.Hint := TrSafe('actionbar.ambulance_hint',
    'Kirim Ambulans Darurat untuk rujukan kasus berat',
    'Dispatch Emergency Ambulance for severe cases');
  btnHydration.Hint := TrSafe('actionbar.hydration_hint',
    'Aktifkan Unit Hidrasi & Pendingin (-12 Air)',
    'Activate Hydration & Cooling Unit (-12 Water)');

  btnPKOEmergency.Caption := TrSafe('actionbar.pko_emergency',
    'PKO Darurat', 'Emergency PKO');
  btnPKOEmergency.Hint := TrSafe('actionbar.pko_hint',
    'Gunakan Poin Kontingensi Operasional',
    'Spend Operational Contingency Points (PKO)');

  miPKOReserveBus.Caption := Format('%s (-%d PKO)', [
    TrSafe('pko.reserve_bus', 'Aktifkan 1 Bus Cadangan', 'Activate 1 Reserve Bus'),
    PKO_COST_RESERVE_BUS]);
  miPKOPriorityLane.Caption := Format('%s (-%d PKO)', [
    TrSafe('pko.priority_lane', 'Buka Jalur Prioritas 3 Jam', 'Open Priority Lane 3 Hours'),
    PKO_COST_PRIORITY_LANE]);
  miPKOEmergWater.Caption := Format('%s (-%d PKO)', [
    TrSafe('pko.emergency_water', 'Pasokan Air Darurat (+25)', 'Emergency Water Supply (+25)'),
    PKO_COST_EMERG_WATER]);
  miPKOExtraMed.Caption := Format('%s (-%d PKO)', [
    TrSafe('pko.extra_medical', 'Tim Medis Ekstra 24 Jam', 'Extra Medical Team 24 Hours'),
    PKO_COST_EXTRA_MED]);
  miPKOTanazul.Caption := Format('%s (-%d PKO)', [
    TrSafe('pko.tanazul_wave', 'Otorisasi Tanazul Risti', 'Authorize Risti Tanazul'),
    PKO_COST_TANAZUL]);
  miPKOQuickTow.Caption := Format('%s (-%d PKO)', [
    TrSafe('pko.quick_tow', 'Derek Prioritas Bus Mogok', 'Priority Tow Breakdown Bus'),
    PKO_COST_QUICK_TOW]);

  // Perbarui langsung caption tombol berangka jika cache kuota sudah terisi
  if FLastFreeMarshal >= 0 then
    btnFlowMarshal.Caption := Format('%s (%d)', [
      TrSafe('actionbar.flow_marshal', 'Pengarah Alur', 'Flow Marshal'),
      FLastFreeMarshal]);
  if FLastFreeMed >= 0 then
    btnMedicalTeam.Caption := Format('%s (%d)', [
      TrSafe('actionbar.medical_team', 'Tim Medis', 'Medical Team'),
      FLastFreeMed]);
  if FLastFreeAmb >= 0 then
    btnAmbulance.Caption := Format('%s (%d)', [
      TrSafe('actionbar.ambulance', 'Ambulans', 'Ambulance'),
      FLastFreeAmb]);
  if FLastWater >= 0 then
    btnHydration.Caption := Format('%s (-%d)', [
      TrSafe('actionbar.hydration', 'Unit Hidrasi', 'Hydration Unit'),
      HYDRATION_ACT_COST]);

  FFirstSync := True;
end;

procedure TFrameActionBar.UpdateMururVisual(AEnabled: Boolean);
begin
  btnMururRisti.Down := AEnabled;
  if AEnabled then
  begin
    shpMururDot.Brush.Color := CL_MURUR_TEAL;
    shpMururDot.Pen.Color := CL_MURUR_TEAL;
  end
  else
  begin
    shpMururDot.Brush.Color := CL_TRACK_EMPTY;
    shpMururDot.Pen.Color := CL_BORDER_SLATE;
  end;
end;

procedure TFrameActionBar.UpdateContextLabel(const AState: TSimState;
  const AScenario: TScenarioConfig);
begin
  case AState.SelectionKind of
    skNode:
      lblContextTitle.Caption := TrSafe(
        AScenario.Nodes[AState.SelectedNode].NameKey,
        UpperCase(NodeIDToStr(AState.SelectedNode)));
    skCorridor:
      lblContextTitle.Caption := TrSafe(
        AScenario.Corridors[AState.SelectedCorridor].LabelKey,
        UpperCase(CorridorIDToStr(AState.SelectedCorridor)));
    skMaktab:
      lblContextTitle.Caption := TrSafe(
        AScenario.Maktabs[AState.SelectedMaktab].NameKey,
        'Maktab ' + MaktabIDToStr(AState.SelectedMaktab));
  else
    lblContextTitle.Caption := TrSafe('node.muzdalifah', 'Muzdalifah', 'Muzdalifah');
  end;
end;

procedure TFrameActionBar.UpdatePKOMenuState(APKO, AReserveUsed,
  AExtraMedUsed: Integer; AIsFinished: Boolean);
begin
  miPKOReserveBus.Enabled   := (not AIsFinished) and (APKO >= PKO_COST_RESERVE_BUS) and
                               (AReserveUsed < MAX_RESERVE_BUSES);
  miPKOPriorityLane.Enabled := (not AIsFinished) and (APKO >= PKO_COST_PRIORITY_LANE);
  miPKOEmergWater.Enabled   := (not AIsFinished) and (APKO >= PKO_COST_EMERG_WATER);
  miPKOExtraMed.Enabled     := (not AIsFinished) and (APKO >= PKO_COST_EXTRA_MED) and
                               (AExtraMedUsed < PKO_EXTRA_MED_MAX_USE);
  miPKOTanazul.Enabled      := (not AIsFinished) and (APKO >= PKO_COST_TANAZUL);
  miPKOQuickTow.Enabled     := (not AIsFinished) and (APKO >= PKO_COST_QUICK_TOW);
end;

procedure TFrameActionBar.UpdateFromState(const AState: TSimState;
  const AScenario: TScenarioConfig; AFreeMarshal, ATotalMarshal, AFreeMed,
  ATotalMed, AFreeAmb, ATotalAmb: Integer; AForce: Boolean);
var
  ActiveOps: Boolean;
begin
  if AForce then
    FFirstSync := True;

  ActiveOps := not AState.IsFinished;

  // 1. Judul konteks seleksi
  if FFirstSync or (AState.SelectionKind <> FLastSelKind) or
     (AState.SelectedNode <> FLastNode) or
     (AState.SelectedCorridor <> FLastCorridor) or
     (AState.SelectedMaktab <> FLastMaktab) then
  begin
    FLastSelKind := AState.SelectionKind;
    FLastNode := AState.SelectedNode;
    FLastCorridor := AState.SelectedCorridor;
    FLastMaktab := AState.SelectedMaktab;
    UpdateContextLabel(AState, AScenario);
  end;

  // 2. Status Toggle Murur
  if FFirstSync or (AState.MururEnabled <> FLastMurur) then
  begin
    FLastMurur := AState.MururEnabled;
    UpdateMururVisual(AState.MururEnabled);
  end;

  // 3. Kuota Unit Pendukung (Pengarah Alur, Medis, Ambulans)
  if FFirstSync or (AFreeMarshal <> FLastFreeMarshal) or
     (ATotalMarshal <> FLastTotalMarshal) then
  begin
    FLastFreeMarshal := AFreeMarshal;
    FLastTotalMarshal := ATotalMarshal;
    btnFlowMarshal.Caption := Format('%s (%d)', [
      TrSafe('actionbar.flow_marshal', 'Pengarah Alur', 'Flow Marshal'),
      AFreeMarshal]);
  end;

  if FFirstSync or (AFreeMed <> FLastFreeMed) or (ATotalMed <> FLastTotalMed) then
  begin
    FLastFreeMed := AFreeMed;
    FLastTotalMed := ATotalMed;
    btnMedicalTeam.Caption := Format('%s (%d)', [
      TrSafe('actionbar.medical_team', 'Tim Medis', 'Medical Team'),
      AFreeMed]);
  end;

  if FFirstSync or (AFreeAmb <> FLastFreeAmb) or (ATotalAmb <> FLastTotalAmb) then
  begin
    FLastFreeAmb := AFreeAmb;
    FLastTotalAmb := ATotalAmb;
    btnAmbulance.Caption := Format('%s (%d)', [
      TrSafe('actionbar.ambulance', 'Ambulans', 'Ambulance'),
      AFreeAmb]);
    btnAmbulance.Enabled := ActiveOps and (AFreeAmb > 0);
  end;

  // 4. Hidrasi & PKO
  if FFirstSync or (AState.HydrationStock <> FLastWater) or
     (AState.IsFinished <> FLastFinished) then
  begin
    FLastWater := AState.HydrationStock;
    btnHydration.Caption := Format('%s (-%d)', [
      TrSafe('actionbar.hydration', 'Unit Hidrasi', 'Hydration Unit'),
      HYDRATION_ACT_COST]);
    btnHydration.Enabled := ActiveOps and (AState.HydrationStock >= HYDRATION_ACT_COST);
  end;

  if FFirstSync or (AState.PKOStock <> FLastPKO) or
     (AState.ReserveBusesUsed <> FLastReserveUsed) or
     (AState.ExtraMedicalUsed <> FLastExtraMedUsed) or
     (AState.IsFinished <> FLastFinished) then
  begin
    FLastPKO := AState.PKOStock;
    FLastReserveUsed := AState.ReserveBusesUsed;
    FLastExtraMedUsed := AState.ExtraMedicalUsed;
    FLastFinished := AState.IsFinished;

    btnAddBus.Enabled := ActiveOps;
    btnMururRisti.Enabled := ActiveOps;
    btnFlowMarshal.Enabled := ActiveOps;
    btnMedicalTeam.Enabled := ActiveOps;
    btnAmbulance.Enabled := ActiveOps and (AFreeAmb > 0);
    btnPKOEmergency.Enabled := ActiveOps and (AState.PKOStock >= PKO_COST_QUICK_TOW);

    UpdatePKOMenuState(AState.PKOStock, AState.ReserveBusesUsed,
      AState.ExtraMedicalUsed, AState.IsFinished);
  end;

  FFirstSync := False;
end;

procedure TFrameActionBar.ShowFeedback(const AMsg: string; AIsError: Boolean;
  ADurationSec: Double);
begin
  lblFeedback.Caption := AMsg;
  if AIsError then
    lblFeedback.Font.Color := CL_STATUS_EMERGENCY
  else
    lblFeedback.Font.Color := CL_STATUS_SAFE;
  FFeedbackTimerSec := ADurationSec;
end;

procedure TFrameActionBar.TickFeedback(ARealDeltaSec: Double);
begin
  if FFeedbackTimerSec <= 0.0 then
    Exit;

  FFeedbackTimerSec := FFeedbackTimerSec - ARealDeltaSec;
  if FFeedbackTimerSec <= 0.0 then
  begin
    FFeedbackTimerSec := 0.0;
    lblFeedback.Caption := '';
  end;
end;

procedure TFrameActionBar.btnAddBusClick(Sender: TObject);
begin
  if Assigned(FOnAddBus) then
    FOnAddBus(Self);
end;

procedure TFrameActionBar.btnMururRistiClick(Sender: TObject);
begin
  if Assigned(FOnToggleMurur) then
    FOnToggleMurur(Self);
end;

procedure TFrameActionBar.btnFlowMarshalClick(Sender: TObject);
begin
  if Assigned(FOnDeployMarshal) then
    FOnDeployMarshal(Self);
end;

procedure TFrameActionBar.btnMedicalTeamClick(Sender: TObject);
begin
  if Assigned(FOnDeployMedical) then
    FOnDeployMedical(Self);
end;

procedure TFrameActionBar.btnAmbulanceClick(Sender: TObject);
begin
  if Assigned(FOnDispatchAmbulance) then
    FOnDispatchAmbulance(Self);
end;

procedure TFrameActionBar.btnHydrationClick(Sender: TObject);
begin
  if Assigned(FOnActivateHydration) then
    FOnActivateHydration(Self);
end;

procedure TFrameActionBar.btnPKOEmergencyClick(Sender: TObject);
var
  Pt: TPoint;
begin
  Pt := btnPKOEmergency.ClientToScreen(Point(0, 0));
  pmPKO.PopUp(Pt.X, Pt.Y);
end;

procedure TFrameActionBar.miPKOItemClick(Sender: TObject);
var
  ActOrd: Integer;
begin
  if Sender is TMenuItem then
  begin
    ActOrd := TMenuItem(Sender).Tag;
    if (ActOrd >= Ord(Low(TPKOActionType))) and
       (ActOrd <= Ord(High(TPKOActionType))) and
       Assigned(FOnPKOAction) then
      FOnPKOAction(Self, TPKOActionType(ActOrd));
  end;
end;

end.
