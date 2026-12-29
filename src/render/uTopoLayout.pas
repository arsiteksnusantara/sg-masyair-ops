unit uTopoLayout;

{$mode objfpc}{$H+}

interface

uses
  Types, Math, uMasyairConst, uMasyairTypes;

const
  CORRIDOR_MAX_PTS = 4;
  MURUR_ARC_STEPS  = 16; // Jumlah segmen kurva Bezier jalur bypass Murur

type
  // Geometri polyline koridor yang sudah dihitung panjang tiap segmennya
  TCorridorGeom = record
    PointCount: Integer;
    Points: array[0..CORRIDOR_MAX_PTS - 1] of TPointF;
    SegLens: array[0..CORRIDOR_MAX_PTS - 2] of Single;
    TotalLen: Single;
    LabelPos: TPointF;
    TrackWidth: Single;
    Bounds: TRectF;
  end;

  // Geometri kurva Jalur Murur (Arafah -> melewati bawah Muzdalifah -> Mina)
  TMururGeom = record
    Points: array[0..MURUR_ARC_STEPS] of TPointF;
    SegLens: array[0..MURUR_ARC_STEPS - 1] of Single;
    TotalLen: Single;
    LabelPos: TPointF;
    Bounds: TRectF;
  end;

  // Titik jangkar responsif landmark topografi Tanah Suci (dihitung saat Resize)
  TLandmarkAnchors = record
    KabahPos: TPointF;
    AlKhaifPos: TPointF;
    MasharHaramPos: TPointF;
    JabalRahmahPos: TPointF;
    NamirahPos: TPointF;
  end;

  // =========================================================================
  // Tata Letak Topologis Peta Armuzna (Responsif terhadap Ukuran Canvas)
  // Dihitung ulang hanya saat ukuran viewport berubah (Resize).
  // =========================================================================
  TTopoLayout = record
    Width: Integer;
    Height: Integer;
    Scale: Single;         // Faktor skala seragam terhadap referensi 960x540
    NodeCornerRad: Single;
    TentCornerRad: Single;
    MountainHorizonY: Single;

    NodeRects: array[TNodeID] of TRectF;
    TentRects: array[TNodeID, TMaktabID] of TRectF; // Blok tenda Mina & Arafah
    MuzdalifahQueueRect: TRectF;                    // Area grid pil/berlian

    Corridors: array[TCorridorID] of TCorridorGeom;
    Murur: TMururGeom;
    Landmarks: TLandmarkAnchors;

    AmbulanceStart: TPointF;
    AmbulanceEnd: TPointF;
    LegendRect: TRectF;
  end;

// Hitung ulang seluruh koordinat piksel peta berdasarkan ukuran canvas
procedure ComputeTopoLayout(AWidth, AHeight: Integer; out ALayout: TTopoLayout);

// Evaluasi posisi (X, Y) di sepanjang koridor untuk progres 0.0..1.0
function SampleCorridorPoint(const ALayout: TTopoLayout; ACorr: TCorridorID;
  AProgress01: Single; AReverse: Boolean = False): TPointF;

// Evaluasi vektor arah satuan (tangent) untuk menggambar panah atau orientasi bus
function SampleCorridorTangent(const ALayout: TTopoLayout; ACorr: TCorridorID;
  AProgress01: Single; AReverse: Boolean = False): TPointF;

// Evaluasi posisi di sepanjang kurva bypass Jalur Murur (0.0..1.0)
function SampleMururPoint(const ALayout: TTopoLayout;
  AProgress01: Single): TPointF;

// Evaluasi posisi ambulans di jalur tepi prioritas Z-M (0.0..1.0)
function SampleAmbulancePoint(const ALayout: TTopoLayout;
  AProgress01: Single): TPointF; inline;

// Helper geometri ringan
function PointInRectF(const APt: TPointF; const ARect: TRectF): Boolean; inline;
function RectFCenter(const ARect: TRectF): TPointF; inline;

implementation

const
  REF_CANVAS_W = 960.0;
  REF_CANVAS_H = 540.0;

function PointF(AX, AY: Single): TPointF; inline;
begin
  Result.X := AX;
  Result.Y := AY;
end;

function Clamp01(AVal: Single): Single; inline;
begin
  if AVal < 0.0 then
    Result := 0.0
  else if AVal > 1.0 then
    Result := 1.0
  else
    Result := AVal;
end;

function MakeCenteredRectF(ACx, ACy, AW, AH: Single): TRectF; inline;
begin
  Result.Left   := ACx - (AW * 0.5);
  Result.Top    := ACy - (AH * 0.5);
  Result.Right  := ACx + (AW * 0.5);
  Result.Bottom := ACy + (AH * 0.5);
end;

function DistPt(const A, B: TPointF): Single; inline;
var
  Dx, Dy: Single;
begin
  Dx := B.X - A.X;
  Dy := B.Y - A.Y;
  Result := Sqrt(Dx * Dx + Dy * Dy);
end;

function PointInRectF(const APt: TPointF; const ARect: TRectF): Boolean;
begin
  Result := (APt.X >= ARect.Left) and (APt.X <= ARect.Right) and
            (APt.Y >= ARect.Top)  and (APt.Y <= ARect.Bottom);
end;

function RectFCenter(const ARect: TRectF): TPointF;
begin
  Result.X := (ARect.Left + ARect.Right) * 0.5;
  Result.Y := (ARect.Top + ARect.Bottom) * 0.5;
end;

procedure FinalizeCorridorGeom(var AGeom: TCorridorGeom; ATrackWidth: Single);
var
  I: Integer;
  Pad: Single;
begin
  AGeom.TrackWidth := ATrackWidth;
  AGeom.TotalLen := 0.0;

  if AGeom.PointCount < 2 then
    Exit;

  AGeom.Bounds.Left   := AGeom.Points[0].X;
  AGeom.Bounds.Right  := AGeom.Points[0].X;
  AGeom.Bounds.Top    := AGeom.Points[0].Y;
  AGeom.Bounds.Bottom := AGeom.Points[0].Y;

  for I := 0 to AGeom.PointCount - 2 do
  begin
    AGeom.SegLens[I] := DistPt(AGeom.Points[I], AGeom.Points[I + 1]);
    AGeom.TotalLen := AGeom.TotalLen + AGeom.SegLens[I];

    if AGeom.Points[I + 1].X < AGeom.Bounds.Left then
      AGeom.Bounds.Left := AGeom.Points[I + 1].X;
    if AGeom.Points[I + 1].X > AGeom.Bounds.Right then
      AGeom.Bounds.Right := AGeom.Points[I + 1].X;
    if AGeom.Points[I + 1].Y < AGeom.Bounds.Top then
      AGeom.Bounds.Top := AGeom.Points[I + 1].Y;
    if AGeom.Points[I + 1].Y > AGeom.Bounds.Bottom then
      AGeom.Bounds.Bottom := AGeom.Points[I + 1].Y;
  end;

  Pad := ATrackWidth;
  AGeom.Bounds.Left   := AGeom.Bounds.Left - Pad;
  AGeom.Bounds.Top    := AGeom.Bounds.Top - Pad;
  AGeom.Bounds.Right  := AGeom.Bounds.Right + Pad;
  AGeom.Bounds.Bottom := AGeom.Bounds.Bottom + Pad;
end;

procedure ComputeTentBlocks(const ANodeRect: TRectF; ATopRatio, ABottomPad,
  AHorizPad, AGap: Single; out ATents: array of TRectF);
var
  AreaL, AreaR, AreaT, AreaB, TentW: Single;
  I: Integer;
begin
  AreaL := ANodeRect.Left + AHorizPad;
  AreaR := ANodeRect.Right - AHorizPad;
  AreaT := ANodeRect.Top + (ANodeRect.Bottom - ANodeRect.Top) * ATopRatio;
  AreaB := ANodeRect.Bottom - ABottomPad;
  TentW := ((AreaR - AreaL) - (AGap * 2.0)) / 3.0;

  for I := 0 to 2 do
  begin
    ATents[I].Left   := AreaL + I * (TentW + AGap);
    ATents[I].Top    := AreaT;
    ATents[I].Right  := ATents[I].Left + TentW;
    ATents[I].Bottom := AreaB;
  end;
end;

procedure ComputeTopoLayout(AWidth, AHeight: Integer; out ALayout: TTopoLayout);
var
  W, H, Sc, TrackW: Single;
  CenterY, TopCorrY, BotCorrY: Single;
  HotelC, MinaC, MuzC, ArafahC: TPointF;
  P0, P1, P2, Pt: TPointF;
  T, InvT: Single;
  I: Integer;
  TentsTmp: array[0..2] of TRectF;
  Mk: TMaktabID;
begin
  FillChar(ALayout, SizeOf(ALayout), 0);

  if AWidth < 320 then AWidth := 320;
  if AHeight < 240 then AHeight := 240;

  ALayout.Width := AWidth;
  ALayout.Height := AHeight;

  W := AWidth;
  H := AHeight;
  Sc := Min(W / REF_CANVAS_W, H / REF_CANVAS_H);
  if Sc < 0.5 then Sc := 0.5;

  ALayout.Scale := Sc;
  ALayout.NodeCornerRad := 10.0 * Sc;
  ALayout.TentCornerRad := 5.0 * Sc;
  TrackW := 14.0 * Sc;

  // Sumbu vertikal memberi ruang lega bagi siluet pegunungan utara & landmark
  ALayout.MountainHorizonY := H * 0.24;
  CenterY  := H * 0.555;
  TopCorrY := H * 0.275;
  BotCorrY := H * 0.785;

  // 1. Geometri 4 Simpul Utama
  ALayout.NodeRects[ndHotelMakkah] :=
    MakeCenteredRectF(W * 0.115, CenterY, W * 0.135, H * 0.135);

  ALayout.NodeRects[ndMina] :=
    MakeCenteredRectF(W * 0.370, CenterY, W * 0.142, H * 0.240);

  ALayout.NodeRects[ndMuzdalifah] :=
    MakeCenteredRectF(W * 0.640, CenterY, W * 0.148, H * 0.220);

  ALayout.NodeRects[ndArafah] :=
    MakeCenteredRectF(W * 0.895, CenterY, W * 0.138, H * 0.240);

  HotelC  := RectFCenter(ALayout.NodeRects[ndHotelMakkah]);
  MinaC   := RectFCenter(ALayout.NodeRects[ndMina]);
  MuzC    := RectFCenter(ALayout.NodeRects[ndMuzdalifah]);
  ArafahC := RectFCenter(ALayout.NodeRects[ndArafah]);

  // 2. Blok 3 Tenda Maktab di dalam Mina dan Arafah
  ComputeTentBlocks(ALayout.NodeRects[ndMina], 0.48, 10.0 * Sc, 10.0 * Sc, 7.0 * Sc, TentsTmp);
  for Mk := Low(TMaktabID) to High(TMaktabID) do
    ALayout.TentRects[ndMina, Mk] := TentsTmp[Ord(Mk)];

  ComputeTentBlocks(ALayout.NodeRects[ndArafah], 0.56, 10.0 * Sc, 10.0 * Sc, 7.0 * Sc, TentsTmp);
  for Mk := Low(TMaktabID) to High(TMaktabID) do
    ALayout.TentRects[ndArafah, Mk] := TentsTmp[Ord(Mk)];

  // 3. Area Grid Antrean Pil/Berlian di dalam Muzdalifah
  ALayout.MuzdalifahQueueRect.Left   := ALayout.NodeRects[ndMuzdalifah].Left + 10.0 * Sc;
  ALayout.MuzdalifahQueueRect.Right  := ALayout.NodeRects[ndMuzdalifah].Right - 10.0 * Sc;
  ALayout.MuzdalifahQueueRect.Top    := ALayout.NodeRects[ndMuzdalifah].Top +
    (ALayout.NodeRects[ndMuzdalifah].Bottom - ALayout.NodeRects[ndMuzdalifah].Top) * 0.48;
  ALayout.MuzdalifahQueueRect.Bottom := ALayout.NodeRects[ndMuzdalifah].Bottom - 10.0 * Sc;

  // 4. Koridor H-A (Hotel Makkah -> Atas -> Arafah)
  ALayout.Corridors[crHA].PointCount := 4;
  ALayout.Corridors[crHA].Points[0] := PointF(HotelC.X, ALayout.NodeRects[ndHotelMakkah].Top);
  ALayout.Corridors[crHA].Points[1] := PointF(HotelC.X, TopCorrY);
  ALayout.Corridors[crHA].Points[2] := PointF(ArafahC.X, TopCorrY);
  ALayout.Corridors[crHA].Points[3] := PointF(ArafahC.X, ALayout.NodeRects[ndArafah].Top);
  ALayout.Corridors[crHA].LabelPos  := PointF((HotelC.X + ArafahC.X) * 0.5, TopCorrY - 18.0 * Sc);
  FinalizeCorridorGeom(ALayout.Corridors[crHA], TrackW);

  // 5. Koridor A-Z (Arafah -> Muzdalifah)
  ALayout.Corridors[crAZ].PointCount := 2;
  ALayout.Corridors[crAZ].Points[0] := PointF(ALayout.NodeRects[ndArafah].Left, CenterY);
  ALayout.Corridors[crAZ].Points[1] := PointF(ALayout.NodeRects[ndMuzdalifah].Right, CenterY);
  ALayout.Corridors[crAZ].LabelPos  := PointF(
    (ALayout.NodeRects[ndArafah].Left + ALayout.NodeRects[ndMuzdalifah].Right) * 0.5,
    CenterY - 22.0 * Sc);
  FinalizeCorridorGeom(ALayout.Corridors[crAZ], TrackW);

  // 6. Koridor Z-M (Muzdalifah -> Mina, koridor terketat)
  ALayout.Corridors[crZM].PointCount := 2;
  ALayout.Corridors[crZM].Points[0] := PointF(ALayout.NodeRects[ndMuzdalifah].Left, CenterY);
  ALayout.Corridors[crZM].Points[1] := PointF(ALayout.NodeRects[ndMina].Right, CenterY);
  ALayout.Corridors[crZM].LabelPos  := PointF(
    (ALayout.NodeRects[ndMuzdalifah].Left + ALayout.NodeRects[ndMina].Right) * 0.5,
    CenterY - 22.0 * Sc);
  FinalizeCorridorGeom(ALayout.Corridors[crZM], TrackW * 1.15);

  // 7. Koridor M-H (Mina -> Bawah -> Hotel Makkah)
  ALayout.Corridors[crMH].PointCount := 4;
  ALayout.Corridors[crMH].Points[0] := PointF(MinaC.X, ALayout.NodeRects[ndMina].Bottom);
  ALayout.Corridors[crMH].Points[1] := PointF(MinaC.X, BotCorrY);
  ALayout.Corridors[crMH].Points[2] := PointF(HotelC.X, BotCorrY);
  ALayout.Corridors[crMH].Points[3] := PointF(HotelC.X, ALayout.NodeRects[ndHotelMakkah].Bottom);
  ALayout.Corridors[crMH].LabelPos  := PointF((HotelC.X + MinaC.X) * 0.5, BotCorrY + 18.0 * Sc);
  FinalizeCorridorGeom(ALayout.Corridors[crMH], TrackW);

  // 8. Kurva Bezier Kuadratik Jalur Bypass Murur (melintas di bawah Muzdalifah)
  P0 := PointF(ALayout.NodeRects[ndMuzdalifah].Right + 26.0 * Sc, CenterY + 4.0 * Sc);
  P1 := PointF(MuzC.X, ALayout.NodeRects[ndMuzdalifah].Bottom + 102.0 * Sc);
  P2 := PointF(ALayout.NodeRects[ndMuzdalifah].Left - 26.0 * Sc, CenterY + 18.0 * Sc);

  ALayout.Murur.TotalLen := 0.0;
  for I := 0 to MURUR_ARC_STEPS do
  begin
    T := I / MURUR_ARC_STEPS;
    InvT := 1.0 - T;
    Pt.X := (InvT * InvT * P0.X) + (2.0 * InvT * T * P1.X) + (T * T * P2.X);
    Pt.Y := (InvT * InvT * P0.Y) + (2.0 * InvT * T * P1.Y) + (T * T * P2.Y);
    ALayout.Murur.Points[I] := Pt;

    if I = 0 then
    begin
      ALayout.Murur.Bounds.Left   := Pt.X;
      ALayout.Murur.Bounds.Right  := Pt.X;
      ALayout.Murur.Bounds.Top    := Pt.Y;
      ALayout.Murur.Bounds.Bottom := Pt.Y;
    end
    else
    begin
      ALayout.Murur.SegLens[I - 1] := DistPt(ALayout.Murur.Points[I - 1], Pt);
      ALayout.Murur.TotalLen := ALayout.Murur.TotalLen + ALayout.Murur.SegLens[I - 1];
      if Pt.X < ALayout.Murur.Bounds.Left then ALayout.Murur.Bounds.Left := Pt.X;
      if Pt.X > ALayout.Murur.Bounds.Right then ALayout.Murur.Bounds.Right := Pt.X;
      if Pt.Y < ALayout.Murur.Bounds.Top then ALayout.Murur.Bounds.Top := Pt.Y;
      if Pt.Y > ALayout.Murur.Bounds.Bottom then ALayout.Murur.Bounds.Bottom := Pt.Y;
    end;
  end;
  ALayout.Murur.LabelPos := PointF(MuzC.X,
    ALayout.Murur.Points[MURUR_ARC_STEPS div 2].Y + 18.0 * Sc);

  // 9. Titik Jangkar Landmark Topografi Tanah Suci (bebas tabrakan koridor)
  ALayout.Landmarks.KabahPos := PointF(
    ALayout.NodeRects[ndHotelMakkah].Left + 24.0 * Sc,
    ALayout.NodeRects[ndHotelMakkah].Top - 16.0 * Sc);
  ALayout.Landmarks.AlKhaifPos := PointF(
    ALayout.NodeRects[ndMina].Left + 22.0 * Sc,
    ALayout.NodeRects[ndMina].Top - 14.0 * Sc);
  ALayout.Landmarks.MasharHaramPos := PointF(
    ALayout.NodeRects[ndMuzdalifah].Left + 26.0 * Sc,
    ALayout.NodeRects[ndMuzdalifah].Top - 14.0 * Sc);
  ALayout.Landmarks.JabalRahmahPos := PointF(
    ALayout.NodeRects[ndArafah].Right - 28.0 * Sc,
    ALayout.NodeRects[ndArafah].Top - 12.0 * Sc);
  ALayout.Landmarks.NamirahPos := PointF(
    ALayout.NodeRects[ndArafah].Left + 18.0 * Sc,
    ALayout.NodeRects[ndArafah].Bottom + 24.0 * Sc);

  // 10. Jalur Tepi Khusus Ambulans (sejajar tepat di bawah Z-M)
  ALayout.AmbulanceStart := PointF(ALayout.NodeRects[ndMuzdalifah].Left - 6.0 * Sc,
    CenterY + 20.0 * Sc);
  ALayout.AmbulanceEnd   := PointF(ALayout.NodeRects[ndMina].Right + 6.0 * Sc,
    CenterY + 20.0 * Sc);

  // 11. Kotak Legenda Minimalis (Pojok Kiri Bawah Canvas)
  ALayout.LegendRect.Left   := 14.0 * Sc;
  ALayout.LegendRect.Bottom := H - 14.0 * Sc;
  ALayout.LegendRect.Top    := ALayout.LegendRect.Bottom - 54.0 * Sc;
  ALayout.LegendRect.Right  := ALayout.LegendRect.Left + 215.0 * Sc;
end;

function SampleCorridorPoint(const ALayout: TTopoLayout; ACorr: TCorridorID;
  AProgress01: Single; AReverse: Boolean): TPointF;
var
  Geom: TCorridorGeom;
  DistTarget, Accum, SegLen, LocalT: Single;
  I: Integer;
begin
  Geom := ALayout.Corridors[ACorr];
  if Geom.PointCount < 2 then
    Exit(PointF(0, 0));

  AProgress01 := Clamp01(AProgress01);
  if AReverse then
    AProgress01 := 1.0 - AProgress01;

  DistTarget := AProgress01 * Geom.TotalLen;
  Accum := 0.0;

  for I := 0 to Geom.PointCount - 2 do
  begin
    SegLen := Geom.SegLens[I];
    if (DistTarget <= Accum + SegLen) or (I = Geom.PointCount - 2) then
    begin
      if SegLen > 0.001 then
        LocalT := Clamp01((DistTarget - Accum) / SegLen)
      else
        LocalT := 0.0;

      Result.X := Geom.Points[I].X + (Geom.Points[I + 1].X - Geom.Points[I].X) * LocalT;
      Result.Y := Geom.Points[I].Y + (Geom.Points[I + 1].Y - Geom.Points[I].Y) * LocalT;
      Exit;
    end;
    Accum := Accum + SegLen;
  end;

  Result := Geom.Points[Geom.PointCount - 1];
end;

function SampleCorridorTangent(const ALayout: TTopoLayout; ACorr: TCorridorID;
  AProgress01: Single; AReverse: Boolean): TPointF;
var
  Geom: TCorridorGeom;
  DistTarget, Accum, SegLen, Dx, Dy: Single;
  I: Integer;
begin
  Geom := ALayout.Corridors[ACorr];
  Result := PointF(1.0, 0.0);
  if Geom.PointCount < 2 then
    Exit;

  AProgress01 := Clamp01(AProgress01);
  if AReverse then
    AProgress01 := 1.0 - AProgress01;

  DistTarget := AProgress01 * Geom.TotalLen;
  Accum := 0.0;

  for I := 0 to Geom.PointCount - 2 do
  begin
    SegLen := Geom.SegLens[I];
    if (DistTarget <= Accum + SegLen) or (I = Geom.PointCount - 2) then
    begin
      if SegLen > 0.001 then
      begin
        Dx := (Geom.Points[I + 1].X - Geom.Points[I].X) / SegLen;
        Dy := (Geom.Points[I + 1].Y - Geom.Points[I].Y) / SegLen;
        if AReverse then
          Result := PointF(-Dx, -Dy)
        else
          Result := PointF(Dx, Dy);
      end;
      Exit;
    end;
    Accum := Accum + SegLen;
  end;
end;

function SampleMururPoint(const ALayout: TTopoLayout;
  AProgress01: Single): TPointF;
var
  DistTarget, Accum, SegLen, LocalT: Single;
  I: Integer;
begin
  AProgress01 := Clamp01(AProgress01);
  DistTarget := AProgress01 * ALayout.Murur.TotalLen;
  Accum := 0.0;

  for I := 0 to MURUR_ARC_STEPS - 1 do
  begin
    SegLen := ALayout.Murur.SegLens[I];
    if (DistTarget <= Accum + SegLen) or (I = MURUR_ARC_STEPS - 1) then
    begin
      if SegLen > 0.001 then
        LocalT := Clamp01((DistTarget - Accum) / SegLen)
      else
        LocalT := 0.0;

      Result.X := ALayout.Murur.Points[I].X +
        (ALayout.Murur.Points[I + 1].X - ALayout.Murur.Points[I].X) * LocalT;
      Result.Y := ALayout.Murur.Points[I].Y +
        (ALayout.Murur.Points[I + 1].Y - ALayout.Murur.Points[I].Y) * LocalT;
      Exit;
    end;
    Accum := Accum + SegLen;
  end;

  Result := ALayout.Murur.Points[MURUR_ARC_STEPS];
end;

function SampleAmbulancePoint(const ALayout: TTopoLayout;
  AProgress01: Single): TPointF;
begin
  AProgress01 := Clamp01(AProgress01);
  Result.X := ALayout.AmbulanceStart.X +
    (ALayout.AmbulanceEnd.X - ALayout.AmbulanceStart.X) * AProgress01;
  Result.Y := ALayout.AmbulanceStart.Y +
    (ALayout.AmbulanceEnd.Y - ALayout.AmbulanceStart.Y) * AProgress01;
end;

end.
