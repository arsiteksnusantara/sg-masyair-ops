unit uTopoHitTest;

{$mode objfpc}{$H+}

interface

uses
  Types, uMasyairTypes, uTopoLayout;

type
  THitTargetKind = (
    htNone,
    htNode,
    htTentBlock,
    htCorridor,
    htMururLane,
    htLegend
  );

  THitTestResult = record
    Kind: THitTargetKind;
    Node: TNodeID;
    Maktab: TMaktabID;
    Corridor: TCorridorID;
    DistSq: Single;
  end;

// Jarak kuadrat titik ke segmen garis (tanpa Sqrt untuk efisiensi CPU)
function PointToSegmentDistSq(const AP, AA, AB: TPointF): Single; inline;

// Hit-test lengkap seluruh elemen peta (Node -> Tenda -> Koridor -> Murur -> Legenda)
function HitTestTopoMap(const ALayout: TTopoLayout; AX, AY: Single;
  out ARes: THitTestResult; AIncludeMurur: Boolean = True;
  ACheckTents: Boolean = False; AIncludeLegend: Boolean = False;
  ATolerancePx: Single = 6.0): Boolean;

// Hit-test cepat khusus 4 simpul utama (untuk drag/drop atau klik cepat)
function HitTestNodeOnly(const ALayout: TTopoLayout; AX, AY: Single;
  out ANode: TNodeID): Boolean;

// Hit-test cepat khusus 4 koridor Taraddudi
function HitTestCorridorOnly(const ALayout: TTopoLayout; AX, AY: Single;
  out ACorridor: TCorridorID; ATolerancePx: Single = 6.0): Boolean;

// Pemetaan hasil hit-test ke TSelectionKind & komparator hover anti-repaint
function HitKindToSelectionKind(AKind: THitTargetKind): TSelectionKind; inline;
function SameHitResult(const A, B: THitTestResult): Boolean; inline;

implementation

function PointInRectFPadded(const APt: TPointF; const ARect: TRectF;
  APad: Single): Boolean; inline;
begin
  Result := (APt.X >= ARect.Left - APad) and (APt.X <= ARect.Right + APad) and
            (APt.Y >= ARect.Top - APad)  and (APt.Y <= ARect.Bottom + APad);
end;

function PointToSegmentDistSq(const AP, AA, AB: TPointF): Single;
var
  Vx, Vy, Wx, Wy, LenSq, T, Dx, Dy: Single;
begin
  Vx := AB.X - AA.X;
  Vy := AB.Y - AA.Y;
  Wx := AP.X - AA.X;
  Wy := AP.Y - AA.Y;
  LenSq := Vx * Vx + Vy * Vy;

  if LenSq <= 1e-6 then
  begin
    Result := Wx * Wx + Wy * Wy;
    Exit;
  end;

  T := (Wx * Vx + Wy * Vy) / LenSq;
  if T <= 0.0 then
  begin
    Dx := Wx;
    Dy := Wy;
  end
  else if T >= 1.0 then
  begin
    Dx := AP.X - AB.X;
    Dy := AP.Y - AB.Y;
  end
  else
  begin
    Dx := Wx - T * Vx;
    Dy := Wy - T * Vy;
  end;

  Result := Dx * Dx + Dy * Dy;
end;

function HitTestNodeOnly(const ALayout: TTopoLayout; AX, AY: Single;
  out ANode: TNodeID): Boolean;
var
  Pt: TPointF;
  Nd: TNodeID;
begin
  Pt.X := AX;
  Pt.Y := AY;
  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    if PointInRectF(Pt, ALayout.NodeRects[Nd]) then
    begin
      ANode := Nd;
      Exit(True);
    end;
  end;
  ANode := ndHotelMakkah;
  Result := False;
end;

function HitTestCorridorOnly(const ALayout: TTopoLayout; AX, AY: Single;
  out ACorridor: TCorridorID; ATolerancePx: Single): Boolean;
var
  Pt: TPointF;
  Cr: TCorridorID;
  I: Integer;
  MaxR, MaxRSq, BestDistSq, D2: Single;
  Found: Boolean;
begin
  Pt.X := AX;
  Pt.Y := AY;
  Found := False;
  BestDistSq := 1e30;
  ACorridor := crHA;

  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    if ALayout.Corridors[Cr].PointCount < 2 then
      Continue;

    // AABB early-out sebelum cek segmen
    if not PointInRectFPadded(Pt, ALayout.Corridors[Cr].Bounds, ATolerancePx) then
      Continue;

    MaxR := (ALayout.Corridors[Cr].TrackWidth * 0.5) + ATolerancePx;
    MaxRSq := MaxR * MaxR;

    for I := 0 to ALayout.Corridors[Cr].PointCount - 2 do
    begin
      D2 := PointToSegmentDistSq(Pt,
        ALayout.Corridors[Cr].Points[I],
        ALayout.Corridors[Cr].Points[I + 1]);
      if (D2 <= MaxRSq) and (D2 < BestDistSq) then
      begin
        BestDistSq := D2;
        ACorridor := Cr;
        Found := True;
      end;
    end;
  end;

  Result := Found;
end;

function HitTestTopoMap(const ALayout: TTopoLayout; AX, AY: Single;
  out ARes: THitTestResult; AIncludeMurur: Boolean; ACheckTents: Boolean;
  AIncludeLegend: Boolean; ATolerancePx: Single): Boolean;
var
  Pt: TPointF;
  Nd: TNodeID;
  Mk: TMaktabID;
  Cr: TCorridorID;
  I: Integer;
  Tol, MaxR, MaxRSq, BestDistSq, D2: Single;
begin
  ARes.Kind := htNone;
  ARes.Node := ndHotelMakkah;
  ARes.Maktab := mkA;
  ARes.Corridor := crHA;
  ARes.DistSq := 0.0;

  Pt.X := AX;
  Pt.Y := AY;
  Tol := ATolerancePx * ALayout.Scale;
  if Tol < 4.0 then
    Tol := 4.0;

  // 1. Kotak Legenda (prioritas overlay teratas bila aktif)
  if AIncludeLegend and PointInRectF(Pt, ALayout.LegendRect) then
  begin
    ARes.Kind := htLegend;
    Exit(True);
  end;

  // 2. 4 Simpul Utama (& opsional blok tenda Maktab di Mina/Arafah)
  for Nd := Low(TNodeID) to High(TNodeID) do
  begin
    if PointInRectF(Pt, ALayout.NodeRects[Nd]) then
    begin
      ARes.Node := Nd;
      if ACheckTents and (Nd in [ndArafah, ndMina]) then
      begin
        for Mk := Low(TMaktabID) to High(TMaktabID) do
        begin
          if PointInRectF(Pt, ALayout.TentRects[Nd, Mk]) then
          begin
            ARes.Kind := htTentBlock;
            ARes.Maktab := Mk;
            Exit(True);
          end;
        end;
      end;
      ARes.Kind := htNode;
      Exit(True);
    end;
  end;

  // 3. 4 Koridor Taraddudi (cari segmen terdekat dalam radius jalur)
  BestDistSq := 1e30;
  for Cr := Low(TCorridorID) to High(TCorridorID) do
  begin
    if ALayout.Corridors[Cr].PointCount < 2 then
      Continue;
    if not PointInRectFPadded(Pt, ALayout.Corridors[Cr].Bounds, Tol) then
      Continue;

    MaxR := (ALayout.Corridors[Cr].TrackWidth * 0.5) + Tol;
    MaxRSq := MaxR * MaxR;

    for I := 0 to ALayout.Corridors[Cr].PointCount - 2 do
    begin
      D2 := PointToSegmentDistSq(Pt,
        ALayout.Corridors[Cr].Points[I],
        ALayout.Corridors[Cr].Points[I + 1]);
      if (D2 <= MaxRSq) and (D2 < BestDistSq) then
      begin
        BestDistSq := D2;
        ARes.Kind := htCorridor;
        ARes.Corridor := Cr;
        ARes.DistSq := D2;
      end;
    end;
  end;

  if ARes.Kind = htCorridor then
    Exit(True);

  // 4. Kurva Bypass Jalur Murur (memetakan ke koridor crZM secara operasional)
  if AIncludeMurur then
  begin
    MaxR := (7.0 * ALayout.Scale) + Tol;
    if PointInRectFPadded(Pt, ALayout.Murur.Bounds, MaxR) then
    begin
      MaxRSq := MaxR * MaxR;
      BestDistSq := 1e30;
      for I := 0 to MURUR_ARC_STEPS - 1 do
      begin
        D2 := PointToSegmentDistSq(Pt,
          ALayout.Murur.Points[I],
          ALayout.Murur.Points[I + 1]);
        if (D2 <= MaxRSq) and (D2 < BestDistSq) then
        begin
          BestDistSq := D2;
          ARes.Kind := htMururLane;
          ARes.Corridor := crZM;
          ARes.DistSq := D2;
        end;
      end;
      if ARes.Kind = htMururLane then
        Exit(True);
    end;
  end;

  Result := False;
end;

function HitKindToSelectionKind(AKind: THitTargetKind): TSelectionKind;
begin
  case AKind of
    htNode:                   Result := skNode;
    htTentBlock:              Result := skMaktab;
    htCorridor, htMururLane:  Result := skCorridor;
  else
    Result := skNone;
  end;
end;

function SameHitResult(const A, B: THitTestResult): Boolean;
begin
  if A.Kind <> B.Kind then
    Exit(False);
  case A.Kind of
    htNode:      Result := A.Node = B.Node;
    htTentBlock: Result := (A.Node = B.Node) and (A.Maktab = B.Maktab);
    htCorridor:  Result := A.Corridor = B.Corridor;
  else
    Result := True;
  end;
end;

end.

