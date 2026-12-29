unit uTopoRenderer;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Types, Math, Graphics,
  BGRABitmap, BGRABitmapTypes,
  uMasyairConst, uMasyairTypes, uLocaleManager,
  uThemePalette, uTopoLayout, uTopoHitTest;

const
  SAND_PARTICLE_COUNT  = 40;
  NIGHT_STAR_COUNT     = 18;
  MAX_TIMELINE_MARKERS = 16;

type
  // Partikel pasir gurun ternormalisasi (0.0..1.0) agar zero-allocation saat resize/render
  TSandParticle = record
    X: Single;
    Y: Single;
    SpeedX: Single;
    SpeedY: Single;
    Size: Single;
    Phase: Single;
    Tone: Byte;
  end;

  // Bintang halus di langit utara saat malam mabit
  TNightStar = record
    X: Single;
    Y: Single;
    Size: Single;
    Phase: Single;
  end;

  // Penanda titik krisis / gangguan lapangan pada linimasa fase
  TTimelineMarker = record
    Pos01: Single;
    Severity: TStatusLevel;
  end;

  // =========================================================================
  // Renderer Peta Topologis Armuzna Berbasis BGRABitmap (Optimasi Win32)
  // Memisahkan layer statis (latar topografi Tanah Suci + koridor dasar yang
  // di-cache saat Resize/ganti bahasa) dari layer dinamis (atmosfer waktu,
  // cuaca pasir, koridor, simpul, armada, legenda, linimasa fase) agar tetap
  // ringan pada 30 FPS tanpa alokasi heap berulang.
  // =========================================================================
  TTopoRenderer = class
  private
    FLocale: TLocaleManager;
    FLayout: TTopoLayout;
    FStaticCache: TBGRABitmap;
    FFrameBuffer: TBGRABitmap;
    FStaticDirty: Boolean;

    // Cache polyline terformat agar tidak ada alokasi array tiap frame
    FCorridorPts: array[TCorridorID] of ArrayOfTPointF;
    FMururPts: ArrayOfTPointF;

    // Pool statis atmosfer & partikel pasir (tanpa alokasi heap tiap frame)
    FSandParticles: array[0..SAND_PARTICLE_COUNT - 1] of TSandParticle;
    FNightStars: array[0..NIGHT_STAR_COUNT - 1] of TNightStar;
    FLastAnimTimeSec: Double;

    // Riwayat penanda titik kritis pada linimasa fase (zero-allocation)
    FTimelineMarkers: array[0..MAX_TIMELINE_MARKERS - 1] of TTimelineMarker;
    FTimelineMarkerCount: Integer;
    FLastTimelineStamp: Integer;
    FLastEventTracked: Integer;
    FLastEmergencyTracked: Boolean;

    FFontName: string;
    FFontMono: string;
    FShowLegend: Boolean;
    FShowCorridorLabels: Boolean;
    FShowPerfOverlay: Boolean;
    FHoveredHit: THitTestResult;

    function TrSafe(const AKey, AFallback: string): string;
    function IsID: Boolean; inline;
    procedure SetFont(ABmp: TBGRABitmap; ASizePx: Single;
      ABold: Boolean = False; AMono: Boolean = False); inline;
    procedure RebuildPolylineCaches;
    procedure InitAtmospherePools;
    procedure UpdateSandParticles(ADeltaSec, AWindFactor: Single);
    function ComputeTimelineProgress01(const AState: TSimState): Single;
    function GetDayPeriodLabel(AMinuteOfDay: Integer; ATempC: Double): string;
    function GetShortPhaseLabel(APhase: TSimPhase; ACompact: Boolean): string;
    procedure TrackTimelineMarkers(const AState: TSimState; AProgress01: Single);

    procedure DrawChevron(ABmp: TBGRABitmap; const APos, ATan: TPointF;
      ASize: Single; const AColor: TBGRAPixel);
    procedure DrawDiamond(ABmp: TBGRABitmap; ACx, ACy, ARadius: Single;
      const AFill, ABorder: TBGRAPixel; ABorderW: Single = 1.0);
    procedure DrawBadgePill(ABmp: TBGRABitmap; ACx, ACy, AW, AH: Single;
      const AText: string; const ABg, ATextCol: TBGRAPixel; AFontPx: Single);

    // Prosedur pembangun latar belakang topografi Tanah Suci (di-cache)
    procedure DrawDesertCurve(ABmp: TBGRABitmap;
      const AP0, AP1, AP2: TPointF; AWidth: Single; const AColor: TBGRAPixel);
    procedure DrawMountainPeak(ABmp: TBGRABitmap; ACx, ABaseY, AHalfW,
      AHeight: Single; ASkew: Single = 0.0; AAlpha: Byte = 225);
    procedure DrawKabahLandmark(ABmp: TBGRABitmap; ACx, ABaseY, AScale: Single);
    procedure DrawMosqueLandmark(ABmp: TBGRABitmap; ACx, ABaseY, AScale: Single);
    procedure DrawJabalRahmahLandmark(ABmp: TBGRABitmap; ACx, ABaseY, AScale: Single);
    procedure DrawHolyLandBackground(ABmp: TBGRABitmap);

    // Layer atmosfer siang-malam (dark mode malam) & cuaca gurun dinamis
    procedure DrawAtmosphereLayer(const AState: TSimState; AAnimTimeSec: Double;
      ANightFactor: Single);
    procedure DrawSandWeatherLayer(const AState: TSimState; ADeltaSec,
      AAnimTimeSec, ANightFactor: Single);

    procedure BuildStaticLayer(const AScenario: TScenarioConfig);
    procedure DrawDynamicCorridors(const AState: TSimState;
      const AScenario: TScenarioConfig; APulse01, ANightFactor: Single);
    procedure DrawMururLane(const AState: TSimState; APulse01,
      ANightFactor: Single);
    procedure DrawNodes(const AState: TSimState; const AScenario: TScenarioConfig;
      APulse01, ANightFactor: Single);
    procedure DrawTentBlocks(ANode: TNodeID; const AState: TSimState;
      const AScenario: TScenarioConfig);
    procedure DrawMuzdalifahQueue(const AState: TSimState; APulse01: Single);
    procedure DrawBuses(const AState: TSimState; ANightFactor: Single);
    procedure DrawAmbulance(const AState: TSimState; APulse01: Single);
    procedure DrawLegend;
    procedure DrawPhaseTimeline(const AState: TSimState; APulse01: Single);
    procedure DrawPerfOverlay(AFPS: Single; APaused: Boolean);
  public
    constructor Create(ALocale: TLocaleManager = nil);
    destructor Destroy; override;

    procedure Configure(const AConfig: TAppConfig);
    procedure Resize(AWidth, AHeight: Integer);
    procedure InvalidateStaticLayer; inline;
    procedure SetHoveredHit(const AHit: THitTestResult);

    // Render seluruh frame ke FFrameBuffer
    procedure Render(const AState: TSimState; const AScenario: TScenarioConfig;
      AAnimTimeSec: Double; AFPS: Single = 0.0);

    // Salin hasil render secara langsung (opaque blit) ke Canvas TPaintBox/Form
    procedure DrawToCanvas(ACanvas: TCanvas; AX: Integer = 0; AY: Integer = 0);

    property Layout: TTopoLayout read FLayout;
    property FrameBuffer: TBGRABitmap read FFrameBuffer;
  end;

implementation

constructor TTopoRenderer.Create(ALocale: TLocaleManager);
begin
  inherited Create;
  FLocale := ALocale;
  FStaticCache := TBGRABitmap.Create(320, 240);
  FFrameBuffer := TBGRABitmap.Create(320, 240);
  FStaticDirty := True;
  FLastAnimTimeSec := 0.0;

  FTimelineMarkerCount := 0;
  FLastTimelineStamp := -1;
  FLastEventTracked := -1;
  FLastEmergencyTracked := False;

  FFontName := 'Segoe UI';
  FFontMono := 'Consolas';
  FShowLegend := True;
  FShowCorridorLabels := True;
  FShowPerfOverlay := False;

  FillChar(FHoveredHit, SizeOf(FHoveredHit), 0);
  InitAtmospherePools;
  ComputeTopoLayout(320, 240, FLayout);
  RebuildPolylineCaches;
end;

destructor TTopoRenderer.Destroy;
var
  Cr: TCorridorID;
begin
  for Cr := Low(TCorridorID) to High(TCorridorID) do
    SetLength(FCorridorPts[Cr], 0);
  SetLength(FMururPts, 0);
  FFrameBuffer.Free;
  FStaticCache.Free;
  inherited Destroy;
end;

function TTopoRenderer.TrSafe(const AKey, AFallback: string): string;
begin
  if (FLocale <> nil) and FLocale.HasKey(AKey) then
    Result := FLocale.Tr(AKey)
  else
    Result := AFallback;
end;

function TTopoRenderer.IsID: Boolean;
begin
  Result := (FLocale = nil) or FLocale.IsIndonesian;
end;

procedure TTopoRenderer.SetFont(ABmp: TBGRABitmap; ASizePx: Single;
  ABold: Boolean; AMono: Boolean);
begin
  if AMono then
    ABmp.FontName := FFontMono
  else
    ABmp.FontName := FFontName;

  ABmp.FontHeight := Max(11, Round(ASizePx));
  if ABold then
    ABmp.FontStyle := [fsBold]
  else
    ABmp.FontStyle := [];
  ABmp.FontQuality := fqFineAntialiasing;
end;

procedure TTopoRenderer.RebuildPolylineCaches;
var
  Cr: TCorridorID;
  I: Integer;
begin
  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    SetLength(FCorridorPts[Cr], FLayout.Corridors[Cr].PointCount);
    for I := 0 to FLayout.Corridors[Cr].PointCount - 1 do
      FCorridorPts[Cr][I] := FLayout.Corridors[Cr].Points[I];
  end;

  SetLength(FMururPts, MURUR_ARC_STEPS + 1);
  for I := 0 to MURUR_ARC_STEPS do
    FMururPts[I] := FLayout.Murur.Points[I];
end;

procedure TTopoRenderer.InitAtmospherePools;
var
  Seed: DWord;
  I: Integer;

  function NextRand01: Single;
  begin
    // LCG deterministik internal agar tidak mengganggu state Random simulasi
    Seed := Seed * 1664525 + 1013904223;
    Result := (Seed shr 8) / 16777216.0;
  end;

begin
  Seed := $5A17D3B9;
  for I := 0 to SAND_PARTICLE_COUNT - 1 do
  begin
    FSandParticles[I].X := NextRand01;
    FSandParticles[I].Y := NextRand01;
    FSandParticles[I].SpeedX := 0.025 + NextRand01 * 0.055;
    FSandParticles[I].SpeedY := -0.006 + NextRand01 * 0.016;
    FSandParticles[I].Size := 1.2 + NextRand01 * 1.9;
    FSandParticles[I].Phase := NextRand01 * 6.283185;
    FSandParticles[I].Tone := I mod 3;
  end;

  for I := 0 to NIGHT_STAR_COUNT - 1 do
  begin
    FNightStars[I].X := 0.04 + NextRand01 * 0.92;
    FNightStars[I].Y := 0.03 + NextRand01 * 0.16;
    FNightStars[I].Size := 0.9 + NextRand01 * 1.1;
    FNightStars[I].Phase := NextRand01 * 6.283185;
  end;
end;

procedure TTopoRenderer.UpdateSandParticles(ADeltaSec, AWindFactor: Single);
var
  I: Integer;
  Mult: Single;
begin
  if (ADeltaSec <= 0.0) or (AWindFactor <= 0.01) then
    Exit;

  Mult := ADeltaSec * (0.45 + AWindFactor * 1.35);
  for I := 0 to SAND_PARTICLE_COUNT - 1 do
  begin
    FSandParticles[I].X := FSandParticles[I].X + FSandParticles[I].SpeedX * Mult;
    FSandParticles[I].Y := FSandParticles[I].Y + FSandParticles[I].SpeedY * Mult;

    if FSandParticles[I].X > 1.03 then
      FSandParticles[I].X := -0.03
    else if FSandParticles[I].X < -0.03 then
      FSandParticles[I].X := 1.03;

    if FSandParticles[I].Y > 1.02 then
      FSandParticles[I].Y := -0.02
    else if FSandParticles[I].Y < -0.02 then
      FSandParticles[I].Y := 1.02;
  end;
end;

function TTopoRenderer.ComputeTimelineProgress01(const AState: TSimState): Single;
var
  PhaseCount, PhaseIdx: Integer;
  SubFrac: Single;
begin
  if AState.IsFinished then
    Exit(1.0);

  PhaseCount := Ord(High(TSimPhase)) - Ord(Low(TSimPhase)) + 1;
  if PhaseCount <= 0 then
    Exit(0.0);

  PhaseIdx := Ord(AState.CurrentPhase) - Ord(Low(TSimPhase));
  SubFrac := EnsureRange((AState.MinuteOfDay mod 1440) / 1440.0, 0.0, 0.99);

  Result := EnsureRange((PhaseIdx + SubFrac) / PhaseCount, 0.0, 1.0);
end;

function TTopoRenderer.GetDayPeriodLabel(AMinuteOfDay: Integer;
  ATempC: Double): string;
var
  M: Integer;
begin
  M := AMinuteOfDay mod 1440;
  if M < 0 then
    Inc(M, 1440);

  if IsID then
  begin
    if (M < 270) or (M >= 1170) then
      Result := 'Malam Mabit'
    else if M < 420 then
      Result := 'Fajar'
    else if M < 990 then
    begin
      if ATempC >= 40.0 then
        Result := 'Siang Terik'
      else
        Result := 'Siang';
    end
    else
      Result := 'Senja';
  end
  else
  begin
    if (M < 270) or (M >= 1170) then
      Result := 'Mabit Night'
    else if M < 420 then
      Result := 'Dawn'
    else if M < 990 then
    begin
      if ATempC >= 40.0 then
        Result := 'Extreme Heat'
      else
        Result := 'Daytime';
    end
    else
      Result := 'Dusk';
  end;
end;

function TTopoRenderer.GetShortPhaseLabel(APhase: TSimPhase;
  ACompact: Boolean): string;
begin
  if IsID then
  begin
    case APhase of
      phTarwiyah:       if ACompact then Result := 'Tarw.'    else Result := 'Tarwiyah';
      phArafah:         Result := 'Arafah';
      phMuzdalifahMina: if ACompact then Result := 'Muz-Min'  else Result := 'Muzd-Mina';
      phNahar:          Result := 'Nahar';
      phTasyrik1:       if ACompact then Result := 'Tasy. 1'  else Result := 'Tasyrik 1';
      phTasyrik2:       if ACompact then Result := 'Tasy. 2'  else Result := 'Tasyrik 2';
      phTasyrik3:       if ACompact then Result := 'Tasy. 3'  else Result := 'Tasyrik 3';
      phCompleted:      Result := 'Selesai';
    else
      Result := SimPhaseToStr(APhase);
    end;
  end
  else
  begin
    case APhase of
      phTarwiyah:       if ACompact then Result := 'Tarw.'    else Result := 'Tarwiyah';
      phArafah:         Result := 'Arafah';
      phMuzdalifahMina: if ACompact then Result := 'Muz-Min'  else Result := 'Muzd-Mina';
      phNahar:          Result := 'Nahar';
      phTasyrik1:       if ACompact then Result := 'Tash. 1'  else Result := 'Tashriq 1';
      phTasyrik2:       if ACompact then Result := 'Tash. 2'  else Result := 'Tashriq 2';
      phTasyrik3:       if ACompact then Result := 'Tash. 3'  else Result := 'Tashriq 3';
      phCompleted:      Result := 'Done';
    else
      Result := SimPhaseToStr(APhase);
    end;
  end;
end;

procedure TTopoRenderer.TrackTimelineMarkers(const AState: TSimState;
  AProgress01: Single);
var
  CurStamp: Integer;
  Nd: TNodeID;
  HasEmerg: Boolean;

  procedure PushMarker(ASev: TStatusLevel);
  begin
    if FTimelineMarkerCount >= MAX_TIMELINE_MARKERS then
      Exit;
    if (FTimelineMarkerCount > 0) and
       (Abs(FTimelineMarkers[FTimelineMarkerCount - 1].Pos01 - AProgress01) < 0.025) and
       (FTimelineMarkers[FTimelineMarkerCount - 1].Severity = ASev) then
      Exit;
    FTimelineMarkers[FTimelineMarkerCount].Pos01 := AProgress01;
    FTimelineMarkers[FTimelineMarkerCount].Severity := ASev;
    Inc(FTimelineMarkerCount);
  end;

begin
  CurStamp := AState.CurrentDay * 1440 + AState.MinuteOfDay;

  // Reset riwayat penanda saat sesi diulang atau rewind ke waktu lebih awal
  if (FLastTimelineStamp >= 0) and (CurStamp < FLastTimelineStamp) then
  begin
    FTimelineMarkerCount := 0;
    FLastEventTracked := -1;
    FLastEmergencyTracked := False;
  end;
  FLastTimelineStamp := CurStamp;

  // Tandai titik munculnya event gangguan lapangan
  if (AState.ActiveEventIndex >= 0) and (AState.ActiveEventIndex <> FLastEventTracked) then
  begin
    FLastEventTracked := AState.ActiveEventIndex;
    PushMarker(slCritical);
  end
  else if AState.ActiveEventIndex < 0 then
    FLastEventTracked := -1;

  // Tandai transisi masuk status darurat pada simpul
  HasEmerg := False;
  for Nd := Low(TNodeID) to High(TNodeID) do
    if AState.Nodes[Nd].StatusLevel = slEmergency then
    begin
      HasEmerg := True;
      Break;
    end;

  if HasEmerg and (not FLastEmergencyTracked) then
    PushMarker(slEmergency);
  FLastEmergencyTracked := HasEmerg;
end;

procedure TTopoRenderer.Configure(const AConfig: TAppConfig);
begin
  if AConfig.FontName <> '' then
    FFontName := AConfig.FontName;
  if AConfig.FontNameMono <> '' then
    FFontMono := AConfig.FontNameMono;
  FShowLegend := AConfig.ShowLegend;
  FShowCorridorLabels := AConfig.ShowCorridorLabels;
  FShowPerfOverlay := AConfig.ShowPerfOverlay;
  FStaticDirty := True;
end;

procedure TTopoRenderer.Resize(AWidth, AHeight: Integer);
begin
  if AWidth < 320 then AWidth := 320;
  if AHeight < 240 then AHeight := 240;

  if (AWidth = FLayout.Width) and (AHeight = FLayout.Height) and
     (FStaticCache.Width = AWidth) and (FStaticCache.Height = AHeight) then
    Exit;

  FStaticCache.SetSize(AWidth, AHeight);
  FFrameBuffer.SetSize(AWidth, AHeight);
  ComputeTopoLayout(AWidth, AHeight, FLayout);
  RebuildPolylineCaches;
  FStaticDirty := True;
end;

procedure TTopoRenderer.InvalidateStaticLayer;
begin
  FStaticDirty := True;
end;

procedure TTopoRenderer.SetHoveredHit(const AHit: THitTestResult);
begin
  FHoveredHit := AHit;
end;

procedure TTopoRenderer.DrawChevron(ABmp: TBGRABitmap;
  const APos, ATan: TPointF; ASize: Single; const AColor: TBGRAPixel);
var
  Nx, Ny: Single;
  Pts: array[0..2] of TPointF;
begin
  Nx := -ATan.Y;
  Ny := ATan.X;

  Pts[0] := PointF(APos.X + ATan.X * ASize, APos.Y + ATan.Y * ASize);
  Pts[1] := PointF(APos.X - ATan.X * (ASize * 0.7) + Nx * (ASize * 0.75),
                   APos.Y - ATan.Y * (ASize * 0.7) + Ny * (ASize * 0.75));
  Pts[2] := PointF(APos.X - ATan.X * (ASize * 0.7) - Nx * (ASize * 0.75),
                   APos.Y - ATan.Y * (ASize * 0.7) - Ny * (ASize * 0.75));

  ABmp.FillPolyAntialias(Pts, AColor);
end;

procedure TTopoRenderer.DrawDiamond(ABmp: TBGRABitmap; ACx, ACy, ARadius: Single;
  const AFill, ABorder: TBGRAPixel; ABorderW: Single);
var
  Pts: array[0..3] of TPointF;
begin
  Pts[0] := PointF(ACx, ACy - ARadius);
  Pts[1] := PointF(ACx + ARadius, ACy);
  Pts[2] := PointF(ACx, ACy + ARadius);
  Pts[3] := PointF(ACx - ARadius, ACy);

  ABmp.FillPolyAntialias(Pts, AFill);
  if ABorderW > 0.0 then
    ABmp.DrawPolyLineAntialias(Pts, ABorder, ABorderW, True);
end;

procedure TTopoRenderer.DrawBadgePill(ABmp: TBGRABitmap; ACx, ACy, AW, AH: Single;
  const AText: string; const ABg, ATextCol: TBGRAPixel; AFontPx: Single);
var
  Rad: Single;
begin
  Rad := AH * 0.5;
  ABmp.FillRoundRectAntialias(ACx - AW * 0.5, ACy - AH * 0.5,
    ACx + AW * 0.5, ACy + AH * 0.5, Rad, Rad, ABg);
  SetFont(ABmp, AFontPx, True, False);
  ABmp.TextOut(ACx, ACy - (ABmp.FontHeight * 0.53), AText, ATextCol, taCenter);
end;

procedure TTopoRenderer.DrawDesertCurve(ABmp: TBGRABitmap;
  const AP0, AP1, AP2: TPointF; AWidth: Single; const AColor: TBGRAPixel);
const
  STEPS = 16;
var
  I: Integer;
  T, InvT: Single;
  Pts: array[0..STEPS] of TPointF;
begin
  for I := 0 to STEPS do
  begin
    T := I / STEPS;
    InvT := 1.0 - T;
    Pts[I].X := (InvT * InvT * AP0.X) + (2.0 * InvT * T * AP1.X) + (T * T * AP2.X);
    Pts[I].Y := (InvT * InvT * AP0.Y) + (2.0 * InvT * T * AP1.Y) + (T * T * AP2.Y);
  end;
  ABmp.DrawPolyLineAntialias(Pts, AColor, AWidth, False);
end;

procedure TTopoRenderer.DrawMountainPeak(ABmp: TBGRABitmap; ACx, ABaseY,
  AHalfW, AHeight: Single; ASkew: Single; AAlpha: Byte);
var
  ApexX, ApexY, RidgeX, RidgeY: Single;
  LeftSlope: array[0..3] of TPointF;
  RightSlope: array[0..3] of TPointF;
  ColLight, ColDark, ColShadow, ColRidge: TBGRAPixel;
begin
  ApexX := ACx + ASkew * AHalfW;
  ApexY := ABaseY - AHeight;
  RidgeX := ACx + ASkew * (AHalfW * 0.32);
  RidgeY := ABaseY + AHeight * 0.08;

  ColShadow := BGRA(148, 130, 106, Round(AAlpha * 0.22));
  ColLight  := BGRA(206, 190, 165, AAlpha);
  ColDark   := BGRA(156, 138, 114, AAlpha);
  ColRidge  := BGRA(230, 218, 198, Round(AAlpha * 0.55));

  // Bayangan lembut di dasar bukit
  ABmp.FillEllipseAntialias(ACx + AHalfW * 0.08, ABaseY + AHeight * 0.04,
    AHalfW * 1.04, AHeight * 0.16, ColShadow);

  // Sisi lereng terang (kiri / barat)
  LeftSlope[0] := PointF(ApexX, ApexY);
  LeftSlope[1] := PointF(ACx - AHalfW * 0.55, ABaseY - AHeight * 0.34);
  LeftSlope[2] := PointF(ACx - AHalfW, ABaseY);
  LeftSlope[3] := PointF(RidgeX, RidgeY);
  ABmp.FillPolyAntialias(LeftSlope, ColLight);

  // Sisi lereng bayangan (kanan / timur) untuk efek relief 3D
  RightSlope[0] := PointF(ApexX, ApexY);
  RightSlope[1] := PointF(RidgeX, RidgeY);
  RightSlope[2] := PointF(ACx + AHalfW, ABaseY);
  RightSlope[3] := PointF(ACx + AHalfW * 0.52, ABaseY - AHeight * 0.30);
  ABmp.FillPolyAntialias(RightSlope, ColDark);

  // Garis punggungan halus di puncak
  ABmp.DrawLineAntialias(ApexX, ApexY + 1.0, RidgeX, RidgeY - 1.0, ColRidge, 1.1);
end;

procedure TTopoRenderer.DrawKabahLandmark(ABmp: TBGRABitmap; ACx, ABaseY,
  AScale: Single);
var
  W, H, SkewY: Single;
  LeftFace, RightFace, TopFace: array[0..3] of TPointF;
  GoldL, GoldR: array[0..3] of TPointF;
begin
  W := 16.0 * AScale;
  H := 20.0 * AScale;
  SkewY := 4.5 * AScale;

  // Bayangan landasan
  ABmp.FillEllipseAntialias(ACx + 2.0 * AScale, ABaseY + 2.0 * AScale,
    W * 1.25, SkewY * 1.3, BGRA(110, 96, 78, 55));

  // Sisi kiri (gelap kiswah)
  LeftFace[0] := PointF(ACx - W, ABaseY - H);
  LeftFace[1] := PointF(ACx, ABaseY - H + SkewY);
  LeftFace[2] := PointF(ACx, ABaseY + SkewY);
  LeftFace[3] := PointF(ACx - W, ABaseY);
  ABmp.FillPolyAntialias(LeftFace, BGRA(52, 46, 42, 225));

  // Sisi kanan (lebih teduh)
  RightFace[0] := PointF(ACx, ABaseY - H + SkewY);
  RightFace[1] := PointF(ACx + W, ABaseY - H);
  RightFace[2] := PointF(ACx + W, ABaseY);
  RightFace[3] := PointF(ACx, ABaseY + SkewY);
  ABmp.FillPolyAntialias(RightFace, BGRA(36, 32, 30, 235));

  // Atap Ka'bah
  TopFace[0] := PointF(ACx, ABaseY - H - SkewY);
  TopFace[1] := PointF(ACx + W, ABaseY - H);
  TopFace[2] := PointF(ACx, ABaseY - H + SkewY);
  TopFace[3] := PointF(ACx - W, ABaseY - H);
  ABmp.FillPolyAntialias(TopFace, BGRA(76, 70, 64, 225));

  // Sabuk emas (Hizam) pada sisi kiri & kanan
  GoldL[0] := PointF(ACx - W, ABaseY - H * 0.72);
  GoldL[1] := PointF(ACx, ABaseY - H * 0.72 + SkewY);
  GoldL[2] := PointF(ACx, ABaseY - H * 0.60 + SkewY);
  GoldL[3] := PointF(ACx - W, ABaseY - H * 0.60);
  ABmp.FillPolyAntialias(GoldL, BGRA(212, 174, 88, 230));

  GoldR[0] := PointF(ACx, ABaseY - H * 0.72 + SkewY);
  GoldR[1] := PointF(ACx + W, ABaseY - H * 0.72);
  GoldR[2] := PointF(ACx + W, ABaseY - H * 0.60);
  GoldR[3] := PointF(ACx, ABaseY - H * 0.60 + SkewY);
  ABmp.FillPolyAntialias(GoldR, BGRA(184, 148, 70, 230));
end;

procedure TTopoRenderer.DrawMosqueLandmark(ABmp: TBGRABitmap; ACx, ABaseY,
  AScale: Single);
var
  W, H: Single;
begin
  W := 13.0 * AScale;
  H := 10.0 * AScale;

  // Bayangan landasan
  ABmp.FillEllipseAntialias(ACx + 1.5 * AScale, ABaseY + 1.5 * AScale,
    W * 1.15, 3.2 * AScale, BGRA(126, 112, 92, 50));

  // Badan bangunan masjid (putih gading)
  ABmp.FillRoundRectAntialias(ACx - W, ABaseY - H, ACx + W, ABaseY,
    2.0 * AScale, 2.0 * AScale, BGRA(242, 238, 228, 225));
  ABmp.RoundRectAntialias(ACx - W, ABaseY - H, ACx + W, ABaseY,
    2.0 * AScale, 2.0 * AScale, BGRA(176, 166, 150, 200), 1.0);

  // Kubah hijau zamrud lembut
  ABmp.FillEllipseAntialias(ACx, ABaseY - H, 6.0 * AScale, 5.5 * AScale,
    BGRA(88, 138, 112, 225));

  // Menara ramping di sisi kiri
  ABmp.FillRoundRectAntialias(ACx - W - 3.5 * AScale, ABaseY - H * 1.95,
    ACx - W + 0.5 * AScale, ABaseY, 1.0, 1.0, BGRA(236, 231, 220, 225));
  ABmp.FillEllipseAntialias(ACx - W - 1.5 * AScale, ABaseY - H * 2.0,
    2.2 * AScale, 2.5 * AScale, BGRA(88, 138, 112, 220));
end;

procedure TTopoRenderer.DrawJabalRahmahLandmark(ABmp: TBGRABitmap; ACx, ABaseY,
  AScale: Single);
var
  HillW, HillH, PilW, PilH: Single;
begin
  HillW := 34.0 * AScale;
  HillH := 26.0 * AScale;

  // Bukit Jabal Rahmah
  DrawMountainPeak(ABmp, ACx, ABaseY, HillW, HillH, 0.0, 215);

  // Tugu putih Jabal Rahmah di puncak
  PilW := 3.2 * AScale;
  PilH := 16.0 * AScale;
  ABmp.FillRoundRectAntialias(
    ACx - PilW, ABaseY - HillH - PilH + 2.0 * AScale,
    ACx + PilW, ABaseY - HillH + 3.0 * AScale,
    2.0 * AScale, 2.0 * AScale, BGRA(246, 244, 238, 240));
  ABmp.RoundRectAntialias(
    ACx - PilW, ABaseY - HillH - PilH + 2.0 * AScale,
    ACx + PilW, ABaseY - HillH + 3.0 * AScale,
    2.0 * AScale, 2.0 * AScale, BGRA(168, 158, 142, 210), 1.0);
end;

procedure TTopoRenderer.DrawHolyLandBackground(ABmp: TBGRABitmap);
var
  W, H, Sc: Single;
  ColContour, ColRoad: TBGRAPixel;
  RMakkah, RMina, RMuz, RArafah: TRectF;
begin
  W := FLayout.Width;
  H := FLayout.Height;
  Sc := FLayout.Scale;

  RMakkah := FLayout.NodeRects[ndHotelMakkah];
  RMina   := FLayout.NodeRects[ndMina];
  RMuz    := FLayout.NodeRects[ndMuzdalifah];
  RArafah := FLayout.NodeRects[ndArafah];

  // 1. Gradasi pasir gurun Tanah Suci (hangat & nyaman dipandang)
  ABmp.GradientFill(0, 0, FLayout.Width, FLayout.Height,
    BGRA(246, 238, 221, 255),
    BGRA(236, 224, 200, 255),
    gtLinear, PointF(0, 0), PointF(0, H), dmSet);

  // 2. Garis jaringan jalan halus & kontur lembah gurun
  ColContour := BGRA(192, 174, 146, 72);
  ColRoad    := BGRA(184, 166, 138, 92);

  DrawDesertCurve(ABmp, PointF(0, H * 0.62), PointF(W * 0.28, H * 0.56),
    PointF(W * 0.64, H * 0.88), 1.2 * Sc, ColContour);
  DrawDesertCurve(ABmp, PointF(0, H * 0.72), PointF(W * 0.36, H * 0.64),
    PointF(W * 0.78, H * 0.96), 1.0 * Sc, ColContour);
  DrawDesertCurve(ABmp, PointF(W * 0.14, H * 0.98), PointF(W * 0.44, H * 0.74),
    PointF(W * 0.92, H * 0.66), 1.1 * Sc, ColRoad);
  DrawDesertCurve(ABmp, PointF(W * 0.76, H * 0.04), PointF(W * 0.82, H * 0.28),
    PointF(W * 0.68, H * 0.46), 1.0 * Sc, ColContour);
  DrawDesertCurve(ABmp, PointF(W * 0.48, H * 0.96), PointF(W * 0.70, H * 0.78),
    PointF(W * 0.98, H * 0.82), 1.1 * Sc, ColContour);

  // 3. Gugusan Pegunungan & Perbukitan Batu Armuzna (efek relief 3D)
  DrawMountainPeak(ABmp, W * 0.43, H * 0.24, 58 * Sc, 56 * Sc, -0.10, 170);
  DrawMountainPeak(ABmp, W * 0.54, H * 0.23, 66 * Sc, 68 * Sc,  0.08, 185);
  DrawMountainPeak(ABmp, W * 0.63, H * 0.25, 48 * Sc, 44 * Sc,  0.14, 165);
  DrawMountainPeak(ABmp, W * 0.35, H * 0.26, 44 * Sc, 42 * Sc, -0.12, 160);

  // Perbukitan antara Makkah dan Mina (sisi barat)
  DrawMountainPeak(ABmp, W * 0.12, H * 0.34, 38 * Sc, 34 * Sc, -0.06, 155);
  DrawMountainPeak(ABmp, W * 0.08, H * 0.68, 42 * Sc, 40 * Sc,  0.10, 165);
  DrawMountainPeak(ABmp, W * 0.16, H * 0.74, 34 * Sc, 30 * Sc, -0.08, 150);

  // Perbukitan rendah di selatan Muzdalifah (mengapit jalur Murur)
  DrawMountainPeak(ABmp, W * 0.59, H * 0.80, 40 * Sc, 34 * Sc,  0.06, 155);
  DrawMountainPeak(ABmp, W * 0.65, H * 0.83, 30 * Sc, 24 * Sc, -0.10, 145);

  // Bukit terpisah di Timur Laut & belakang Arafah
  DrawMountainPeak(ABmp, W * 0.87, H * 0.16, 40 * Sc, 30 * Sc,  0.08, 150);
  DrawMountainPeak(ABmp, W * 0.93, H * 0.76, 52 * Sc, 46 * Sc, -0.08, 165);
  DrawMountainPeak(ABmp, W * 0.85, H * 0.80, 36 * Sc, 28 * Sc,  0.12, 145);

  // 4. Landmark Ikonik Tanah Suci (proporsional & tidak menghalangi simpul)
  DrawKabahLandmark(ABmp, RMakkah.Left + 24.0 * Sc, RMakkah.Top - 16.0 * Sc, Sc);
  DrawMosqueLandmark(ABmp, RMina.Left + 22.0 * Sc, RMina.Top - 14.0 * Sc, Sc * 0.92);
  DrawMosqueLandmark(ABmp, RMuz.Left + 26.0 * Sc, RMuz.Top - 14.0 * Sc, Sc * 0.88);
  DrawJabalRahmahLandmark(ABmp, RArafah.Right - 28.0 * Sc, RArafah.Top - 12.0 * Sc, Sc * 0.95);
  DrawMosqueLandmark(ABmp, RArafah.Left + 18.0 * Sc, RArafah.Bottom + 24.0 * Sc, Sc * 0.88);
end;

procedure TTopoRenderer.DrawAtmosphereLayer(const AState: TSimState;
  AAnimTimeSec: Double; ANightFactor: Single);
var
  W, H, Sc, Twinkle, BandH, MoonX, MoonY, MoonR: Single;
  TimeTint, HeatTint, TopGlow, SkyCol, StarCol: TBGRAPixel;
  M, I: Integer;
begin
  W := FLayout.Width;
  H := FLayout.Height;
  Sc := FLayout.Scale;

  M := AState.MinuteOfDay mod 1440;
  if M < 0 then
    Inc(M, 1440);

  // 1. Pencahayaan ambien siklus waktu (Siang terang -> Senja -> Malam Dark Mode)
  TimeTint := ComputeTimeTintBGRA(M);
  if TimeTint.alpha > 0 then
    FFrameBuffer.FillRect(0, 0, FLayout.Width, FLayout.Height,
      TimeTint, dmDrawWithTransparency);

  // 2. Gradasi langit malam lebih pekat di bagian atas saat Dark Mode malam aktif
  if ANightFactor > 0.02 then
  begin
    BandH := H * 0.52;
    SkyCol := WithAlpha(ThemeBGRA.AmbientNightSky,
      Round(ThemeBGRA.AmbientNightSky.alpha * ANightFactor));
    FFrameBuffer.GradientFill(0, 0, FLayout.Width, Round(BandH),
      SkyCol, BGRA(SkyCol.red, SkyCol.green, SkyCol.blue, 0),
      gtLinear, PointF(0, 0), PointF(0, BandH), dmDrawWithTransparency);
  end;

  // 3. Semburat langit horizon saat fajar / senja
  if ((M >= 290) and (M <= 420)) or ((M >= 1005) and (M <= 1155)) then
  begin
    BandH := H * 0.34;
    TopGlow := WithAlpha(TimeTint, Min(72, Round(TimeTint.alpha * 1.15)));
    FFrameBuffer.GradientFill(0, 0, FLayout.Width, Round(BandH),
      TopGlow, BGRA(TopGlow.red, TopGlow.green, TopGlow.blue, 0),
      gtLinear, PointF(0, 0), PointF(0, BandH), dmDrawWithTransparency);
  end;

  // 4. Bintang & bulan sabit halus di langit utara saat malam mabit
  if ANightFactor > 0.08 then
  begin
    for I := 0 to NIGHT_STAR_COUNT - 1 do
    begin
      Twinkle := 0.55 + 0.45 * Sin(AAnimTimeSec * 2.2 + FNightStars[I].Phase);
      StarCol := BGRA(255, 248, 224, Round(215 * ANightFactor * Twinkle));
      FFrameBuffer.FillEllipseAntialias(
        FNightStars[I].X * W,
        FNightStars[I].Y * H,
        FNightStars[I].Size * Sc,
        FNightStars[I].Size * Sc,
        StarCol);
    end;

    // Bulan sabit halus di langit utara (bebas dari linimasa & notifikasi)
    MoonX := W * 0.72;
    MoonY := H * 0.105;
    MoonR := 9.0 * Sc;
    FFrameBuffer.FillEllipseAntialias(MoonX, MoonY, MoonR * 1.8, MoonR * 1.8,
      BGRA(242, 232, 198, Round(26 * ANightFactor)));
    FFrameBuffer.FillEllipseAntialias(MoonX, MoonY, MoonR, MoonR,
      BGRA(250, 242, 214, Round(210 * ANightFactor)));
    FFrameBuffer.FillEllipseAntialias(MoonX + MoonR * 0.38, MoonY - MoonR * 0.14,
      MoonR * 0.88, MoonR * 0.88,
      BGRA(14, 22, 38, Round(220 * ANightFactor)));
  end;

  // 5. Bias panas gurun (Heat Haze) saat suhu tinggi di siang hari (>= 36.5°C)
  if ANightFactor < 0.75 then
  begin
    HeatTint := ComputeHeatTintBGRA(AState.CurrentTempC);
    if HeatTint.alpha > 0 then
    begin
      HeatTint.alpha := Round(HeatTint.alpha * (1.0 - ANightFactor));
      FFrameBuffer.GradientFill(0, 0, FLayout.Width, FLayout.Height,
        BGRA(HeatTint.red, HeatTint.green, HeatTint.blue, Round(HeatTint.alpha * 0.25)),
        HeatTint,
        gtLinear, PointF(0, 0), PointF(0, H), dmDrawWithTransparency);
    end;
  end;
end;

procedure TTopoRenderer.DrawSandWeatherLayer(const AState: TSimState;
  ADeltaSec, AAnimTimeSec, ANightFactor: Single);
var
  WindFactor, NightDim, W, H, Sc, Px, Py, Rad, StreakLen: Single;
  I: Integer;
  BaseCol, Col: TBGRAPixel;
begin
  // Angin pasir lembut selalu hadir tipis di gurun, menguat saat suhu terik >= 38°C
  if AState.CurrentTempC >= 38.0 then
    WindFactor := 0.35 + Min(0.65, (AState.CurrentTempC - 38.0) / 8.0 * 0.65)
  else if AState.CurrentTempC >= 32.0 then
    WindFactor := 0.18 + ((AState.CurrentTempC - 32.0) / 6.0) * 0.17
  else
    WindFactor := 0.12;

  if not AState.Paused then
    UpdateSandParticles(ADeltaSec, WindFactor);

  // Redupkan partikel pasir saat malam agar tidak terlalu kontras di atas latar gelap
  NightDim := 1.0 - (ANightFactor * 0.55);

  W := FLayout.Width;
  H := FLayout.Height;
  Sc := FLayout.Scale;

  for I := 0 to SAND_PARTICLE_COUNT - 1 do
  begin
    case FSandParticles[I].Tone of
      0: BaseCol := ThemeBGRA.SandParticleLight;
      1: BaseCol := ThemeBGRA.SandParticleMid;
    else
      BaseCol := ThemeBGRA.SandParticleWarm;
    end;

    Col := WithAlpha(BaseCol,
      Round(BaseCol.alpha * (0.28 + WindFactor * 0.72) * NightDim));
    Px := FSandParticles[I].X * W;
    Py := FSandParticles[I].Y * H +
          Sin(AAnimTimeSec * 1.8 + FSandParticles[I].Phase) * (3.5 * Sc);
    Rad := FSandParticles[I].Size * Sc;

    if WindFactor >= 0.55 then
    begin
      StreakLen := (5.0 + WindFactor * 9.0) * Sc;
      FFrameBuffer.DrawLineAntialias(Px - StreakLen, Py + 1.0 * Sc, Px, Py,
        WithAlpha(Col, Round(Col.alpha * 0.65)), Max(1.0, Rad * 0.65));
    end;

    FFrameBuffer.FillEllipseAntialias(Px, Py, Rad, Rad * 0.75, Col);
  end;
end;

procedure TTopoRenderer.BuildStaticLayer(const AScenario: TScenarioConfig);
var
  Cr: TCorridorID;
  Sc, TrackW: Single;
  Pos, Tan: TPointF;
begin
  Sc := FLayout.Scale;

  // Bangun latar topografi Tanah Suci di cache statis
  DrawHolyLandBackground(FStaticCache);

  // 4 Koridor Dasar Taraddudi + Panah Arah
  FStaticCache.LineCap := pecRound;
  FStaticCache.JoinStyle := pjsRound;

  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    if Length(FCorridorPts[Cr]) < 2 then
      Continue;
    TrackW := FLayout.Corridors[Cr].TrackWidth;

    FStaticCache.DrawPolyLineAntialias(FCorridorPts[Cr],
      ThemeBGRA.CorridorBorder, TrackW + 2.5 * Sc, False);
    FStaticCache.DrawPolyLineAntialias(FCorridorPts[Cr],
      ThemeBGRA.CorridorTrack, TrackW, False);

    // Panah arah di titik tengah koridor
    Pos := SampleCorridorPoint(FLayout, Cr, 0.50, False);
    Tan := SampleCorridorTangent(FLayout, Cr, 0.50, False);
    DrawChevron(FStaticCache, Pos, Tan, 4.5 * Sc,
      WithAlpha(ThemeBGRA.CorridorArrow, 170));
  end;

  FStaticDirty := False;
end;

procedure TTopoRenderer.DrawDynamicCorridors(const AState: TSimState;
  const AScenario: TScenarioConfig; APulse01, ANightFactor: Single);
var
  Cr: TCorridorID;
  Sc, TrackW, InnerW, LblW: Single;
  Col, LabelCol: TBGRAPixel;
  IsSelected, IsHovered: Boolean;
  CapStr, LblStr: string;
begin
  Sc := FLayout.Scale;
  FFrameBuffer.LineCap := pecRound;
  FFrameBuffer.JoinStyle := pjsRound;

  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    if Length(FCorridorPts[Cr]) < 2 then
      Continue;

    TrackW := FLayout.Corridors[Cr].TrackWidth;
    IsSelected := (AState.SelectionKind = skCorridor) and (AState.SelectedCorridor = Cr);
    IsHovered  := (FHoveredHit.Kind = htCorridor) and (FHoveredHit.Corridor = Cr);

    // Sorotan bingkai saat terpilih / hover
    if IsSelected or IsHovered then
    begin
      if IsSelected then
        Col := LerpBGRA(ThemeBGRA.NodeFocusBorder, BGRA(220, 214, 198, 255), ANightFactor * 0.7)
      else
        Col := WithAlpha(LerpBGRA(ThemeBGRA.NodeFocusBorder, BGRA(220, 214, 198, 255), ANightFactor * 0.7), 140);
      FFrameBuffer.DrawPolyLineAntialias(FCorridorPts[Cr], Col, TrackW + 5.0 * Sc, False);
      FFrameBuffer.DrawPolyLineAntialias(FCorridorPts[Cr], ThemeBGRA.CorridorTrack, TrackW, False);
    end;

    // Lapisan warna kepadatan koridor / Jalur Prioritas (tetap terang di atas malam)
    if AState.Corridors[Cr].PriorityLaneTimerMin > 0.0 then
    begin
      Col := WithAlpha(ThemeBGRA.PriorityLane, 215);
      FFrameBuffer.DrawPolyLineAntialias(FCorridorPts[Cr], Col, TrackW * 0.65, False);
    end
    else if AState.Corridors[Cr].ActiveBusCount > 0 then
    begin
      Col := StatusToBGRA(AState.Corridors[Cr].StatusLevel, 200);
      if AState.Corridors[Cr].StatusLevel = slEmergency then
        Col.alpha := Round(160 + 85 * APulse01);
      InnerW := TrackW * Min(0.82, 0.30 + AState.Corridors[Cr].Density01 * 0.45);
      FFrameBuffer.DrawPolyLineAntialias(FCorridorPts[Cr], Col, InnerW, False);
    end;

    // Label koridor (lebih besar + latar tipis saat senja/malam agar kontras)
    if FShowCorridorLabels then
    begin
      LblStr := TrSafe(AScenario.Corridors[Cr].LabelKey, UpperCase(CorridorIDToStr(Cr)));
      SetFont(FFrameBuffer, 15.0 * Sc, True, False);
      if ANightFactor >= 0.25 then
      begin
        LabelCol := BGRA(248, 244, 236, 255);
        LblW := Max(36.0 * Sc, FFrameBuffer.TextSize(LblStr).cx + 10.0 * Sc);
        FFrameBuffer.FillRoundRectAntialias(
          FLayout.Corridors[Cr].LabelPos.X - LblW * 0.5,
          FLayout.Corridors[Cr].LabelPos.Y - 10.5 * Sc,
          FLayout.Corridors[Cr].LabelPos.X + LblW * 0.5,
          FLayout.Corridors[Cr].LabelPos.Y + 8.5 * Sc,
          4.0 * Sc, 4.0 * Sc,
          BGRA(18, 24, 38, Round(145 * Min(1.0, ANightFactor * 1.4))));
      end
      else
        LabelCol := ThemeBGRA.TextPrimary;

      FFrameBuffer.TextOut(
        FLayout.Corridors[Cr].LabelPos.X,
        FLayout.Corridors[Cr].LabelPos.Y - 8.5 * Sc,
        LblStr, LabelCol, taCenter);
    end;

    // Badge kepadatan atau penutupan lajur di koridor Z-M / A-Z saat aktif
    if (AState.Corridors[Cr].ActiveBusCount > 0) or
       (AState.Corridors[Cr].CapOverride > 0) or
       (AState.Corridors[Cr].PriorityLaneTimerMin > 0.0) then
    begin
      CapStr := Format('%d/%d', [AState.Corridors[Cr].ActiveBusCount,
        AState.Corridors[Cr].EffectiveCap]);
      if AState.Corridors[Cr].CapOverride > 0 then
        Col := ThemeBGRA.Status[slEmergency]
      else if AState.Corridors[Cr].PriorityLaneTimerMin > 0.0 then
        Col := ThemeBGRA.PriorityLane
      else
        Col := StatusToBGRA(AState.Corridors[Cr].StatusLevel, 235);

      DrawBadgePill(FFrameBuffer,
        FLayout.Corridors[Cr].LabelPos.X,
        FLayout.Corridors[Cr].LabelPos.Y + 19.5 * Sc,
        48.0 * Sc, 19.0 * Sc, CapStr, Col, BGRA(255, 255, 255, 255), 13.0 * Sc);
    end;
  end;
end;

procedure TTopoRenderer.DrawMururLane(const AState: TSimState; APulse01,
  ANightFactor: Single);
var
  I: Integer;
  Sc, Len: Single;
  Col: TBGRAPixel;
  Pos, Tan: TPointF;
begin
  Sc := FLayout.Scale;
  FFrameBuffer.LineCap := pecRound;
  FFrameBuffer.JoinStyle := pjsRound;

  if AState.MururEnabled then
  begin
    Col := LerpBGRA(ThemeBGRA.MururLane, BGRA(112, 214, 208, 255), ANightFactor * 0.85);
    if FHoveredHit.Kind = htMururLane then
      FFrameBuffer.DrawPolyLineAntialias(FMururPts, WithAlpha(Col, 90), 9.0 * Sc, False);

    FFrameBuffer.DrawPolyLineAntialias(FMururPts, Col, 4.0 * Sc, False);

    // Panah arah di titik tengah kurva Murur (Arafah -> Mina)
    Pos := FLayout.Murur.Points[MURUR_ARC_STEPS div 2];
    Tan := PointF(
      FLayout.Murur.Points[(MURUR_ARC_STEPS div 2) + 1].X -
        FLayout.Murur.Points[(MURUR_ARC_STEPS div 2) - 1].X,
      FLayout.Murur.Points[(MURUR_ARC_STEPS div 2) + 1].Y -
        FLayout.Murur.Points[(MURUR_ARC_STEPS div 2) - 1].Y
    );
    Len := Sqrt(Tan.X * Tan.X + Tan.Y * Tan.Y);
    if Len > 0.01 then
    begin
      Tan.X := Tan.X / Len;
      Tan.Y := Tan.Y / Len;
      DrawChevron(FFrameBuffer, Pos, Tan, 4.8 * Sc, Col);
    end;

    SetFont(FFrameBuffer, 14.5 * Sc, True, False);
    FFrameBuffer.TextOut(FLayout.Murur.LabelPos.X, FLayout.Murur.LabelPos.Y - 8.0 * Sc,
      TrSafe('map.murur_lane', 'Jalur Murur (Risti)'), Col, taCenter);
  end
  else
  begin
    // Garis putus-putus halus ketika Murur belum diaktifkan (zero allocation)
    Col := WithAlpha(ThemeBGRA.MururLane, Round(120 + 40 * APulse01));
    I := 0;
    while I < MURUR_ARC_STEPS do
    begin
      FFrameBuffer.DrawLineAntialias(
        FLayout.Murur.Points[I].X, FLayout.Murur.Points[I].Y,
        FLayout.Murur.Points[I + 1].X, FLayout.Murur.Points[I + 1].Y,
        Col, 2.0 * Sc);
      Inc(I, 2);
    end;
  end;
end;

procedure TTopoRenderer.DrawTentBlocks(ANode: TNodeID; const AState: TSimState;
  const AScenario: TScenarioConfig);
var
  Mk: TMaktabID;
  R: TRectF;
  Sc, FillRatio, FillH, BarTop: Single;
  Cnt, Cap: Integer;
  FillCol, BorderCol: TBGRAPixel;
begin
  Sc := FLayout.Scale;
  for Mk := Low(TMaktabID) to High(TMaktabID) do
  begin
    R := FLayout.TentRects[ANode, Mk];
    Cnt := AState.Nodes[ANode].GroupCountByMaktab[Mk];

    if ANode = ndMina then
      Cap := Max(1, AScenario.Maktabs[Mk].MinaComfortCap)
    else
      Cap := Max(1, AScenario.Maktabs[Mk].TotalGroups);

    FillRatio := Min(1.0, Cnt / Cap);

    // Latar tenda kosong
    FFrameBuffer.FillRoundRectAntialias(R.Left, R.Top, R.Right, R.Bottom,
      FLayout.TentCornerRad, FLayout.TentCornerRad, ThemeBGRA.MaktabEmptyTent);

    // Isian proporsional dari bawah ke atas
    if FillRatio > 0.01 then
    begin
      FillH := (R.Bottom - R.Top) * FillRatio;
      BarTop := R.Bottom - FillH;
      if ANode = ndMina then
        FillCol := MaktabToBGRA(Mk, 220)
      else
        FillCol := MaktabToSoftBGRA(Mk, 220);

      FFrameBuffer.FillRoundRectAntialias(R.Left + 1.0, BarTop, R.Right - 1.0, R.Bottom - 1.0,
        FLayout.TentCornerRad * 0.7, FLayout.TentCornerRad * 0.7, FillCol);
    end;

    // Bingkai tenda (merah bila over-capacity atau AC mati)
    if (ANode = ndMina) and
       ((Cnt > Cap) or
        ((AState.Nodes[ndMina].ACFailureMin > 0.0) and
         (AState.Nodes[ndMina].ACFailureMaktab = Mk))) then
      BorderCol := ThemeBGRA.Status[slEmergency]
    else if (AState.SelectionKind = skMaktab) and (AState.SelectedMaktab = Mk) then
      BorderCol := ThemeBGRA.NodeFocusBorder
    else
      BorderCol := WithAlpha(MaktabToBGRA(Mk), 180);

    FFrameBuffer.RoundRectAntialias(R.Left, R.Top, R.Right, R.Bottom,
      FLayout.TentCornerRad, FLayout.TentCornerRad, BorderCol, 1.5 * Sc);

    // Label huruf maktab & angka rombongan (diperbesar agar jelas)
    SetFont(FFrameBuffer, 14.5 * Sc, True, True);
    FFrameBuffer.TextOut((R.Left + R.Right) * 0.5, R.Top + 4.0 * Sc,
      MaktabIDToStr(Mk), ThemeBGRA.TextPrimary, taCenter);
    FFrameBuffer.TextOut((R.Left + R.Right) * 0.5, R.Bottom - 19.0 * Sc,
      IntToStr(Cnt), ThemeBGRA.TextPrimary, taCenter);
  end;
end;

procedure TTopoRenderer.DrawMuzdalifahQueue(const AState: TSimState;
  APulse01: Single);
const
  COLS = 10;
  ROWS = 4;
  MAX_TOKENS = COLS * ROWS;
var
  QR: TRectF;
  Sc, CellW, CellH, Cx, Cy, Rad: Single;
  TotalGrp, RistiGrp, ShownTotal, ShownRisti, I, ColIdx, RowIdx: Integer;
  Mk: TMaktabID;
  Col: TBGRAPixel;
  HasRistiFocus: Boolean;
begin
  QR := FLayout.MuzdalifahQueueRect;
  Sc := FLayout.Scale;
  TotalGrp := AState.Nodes[ndMuzdalifah].GroupCount;
  RistiGrp := AState.Nodes[ndMuzdalifah].RistiCount;

  // Latar area hamparan terbuka
  FFrameBuffer.FillRoundRectAntialias(QR.Left, QR.Top, QR.Right, QR.Bottom,
    4.0 * Sc, 4.0 * Sc, WithAlpha(ThemeBGRA.MaktabEmptyTent, 175));

  if TotalGrp <= 0 then
    Exit;

  // Skala token: 1 token ~ 3 rombongan agar grid tetap bersih dan terbaca
  ShownTotal := Min(MAX_TOKENS, Max(1, Round(TotalGrp / 3.0)));
  ShownRisti := Min(ShownTotal, Round(RistiGrp / 3.0));
  if (RistiGrp > 0) and (ShownRisti = 0) then
    ShownRisti := 1;

  HasRistiFocus := AState.FilterRistiOnly or
                   AState.Maktabs[mkA].HighlightRisti or
                   AState.Maktabs[mkB].HighlightRisti or
                   AState.Maktabs[mkC].HighlightRisti;

  CellW := (QR.Right - QR.Left - 8.0 * Sc) / COLS;
  CellH := (QR.Bottom - QR.Top - 8.0 * Sc) / ROWS;
  Rad := Min(CellW, CellH) * 0.36;

  for I := 0 to ShownTotal - 1 do
  begin
    ColIdx := I mod COLS;
    RowIdx := I div COLS;
    Cx := QR.Left + 4.0 * Sc + (ColIdx + 0.5) * CellW;
    Cy := QR.Top + 4.0 * Sc + (RowIdx + 0.5) * CellH;

    Mk := TMaktabID(I mod MAKTAB_COUNT);
    if I < ShownRisti then
    begin
      // Berlian Risti
      Col := MaktabToBGRA(mkB, 255);
      if HasRistiFocus then
        DrawDiamond(FFrameBuffer, Cx, Cy, Rad * (1.10 + 0.15 * APulse01),
          Col, ThemeBGRA.GoldValid, 1.3 * Sc)
      else
        DrawDiamond(FFrameBuffer, Cx, Cy, Rad,
          Col, ThemeBGRA.RistiDiamondBorder, 1.0);
    end
    else
    begin
      // Pil Reguler (diredupkan saat Filter Risti aktif)
      if HasRistiFocus then
        Col := MaktabToBGRA(Mk, 65)
      else
        Col := MaktabToBGRA(Mk, 215);
      FFrameBuffer.FillRoundRectAntialias(Cx - Rad, Cy - Rad * 0.65,
        Cx + Rad, Cy + Rad * 0.65, Rad * 0.5, Rad * 0.5, Col);
    end;
  end;
end;

procedure TTopoRenderer.DrawNodes(const AState: TSimState;
  const AScenario: TScenarioConfig; APulse01, ANightFactor: Single);
var
  Nd: TNodeID;
  R: TRectF;
  Sc, Cx, BadgeX, BadgeY: Single;
  BorderCol, StatusCol: TBGRAPixel;
  BorderW: Single;
  IsSelected, IsHovered: Boolean;
  TitleStr, CountStr: string;
  ActiveMed, I: Integer;
begin
  Sc := FLayout.Scale;

  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    R := FLayout.NodeRects[Nd];
    Cx := (R.Left + R.Right) * 0.5;
    IsSelected := (AState.SelectionKind = skNode) and (AState.SelectedNode = Nd);
    IsHovered  := (FHoveredHit.Kind in [htNode, htTentBlock]) and (FHoveredHit.Node = Nd);
    StatusCol  := StatusToBGRA(AState.Nodes[Nd].StatusLevel, 255);

    // Pendar cahaya hangat di sekitar posko saat malam (agar objek tetap menonjol)
    if ANightFactor > 0.15 then
    begin
      FFrameBuffer.FillRoundRectAntialias(
        R.Left - 5.0 * Sc, R.Top - 5.0 * Sc,
        R.Right + 5.0 * Sc, R.Bottom + 5.0 * Sc,
        FLayout.NodeCornerRad + 4.0 * Sc, FLayout.NodeCornerRad + 4.0 * Sc,
        BGRA(255, 236, 194, Round(38 * ANightFactor)));
    end;

    // Bayangan halus di bawah kartu simpul
    FFrameBuffer.FillRoundRectAntialias(
      R.Left + 2.5 * Sc, R.Top + 3.5 * Sc,
      R.Right + 2.5 * Sc, R.Bottom + 3.5 * Sc,
      FLayout.NodeCornerRad, FLayout.NodeCornerRad,
      BGRA(16, 18, 26, Round(42 + 48 * ANightFactor)));

    // Denyut aura darurat halus saat simpul berada pada status Emergency
    if AState.Nodes[Nd].StatusLevel = slEmergency then
    begin
      FFrameBuffer.RoundRectAntialias(
        R.Left - 3.5 * Sc, R.Top - 3.5 * Sc,
        R.Right + 3.5 * Sc, R.Bottom + 3.5 * Sc,
        FLayout.NodeCornerRad + 3.0 * Sc, FLayout.NodeCornerRad + 3.0 * Sc,
        WithAlpha(ThemeBGRA.Status[slEmergency], Round(90 + 125 * APulse01)),
        3.0 * Sc);
    end;

    // Isi kartu simpul (tetap terang & bersih meskipun malam Dark Mode)
    FFrameBuffer.FillRoundRectAntialias(R.Left, R.Top, R.Right, R.Bottom,
      FLayout.NodeCornerRad, FLayout.NodeCornerRad, ThemeBGRA.NodeFill);

    // Pita atas warna status / aksen Hotel
    if Nd = ndHotelMakkah then
      FFrameBuffer.FillRoundRectAntialias(R.Left + 1.0, R.Top + 1.0,
        R.Right - 1.0, R.Top + 6.0 * Sc, 4.0 * Sc, 4.0 * Sc, ThemeBGRA.NodeHotelTrim)
    else
      FFrameBuffer.FillRoundRectAntialias(R.Left + 1.0, R.Top + 1.0,
        R.Right - 1.0, R.Top + 6.0 * Sc, 4.0 * Sc, 4.0 * Sc, StatusCol);

    // Garis bingkai simpul
    if IsSelected then
    begin
      BorderCol := ThemeBGRA.NodeFocusBorder;
      BorderW := 2.6 * Sc;
    end
    else if IsHovered then
    begin
      BorderCol := ThemeBGRA.NodeFocusBorder;
      BorderW := 1.8 * Sc;
    end
    else
    begin
      BorderCol := ThemeBGRA.NodeBorder;
      BorderW := 1.3 * Sc;
    end;

    FFrameBuffer.RoundRectAntialias(R.Left, R.Top, R.Right, R.Bottom,
      FLayout.NodeCornerRad, FLayout.NodeCornerRad, BorderCol, BorderW);

    // Nama Simpul (diperbesar agar tajam)
    TitleStr := TrSafe(AScenario.Nodes[Nd].NameKey, UpperCase(NodeIDToStr(Nd)));
    SetFont(FFrameBuffer, 16.5 * Sc, True, False);
    FFrameBuffer.TextOut(Cx, R.Top + 7.5 * Sc, TitleStr, ThemeBGRA.TextPrimary, taCenter);

    // Angka Rombongan & Kapasitas Nyaman
    CountStr := Format('%d / %d', [AState.Nodes[Nd].GroupCount,
      AScenario.Nodes[Nd].ComfortCap]);
    SetFont(FFrameBuffer, 15.0 * Sc, True, True);
    FFrameBuffer.TextOut(Cx, R.Top + 25.0 * Sc, CountStr, StatusCol, taCenter);

    // Konten internal khusus tiap simpul
    case Nd of
      ndArafah, ndMina:
        DrawTentBlocks(Nd, AState, AScenario);
      ndMuzdalifah:
        DrawMuzdalifahQueue(AState, APulse01);
      ndHotelMakkah:
        begin
          SetFont(FFrameBuffer, 13.5 * Sc, False, False);
          FFrameBuffer.TextOut(Cx, R.Bottom - 23.0 * Sc,
            TrSafe('node.hotel_makkah_sub', 'Hotel / Selesai'),
            ThemeBGRA.TextSecondary, taCenter);
        end;
    end;

    // Lencana Unit Pendukung di tepi atas-kanan simpul
    BadgeX := R.Right - 17.0 * Sc;
    BadgeY := R.Top - 3.0 * Sc;

    if AState.Nodes[Nd].MarshalCount > 0 then
    begin
      DrawBadgePill(FFrameBuffer, BadgeX, BadgeY, 34.0 * Sc, 20.0 * Sc,
        'P' + IntToStr(AState.Nodes[Nd].MarshalCount),
        ThemeBGRA.PriorityLane, BGRA(255, 255, 255, 255), 13.0 * Sc);
      BadgeX := BadgeX - 37.0 * Sc;
    end;

    if AState.Nodes[Nd].MedicalTeamCount > 0 then
    begin
      DrawBadgePill(FFrameBuffer, BadgeX, BadgeY, 34.0 * Sc, 20.0 * Sc,
        'M' + IntToStr(AState.Nodes[Nd].MedicalTeamCount),
        ThemeBGRA.Status[slSafe], BGRA(255, 255, 255, 255), 13.0 * Sc);
      BadgeX := BadgeX - 37.0 * Sc;
    end;

    if AState.Nodes[Nd].HydrationActiveMin > 0.0 then
    begin
      DrawBadgePill(FFrameBuffer, BadgeX, BadgeY, 38.0 * Sc, 20.0 * Sc,
        'H2O', ThemeBGRA.MururLane, BGRA(255, 255, 255, 255), 12.5 * Sc);
      BadgeX := BadgeX - 41.0 * Sc;
    end;

    // Hitung insiden medis aktif di simpul ini
    ActiveMed := 0;
    for I := 0 to High(AState.Incidents) do
      if (AState.Incidents[I].Node = Nd) and
         (AState.Incidents[I].State in [isActive, isBeingTreated]) then
        Inc(ActiveMed);

    if ActiveMed > 0 then
    begin
      DrawBadgePill(FFrameBuffer, R.Left + 18.0 * Sc, R.Top - 3.0 * Sc,
        34.0 * Sc, 20.0 * Sc, '+' + IntToStr(ActiveMed),
        ThemeBGRA.AmbulanceCross, BGRA(255, 255, 255, 255), 13.5 * Sc);
    end;
  end;
end;

procedure TTopoRenderer.DrawBuses(const AState: TSimState; ANightFactor: Single);
var
  I: Integer;
  Sc, BusW, BusH, OffsetY: Single;
  Pos: TPointF;
  FillCol, BorderCol: TBGRAPixel;
  IsReverse, IsRistiLoad: Boolean;
begin
  Sc := FLayout.Scale;
  BusW := 12.0 * Sc;
  BusH := 6.5 * Sc;

  for I := 0 to MAX_TOTAL_BUSES - 1 do
  begin
    if (not AState.Buses[I].Active) or
       (not (AState.Buses[I].State in [bsMovingLoaded, bsReturningEmpty, bsBreakdown])) then
      Continue;

    IsReverse := AState.Buses[I].State = bsReturningEmpty;

    if AState.Buses[I].IsMururTrip and (not IsReverse) then
      Pos := SampleMururPoint(FLayout, AState.Buses[I].Progress01)
    else
      Pos := SampleCorridorPoint(FLayout, AState.Buses[I].CurrentCorridor,
        AState.Buses[I].Progress01, IsReverse);

    // Sedikit geseran vertikal per bus agar armada paralel tidak saling menumpuk total
    OffsetY := ((I mod 3) - 1) * (3.2 * Sc);
    Pos.Y := Pos.Y + OffsetY;

    // Pendar lampu kendaraan lembut saat malam agar bus langsung terlihat jelas
    if ANightFactor > 0.25 then
      FFrameBuffer.FillEllipseAntialias(Pos.X, Pos.Y, BusW * 0.85, BusH * 1.05,
        BGRA(255, 240, 192, Round(62 * ANightFactor)));

    if AState.Buses[I].State = bsBreakdown then
    begin
      FillCol := ThemeBGRA.BreakdownBadge;
      BorderCol := BGRA(255, 255, 255, 255);
    end
    else if IsReverse then
    begin
      FillCol := MaktabToSoftBGRA(AState.Buses[I].Maktab, 190);
      BorderCol := MaktabToBGRA(AState.Buses[I].Maktab, 235);
    end
    else
    begin
      FillCol := MaktabToBGRA(AState.Buses[I].Maktab, 255);
      BorderCol := BGRA(255, 255, 255, 225);
    end;

    FFrameBuffer.FillRoundRectAntialias(
      Pos.X - BusW * 0.5, Pos.Y - BusH * 0.5,
      Pos.X + BusW * 0.5, Pos.Y + BusH * 0.5,
      2.5 * Sc, 2.5 * Sc, FillCol);
    FFrameBuffer.RoundRectAntialias(
      Pos.X - BusW * 0.5, Pos.Y - BusH * 0.5,
      Pos.X + BusW * 0.5, Pos.Y + BusH * 0.5,
      2.5 * Sc, 2.5 * Sc, BorderCol, 1.0);

    // Penanda emas tipis di tengah bus bila membawa rombongan Risti
    IsRistiLoad := (AState.Buses[I].CarryingGroupID >= 0) and
                   (AState.Buses[I].CarryingGroupID < TOTAL_GROUPS) and
                   (AState.Groups[AState.Buses[I].CarryingGroupID].GroupType = gtRisti);
    if IsRistiLoad and (AState.Buses[I].State = bsMovingLoaded) then
      DrawDiamond(FFrameBuffer, Pos.X, Pos.Y, 2.6 * Sc,
        ThemeBGRA.GoldValid, ThemeBGRA.RistiDiamondBorder, 0.7);
  end;
end;

procedure TTopoRenderer.DrawAmbulance(const AState: TSimState; APulse01: Single);
var
  Sc, R: Single;
  Pos: TPointF;
begin
  if not AState.Corridors[crZM].AmbulanceActive then
    Exit;

  Sc := FLayout.Scale;
  Pos := SampleAmbulancePoint(FLayout, AState.Corridors[crZM].AmbulanceProgress01);
  R := 7.5 * Sc;

  // Aura tepi lembut
  FFrameBuffer.FillEllipseAntialias(Pos.X, Pos.Y, R + 3.0 * Sc, R + 3.0 * Sc,
    WithAlpha(ThemeBGRA.AmbulanceCross, Round(60 + 90 * APulse01)));

  // Lingkaran putih + palang merah bersih
  FFrameBuffer.FillEllipseAntialias(Pos.X, Pos.Y, R, R, ThemeBGRA.AmbulanceBg);
  FFrameBuffer.EllipseAntialias(Pos.X, Pos.Y, R, R, ThemeBGRA.AmbulanceCross, 1.4 * Sc);

  FFrameBuffer.DrawLineAntialias(Pos.X - 3.6 * Sc, Pos.Y, Pos.X + 3.6 * Sc, Pos.Y,
    ThemeBGRA.AmbulanceCross, 2.2 * Sc);
  FFrameBuffer.DrawLineAntialias(Pos.X, Pos.Y - 3.6 * Sc, Pos.X, Pos.Y + 3.6 * Sc,
    ThemeBGRA.AmbulanceCross, 2.2 * Sc);
end;

procedure TTopoRenderer.DrawLegend;
var
  Sc, Y: Single;
  LR: TRectF;
begin
  if not FShowLegend then
    Exit;

  Sc := FLayout.Scale;
  LR := FLayout.LegendRect;
  if (LR.Right - LR.Left) < 206.0 * Sc then
    LR.Right := LR.Left + 206.0 * Sc;
  if (LR.Bottom - LR.Top) < 56.0 * Sc then
    LR.Top := LR.Bottom - 56.0 * Sc;

  FFrameBuffer.FillRoundRectAntialias(LR.Left + 2.0 * Sc, LR.Top + 3.0 * Sc,
    LR.Right + 2.0 * Sc, LR.Bottom + 3.0 * Sc, 6.0 * Sc, 6.0 * Sc,
    BGRA(16, 18, 26, 48));
  FFrameBuffer.FillRoundRectAntialias(LR.Left, LR.Top, LR.Right, LR.Bottom,
    6.0 * Sc, 6.0 * Sc, WithAlpha(ThemeBGRA.LegendBg, 244));
  FFrameBuffer.RoundRectAntialias(LR.Left, LR.Top, LR.Right, LR.Bottom,
    6.0 * Sc, 6.0 * Sc, ThemeBGRA.LegendBorder, 1.0);

  SetFont(FFrameBuffer, 14.5 * Sc, False, False);

  // Baris 1: Reguler (Pil) & Risti (Berlian)
  Y := LR.Top + 17.0 * Sc;
  FFrameBuffer.FillRoundRectAntialias(LR.Left + 10.0 * Sc, Y - 4.0 * Sc,
    LR.Left + 25.0 * Sc, Y + 4.0 * Sc, 3.5 * Sc, 3.5 * Sc, ThemeBGRA.MaktabSolid[mkA]);
  FFrameBuffer.TextOut(LR.Left + 32.0 * Sc, Y - 8.5 * Sc,
    TrSafe('map.legend_regular', 'Reguler'), ThemeBGRA.TextPrimary, taLeftJustify);

  DrawDiamond(FFrameBuffer, LR.Left + 120.0 * Sc, Y, 5.2 * Sc,
    ThemeBGRA.MaktabSolid[mkB], ThemeBGRA.RistiDiamondBorder, 1.0);
  FFrameBuffer.TextOut(LR.Left + 132.0 * Sc, Y - 8.5 * Sc,
    TrSafe('map.legend_risti', 'Risti'), ThemeBGRA.TextPrimary, taLeftJustify);

  // Baris 2: Bus & Jalur Murur
  Y := LR.Top + 39.0 * Sc;
  FFrameBuffer.FillRoundRectAntialias(LR.Left + 10.0 * Sc, Y - 4.5 * Sc,
    LR.Left + 26.0 * Sc, Y + 4.5 * Sc, 2.5 * Sc, 2.5 * Sc, ThemeBGRA.MaktabSolid[mkC]);
  FFrameBuffer.TextOut(LR.Left + 32.0 * Sc, Y - 8.5 * Sc,
    TrSafe('map.legend_bus', 'Bus'), ThemeBGRA.TextPrimary, taLeftJustify);

  FFrameBuffer.DrawLineAntialias(LR.Left + 112.0 * Sc, Y,
    LR.Left + 126.0 * Sc, Y, ThemeBGRA.MururLane, 2.8 * Sc);
  FFrameBuffer.TextOut(LR.Left + 132.0 * Sc, Y - 8.5 * Sc,
    TrSafe('map.legend_murur', 'Murur'), ThemeBGRA.TextPrimary, taLeftJustify);
end;

procedure TTopoRenderer.DrawPhaseTimeline(const AState: TSimState;
  APulse01: Single);
var
  Sc, BarL, BarR, BarT, BarB, TrackL, TrackR, TrackY, TrackW, TrackH: Single;
  Prog01, CurX, SegW, SegL, SegR, SegFillR, MkX, LblFontPx: Single;
  PhaseCount, Idx, I: Integer;
  Ph: TSimPhase;
  PhName, PeriodTxt: string;
  FillCol, DotCol, PeriodBg: TBGRAPixel;
  CompactLabels: Boolean;
begin
  Sc := FLayout.Scale;
  Prog01 := ComputeTimelineProgress01(AState);
  TrackTimelineMarkers(AState, Prog01);

  if FShowPerfOverlay then
    BarL := 162.0 * Sc
  else
    BarL := 14.0 * Sc;
  BarR := FLayout.Width - 226.0 * Sc;

  if (BarR - BarL) < 280.0 * Sc then
    Exit;

  if (BarR - BarL) > 780.0 * Sc then
    BarR := BarL + 780.0 * Sc;

  BarT := 12.0 * Sc;
  BarB := BarT + 50.0 * Sc;

  // Bayangan lembut + kartu bilah linimasa (tetap terang di atas malam)
  FFrameBuffer.FillRoundRectAntialias(BarL + 2.0 * Sc, BarT + 2.5 * Sc,
    BarR + 2.0 * Sc, BarB + 2.5 * Sc, 7.0 * Sc, 7.0 * Sc,
    BGRA(16, 18, 26, 44));
  FFrameBuffer.FillRoundRectAntialias(BarL, BarT, BarR, BarB,
    7.0 * Sc, 7.0 * Sc, WithAlpha(ThemeBGRA.LegendBg, 242));
  FFrameBuffer.RoundRectAntialias(BarL, BarT, BarR, BarB,
    7.0 * Sc, 7.0 * Sc, ThemeBGRA.LegendBorder, 1.0);

  // Lencana kondisi waktu & suhu di sisi kanan bilah
  PeriodTxt := GetDayPeriodLabel(AState.MinuteOfDay, AState.CurrentTempC);
  if AState.CurrentTempC >= 40.0 then
    PeriodBg := ThemeBGRA.Status[slCritical]
  else if ((AState.MinuteOfDay mod 1440) < 270) or ((AState.MinuteOfDay mod 1440) >= 1170) then
    PeriodBg := ThemeBGRA.NodeFocusBorder
  else
    PeriodBg := ThemeBGRA.MururLane;

  DrawBadgePill(FFrameBuffer, BarR - 56.0 * Sc, (BarT + BarB) * 0.5,
    96.0 * Sc, 25.0 * Sc, PeriodTxt, PeriodBg, BGRA(255, 255, 255, 255), 13.0 * Sc);

  // Area trek bersegmen tiap fase Armuzna
  TrackL := BarL + 14.0 * Sc;
  TrackR := BarR - 114.0 * Sc;
  TrackW := TrackR - TrackL;
  TrackY := BarT + 15.0 * Sc;
  TrackH := 7.0 * Sc;

  PhaseCount := Ord(High(TSimPhase)) - Ord(Low(TSimPhase)) + 1;
  if PhaseCount <= 0 then
    Exit;

  SegW := TrackW / PhaseCount;
  CurX := TrackL + TrackW * Prog01;
  CompactLabels := SegW < (64.0 * Sc);
  if CompactLabels then
    LblFontPx := 11.5 * Sc
  else
    LblFontPx := 13.0 * Sc;

  for Ph := Low(TSimPhase) to High(TSimPhase) do
  begin
    Idx := Ord(Ph) - Ord(Low(TSimPhase));
    SegL := TrackL + Idx * SegW + 2.0 * Sc;
    SegR := TrackL + (Idx + 1) * SegW - 2.0 * Sc;

    FFrameBuffer.FillRoundRectAntialias(SegL, TrackY - TrackH * 0.5,
      SegR, TrackY + TrackH * 0.5, 3.0 * Sc, 3.0 * Sc, ThemeBGRA.MaktabEmptyTent);

    if AState.IsFinished or (Ord(Ph) < Ord(AState.CurrentPhase)) then
    begin
      FFrameBuffer.FillRoundRectAntialias(SegL, TrackY - TrackH * 0.5,
        SegR, TrackY + TrackH * 0.5, 3.0 * Sc, 3.0 * Sc, ThemeBGRA.Status[slSafe]);
    end
    else if Ph = AState.CurrentPhase then
    begin
      SegFillR := EnsureRange(CurX, SegL + 2.0 * Sc, SegR);
      if AState.CurrentTempC >= 42.0 then
        FillCol := ThemeBGRA.Status[slCritical]
      else
        FillCol := ThemeBGRA.GoldValid;
      FFrameBuffer.FillRoundRectAntialias(SegL, TrackY - TrackH * 0.5,
        SegFillR, TrackY + TrackH * 0.5, 3.0 * Sc, 3.0 * Sc, FillCol);
    end;

    PhName := GetShortPhaseLabel(Ph, CompactLabels);
    if Ph = AState.CurrentPhase then
    begin
      SetFont(FFrameBuffer, LblFontPx + 0.5 * Sc, True, False);
      FFrameBuffer.TextOut((SegL + SegR) * 0.5, TrackY + 9.0 * Sc,
        PhName, ThemeBGRA.TextPrimary, taCenter);
    end
    else
    begin
      SetFont(FFrameBuffer, LblFontPx, False, False);
      FFrameBuffer.TextOut((SegL + SegR) * 0.5, TrackY + 9.5 * Sc,
        PhName, ThemeBGRA.TextSecondary, taCenter);
    end;
  end;

  for I := 1 to PhaseCount - 1 do
  begin
    MkX := TrackL + I * SegW;
    FFrameBuffer.DrawLineAntialias(MkX, TrackY - 5.5 * Sc, MkX, TrackY + 5.5 * Sc,
      ThemeBGRA.NodeBorder, 1.2 * Sc);
  end;

  for I := 0 to FTimelineMarkerCount - 1 do
  begin
    MkX := TrackL + TrackW * EnsureRange(FTimelineMarkers[I].Pos01, 0.0, 1.0);
    DotCol := StatusToBGRA(FTimelineMarkers[I].Severity, 235);
    DrawDiamond(FFrameBuffer, MkX, TrackY, 3.5 * Sc, DotCol,
      BGRA(255, 255, 255, 230), 0.9);
  end;

  if not AState.Paused then
    FFrameBuffer.FillEllipseAntialias(CurX, TrackY, (6.0 + 1.5 * APulse01) * Sc,
      (6.0 + 1.5 * APulse01) * Sc, WithAlpha(ThemeBGRA.GoldValid, Round(65 + 75 * APulse01)));

  FFrameBuffer.FillEllipseAntialias(CurX, TrackY, 4.5 * Sc, 4.5 * Sc,
    ThemeBGRA.NodeFocusBorder);
  FFrameBuffer.EllipseAntialias(CurX, TrackY, 4.5 * Sc, 4.5 * Sc,
    BGRA(255, 255, 255, 240), 1.4 * Sc);
end;

procedure TTopoRenderer.DrawPerfOverlay(AFPS: Single; APaused: Boolean);
var
  Txt: string;
begin
  if not FShowPerfOverlay then
    Exit;

  if APaused then
    Txt := Format('%.1f FPS [PAUSED]', [AFPS])
  else
    Txt := Format('%.1f FPS', [AFPS]);

  FFrameBuffer.FillRoundRectAntialias(8, 8, 152, 34, 5, 5, BGRA(35, 39, 42, 195));
  SetFont(FFrameBuffer, 14, True, True);
  FFrameBuffer.TextOut(14, 13, Txt, BGRA(240, 240, 240, 255), taLeftJustify);
end;

procedure TTopoRenderer.Render(const AState: TSimState;
  const AScenario: TScenarioConfig; AAnimTimeSec: Double; AFPS: Single);
var
  Pulse01, DeltaSec, NightFactor: Single;
begin
  if FStaticDirty then
    BuildStaticLayer(AScenario);

  DeltaSec := AAnimTimeSec - FLastAnimTimeSec;
  if (DeltaSec < 0.0) or (DeltaSec > 0.1) then
    DeltaSec := 0.0;
  FLastAnimTimeSec := AAnimTimeSec;

  // Salin cepat layer statis (memory blit langsung)
  FFrameBuffer.PutImage(0, 0, FStaticCache, dmSet);

  // Hitung faktor malam (0.0 siang -> 1.0 malam Dark Mode)
  NightFactor := ComputeNightFactor(AState.MinuteOfDay);

  // Layer atmosfer siang-malam & partikel pasir (hanya menggelapkan latar, BUKAN objek)
  DrawAtmosphereLayer(AState, AAnimTimeSec, NightFactor);
  DrawSandWeatherLayer(AState, DeltaSec, AAnimTimeSec, NightFactor);

  // Gelombang sinus 0..1 untuk denyut halus status darurat (1.5 Hz)
  Pulse01 := 0.5 + 0.5 * Sin(AAnimTimeSec * 4.712389);

  // Seluruh objek operasional dirender terang & tajam di atas lapisan malam
  DrawDynamicCorridors(AState, AScenario, Pulse01, NightFactor);
  DrawMururLane(AState, Pulse01, NightFactor);
  DrawNodes(AState, AScenario, Pulse01, NightFactor);
  DrawBuses(AState, NightFactor);
  DrawAmbulance(AState, Pulse01);
  DrawLegend;
  DrawPhaseTimeline(AState, Pulse01);
  DrawPerfOverlay(AFPS, AState.Paused);
end;

procedure TTopoRenderer.DrawToCanvas(ACanvas: TCanvas; AX, AY: Integer);
begin
  if (ACanvas <> nil) and (FFrameBuffer <> nil) then
    FFrameBuffer.Draw(ACanvas, AX, AY, True);
end;

end.
