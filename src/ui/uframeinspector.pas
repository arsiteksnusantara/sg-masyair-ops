unit uFrameInspector;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls,
  Buttons, uMasyairConst, uMasyairTypes, uLocaleManager, uThemePalette;

type
  TFrameInspector = class(TFrame)
    btnClose: TSpeedButton;
    lblAdvice: TLabel;
    lblAdviceHeader: TLabel;
    lblKindBadge: TLabel;
    lblMetrics: TLabel;
    lblStatusBadge: TLabel;
    lblTitle: TLabel;
    pnlAccent: TPanel;
    pnlAdvice: TPanel;
    pnlAdviceBorder: TPanel;
    pnlBorder: TPanel;
    pnlCard: TPanel;
    shpSep1: TShape;
    procedure btnCloseClick(Sender: TObject);
  private
    FLocale: TLocaleManager;
    FFontName: string;
    FFontMono: string;

    // Cache untuk mencegah repaint LCL berulang pada 30 FPS
    FFirstSync: Boolean;
    FLastSig: string;
    FLastAccentCol: TColor;
    FLastStatusCol: TColor;

    FOnCloseRequest: TNotifyEvent;

    function TrSafe(const AKey, AFallback: string): string; inline;
    function IsID: Boolean; inline;
    function StatusToLabel(ALevel: TStatusLevel): string;
    procedure BuildNodeReport(ANode: TNodeID; const AState: TSimState;
      const AScenario: TScenarioConfig; out ATitle, AStatusTxt, AMetricsTxt,
      AAdviceTxt: string; out AAccentCol, AStatusCol: TColor;
      out AHasIssue: Boolean);
    procedure BuildCorridorReport(ACorr: TCorridorID; const AState: TSimState;
      const AScenario: TScenarioConfig; out ATitle, AStatusTxt, AMetricsTxt,
      AAdviceTxt: string; out AAccentCol, AStatusCol: TColor;
      out AHasIssue: Boolean);
    procedure BuildMaktabReport(AMaktab: TMaktabID; const AState: TSimState;
      const AScenario: TScenarioConfig; out ATitle, AStatusTxt, AMetricsTxt,
      AAdviceTxt: string; out AAccentCol, AStatusCol: TColor;
      out AHasIssue: Boolean);
  public
    constructor Create(AOwner: TComponent); override;

    procedure Initialize(ALocale: TLocaleManager; const AConfig: TAppConfig);
    procedure ApplyTheme;
    procedure RefreshLocale;
    procedure UpdateFromState(const AState: TSimState;
      const AScenario: TScenarioConfig; AForce: Boolean = False);

    // Posisikan panel tepat di sebelah objek target tanpa keluar dari area peta
    procedure PositionNearRect(const AAnchorRect: TRect; AHostW, AHostH: Integer;
      AMargin: Integer = 10);

    property OnCloseRequest: TNotifyEvent read FOnCloseRequest write FOnCloseRequest;
  end;

implementation

{$R *.lfm}

constructor TFrameInspector.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLocale := nil;
  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FFirstSync := True;
  FLastSig := '';
  FLastAccentCol := clNone;
  FLastStatusCol := clNone;
  Visible := False;
end;

function TFrameInspector.TrSafe(const AKey, AFallback: string): string;
begin
  if (FLocale <> nil) and (AKey <> '') and FLocale.HasKey(AKey) then
    Result := FLocale.Tr(AKey)
  else
    Result := AFallback;
end;

function TFrameInspector.IsID: Boolean;
begin
  Result := (FLocale = nil) or FLocale.IsIndonesian;
end;

function TFrameInspector.StatusToLabel(ALevel: TStatusLevel): string;
begin
  if IsID then
  begin
    case ALevel of
      slSafe:      Result := 'AMAN';
      slCaution:   Result := 'WASPADA';
      slCritical:  Result := 'KRITIS';
      slEmergency: Result := 'DARURAT';
    else
      Result := 'NORMAL';
    end;
  end
  else
  begin
    case ALevel of
      slSafe:      Result := 'SAFE';
      slCaution:   Result := 'CAUTION';
      slCritical:  Result := 'CRITICAL';
      slEmergency: Result := 'EMERGENCY';
    else
      Result := 'NORMAL';
    end;
  end;
end;

procedure TFrameInspector.Initialize(ALocale: TLocaleManager;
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

procedure TFrameInspector.ApplyTheme;
begin
  Color := CL_PANEL_BG;
  pnlBorder.Color := CL_BORDER_FOCUS;
  pnlCard.Color := CL_CARD_BG;
  pnlAdviceBorder.Color := CL_BORDER_SUBTLE;
  pnlAdvice.Color := CL_PANEL_BG;

  shpSep1.Brush.Color := CL_BORDER_SUBTLE;
  shpSep1.Pen.Color := CL_BORDER_SUBTLE;

  Font.Name := FFontName;
  Font.Color := CL_TEXT_PRIMARY;

  lblKindBadge.Font.Name := FFontName;
  lblKindBadge.Font.Color := CL_TEXT_MUTED;

  lblTitle.Font.Name := FFontName;
  lblTitle.Font.Color := CL_TEXT_PRIMARY;

  lblStatusBadge.Font.Name := FFontMono;

  lblMetrics.Font.Name := FFontName;
  lblMetrics.Font.Color := CL_TEXT_SECONDARY;

  lblAdviceHeader.Font.Name := FFontName;
  lblAdviceHeader.Font.Color := CL_TEXT_PRIMARY;

  lblAdvice.Font.Name := FFontName;
  lblAdvice.Font.Color := CL_TEXT_SECONDARY;

  btnClose.Font.Name := FFontName;
  btnClose.Font.Color := CL_TEXT_SECONDARY;
end;

procedure TFrameInspector.RefreshLocale;
begin
  FFirstSync := True;
  FLastSig := '';
end;

procedure TFrameInspector.BuildNodeReport(ANode: TNodeID;
  const AState: TSimState; const AScenario: TScenarioConfig;
  out ATitle, AStatusTxt, AMetricsTxt, AAdviceTxt: string;
  out AAccentCol, AStatusCol: TColor; out AHasIssue: Boolean);
var
  Nd: TNodeRuntime;
  Cap, ActiveMed, I: Integer;
  UnitsTxt, Adv: string;
  OverCap, HasACFail: Boolean;
begin
  Nd := AState.Nodes[ANode];
  Cap := AScenario.Nodes[ANode].ComfortCap;
  ATitle := TrSafe(AScenario.Nodes[ANode].NameKey, UpperCase(NodeIDToStr(ANode)));
  AStatusTxt := StatusToLabel(Nd.StatusLevel);
  AStatusCol := StatusToColor(Nd.StatusLevel);
  AAccentCol := AStatusCol;

  ActiveMed := 0;
  for I := 0 to High(AState.Incidents) do
    if (AState.Incidents[I].Node = ANode) and
       (AState.Incidents[I].State in [isActive, isBeingTreated]) then
      Inc(ActiveMed);

  HasACFail := (ANode = ndMina) and (Nd.ACFailureMin > 0.0);
  OverCap := (Cap > 0) and (Nd.GroupCount > Cap);

  if IsID then
  begin
    UnitsTxt := Format('Pengarah: %d  |  Medis: %d  |  Hidrasi: %s', [
      Nd.MarshalCount,
      Nd.MedicalTeamCount,
      BoolToStr(Nd.HydrationActiveMin > 0.0, 'Aktif', 'Nonaktif')
    ]);
    AMetricsTxt := Format(
      'Rombongan: %d / %d  (Risti: %d)' + LineEnding +
      '%s' + LineEnding +
      'Insiden Medis Aktif: %d',
      [Nd.GroupCount, Cap, Nd.RistiCount, UnitsTxt, ActiveMed]);
    if HasACFail then
      AMetricsTxt := AMetricsTxt + Format(LineEnding + 'Gangguan AC: Maktab %s (%.0f mnt)', [
        MaktabIDToStr(Nd.ACFailureMaktab), Nd.ACFailureMin]);
  end
  else
  begin
    UnitsTxt := Format('Marshal: %d  |  Medical: %d  |  Hydration: %s', [
      Nd.MarshalCount,
      Nd.MedicalTeamCount,
      BoolToStr(Nd.HydrationActiveMin > 0.0, 'Active', 'Off')
    ]);
    AMetricsTxt := Format(
      'Groups: %d / %d  (High-Risk: %d)' + LineEnding +
      '%s' + LineEnding +
      'Active Medical Incidents: %d',
      [Nd.GroupCount, Cap, Nd.RistiCount, UnitsTxt, ActiveMed]);
    if HasACFail then
      AMetricsTxt := AMetricsTxt + Format(LineEnding + 'AC Failure: Maktab %s (%.0f min)', [
        MaktabIDToStr(Nd.ACFailureMaktab), Nd.ACFailureMin]);
  end;

  // Mesin saran kontekstual berdasarkan masalah paling mendesak
  Adv := '';
  if ActiveMed > 0 then
  begin
    if IsID then
      Adv := 'Kerahkan Tim Medis ke lokasi ini atau kirim Ambulans untuk rujukan segera.'
    else
      Adv := 'Deploy a Medical Team here or dispatch an Ambulance for urgent evacuation.';
  end
  else if HasACFail then
  begin
    if IsID then
      Adv := Format('AC Maktab %s mati! Aktifkan Unit Hidrasi (-%d Air) & siagakan Tim Medis.', [
        MaktabIDToStr(Nd.ACFailureMaktab), HYDRATION_ACT_COST])
    else
      Adv := Format('Maktab %s AC failure! Activate Hydration (-%d Water) & standby Medical Team.', [
        MaktabIDToStr(Nd.ACFailureMaktab), HYDRATION_ACT_COST]);
  end
  else if (ANode = ndMuzdalifah) and (Nd.StatusLevel in [slCritical, slEmergency]) then
  begin
    if (not AState.MururEnabled) and (Nd.RistiCount > 0) then
    begin
      if IsID then
        Adv := 'Kepadatan tinggi & ada Risti. Aktifkan Murur Risti, kerahkan Pengarah Alur, atau tambah bus.'
      else
        Adv := 'High density with High-Risk pilgrims. Enable Murur Risti, deploy Marshals, or add buses.';
    end
    else
    begin
      if IsID then
        Adv := 'Antrean Muzdalifah padat. Kerahkan Pengarah Alur & pertimbangkan +1 Bus / Jalur Prioritas.'
      else
        Adv := 'Muzdalifah queue is congested. Deploy Flow Marshals & consider +1 Bus / Priority Lane.';
    end;
  end
  else if OverCap or (Nd.StatusLevel in [slCritical, slEmergency]) then
  begin
    if IsID then
      Adv := 'Kapasitas nyaman terlampaui. Kerahkan Pengarah Alur & percepat distribusi bus.'
    else
      Adv := 'Comfort capacity exceeded. Deploy Flow Marshals & accelerate bus dispatch.';
  end
  else if (AState.CurrentTempC >= 40.0) and (Nd.HydrationActiveMin <= 0.0) and (Nd.GroupCount > 0) then
  begin
    if IsID then
      Adv := Format('Suhu %.0f°C cukup terik. Pertimbangkan aktifkan Unit Hidrasi (-%d Air).', [
        AState.CurrentTempC, HYDRATION_ACT_COST])
    else
      Adv := Format('Heat at %.0f°C. Consider activating a Hydration Unit (-%d Water).', [
        AState.CurrentTempC, HYDRATION_ACT_COST]);
  end
  else if Nd.StatusLevel = slCaution then
  begin
    if IsID then
      Adv := 'Pantau laju antrean. Siapkan Pengarah Alur bila rombongan terus menumpuk.'
    else
      Adv := 'Monitor queue build-up. Keep a Flow Marshal ready if density rises.';
  end;

  AHasIssue := (Adv <> '');
  if not AHasIssue then
  begin
    if IsID then
      Adv := 'Operasional lokasi terkendali. Tidak ada tindakan darurat yang diperlukan.'
    else
      Adv := 'Location operations are stable. No urgent action required.';
  end;
  AAdviceTxt := Adv;
end;

procedure TFrameInspector.BuildCorridorReport(ACorr: TCorridorID;
  const AState: TSimState; const AScenario: TScenarioConfig;
  out ATitle, AStatusTxt, AMetricsTxt, AAdviceTxt: string;
  out AAccentCol, AStatusCol: TColor; out AHasIssue: Boolean);
var
  Cr: TCorridorRuntime;
  BrokenCnt, I: Integer;
  LaneTxt, Adv: string;
begin
  Cr := AState.Corridors[ACorr];
  ATitle := TrSafe(AScenario.Corridors[ACorr].LabelKey, UpperCase(CorridorIDToStr(ACorr)));
  AStatusTxt := StatusToLabel(Cr.StatusLevel);
  AStatusCol := StatusToColor(Cr.StatusLevel);
  AAccentCol := AStatusCol;

  BrokenCnt := 0;
  for I := 0 to MAX_TOTAL_BUSES - 1 do
    if AState.Buses[I].Active and
       (AState.Buses[I].CurrentCorridor = ACorr) and
       (AState.Buses[I].State = bsBreakdown) then
      Inc(BrokenCnt);

  if Cr.PriorityLaneTimerMin > 0.0 then
  begin
    if IsID then
      LaneTxt := Format('Jalur Prioritas (%.0f mnt)', [Cr.PriorityLaneTimerMin])
    else
      LaneTxt := Format('Priority Lane (%.0f min)', [Cr.PriorityLaneTimerMin]);
  end
  else if Cr.CapOverride > 0 then
  begin
    if IsID then
      LaneTxt := 'Penyempitan / Gangguan Lajur'
    else
      LaneTxt := 'Lane Restriction / Bottleneck';
  end
  else
  begin
    if IsID then LaneTxt := 'Normal' else LaneTxt := 'Normal';
  end;

  if IsID then
    AMetricsTxt := Format(
      'Armada Aktif: %d / %d bus (%.0f%%)' + LineEnding +
      'Kondisi Lajur: %s' + LineEnding +
      'Bus Mogok di Koridor: %d',
      [Cr.ActiveBusCount, Cr.EffectiveCap, Cr.Density01 * 100.0, LaneTxt, BrokenCnt])
  else
    AMetricsTxt := Format(
      'Active Fleet: %d / %d buses (%.0f%%)' + LineEnding +
      'Lane Status: %s' + LineEnding +
      'Broken Buses: %d',
      [Cr.ActiveBusCount, Cr.EffectiveCap, Cr.Density01 * 100.0, LaneTxt, BrokenCnt]);

  Adv := '';
  if BrokenCnt > 0 then
  begin
    if IsID then
      Adv := Format('Ada %d bus mogok menghambat arus. Gunakan PKO: Derek Prioritas (-%d PKO).', [
        BrokenCnt, PKO_COST_QUICK_TOW])
    else
      Adv := Format('%d broken bus(es) slowing traffic. Use PKO: Quick Tow (-%d PKO).', [
        BrokenCnt, PKO_COST_QUICK_TOW]);
  end
  else if (Cr.StatusLevel in [slCritical, slEmergency]) or (Cr.CapOverride > 0) then
  begin
    if (ACorr = crZM) and (not AState.MururEnabled) then
    begin
      if IsID then
        Adv := Format('Koridor Z-M padat! Buka Jalur Prioritas (-%d PKO) atau aktifkan Murur Risti.', [
          PKO_COST_PRIORITY_LANE])
      else
        Adv := Format('Z-M corridor congested! Open Priority Lane (-%d PKO) or enable Murur Risti.', [
          PKO_COST_PRIORITY_LANE]);
    end
    else
    begin
      if IsID then
        Adv := Format('Arus koridor tersendat. Gunakan PKO: Jalur Prioritas (-%d PKO) untuk mengurai.', [
          PKO_COST_PRIORITY_LANE])
      else
        Adv := Format('Corridor flow is congested. Use PKO: Priority Lane (-%d PKO) to clear.', [
          PKO_COST_PRIORITY_LANE]);
    end;
  end
  else if Cr.StatusLevel = slCaution then
  begin
    if IsID then
      Adv := 'Volume bus mulai meningkat. Jaga jeda keberangkatan agar tidak terjadi kemacetan.'
    else
      Adv := 'Bus volume rising. Balance fleet allocation to prevent gridlock.';
  end;

  AHasIssue := (Adv <> '');
  if not AHasIssue then
  begin
    if IsID then
      Adv := 'Arus lalu lintas koridor lancar dan terkendali.'
    else
      Adv := 'Corridor traffic is flowing smoothly.';
  end;
  AAdviceTxt := Adv;
end;

procedure TFrameInspector.BuildMaktabReport(AMaktab: TMaktabID;
  const AState: TSimState; const AScenario: TScenarioConfig;
  out ATitle, AStatusTxt, AMetricsTxt, AAdviceTxt: string;
  out AAccentCol, AStatusCol: TColor; out AHasIssue: Boolean);
var
  Mk: TMaktabRuntime;
  StamI, RemGroups: Integer;
  Adv: string;
begin
  Mk := AState.Maktabs[AMaktab];
  ATitle := TrSafe(AScenario.Maktabs[AMaktab].NameKey, 'Maktab ' + MaktabIDToStr(AMaktab));
  AAccentCol := MaktabToColor(AMaktab);

  StamI := Round(Mk.AvgStamina);
  AStatusCol := StaminaToColor(Mk.AvgStamina);
  if StamI >= 75 then
    AStatusTxt := StatusToLabel(slSafe)
  else if StamI >= 58 then
    AStatusTxt := StatusToLabel(slCaution)
  else if StamI >= 40 then
    AStatusTxt := StatusToLabel(slCritical)
  else
    AStatusTxt := StatusToLabel(slEmergency);

  RemGroups := Max(0, Mk.TotalGroups - Mk.MovedGroups);

  if IsID then
    AMetricsTxt := Format(
      'Armada Bus: %d unit  |  Stamina: %d%%' + LineEnding +
      'Progres Rombongan: %d / %d (Sisa: %d)' + LineEnding +
      'Sorot Risti: %s',
      [Mk.ActiveBusCount, StamI, Mk.MovedGroups, Mk.TotalGroups, RemGroups,
       BoolToStr(Mk.HighlightRisti, 'Aktif', 'Nonaktif')])
  else
    AMetricsTxt := Format(
      'Active Fleet: %d buses  |  Stamina: %d%%' + LineEnding +
      'Group Progress: %d / %d (Left: %d)' + LineEnding +
      'Risti Highlight: %s',
      [Mk.ActiveBusCount, StamI, Mk.MovedGroups, Mk.TotalGroups, RemGroups,
       BoolToStr(Mk.HighlightRisti, 'On', 'Off')]);

  Adv := '';
  if StamI < 58 then
  begin
    if IsID then
      Adv := 'Stamina jemaah menurun! Aktifkan Unit Hidrasi, Sorot Risti, & pertimbangkan +1 Bus.'
    else
      Adv := 'Pilgrim stamina is dropping! Activate Hydration, Highlight Risti, & consider +1 Bus.';
  end
  else if (RemGroups > 0) and (Mk.ActiveBusCount <= 6) then
  begin
    if IsID then
      Adv := 'Armada maktab terbatas. Klik +1 Bus untuk mengalihkan bus dari maktab paling longgar.'
    else
      Adv := 'Limited bus fleet. Click +1 Bus to reallocate from the least busy maktab.';
  end
  else if (AState.Nodes[ndMina].ACFailureMin > 0.0) and
          (AState.Nodes[ndMina].ACFailureMaktab = AMaktab) then
  begin
    if IsID then
      Adv := 'Tenda Mina maktab ini mengalami gangguan AC. Aktifkan Hidrasi & siagakan Tim Medis.'
    else
      Adv := 'Mina tent AC failure for this maktab. Activate Hydration & standby Medical Team.';
  end;

  AHasIssue := (Adv <> '');
  if not AHasIssue then
  begin
    if IsID then
      Adv := 'Kondisi maktab stabil. Lanjutkan pemantauan perpindahan rombongan.'
    else
      Adv := 'Maktab status is stable. Continue monitoring group movement.';
  end;
  AAdviceTxt := Adv;
end;

procedure TFrameInspector.UpdateFromState(const AState: TSimState;
  const AScenario: TScenarioConfig; AForce: Boolean);
var
  KindTxt, TitleTxt, StatusTxt, MetricsTxt, AdviceTxt, AdvHdr, Sig: string;
  AccentCol, StatusCol: TColor;
  HasIssue: Boolean;
begin
  if AState.SelectionKind = skNone then
  begin
    if Visible then
      Visible := False;
    Exit;
  end;

  if AForce then
    FFirstSync := True;

  case AState.SelectionKind of
    skNode:
      begin
        if IsID then KindTxt := 'INSPEKSI SIMPUL' else KindTxt := 'NODE INSPECTOR';
        BuildNodeReport(AState.SelectedNode, AState, AScenario,
          TitleTxt, StatusTxt, MetricsTxt, AdviceTxt, AccentCol, StatusCol, HasIssue);
      end;
    skCorridor:
      begin
        if IsID then KindTxt := 'INSPEKSI KORIDOR' else KindTxt := 'CORRIDOR INSPECTOR';
        BuildCorridorReport(AState.SelectedCorridor, AState, AScenario,
          TitleTxt, StatusTxt, MetricsTxt, AdviceTxt, AccentCol, StatusCol, HasIssue);
      end;
    skMaktab:
      begin
        if IsID then KindTxt := 'INSPEKSI MAKTAB' else KindTxt := 'MAKTAB INSPECTOR';
        BuildMaktabReport(AState.SelectedMaktab, AState, AScenario,
          TitleTxt, StatusTxt, MetricsTxt, AdviceTxt, AccentCol, StatusCol, HasIssue);
      end;
  else
    Exit;
  end;

  if HasIssue then
  begin
    if IsID then AdvHdr := 'SARAN TINDAKAN' else AdvHdr := 'RECOMMENDED ACTION';
  end
  else
  begin
    if IsID then AdvHdr := 'STATUS LAPANGAN' else AdvHdr := 'FIELD STATUS';
  end;

  Sig := KindTxt + '|' + TitleTxt + '|' + StatusTxt + '|' + MetricsTxt + '|' +
         AdvHdr + '|' + AdviceTxt;

  if FFirstSync or (Sig <> FLastSig) then
  begin
    FLastSig := Sig;
    lblKindBadge.Caption := KindTxt;
    lblTitle.Caption := TitleTxt;
    lblStatusBadge.Caption := StatusTxt;
    lblMetrics.Caption := MetricsTxt;
    lblAdviceHeader.Caption := AdvHdr;
    lblAdvice.Caption := AdviceTxt;
  end;

  if FFirstSync or (AccentCol <> FLastAccentCol) then
  begin
    FLastAccentCol := AccentCol;
    pnlAccent.Color := AccentCol;
  end;

  if FFirstSync or (StatusCol <> FLastStatusCol) then
  begin
    FLastStatusCol := StatusCol;
    lblStatusBadge.Font.Color := StatusCol;
    if HasIssue then
      lblAdviceHeader.Font.Color := StatusCol
    else
      lblAdviceHeader.Font.Color := CL_STATUS_SAFE;
  end;

  FFirstSync := False;
end;

procedure TFrameInspector.PositionNearRect(const AAnchorRect: TRect;
  AHostW, AHostH: Integer; AMargin: Integer);
const
  GAP = 12;
var
  NewX, NewY, MaxX, MaxY: Integer;
begin
  if (AHostW <= 0) or (AHostH <= 0) then
    Exit;

  // Prioritas 1: sebelah kanan objek; jika sempit, geser ke sebelah kiri
  if (AAnchorRect.Right + GAP + Width + AMargin) <= AHostW then
    NewX := AAnchorRect.Right + GAP
  else if (AAnchorRect.Left - GAP - Width) >= AMargin then
    NewX := AAnchorRect.Left - GAP - Width
  else
    NewX := ((AAnchorRect.Left + AAnchorRect.Right) div 2) - (Width div 2);

  // Sejajarkan vertikal terhadap tengah objek
  NewY := ((AAnchorRect.Top + AAnchorRect.Bottom) div 2) - (Height div 2);

  // Pastikan tidak keluar dari batas pnlMapHost
  MaxX := Max(AMargin, AHostW - Width - AMargin);
  MaxY := Max(AMargin, AHostH - Height - AMargin);

  Left := EnsureRange(NewX, AMargin, MaxX);
  Top  := EnsureRange(NewY, AMargin, MaxY);
end;

procedure TFrameInspector.btnCloseClick(Sender: TObject);
begin
  Visible := False;
  if Assigned(FOnCloseRequest) then
    FOnCloseRequest(Self);
end;

end.
