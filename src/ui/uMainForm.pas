unit uMainForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, Buttons, LCLType, Menus,LCLIntf,  UnitAbout,
  uMasyairConst, uMasyairTypes, uConfigLoader, uLocaleManager,
  uSimEngine, uAudioManager, uLogbookStore, uThemePalette, uTopoLayout,
  uTopoHitTest, uTopoRenderer, uFrameTopBar, uFrameMaktabCard,
  uFrameQualityChart, uFrameActionBar, uFrameNotifyStack, uFrameInspector,
  uFrameDispatchLog, uFormScenarioSelect, uFormLogbook, uFormEventDialog,
  uFormDebrief;

type

  { TMainForm }

  TMainForm = class(TForm)
    btnFilterRisti: TSpeedButton;
    btnResetSession: TSpeedButton;
    lblSidebarTitle: TLabel;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    mnTutorialEn: TMenuItem;
    mnAbout: TMenuItem;
    mnExportLog: TMenuItem;
    mnOpenLogbook: TMenuItem;
    mnSelectScenario: TMenuItem;
    mnTerminate: TMenuItem;
    mnToggleLog: TMenuItem;
    pbMap: TPaintBox;
    pnlActionHost: TPanel;
    pnlLogHost: TPanel;
    pnlMainArea: TPanel;
    pnlMapHost: TPanel;
    pnlSidebar: TPanel;
    pnlSidebarHeader: TPanel;
    pnlTopHost: TPanel;
    Separator1: TMenuItem;
    Separator2: TMenuItem;
    Separator3: TMenuItem;
    shpSidebarRight: TShape;
    tmrMainLoop: TTimer;
    procedure btnFilterRistiClick(Sender: TObject);
    procedure btnResetSessionClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure MenuItem3Click( Sender: TObject) ;
    procedure mnAboutClick( Sender: TObject) ;
    procedure mnSelectScenarioClick( Sender: TObject) ;
    procedure mnTerminateClick( Sender: TObject) ;
    procedure mnTutorialEnClick( Sender: TObject) ;
    procedure pbMapMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure pbMapMouseLeave(Sender: TObject);
    procedure pbMapMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure pbMapPaint(Sender: TObject);
    procedure pbMapResize(Sender: TObject);
    procedure tmrMainLoopTimer(Sender: TObject);
  private
    FBaseDir: string;
    FConfig: TAppConfig;
    FBaseScenario: TScenarioConfig;
    FScenario: TScenarioConfig;
    FActivePreset: TScenarioPreset;
    FEventsCfg: TEventDirectorConfig;

    FLocale: TLocaleManager;
    FEngine: TSimEngine;
    FAudio: TAudioManager;
    FLogbook: TLogbookStore;
    FRenderer: TTopoRenderer;

    FFrameTopBar: TFrameTopBar;
    FMaktabCards: array[TMaktabID] of TFrameMaktabCard;
    FFrameQualityChart: TFrameQualityChart;
    FFrameActionBar: TFrameActionBar;
    FFrameNotify: TFrameNotifyStack;
    FFrameInspector: TFrameInspector;
    FFrameDispatchLog: TFrameDispatchLog;
    FBtnToggleInspector: TSpeedButton;
    FBtnToggleLog: TSpeedButton;
    FInspectorEnabled: Boolean;

    // Cache status lapangan untuk mendeteksi transisi eskalasi/pemulihan ke Log Radio
    FLastNodeStatus: array[TNodeID] of TStatusLevel;
    FLastCorrStatus: array[TCorridorID] of TStatusLevel;

    FTelemetry: array of TTelemetryPoint;
    FCrisisSnapshotJSON: string;
    FLastHoverHit: THitTestResult;

    FLastTickMs: QWord;
    FAnimTimeSec: Double;
    FSimAccumMin: Double;
    FCurrentFPS: Single;
    FIsInitialized: Boolean;
    FInModalDialog: Boolean;

    procedure SetupFrames;
    procedure ApplyTheme;
    procedure RefreshLocaleAll;
    procedure ApplyScenarioPreset(APreset: TScenarioPreset);
    function PresetToScenarioID(APreset: TScenarioPreset): string; inline;
    procedure StartNewSession;
    procedure SyncAllUI(AForce: Boolean = False);
    procedure PlayUISfx(AKind: TSfxKind); inline;
    procedure ResetStatusTrackers;
    procedure PollFieldEscalations;
    procedure LogDispatch(ASeverity: TStatusLevel; const AMessage: string;
      ATargetKind: TSelectionKind = skNone; ANode: TNodeID = ndMuzdalifah;
      ACorr: TCorridorID = crZM; AMaktab: TMaktabID = mkA);
    function RectFToRect(const AR: TRectF): TRect; inline;
    function GetSelectionAnchorRect: TRect;
    procedure ShowInspectorNear(const AAnchorRect: TRect);
    procedure HideInspector; inline;
    function GetTargetNodeForAction: TNodeID; inline;
    function HasCriticalAlert: Boolean;

    // Handler dari Frame UI & Menu Utama
    procedure HandleTogglePause(Sender: TObject);
    procedure HandleSpeedSelected(Sender: TObject; ASpeed: Integer);
    procedure HandleToggleMute(Sender: TObject);
    procedure HandleToggleLang(Sender: TObject);
    procedure HandleOpenGlossary(Sender: TObject);
    procedure HandleOpenAbout(Sender: TObject);
    procedure HandleTerminate(Sender: TObject);

    procedure HandleSelectMaktab(Sender: TObject; AMaktab: TMaktabID);
    procedure HandleToggleHighlightRisti(Sender: TObject; AMaktab: TMaktabID);

    procedure HandleAddBus(Sender: TObject);
    procedure HandleToggleMurur(Sender: TObject);
    procedure HandleDeployMarshal(Sender: TObject);
    procedure HandleDeployMedical(Sender: TObject);
    procedure HandleDispatchAmbulance(Sender: TObject);
    procedure HandleActivateHydration(Sender: TObject);
    procedure HandlePKOAction(Sender: TObject; AAction: TPKOActionType);

    procedure HandleNotifyClick(Sender: TObject; const ACard: TNotifyCard);
    procedure HandleInspectorClose(Sender: TObject);
    procedure HandleToggleInspector(Sender: TObject);

    procedure HandleOpenScenarioSelect(Sender: TObject);
    procedure HandleOpenLogbook(Sender: TObject);
    procedure HandleToggleDispatchLog(Sender: TObject);
    procedure HandleDispatchLogClose(Sender: TObject);
    procedure HandleDispatchEntryClick(Sender: TObject;
      const AEntry: TDispatchLogEntry);
    procedure HandleExportDispatchLog(Sender: TObject);

    // Handler dari TSimEngine
    procedure HandleEngineEventTriggered(Sender: TObject; AEventIdx: Integer);
    procedure HandleEnginePhaseChanged(Sender: TObject; APhase: TSimPhase;
      ANeedSnapshot: Boolean);
    procedure HandleEngineTelemetryReady(Sender: TObject;
      const APoint: TTelemetryPoint);
    procedure HandleEngineSfxRequest(Sender: TObject; ASfx: TSfxKind);
    procedure HandleEngineFinished(Sender: TObject; AOutcome: TOutcomeGrade);
  public
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

const
  MAX_STEPS_PER_TICK = 12;
  MAX_TELEMETRY_PTS  = 600;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FIsInitialized := False;
  FInModalDialog := False;
  FInspectorEnabled := True;
  FActivePreset := spStandard;
  FBaseDir := ExtractFilePath(ParamStr(0));
  FillChar(FLastHoverHit, SizeOf(FLastHoverHit), 0);
  SetLength(FTelemetry, 0);
  FCrisisSnapshotJSON := '';

  DoubleBuffered := True;
  pnlMapHost.DoubleBuffered := True;
  KeyPreview := True;

  // 1. Muat Konfigurasi, Lokalisasi, Skenario, & Gangguan
  LoadAppConfig(FBaseDir, FConfig);

  FLocale := TLocaleManager.Create(FBaseDir);
  FLocale.LoadLanguage(FConfig.Language);

  LoadScenarioConfig(FBaseDir, FConfig.ActiveScenario, FBaseScenario);
  ApplyScenarioPreset(FActivePreset);
  LoadEventDirectorConfig(FBaseDir, FConfig.EventsFile, FEventsCfg);

  // 2. Inisialisasi Audio, Mesin Simulasi, Renderer Peta, & Buku Catatan Operasi
  FAudio := TAudioManager.Create(FBaseDir);
  FAudio.Initialize(FConfig, Handle);

  FEngine := TSimEngine.Create(FLocale);
  FEngine.OnEventTriggered := @HandleEngineEventTriggered;
  FEngine.OnPhaseChanged   := @HandleEnginePhaseChanged;
  FEngine.OnTelemetryReady := @HandleEngineTelemetryReady;
  FEngine.OnSfxRequest     := @HandleEngineSfxRequest;
  FEngine.OnSimFinished    := @HandleEngineFinished;

  FRenderer := TTopoRenderer.Create(FLocale);
  FRenderer.Configure(FConfig);

  FLogbook := TLogbookStore.Create(FBaseDir);

  // 3. Bangun & pasang seluruh Frame GUI serta Menu Utama
  SetupFrames;
  mnSelectScenario.OnClick := @HandleOpenScenarioSelect;
  mnToggleLog.OnClick      := @HandleToggleDispatchLog;
  mnExportLog.OnClick      := @HandleExportDispatchLog;
  mnOpenLogbook.OnClick    := @HandleOpenLogbook;
  mnTerminate.OnClick      := @HandleTerminate;
 // MenuItem3.OnClick        := @HandleOpenGlossary;
 // mnAbout.OnClick          := @HandleOpenAbout;

  ApplyTheme;
  RefreshLocaleAll;

  // 4. Mulai sesi awal
  StartNewSession;

  FLastTickMs := GetTickCount64;
  FAnimTimeSec := 0.0;
  FSimAccumMin := 0.0;
  FCurrentFPS := 30.0;
  FIsInitialized := True;

  tmrMainLoop.Interval := Max(16, Round(1000.0 / Max(15, FConfig.TargetFPSActive)));
  tmrMainLoop.Enabled := True;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  if not FIsInitialized then
    Exit;

  FRenderer.Resize(pbMap.Width, pbMap.Height);
  FRenderer.Render(FEngine.State, FEngine.Scenario, FAnimTimeSec, FCurrentFPS);
  pbMap.Invalidate;

  FAudio.StartAmbience(FEngine.State.Paused);
end;

procedure TMainForm.MenuItem3Click( Sender: TObject) ;
begin
  OpenDocument(ExtractFilePath(Application.ExeName) + 'asset/help/MasyairOps_TutorialID.pdf');
end;

procedure TMainForm.mnAboutClick( Sender: TObject) ;
var
  WasPaused, Chosen: Boolean;
  FAbout : TFormAbout;
begin
  if FEngine = nil then
    Exit;

  PlayUISfx(sfxClick);
  WasPaused := FEngine.State.Paused;
  FEngine.SetPaused(True);
  FAudio.SetPausedMode(True);
  try
  FAbout := TFormAbout.Create(self);
  FAbout.ShowModal;
  finally
    begin
        FAbout.Free;
        FEngine.SetPaused(false);
        FAudio.SetPausedMode(false);
    end;


  end;



end;

procedure TMainForm.mnSelectScenarioClick( Sender: TObject) ;
begin

end;

procedure TMainForm.mnTerminateClick( Sender: TObject) ;
begin
   FormDestroy(sender);
   Application.Terminate;
end;

procedure TMainForm.mnTutorialEnClick( Sender: TObject) ;
begin
    OpenDocument(ExtractFilePath(Application.ExeName) + 'asset/help/MasyairOps_TutorialEN.pdf');
end;

procedure TMainForm.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  tmrMainLoop.Enabled := False;
  CloseAction := caFree;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  tmrMainLoop.Enabled := False;
  SetLength(FTelemetry, 0);
  FreeAndNil(FRenderer);
  FreeAndNil(FEngine);
  FreeAndNil(FAudio);
  FreeAndNil(FLogbook);
  FreeAndNil(FLocale);
end;

procedure TMainForm.SetupFrames;
var
  Mk: TMaktabID;
  CardTop: Integer;
begin
  // Top Bar
  FFrameTopBar := TFrameTopBar.Create(Self);
  FFrameTopBar.Parent := pnlTopHost;
  FFrameTopBar.Align := alClient;
  FFrameTopBar.Initialize(FLocale, FConfig);
  FFrameTopBar.OnTogglePause   := @HandleTogglePause;
  FFrameTopBar.OnSpeedSelected := @HandleSpeedSelected;
  FFrameTopBar.OnToggleMute    := @HandleToggleMute;
  FFrameTopBar.OnToggleLang    := @HandleToggleLang;
  FFrameTopBar.OnOpenGlossary  := @HandleOpenGlossary;

  // Tombol Toggle Popup Informasi Objek (I) di Header Sidebar
  FBtnToggleInspector := TSpeedButton.Create(Self);
  FBtnToggleInspector.Parent := pnlSidebarHeader;
  FBtnToggleInspector.Left := btnResetSession.Left - 28;
  FBtnToggleInspector.Top := btnResetSession.Top;
  FBtnToggleInspector.Width := btnResetSession.Width;
  FBtnToggleInspector.Height := btnResetSession.Height;
  FBtnToggleInspector.Anchors := [akTop, akRight];
  FBtnToggleInspector.GroupIndex := 2;
  FBtnToggleInspector.AllowAllUp := True;
  FBtnToggleInspector.Down := FInspectorEnabled;
  FBtnToggleInspector.Flat := True;
  FBtnToggleInspector.Caption := 'I';
  FBtnToggleInspector.Font.Assign(btnFilterRisti.Font);
  FBtnToggleInspector.ShowHint := True;
  FBtnToggleInspector.OnClick := @HandleToggleInspector;

  // Tombol Toggle Radio Lapangan & Log Kronologi (L) di Header Sidebar
  FBtnToggleLog := TSpeedButton.Create(Self);
  FBtnToggleLog.Parent := pnlSidebarHeader;
  FBtnToggleLog.Left := FBtnToggleInspector.Left - 26;
  FBtnToggleLog.Top := btnResetSession.Top;
  FBtnToggleLog.Width := btnResetSession.Width;
  FBtnToggleLog.Height := btnResetSession.Height;
  FBtnToggleLog.Anchors := [akTop, akRight];
  FBtnToggleLog.GroupIndex := 3;
  FBtnToggleLog.AllowAllUp := True;
  FBtnToggleLog.Down := pnlLogHost.Visible;
  FBtnToggleLog.Flat := True;
  FBtnToggleLog.Caption := 'L';
  FBtnToggleLog.Font.Assign(btnFilterRisti.Font);
  FBtnToggleLog.ShowHint := True;
  FBtnToggleLog.OnClick := @HandleToggleDispatchLog;

  // 3 Kartu Maktab di Sidebar Kiri
  CardTop := pnlSidebarHeader.Height + 6;
  for Mk := Low(TMaktabID) to High(TMaktabID) do
  begin
    FMaktabCards[Mk] := TFrameMaktabCard.Create(Self);
    FMaktabCards[Mk].Name := 'FrameMaktabCard_' + MaktabIDToStr(Mk);
    FMaktabCards[Mk].Parent := pnlSidebar;
    FMaktabCards[Mk].Left := 12;
    FMaktabCards[Mk].Top := CardTop;
    FMaktabCards[Mk].Width := pnlSidebar.Width - 25;
    FMaktabCards[Mk].Height := 136;
    FMaktabCards[Mk].Anchors := [akTop, akLeft, akRight];
    FMaktabCards[Mk].Initialize(Mk, FLocale, FConfig);
    FMaktabCards[Mk].OnSelectMaktab := @HandleSelectMaktab;
    FMaktabCards[Mk].OnToggleHighlightRisti := @HandleToggleHighlightRisti;
    Inc(CardTop, 146);
  end;

  // Grafik Tren Kualitas Operasi di Sisa Ruang Sidebar Kiri
  FFrameQualityChart := TFrameQualityChart.Create(Self);
  FFrameQualityChart.Parent := pnlSidebar;
  FFrameQualityChart.Left := 12;
  FFrameQualityChart.Top := CardTop;
  FFrameQualityChart.Width := pnlSidebar.Width - 25;
  FFrameQualityChart.Height := Max(110, pnlSidebar.ClientHeight - CardTop - 12);
  FFrameQualityChart.Anchors := [akTop, akLeft, akRight, akBottom];
  FFrameQualityChart.Initialize(FLocale, FConfig);

  // Panel Aksi Kontekstual Bawah
  FFrameActionBar := TFrameActionBar.Create(Self);
  FFrameActionBar.Parent := pnlActionHost;
  FFrameActionBar.Align := alClient;
  FFrameActionBar.Initialize(FLocale, FConfig);
  FFrameActionBar.OnAddBus            := @HandleAddBus;
  FFrameActionBar.OnToggleMurur       := @HandleToggleMurur;
  FFrameActionBar.OnDeployMarshal     := @HandleDeployMarshal;
  FFrameActionBar.OnDeployMedical     := @HandleDeployMedical;
  FFrameActionBar.OnDispatchAmbulance := @HandleDispatchAmbulance;
  FFrameActionBar.OnActivateHydration := @HandleActivateHydration;
  FFrameActionBar.OnPKOAction         := @HandlePKOAction;

  // Panel Radio Lapangan & Log Kronologi (docked di atas Action Bar saat aktif)
  FFrameDispatchLog := TFrameDispatchLog.Create(Self);
  FFrameDispatchLog.Parent := pnlLogHost;
  FFrameDispatchLog.Align := alClient;
  FFrameDispatchLog.Initialize(FLocale, FConfig);
  FFrameDispatchLog.OnEntryClick    := @HandleDispatchEntryClick;
  FFrameDispatchLog.OnExportRequest := @HandleExportDispatchLog;
  FFrameDispatchLog.OnCloseRequest  := @HandleDispatchLogClose;

  // Tumpukan Notifikasi Mengambang di Pojok Kanan Atas Peta
  FFrameNotify := TFrameNotifyStack.Create(Self);
  FFrameNotify.Parent := pnlMapHost;
  FFrameNotify.Width := 204;
  FFrameNotify.Top := 14;
  FFrameNotify.Left := pnlMapHost.ClientWidth - FFrameNotify.Width - 14;
  FFrameNotify.Anchors := [akTop, akRight];
  FFrameNotify.Initialize(FConfig);
  FFrameNotify.OnNotifyClick := @HandleNotifyClick;

  // Panel Inspektor Mengambang (muncul tepat di sebelah objek yang diklik)
  FFrameInspector := TFrameInspector.Create(Self);
  FFrameInspector.Parent := pnlMapHost;
  FFrameInspector.Visible := False;
  FFrameInspector.Initialize(FLocale, FConfig);
  FFrameInspector.OnCloseRequest := @HandleInspectorClose;
end;

procedure TMainForm.ApplyTheme;
begin
  Color := CL_CHROME_BG;
  pnlTopHost.Color := CL_PANEL_BG;
  pnlSidebar.Color := CL_PANEL_BG;
  pnlSidebarHeader.Color := CL_PANEL_BG;
  pnlMainArea.Color := CL_MAP_BG;
  pnlMapHost.Color := CL_MAP_BG;
  pnlLogHost.Color := CL_MAP_BG;
  pnlActionHost.Color := CL_MAP_BG;

  shpSidebarRight.Brush.Color := CL_BORDER_SUBTLE;
  shpSidebarRight.Pen.Color := CL_BORDER_SUBTLE;

  Font.Name := FConfig.FontName;
  Font.Color := CL_TEXT_PRIMARY;
  lblSidebarTitle.Font.Name := FConfig.FontName;
  lblSidebarTitle.Font.Color := CL_TEXT_PRIMARY;
end;

procedure TMainForm.ApplyScenarioPreset(APreset: TScenarioPreset);
var
  Mk: TMaktabID;
  I: Integer;
begin
  FActivePreset := APreset;
  FScenario := FBaseScenario;
  // Salin array dinamis secara terpisah agar FBaseScenario tidak ikut termodifikasi
  FScenario.Phases := Copy(FBaseScenario.Phases);
  FScenario.TempCurve := Copy(FBaseScenario.TempCurve);

  case APreset of
    spExtremeHeat:
      begin
        // Suhu gurun lebih terik (+3.0°C), stok Air lebih ketat, stamina turun sedikit lebih cepat
        for I := 0 to High(FScenario.TempCurve) do
          FScenario.TempCurve[I].TempC := FScenario.TempCurve[I].TempC + 3.0;
        FScenario.InitialHydration :=
          Max(60, Round(FBaseScenario.InitialHydration * 0.80));
        FScenario.GroupProfiles[gtRegular].OpenHeatStaminaLossPerHr :=
          FBaseScenario.GroupProfiles[gtRegular].OpenHeatStaminaLossPerHr * 1.15;
        FScenario.GroupProfiles[gtRisti].OpenHeatStaminaLossPerHr :=
          FBaseScenario.GroupProfiles[gtRisti].OpenHeatStaminaLossPerHr * 1.15;
        FScenario.Nodes[ndArafah].ComfortCap :=
          Max(60, Round(FBaseScenario.Nodes[ndArafah].ComfortCap * 0.92));
        FScenario.Nodes[ndMuzdalifah].ComfortCap :=
          Max(55, Round(FBaseScenario.Nodes[ndMuzdalifah].ComfortCap * 0.92));
        FScenario.Nodes[ndMina].ComfortCap :=
          Max(120, Round(FBaseScenario.Nodes[ndMina].ComfortCap * 0.92));
      end;
    spFleetCrisis:
      begin
        // PKO terbatas, kapasitas Z-M lebih ketat, lebih banyak bus lelah, & batas nyaman ketat
        FScenario.InitialPKO :=
          Max(55, Round(FBaseScenario.InitialPKO * 0.75));
        FScenario.Corridors[crZM].ParallelCap :=
          Max(5, FBaseScenario.Corridors[crZM].ParallelCap - 1);
        FScenario.FatiguedBusCount :=
          Min(INITIAL_ACTIVE_BUSES - 6, FBaseScenario.FatiguedBusCount + 3);
        FScenario.Nodes[ndMuzdalifah].ComfortCap :=
          Max(55, Round(FBaseScenario.Nodes[ndMuzdalifah].ComfortCap * 0.85));
        FScenario.Nodes[ndMina].ComfortCap :=
          Max(120, Round(FBaseScenario.Nodes[ndMina].ComfortCap * 0.88));
        for Mk := Low(TMaktabID) to High(TMaktabID) do
          FScenario.Maktabs[Mk].MinaComfortCap :=
            Max(24, Round(FBaseScenario.Maktabs[Mk].MinaComfortCap * 0.88));
      end;
  end;
end;

function TMainForm.PresetToScenarioID(APreset: TScenarioPreset): string;
begin
  case APreset of
    spExtremeHeat: Result := 'extreme_heat';
    spFleetCrisis: Result := 'fleet_crisis';
  else
    Result := 'standard';
  end;
end;

procedure TMainForm.RefreshLocaleAll;
var
  Mk: TMaktabID;
  BaseTitle: string;
begin
  BaseTitle := FLocale.Tr('app.window_title');
  if BaseTitle = 'app.window_title' then
    BaseTitle := 'Masyair Ops: Simulasi Operator Armuzna';

  if FActivePreset = spStandard then
    Caption := BaseTitle
  else
    Caption := BaseTitle + ' [' + ScenarioPresetToName(FActivePreset, FLocale.IsIndonesian) + ']';

  lblSidebarTitle.Caption := FLocale.Tr('sidebar.title');
  if lblSidebarTitle.Caption = 'sidebar.title' then
    lblSidebarTitle.Caption := 'MAKTAB SEKTOR';

  btnResetSession.Hint := FLocale.Tr('sidebar.reset_hint');
  btnFilterRisti.Hint := FLocale.Tr('sidebar.filter_risti_hint');

  if FBtnToggleInspector <> nil then
  begin
    if FLocale.IsIndonesian then
      FBtnToggleInspector.Hint := 'Tampilkan / Sembunyikan Popup Info Objek (I)'
    else
      FBtnToggleInspector.Hint := 'Show / Hide Object Info Popup (I)';
  end;

  if FBtnToggleLog <> nil then
  begin
    if FLocale.IsIndonesian then
      FBtnToggleLog.Hint := 'Buka / Tutup Radio Lapangan & Log Kronologi (L)'
    else
      FBtnToggleLog.Hint := 'Open / Close Field Radio & Dispatch Log (L)';
  end;

  if FLocale.IsIndonesian then
  begin
    mnSelectScenario.Caption := 'Pilih Skenario... (S)';
    mnToggleLog.Caption      := 'Radio && Log Kronologi (L)';
    mnExportLog.Caption      := 'Ekspor Log Kronologi...';
    mnOpenLogbook.Caption    := 'Buku Catatan && Rekor... (B)';
    mnTerminate.Caption      := 'Keluar';
    MenuItem3.Caption        := 'Panduan dan Glossary (Indonesia)';
    mnTutorialEn.Caption     := 'Panduan dan Glossary (English)';
    mnAbout.Caption          := 'Tentang Masyair Ops';
  end
  else
  begin
    mnSelectScenario.Caption := 'Select Scenario... (S)';
    mnToggleLog.Caption      := 'Field Radio && Dispatch Log (L)';
    mnExportLog.Caption      := 'Export Dispatch Log...';
    mnOpenLogbook.Caption    := 'Logbook && Best Records... (B)';
    mnTerminate.Caption      := 'Exit';
    MenuItem3.Caption        := 'Guide && Glossary (Indonesia)';
    mnTutorialEn.Caption     := 'Guide && Glossary (English)';
    mnAbout.Caption          := 'About Masyair Ops';
  end;

  if FFrameTopBar <> nil then FFrameTopBar.RefreshLocale;
  for Mk := Low(TMaktabID) to High(TMaktabID) do
    if FMaktabCards[Mk] <> nil then
      FMaktabCards[Mk].RefreshLocale;
  if FFrameQualityChart <> nil then FFrameQualityChart.RefreshLocale;
  if FFrameActionBar <> nil then FFrameActionBar.RefreshLocale;
  if FFrameInspector <> nil then FFrameInspector.RefreshLocale;
  if FFrameDispatchLog <> nil then FFrameDispatchLog.RefreshLocale;
  if FEngine <> nil then FEngine.RefreshLocalizedText;
  if FRenderer <> nil then FRenderer.InvalidateStaticLayer;

  SyncAllUI(True);
end;

procedure TMainForm.ResetStatusTrackers;
var
  Nd: TNodeID;
  Cr: TCorridorID;
begin
  for Nd := Low(TNodeID) to High(TNodeID) do
    if FEngine <> nil then
      FLastNodeStatus[Nd] := FEngine.State.Nodes[Nd].StatusLevel
    else
      FLastNodeStatus[Nd] := slSafe;

  for Cr := Low(TCorridorID) to High(TCorridorID) do
    if FEngine <> nil then
      FLastCorrStatus[Cr] := FEngine.State.Corridors[Cr].StatusLevel
    else
      FLastCorrStatus[Cr] := slSafe;
end;

procedure TMainForm.LogDispatch(ASeverity: TStatusLevel; const AMessage: string;
  ATargetKind: TSelectionKind; ANode: TNodeID; ACorr: TCorridorID;
  AMaktab: TMaktabID);
begin
  if (FFrameDispatchLog = nil) or (FEngine = nil) then
    Exit;

  FFrameDispatchLog.AddEntry(
    FEngine.State.CurrentDay,
    FEngine.State.MinuteOfDay,
    ASeverity, AMessage, ATargetKind, ANode, ACorr, AMaktab);
end;

procedure TMainForm.PollFieldEscalations;
var
  Nd: TNodeID;
  Cr: TCorridorID;
  CurSev, PrevSev: TStatusLevel;
  LocName, Msg: string;
begin
  if (FEngine = nil) or (FFrameDispatchLog = nil) then
    Exit;

  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    CurSev := FEngine.State.Nodes[Nd].StatusLevel;
    PrevSev := FLastNodeStatus[Nd];
    if CurSev <> PrevSev then
    begin
      FLastNodeStatus[Nd] := CurSev;
      LocName := FLocale.Tr(FScenario.Nodes[Nd].NameKey);
      if (CurSev in [slCritical, slEmergency]) and (Ord(CurSev) > Ord(PrevSev)) then
      begin
        if FLocale.IsIndonesian then
          Msg := Format('[RADIO] %s eskalasi padat (%d/%d rombongan).', [
            LocName, FEngine.State.Nodes[Nd].GroupCount, FScenario.Nodes[Nd].ComfortCap])
        else
          Msg := Format('[RADIO] %s density escalation (%d/%d groups).', [
            LocName, FEngine.State.Nodes[Nd].GroupCount, FScenario.Nodes[Nd].ComfortCap]);
        LogDispatch(CurSev, Msg, skNode, Nd);
      end
      else if (CurSev = slSafe) and (PrevSev in [slCritical, slEmergency]) then
      begin
        if FLocale.IsIndonesian then
          Msg := Format('[RADIO] Kepadatan %s kembali terkendali.', [LocName])
        else
          Msg := Format('[RADIO] %s density stabilized.', [LocName]);
        LogDispatch(slSafe, Msg, skNode, Nd);
      end;
    end;
  end;

  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    CurSev := FEngine.State.Corridors[Cr].StatusLevel;
    PrevSev := FLastCorrStatus[Cr];
    if CurSev <> PrevSev then
    begin
      FLastCorrStatus[Cr] := CurSev;
      LocName := FLocale.Tr(FScenario.Corridors[Cr].LabelKey);
      if (CurSev in [slCritical, slEmergency]) and (Ord(CurSev) > Ord(PrevSev)) then
      begin
        if FLocale.IsIndonesian then
          Msg := Format('[RADIO] Koridor %s tersendat (%d/%d bus).', [
            LocName, FEngine.State.Corridors[Cr].ActiveBusCount,
            FEngine.State.Corridors[Cr].EffectiveCap])
        else
          Msg := Format('[RADIO] Corridor %s congested (%d/%d buses).', [
            LocName, FEngine.State.Corridors[Cr].ActiveBusCount,
            FEngine.State.Corridors[Cr].EffectiveCap]);
        LogDispatch(CurSev, Msg, skCorridor, ndMuzdalifah, Cr);
      end;
    end;
  end;
end;

procedure TMainForm.StartNewSession;
var
  PresetName: string;
  BestRec: TLogbookRecord;
begin
  HideInspector;
  SetLength(FTelemetry, 0);
  FSimAccumMin := 0.0;
  FEngine.Initialize(FScenario, FEventsCfg, FConfig.StartPaused,
    FConfig.DBTelemetryStepGameMin);
  FCrisisSnapshotJSON := FEngine.ExportSnapshotJSON;
  FAudio.SetPausedMode(FEngine.State.Paused);
  FAudio.ResetCriticalTimer;

  if FFrameQualityChart <> nil then
    FFrameQualityChart.ClearSamples;
  if FFrameDispatchLog <> nil then
    FFrameDispatchLog.ClearEntries;
  ResetStatusTrackers;

  PresetName := ScenarioPresetToName(FActivePreset, FLocale.IsIndonesian);
  if FLocale.IsIndonesian then
    LogDispatch(slSafe, 'Sesi dimulai — Skenario: ' + PresetName)
  else
    LogDispatch(slSafe, 'Session started — Scenario: ' + PresetName);

  if (FLogbook <> nil) and
     FLogbook.GetBestForScenario(PresetToScenarioID(FActivePreset), BestRec) then
  begin
    if FLocale.IsIndonesian then
      LogDispatch(slSafe, Format('Rekor terbaik skenario ini: %.1f (Ibd %.0f | Amn %.0f | Ef %.0f).',
        [BestRec.FinalScore, BestRec.WorshipIndex, BestRec.SafetyIndex, BestRec.EfficiencyIndex]))
    else
      LogDispatch(slSafe, Format('Best record for this scenario: %.1f (Wor %.0f | Saf %.0f | Ef %.0f).',
        [BestRec.FinalScore, BestRec.WorshipIndex, BestRec.SafetyIndex, BestRec.EfficiencyIndex]));
  end;

  SyncAllUI(True);
  pbMap.Invalidate;
end;

procedure TMainForm.SyncAllUI(AForce: Boolean);
var
  Mk: TMaktabID;
  FreeMar, TotMar, FreeMed, TotMed, FreeAmb, TotAmb: Integer;
begin
  if FEngine = nil then
    Exit;

  PollFieldEscalations;

  if FFrameTopBar <> nil then
    FFrameTopBar.UpdateFromState(FEngine.State, FAudio.IsMuted, AForce);

  for Mk := Low(TMaktabID) to High(TMaktabID) do
    if FMaktabCards[Mk] <> nil then
      FMaktabCards[Mk].UpdateFromState(FEngine.State, AForce);

  if FFrameQualityChart <> nil then
    FFrameQualityChart.UpdateFromState(FEngine.State, AForce);

  if FFrameActionBar <> nil then
  begin
    FreeMar := FEngine.GetAvailableSupportCount(suFlowMarshal, TotMar);
    FreeMed := FEngine.GetAvailableSupportCount(suMedicalTeam, TotMed);
    FreeAmb := FEngine.GetAvailableSupportCount(suAmbulance, TotAmb);
    FFrameActionBar.UpdateFromState(FEngine.State, FEngine.Scenario,
      FreeMar, TotMar, FreeMed, TotMed, FreeAmb, TotAmb, AForce);
  end;

  if FFrameNotify <> nil then
    FFrameNotify.UpdateFromState(FEngine.State, AForce);

  if (FFrameInspector <> nil) and FFrameInspector.Visible then
    FFrameInspector.UpdateFromState(FEngine.State, FEngine.Scenario, AForce);

  btnFilterRisti.Down := FEngine.State.FilterRistiOnly;
end;

procedure TMainForm.PlayUISfx(AKind: TSfxKind);
begin
  if FAudio <> nil then
    FAudio.PlaySfx(AKind);
end;

function TMainForm.RectFToRect(const AR: TRectF): TRect;
begin
  Result := Rect(Round(AR.Left), Round(AR.Top), Round(AR.Right), Round(AR.Bottom));
end;

function TMainForm.GetSelectionAnchorRect: TRect;
var
  LP: TPointF;
  Card: TFrameMaktabCard;
begin
  Result := Rect(16, 16, 20, 20);
  if (FEngine = nil) or (FRenderer = nil) then
    Exit;

  case FEngine.State.SelectionKind of
    skNode:
      Result := RectFToRect(FRenderer.Layout.NodeRects[FEngine.State.SelectedNode]);
    skCorridor:
      begin
        LP := FRenderer.Layout.Corridors[FEngine.State.SelectedCorridor].LabelPos;
        Result := Rect(Round(LP.X) - 20, Round(LP.Y) - 16,
                       Round(LP.X) + 20, Round(LP.Y) + 16);
      end;
    skMaktab:
      begin
        Card := FMaktabCards[FEngine.State.SelectedMaktab];
        if Card <> nil then
          Result := Rect(0, Card.Top, 4, Card.Top + Card.Height);
      end;
  end;
end;

procedure TMainForm.ShowInspectorNear(const AAnchorRect: TRect);
begin
  if (FFrameInspector = nil) or (FEngine = nil) then
    Exit;

  if not FInspectorEnabled then
  begin
    FFrameInspector.Visible := False;
    Exit;
  end;

  FFrameInspector.UpdateFromState(FEngine.State, FEngine.Scenario, True);
  FFrameInspector.PositionNearRect(AAnchorRect,
    pnlMapHost.ClientWidth, pnlMapHost.ClientHeight);
  FFrameInspector.Visible := True;
  FFrameInspector.BringToFront;
end;

procedure TMainForm.HideInspector;
begin
  if FFrameInspector <> nil then
    FFrameInspector.Visible := False;
end;

function TMainForm.GetTargetNodeForAction: TNodeID;
begin
  case FEngine.State.SelectionKind of
    skNode:     Result := FEngine.State.SelectedNode;
    skCorridor: Result := ndMuzdalifah;
    skMaktab:   Result := ndMuzdalifah;
  else
    Result := ndMuzdalifah;
  end;
end;

function TMainForm.HasCriticalAlert: Boolean;
var
  I: Integer;
begin
  Result := False;
  if FEngine = nil then
    Exit;

  for I := 0 to MAX_NOTIFY_CARDS - 1 do
    if FEngine.State.NotifyCards[I].Active and
       (FEngine.State.NotifyCards[I].Severity = slEmergency) then
      Exit(True);
end;

procedure TMainForm.tmrMainLoopTimer(Sender: TObject);
var
  NowMs: QWord;
  RealDeltaSec, GameMinPerSec, StepSizeMin: Double;
  Steps: Integer;
begin
  if (not FIsInitialized) or FInModalDialog then
    Exit;

  NowMs := GetTickCount64;
  RealDeltaSec := (NowMs - FLastTickMs) / 1000.0;
  FLastTickMs := NowMs;

  if RealDeltaSec <= 0.0 then
    RealDeltaSec := 0.001
  else if RealDeltaSec > 0.1 then
    RealDeltaSec := 0.1;

  FAnimTimeSec := FAnimTimeSec + RealDeltaSec;
  FCurrentFPS := (FCurrentFPS * 0.85) + ((1.0 / RealDeltaSec) * 0.15);

  // Langkah simulasi fixed-timestep saat tidak dijeda (selaras dengan app.ini)
  if (not FEngine.State.Paused) and (not FEngine.State.IsFinished) and
     (FEngine.State.ActiveEventIndex < 0) then
  begin
    StepSizeMin := EnsureRange(FConfig.FixedStepGameMin, 0.25, 1.0);
    GameMinPerSec := FEngine.GetAdaptivePhaseRate * FEngine.State.SpeedMultiplier;
    FSimAccumMin := FSimAccumMin + (RealDeltaSec * GameMinPerSec);

    Steps := 0;
    while (FSimAccumMin >= StepSizeMin) and (Steps < MAX_STEPS_PER_TICK) do
    begin
      FEngine.Step(StepSizeMin);
      FSimAccumMin := FSimAccumMin - StepSizeMin;
      Inc(Steps);
      if FEngine.State.Paused or FEngine.State.IsFinished or
         (FEngine.State.ActiveEventIndex >= 0) then
      begin
        FSimAccumMin := 0.0;
        Break;
      end;
    end;
  end;

  if FFrameActionBar <> nil then
    FFrameActionBar.TickFeedback(RealDeltaSec);

  if FAudio <> nil then
    FAudio.Update(RealDeltaSec, HasCriticalAlert);

  SyncAllUI(False);

  if FRenderer <> nil then
  begin
    FRenderer.Render(FEngine.State, FEngine.Scenario, FAnimTimeSec, FCurrentFPS);
    pbMap.Invalidate;
  end;
end;

procedure TMainForm.pbMapResize(Sender: TObject);
begin
  if (FRenderer <> nil) and (pbMap.Width > 0) and (pbMap.Height > 0) then
  begin
    FRenderer.Resize(pbMap.Width, pbMap.Height);
    if (FFrameInspector <> nil) and FFrameInspector.Visible then
      FFrameInspector.PositionNearRect(GetSelectionAnchorRect,
        pnlMapHost.ClientWidth, pnlMapHost.ClientHeight);
  end;
end;

procedure TMainForm.pbMapPaint(Sender: TObject);
begin
  if FRenderer <> nil then
    FRenderer.DrawToCanvas(pbMap.Canvas, 0, 0);
end;

procedure TMainForm.pbMapMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Integer);
var
  Hit: THitTestResult;
begin
  if FRenderer = nil then
    Exit;

  HitTestTopoMap(FRenderer.Layout, X, Y, Hit, True, True, False);
  if not SameHitResult(Hit, FLastHoverHit) then
  begin
    FLastHoverHit := Hit;
    FRenderer.SetHoveredHit(Hit);
    if Hit.Kind <> htNone then
      pbMap.Cursor := crHandPoint
    else
      pbMap.Cursor := crDefault;
  end;
end;

procedure TMainForm.pbMapMouseLeave(Sender: TObject);
var
  EmptyHit: THitTestResult;
begin
  FillChar(EmptyHit, SizeOf(EmptyHit), 0);
  if not SameHitResult(EmptyHit, FLastHoverHit) then
  begin
    FLastHoverHit := EmptyHit;
    if FRenderer <> nil then
      FRenderer.SetHoveredHit(EmptyHit);
    pbMap.Cursor := crDefault;
  end;
end;

procedure TMainForm.pbMapMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Hit: THitTestResult;
  MsgKey, MsgTxt: string;
begin
  if (Button <> mbLeft) or (FRenderer = nil) or (FEngine = nil) then
    Exit;

  if HitTestTopoMap(FRenderer.Layout, X, Y, Hit, True, True, False) then
  begin
    case Hit.Kind of
      htNode:
        begin
          FEngine.SelectNode(Hit.Node);
          ShowInspectorNear(RectFToRect(FRenderer.Layout.NodeRects[Hit.Node]));
        end;
      htTentBlock:
        begin
          FEngine.SelectMaktab(Hit.Maktab);
          ShowInspectorNear(RectFToRect(FRenderer.Layout.TentRects[Hit.Node, Hit.Maktab]));
        end;
      htCorridor:
        begin
          FEngine.SelectCorridor(Hit.Corridor);
          ShowInspectorNear(Rect(X - 18, Y - 18, X + 18, Y + 18));
        end;
      htMururLane:
        begin
          FEngine.SetMururEnabled(not FEngine.State.MururEnabled, MsgKey);
          MsgTxt := FLocale.Tr(MsgKey);
          FFrameActionBar.ShowFeedback(MsgTxt, False);
          LogDispatch(slSafe, MsgTxt, skNode, ndMuzdalifah);
        end;
    end;
    SyncAllUI(False);
  end
  else
  begin
    HideInspector;
    FEngine.ClearSelection;
    SyncAllUI(False);
  end;
end;

procedure TMainForm.btnResetSessionClick(Sender: TObject);
begin
  PlayUISfx(sfxClick);
  StartNewSession;
  FFrameActionBar.ShowFeedback(FLocale.Tr('actionbar.msg_session_reset'), False);
end;

procedure TMainForm.btnFilterRistiClick(Sender: TObject);
begin
  if FEngine <> nil then
  begin
    FEngine.ToggleFilterRisti;
    SyncAllUI(False);
  end;
end;

procedure TMainForm.HandleTogglePause(Sender: TObject);
begin
  FEngine.TogglePause;
  FAudio.SetPausedMode(FEngine.State.Paused);
  SyncAllUI(False);
end;

procedure TMainForm.HandleSpeedSelected(Sender: TObject; ASpeed: Integer);
begin
  FEngine.SetSpeed(ASpeed);
  SyncAllUI(False);
end;

procedure TMainForm.HandleToggleMute(Sender: TObject);
begin
  FAudio.ToggleMute;
  if not FAudio.IsMuted then
    PlayUISfx(sfxClick);
  SyncAllUI(False);
end;

procedure TMainForm.HandleToggleLang(Sender: TObject);
begin
  PlayUISfx(sfxClick);
  if FLocale.IsIndonesian then
    FLocale.LoadLanguage('en')
  else
    FLocale.LoadLanguage('id');
  RefreshLocaleAll;
end;

procedure TMainForm.HandleOpenGlossary(Sender: TObject);
var
  WasPaused: Boolean;
begin
  PlayUISfx(sfxClick);
  WasPaused := FEngine.State.Paused;
  FEngine.SetPaused(True);
  FAudio.SetPausedMode(True);
  FInModalDialog := True;
  try
    MessageDlg(
      FLocale.Tr('glossary.title'),
      FLocale.Tr('glossary.summary'),
      mtInformation, [mbOK], 0);
  finally
    FInModalDialog := False;
    FLastTickMs := GetTickCount64;
    FEngine.SetPaused(WasPaused);
    FAudio.SetPausedMode(WasPaused);
  end;
end;

procedure TMainForm.HandleOpenAbout(Sender: TObject);
var
  WasPaused: Boolean;
  TitleTxt, BodyTxt: string;
begin
  PlayUISfx(sfxClick);
  WasPaused := FEngine.State.Paused;
  FEngine.SetPaused(True);
  FAudio.SetPausedMode(True);
  FInModalDialog := True;
  try
    if FLocale.IsIndonesian then
    begin
      TitleTxt := 'Tentang Masyair Ops';
      BodyTxt := APP_NAME_DEFAULT + LineEnding +
        'Versi: ' + APP_VERSION + LineEnding + LineEnding +
        'Simulasi manajemen operasi pergerakan jemaah Armuzna ' +
        '(Arafah - Muzdalifah - Mina).';
    end
    else
    begin
      TitleTxt := 'About Masyair Ops';
      BodyTxt := 'Masyair Ops: Armuzna Operations Simulator' + LineEnding +
        'Version: ' + APP_VERSION + LineEnding + LineEnding +
        'Operations management simulation for Arafah - Muzdalifah - Mina pilgrim flows.';
    end;
    MessageDlg(TitleTxt, BodyTxt, mtInformation, [mbOK], 0);
  finally
    FInModalDialog := False;
    FLastTickMs := GetTickCount64;
    FEngine.SetPaused(WasPaused);
    FAudio.SetPausedMode(WasPaused);
  end;
end;

procedure TMainForm.HandleTerminate(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.HandleSelectMaktab(Sender: TObject; AMaktab: TMaktabID);
begin
  FEngine.SelectMaktab(AMaktab);
  ShowInspectorNear(GetSelectionAnchorRect);
  SyncAllUI(False);
end;

procedure TMainForm.HandleToggleHighlightRisti(Sender: TObject;
  AMaktab: TMaktabID);
begin
  FEngine.ToggleHighlightRisti(AMaktab);
  SyncAllUI(False);
end;

procedure TMainForm.HandleAddBus(Sender: TObject);
var
  SrcMk, DstMk: TMaktabID;
  MsgKey, MsgTxt: string;
begin
  if FEngine.AutoAddBusToSelected(SrcMk, DstMk, MsgKey) then
  begin
    MsgTxt := FLocale.TrFmt(MsgKey, [MaktabIDToStr(SrcMk), MaktabIDToStr(DstMk)]);
    FFrameActionBar.ShowFeedback(MsgTxt, False);
    LogDispatch(slSafe, MsgTxt, skMaktab, ndMuzdalifah, crZM, DstMk);
  end
  else
  begin
    PlayUISfx(sfxCaution);
    FFrameActionBar.ShowFeedback(FLocale.Tr(MsgKey), True);
  end;
  SyncAllUI(False);
end;

procedure TMainForm.HandleToggleMurur(Sender: TObject);
var
  MsgKey, MsgTxt: string;
begin
  FEngine.SetMururEnabled(not FEngine.State.MururEnabled, MsgKey);
  MsgTxt := FLocale.Tr(MsgKey);
  FFrameActionBar.ShowFeedback(MsgTxt, False);
  LogDispatch(slSafe, MsgTxt, skNode, ndMuzdalifah);
  SyncAllUI(False);
end;

procedure TMainForm.HandleDeployMarshal(Sender: TObject);
var
  Nd: TNodeID;
  MsgKey, MsgTxt: string;
begin
  Nd := GetTargetNodeForAction;
  if FEngine.DeployFlowMarshal(Nd, MsgKey) then
  begin
    MsgTxt := FLocale.TrFmt(MsgKey, [FLocale.Tr(FScenario.Nodes[Nd].NameKey)]);
    FFrameActionBar.ShowFeedback(MsgTxt, False);
    LogDispatch(slSafe, MsgTxt, skNode, Nd);
  end
  else
  begin
    PlayUISfx(sfxCaution);
    FFrameActionBar.ShowFeedback(FLocale.Tr(MsgKey), True);
  end;
  SyncAllUI(False);
end;

procedure TMainForm.HandleDeployMedical(Sender: TObject);
var
  Nd: TNodeID;
  MsgKey, MsgTxt: string;
begin
  Nd := GetTargetNodeForAction;
  if FEngine.DeployMedicalTeam(Nd, MsgKey) then
  begin
    MsgTxt := FLocale.TrFmt(MsgKey, [FLocale.Tr(FScenario.Nodes[Nd].NameKey)]);
    FFrameActionBar.ShowFeedback(MsgTxt, False);
    LogDispatch(slSafe, MsgTxt, skNode, Nd);
  end
  else
  begin
    PlayUISfx(sfxCaution);
    FFrameActionBar.ShowFeedback(FLocale.Tr(MsgKey), True);
  end;
  SyncAllUI(False);
end;

procedure TMainForm.HandleDispatchAmbulance(Sender: TObject);
var
  Nd: TNodeID;
  ETAMin: Integer;
  MsgKey, MsgTxt: string;
begin
  Nd := GetTargetNodeForAction;
  if FEngine.DispatchAmbulance(Nd, ETAMin, MsgKey) then
  begin
    MsgTxt := FLocale.TrFmt(MsgKey, [FLocale.Tr(FScenario.Nodes[Nd].NameKey), ETAMin]);
    FFrameActionBar.ShowFeedback(MsgTxt, False);
    LogDispatch(slSafe, MsgTxt, skNode, Nd);
  end
  else
  begin
    PlayUISfx(sfxCaution);
    FFrameActionBar.ShowFeedback(FLocale.Tr(MsgKey), True);
  end;
  SyncAllUI(False);
end;

procedure TMainForm.HandleActivateHydration(Sender: TObject);
var
  Nd: TNodeID;
  MsgKey, MsgTxt: string;
begin
  Nd := GetTargetNodeForAction;
  if FEngine.ActivateHydration(Nd, MsgKey) then
  begin
    MsgTxt := FLocale.TrFmt(MsgKey, [FLocale.Tr(FScenario.Nodes[Nd].NameKey)]);
    FFrameActionBar.ShowFeedback(MsgTxt, False);
    LogDispatch(slSafe, MsgTxt, skNode, Nd);
  end
  else
  begin
    PlayUISfx(sfxCaution);
    FFrameActionBar.ShowFeedback(FLocale.Tr(MsgKey), True);
  end;
  SyncAllUI(False);
end;

procedure TMainForm.HandlePKOAction(Sender: TObject; AAction: TPKOActionType);
var
  MsgKey, MsgTxt: string;
begin
  if FEngine.ExecutePKOAction(AAction, MsgKey) then
  begin
    MsgTxt := FLocale.Tr(MsgKey);
    FFrameActionBar.ShowFeedback(MsgTxt, False);
    LogDispatch(slCaution, '[PKO] ' + MsgTxt);
  end
  else
  begin
    PlayUISfx(sfxCaution);
    FFrameActionBar.ShowFeedback(FLocale.Tr(MsgKey), True);
  end;
  SyncAllUI(False);
end;

procedure TMainForm.HandleNotifyClick(Sender: TObject; const ACard: TNotifyCard);
begin
  case ACard.TargetKind of
    skNode:     FEngine.SelectNode(ACard.TargetNode);
    skCorridor: FEngine.SelectCorridor(ACard.TargetCorridor);
    skMaktab:   FEngine.SelectMaktab(ACard.TargetMaktab);
  end;
  ShowInspectorNear(GetSelectionAnchorRect);
  SyncAllUI(False);
end;

procedure TMainForm.HandleInspectorClose(Sender: TObject);
begin
  if FEngine <> nil then
    FEngine.ClearSelection;
  SyncAllUI(False);
end;

procedure TMainForm.HandleToggleInspector(Sender: TObject);
begin
  PlayUISfx(sfxClick);
  if Sender = FBtnToggleInspector then
    FInspectorEnabled := FBtnToggleInspector.Down
  else
  begin
    FInspectorEnabled := not FInspectorEnabled;
    if FBtnToggleInspector <> nil then
      FBtnToggleInspector.Down := FInspectorEnabled;
  end;

  if not FInspectorEnabled then
  begin
    HideInspector;
    if FLocale.IsIndonesian then
      FFrameActionBar.ShowFeedback('Popup informasi objek: Nonaktif', False)
    else
      FFrameActionBar.ShowFeedback('Object info popup: Off', False);
  end
  else
  begin
    if (FEngine <> nil) and (FEngine.State.SelectionKind <> skNone) then
      ShowInspectorNear(GetSelectionAnchorRect);
    if FLocale.IsIndonesian then
      FFrameActionBar.ShowFeedback('Popup informasi objek: Aktif', False)
    else
      FFrameActionBar.ShowFeedback('Object info popup: On', False);
  end;
end;

procedure TMainForm.HandleOpenScenarioSelect(Sender: TObject);
var
  WasPaused, Chosen: Boolean;
  NewPreset: TScenarioPreset;
begin
  if FEngine = nil then
    Exit;

  PlayUISfx(sfxClick);
  WasPaused := FEngine.State.Paused;
  FEngine.SetPaused(True);
  FAudio.SetPausedMode(True);
  FInModalDialog := True;
  try
    Chosen := ShowScenarioSelectModal(Self, FActivePreset, FLocale, FConfig, NewPreset);
  finally
    FInModalDialog := False;
    FLastTickMs := GetTickCount64;
  end;

  if Chosen then
  begin
    ApplyScenarioPreset(NewPreset);
    RefreshLocaleAll;
    StartNewSession;
    FFrameActionBar.ShowFeedback(
      ScenarioPresetToName(FActivePreset, FLocale.IsIndonesian), False);
  end
  else
  begin
    FEngine.SetPaused(WasPaused);
    FAudio.SetPausedMode(WasPaused);
  end;
end;

procedure TMainForm.HandleOpenLogbook(Sender: TObject);
var
  WasPaused: Boolean;
begin
  if (FLogbook = nil) or (FEngine = nil) or FInModalDialog then
    Exit;

  PlayUISfx(sfxClick);
  WasPaused := FEngine.State.Paused;
  FEngine.SetPaused(True);
  FAudio.SetPausedMode(True);
  FInModalDialog := True;
  try
    ShowLogbookModal(Self, FLogbook, FLocale, FConfig);
  finally
    FInModalDialog := False;
    FLastTickMs := GetTickCount64;
    FEngine.SetPaused(WasPaused);
    FAudio.SetPausedMode(WasPaused);
  end;
end;

procedure TMainForm.HandleToggleDispatchLog(Sender: TObject);
var
  ShowLog: Boolean;
begin
  PlayUISfx(sfxClick);
  if Sender = FBtnToggleLog then
    ShowLog := FBtnToggleLog.Down
  else
    ShowLog := not pnlLogHost.Visible;

  pnlLogHost.Visible := ShowLog;
  if FFrameDispatchLog <> nil then
    FFrameDispatchLog.Visible := ShowLog;
  if FBtnToggleLog <> nil then
    FBtnToggleLog.Down := ShowLog;
  mnToggleLog.Checked := ShowLog;
end;

procedure TMainForm.HandleDispatchLogClose(Sender: TObject);
begin
  PlayUISfx(sfxClick);
  pnlLogHost.Visible := False;
  if FBtnToggleLog <> nil then
    FBtnToggleLog.Down := False;
  mnToggleLog.Checked := False;
end;

procedure TMainForm.HandleDispatchEntryClick(Sender: TObject;
  const AEntry: TDispatchLogEntry);
begin
  if (FEngine = nil) or (AEntry.TargetKind = skNone) then
    Exit;

  case AEntry.TargetKind of
    skNode:     FEngine.SelectNode(AEntry.TargetNode);
    skCorridor: FEngine.SelectCorridor(AEntry.TargetCorridor);
    skMaktab:   FEngine.SelectMaktab(AEntry.TargetMaktab);
  end;
  ShowInspectorNear(GetSelectionAnchorRect);
  SyncAllUI(False);
end;

procedure TMainForm.HandleExportDispatchLog(Sender: TObject);
var
  Dlg: TSaveDialog;
  WasPaused: Boolean;
begin
  if (FFrameDispatchLog = nil) or (FEngine = nil) then
    Exit;

  PlayUISfx(sfxClick);
  WasPaused := FEngine.State.Paused;
  FEngine.SetPaused(True);
  FAudio.SetPausedMode(True);
  FInModalDialog := True;
  Dlg := TSaveDialog.Create(Self);
  try
    if FLocale.IsIndonesian then
      Dlg.Title := 'Ekspor Log Kronologi Operasi'
    else
      Dlg.Title := 'Export Operations Dispatch Log';
    Dlg.Filter := 'Text File (*.txt)|*.txt|All Files (*.*)|*.*';
    Dlg.DefaultExt := 'txt';
    Dlg.FileName := 'masyair_dispatch_log.txt';
    if Dlg.Execute then
    begin
      if FFrameDispatchLog.ExportToFile(Dlg.FileName) then
      begin
        if FLocale.IsIndonesian then
          FFrameActionBar.ShowFeedback('Log berhasil diekspor: ' + ExtractFileName(Dlg.FileName), False)
        else
          FFrameActionBar.ShowFeedback('Log exported: ' + ExtractFileName(Dlg.FileName), False);
      end;
    end;
  finally
    Dlg.Free;
    FInModalDialog := False;
    FLastTickMs := GetTickCount64;
    FEngine.SetPaused(WasPaused);
    FAudio.SetPausedMode(WasPaused);
  end;
end;

procedure TMainForm.HandleEngineEventTriggered(Sender: TObject;
  AEventIdx: Integer);
var
  EvtDef: TEventDef;
  ChoiceIdx, PKODelta, WaterDelta: Integer;
  ChoiceText: string;
begin
  if not FEngine.GetActiveEventDef(EvtDef) then
    Exit;

  if FLocale.IsIndonesian then
    LogDispatch(slCritical, '[EVENT] Gangguan lapangan muncul — menunggu keputusan operator.')
  else
    LogDispatch(slCritical, '[EVENT] Field incident triggered — awaiting operator decision.');

  FAudio.SetPausedMode(True);
  FInModalDialog := True;
  try
    ChoiceIdx := ShowEventDialogModal(Self, EvtDef, FEngine.State, FEngine,
      FLocale, FConfig);
    if ChoiceIdx >= 0 then
    begin
      FEngine.ResolveActiveEvent(ChoiceIdx, PKODelta, WaterDelta);
      if FLocale.IsIndonesian then
        ChoiceText := EvtDef.Choices[ChoiceIdx].LabelID
      else
        ChoiceText := EvtDef.Choices[ChoiceIdx].LabelEN;
      FFrameActionBar.ShowFeedback(ChoiceText, False);
      LogDispatch(slSafe, '[KEPUTUSAN] ' + ChoiceText);
    end;
  finally
    FInModalDialog := False;
    FLastTickMs := GetTickCount64;
    FEngine.SetPaused(False);
    FAudio.SetPausedMode(False);
    SyncAllUI(False);
  end;
end;

procedure TMainForm.HandleEnginePhaseChanged(Sender: TObject;
  APhase: TSimPhase; ANeedSnapshot: Boolean);
var
  PhName: string;
begin
  if ANeedSnapshot then
    FCrisisSnapshotJSON := FEngine.ExportSnapshotJSON;

  PhName := FLocale.Tr('phase.' + SimPhaseToStr(APhase));
  if FLocale.IsIndonesian then
    LogDispatch(slCaution, 'Peralihan fase operasi: ' + PhName)
  else
    LogDispatch(slCaution, 'Operation phase transition: ' + PhName);
end;

procedure TMainForm.HandleEngineTelemetryReady(Sender: TObject;
  const APoint: TTelemetryPoint);
var
  N: Integer;
begin
  N := Length(FTelemetry);
  if N < MAX_TELEMETRY_PTS then
  begin
    SetLength(FTelemetry, N + 1);
    FTelemetry[N] := APoint;
  end;

  if FFrameQualityChart <> nil then
    FFrameQualityChart.AddTelemetryPoint(APoint);
end;

procedure TMainForm.HandleEngineSfxRequest(Sender: TObject; ASfx: TSfxKind);
begin
  if FAudio <> nil then
    FAudio.PlaySfx(ASfx);
end;

procedure TMainForm.HandleEngineFinished(Sender: TObject;
  AOutcome: TOutcomeGrade);
var
  Act: TDebriefAction;
begin
  if FLocale.IsIndonesian then
    LogDispatch(slSafe, 'Sesi simulasi selesai — evaluasi akhir dibuka.')
  else
    LogDispatch(slSafe, 'Simulation session completed — opening debrief.');

  if FLogbook <> nil then
  begin
    FLogbook.AppendFromState(PresetToScenarioID(FActivePreset), FEngine.State);
    if FLocale.IsIndonesian then
      LogDispatch(slSafe, Format('Rekor sesi disimpan ke Buku Catatan (Skor: %.1f).',
        [FEngine.State.Metrics.FinalScore]))
    else
      LogDispatch(slSafe, Format('Session record saved to Logbook (Score: %.1f).',
        [FEngine.State.Metrics.FinalScore]));
  end;

  FAudio.SetPausedMode(True);
  SyncAllUI(True);

  FInModalDialog := True;
  try
    Act := ShowDebriefModal(Self, FEngine.State, FTelemetry,
      FCrisisSnapshotJSON <> '', FLocale, FConfig);
  finally
    FInModalDialog := False;
    FLastTickMs := GetTickCount64;
  end;

  case Act of
    daRewind:
      if (FCrisisSnapshotJSON <> '') and
         FEngine.RestoreSnapshotJSON(FCrisisSnapshotJSON) then
      begin
        SetLength(FTelemetry, 0);
        if FFrameQualityChart <> nil then
          FFrameQualityChart.ClearSamples;
        ResetStatusTrackers;
        if FLocale.IsIndonesian then
          LogDispatch(slCaution, 'Simulasi diulang dari snapshot titik krisis.')
        else
          LogDispatch(slCaution, 'Simulation rewound to crisis snapshot.');
        FAudio.SetPausedMode(FEngine.State.Paused);
        SyncAllUI(True);
        pbMap.Invalidate;
      end;
    daRestart:
      StartNewSession;
  end;
end;

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Shift <> []) or FInModalDialog or (FEngine = nil) then
    Exit;

  case Key of
    VK_SPACE:
      begin
        HandleTogglePause(Self);
        Key := 0;
      end;
    VK_1:
      begin
        HandleSpeedSelected(Self, SIM_SPEED_1X);
        Key := 0;
      end;
    VK_2:
      begin
        HandleSpeedSelected(Self, SIM_SPEED_2X);
        Key := 0;
      end;
    VK_3:
      begin
        HandleSpeedSelected(Self, SIM_SPEED_4X);
        Key := 0;
      end;
    VK_I:
      begin
        HandleToggleInspector(Self);
        Key := 0;
      end;
    VK_L:
      begin
        HandleToggleDispatchLog(Self);
        Key := 0;
      end;
    VK_B:
      begin
        HandleOpenLogbook(Self);
        Key := 0;
      end;
    VK_S:
      begin
        HandleOpenScenarioSelect(Self);
        Key := 0;
      end;
    VK_M:
      begin
        HandleToggleMute(Self);
        Key := 0;
      end;
    VK_F1:
      begin
        HandleOpenGlossary(Self);
        Key := 0;
      end;
    VK_ESCAPE:
      begin
        HideInspector;
        FEngine.ClearSelection;
        SyncAllUI(False);
        Key := 0;
      end;
  end;
end;

end.
