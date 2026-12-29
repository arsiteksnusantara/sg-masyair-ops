unit uThemePalette;

{$mode objfpc}{$H+}

interface

uses
  Graphics, BGRABitmapTypes, uMasyairTypes;

const
  // =========================================================================
  // Palet Warna LCL (Format Win32 $00BBGGRR) - Nuansa Gurun Tanah Suci Teduh
  // =========================================================================
  CL_MAP_BG              = TColor($00DDEEF6); // #F6EEDD Pasir gurun hangat
  CL_CHROME_BG           = TColor($00D8E9F1); // #F1E9D8 Latar bingkai jendela
  CL_PANEL_BG            = TColor($00E2EFF5); // #F5EFE2 Panel datar LCL
  CL_CARD_BG             = TColor($00F7FBFC); // #FCFBF7 Kartu maktab & notifikasi
  CL_CARD_SELECTED_BG    = TColor($00E2ECEF); // #EFECE2 Sorotan kartu aktif
  CL_BTN_BG              = TColor($00DCE7EE); // #EEE7DC Tombol konservatif
  CL_BTN_HOVER_BG        = TColor($00CCD9E3); // #E3D9CC Hover tombol
  CL_BTN_ACTIVE_BG       = TColor($00C1CFD9); // #D9CFC1 Tombol kecepatan aktif

  CL_BORDER_SUBTLE       = TColor($00B6C8D2); // #D2C8B6 Garis pemisah tipis
  CL_BORDER_SLATE        = TColor($007D8287); // #87827D Abu batu hangat
  CL_BORDER_FOCUS        = TColor($005C584F); // #4F585C Bingkai simpul terpilih

  CL_TEXT_PRIMARY        = TColor($002A2723); // #23272A Teks utama kontras tinggi
  CL_TEXT_SECONDARY      = TColor($00625E57); // #575E62 Teks sekunder
  CL_TEXT_MUTED          = TColor($0088857F); // #7F8588 Label halus / legenda
  CL_TEXT_ON_ACCENT      = TColor($00FFFFFF); // #FFFFFF Teks di atas aksen gelap

  // Aksen Identitas 3 Maktab (Aman Buta Warna Merah-Hijau)
  CL_MAKTAB_A            = TColor($00AD783E); // #3E78AD Biru Laut Teduh
  CL_MAKTAB_B            = TColor($0082873F); // #3F8782 Zaitun / Toska Hangat
  CL_MAKTAB_C            = TColor($00468AB9); // #B98A46 Ochre / Perunggu Lembut

  // 4 Tingkat Warna Status Operasional (Tegas Namun Bermartabat)
  CL_STATUS_SAFE         = TColor($00769C5D); // #5D9C76 Hijau Sage
  CL_STATUS_CAUTION      = TColor($00369AD1); // #D19A36 Kuning Oker
  CL_STATUS_CRITICAL     = TColor($003F6ED1); // #D16E3F Oranye Terakota
  CL_STATUS_EMERGENCY    = TColor($004545B5); // #B54545 Merah Bata Redup

  // Aksen Khusus Jalur & Indikator
  CL_MURUR_TEAL          = TColor($00888C43); // #438C88 Biru-Toska Jalur Murur
  CL_PRIORITY_BLUE       = TColor($00A87A3B); // #3B7AA8 Jalur Pengawalan Prioritas
  CL_GOLD_VALID          = TColor($0054AFD6); // #D6AF54 Cahaya Emas Tipis (Sah Ibadah)
  CL_TRACK_EMPTY         = TColor($00C1D1DA); // #DAD1C1 Latar bilah progres / koridor

type
  // =========================================================================
  // Cache Warna TBGRAPixel Pra-Inisialisasi (Zero Overhead saat Render 2D)
  // =========================================================================
  TBGRAPalette = record
    MapBg: TBGRAPixel;
    NodeFill: TBGRAPixel;
    NodeBorder: TBGRAPixel;
    NodeFocusBorder: TBGRAPixel;
    NodeHotelTrim: TBGRAPixel;
    CardShadow: TBGRAPixel;

    CorridorTrack: TBGRAPixel;
    CorridorBorder: TBGRAPixel;
    CorridorArrow: TBGRAPixel;
    MururLane: TBGRAPixel;
    PriorityLane: TBGRAPixel;

    TextPrimary: TBGRAPixel;
    TextSecondary: TBGRAPixel;
    TextMuted: TBGRAPixel;
    LegendBg: TBGRAPixel;
    LegendBorder: TBGRAPixel;

    MaktabSolid: array[TMaktabID] of TBGRAPixel;
    MaktabSoft: array[TMaktabID] of TBGRAPixel;
    MaktabEmptyTent: TBGRAPixel;

    Status: array[TStatusLevel] of TBGRAPixel;
    StatusSoft: array[TStatusLevel] of TBGRAPixel;

    GoldValid: TBGRAPixel;
    AmbulanceCross: TBGRAPixel;
    AmbulanceBg: TBGRAPixel;
    BreakdownBadge: TBGRAPixel;
    RistiDiamondBorder: TBGRAPixel;
    PreviewDash: TBGRAPixel;

    // Topografi Gurun Tanah Suci (Gradasi, Pegunungan Relief 3D, & Kontur)
    DesertGradTop: TBGRAPixel;
    DesertGradBottom: TBGRAPixel;
    DesertDuneLight: TBGRAPixel;
    DesertDuneShadow: TBGRAPixel;
    DesertContour: TBGRAPixel;
    DesertContourBold: TBGRAPixel;
    DesertRoad: TBGRAPixel;
    DesertWadiFill: TBGRAPixel;
    DesertRidgeRock: TBGRAPixel;

    MountainLight: TBGRAPixel;
    MountainDark: TBGRAPixel;
    MountainShadow: TBGRAPixel;
    MountainRidge: TBGRAPixel;

    // Landmark Ikonik Tanah Suci (Ka'bah, Masjid, Jabal Rahmah)
    KabahLeft: TBGRAPixel;
    KabahRight: TBGRAPixel;
    KabahTop: TBGRAPixel;
    KabahGoldLight: TBGRAPixel;
    KabahGoldDark: TBGRAPixel;
    MosqueWall: TBGRAPixel;
    MosqueBorder: TBGRAPixel;
    MosqueDome: TBGRAPixel;
    PillarWhite: TBGRAPixel;

    // Partikel Pasir & Debu Gurun
    SandParticleLight: TBGRAPixel;
    SandParticleMid: TBGRAPixel;
    SandParticleWarm: TBGRAPixel;

    // Pencahayaan Ambien Siklus Waktu & Suhu (Malam mendekati Dark Mode)
    AmbientNight: TBGRAPixel;
    AmbientNightSky: TBGRAPixel;
    AmbientDawn: TBGRAPixel;
    AmbientDay: TBGRAPixel;
    AmbientDusk: TBGRAPixel;
    HeatHazeTint: TBGRAPixel;
  end;

var
  ThemeBGRA: TBGRAPalette;

// Helper pemetaan warna cepat (inline)
function StatusToColor(ALevel: TStatusLevel): TColor; inline;
function StatusToBGRA(ALevel: TStatusLevel; AAlpha: Byte = 255): TBGRAPixel; inline;

function MaktabToColor(AMaktab: TMaktabID): TColor; inline;
function MaktabToBGRA(AMaktab: TMaktabID; AAlpha: Byte = 255): TBGRAPixel; inline;
function MaktabToSoftBGRA(AMaktab: TMaktabID; AAlpha: Byte = 255): TBGRAPixel; inline;

function MetricToColor(AValue: Double): TColor; inline;
function MetricToBGRA(AValue: Double): TBGRAPixel; inline;
function StaminaToColor(AStaminaPct: Double): TColor; inline;

function WithAlpha(const AColor: TBGRAPixel; AAlpha: Byte): TBGRAPixel; inline;
function LerpBGRA(const A, B: TBGRAPixel; T: Single): TBGRAPixel; inline;

// Hitung tint ambien waktu (0..1439 menit), faktor malam (0..1), & suhu (°C)
function ComputeTimeTintBGRA(AMinuteOfDay: Integer): TBGRAPixel;
function ComputeNightFactor(AMinuteOfDay: Integer): Single;
function ComputeHeatTintBGRA(ATempC: Double): TBGRAPixel;

implementation

procedure InitThemePalette;
begin
  ThemeBGRA.MapBg           := BGRA(246, 238, 221, 255); // #F6EEDD
  ThemeBGRA.NodeFill        := BGRA(253, 251, 246, 252); // #FDFBF6 Kontras bersih di atas gurun/malam
  ThemeBGRA.NodeBorder      := BGRA(160, 148, 132, 255); // #A09484
  ThemeBGRA.NodeFocusBorder := BGRA(79, 88, 92, 255);    // #4F585C
  ThemeBGRA.NodeHotelTrim   := BGRA(106, 148, 122, 255); // #6A947A
  ThemeBGRA.CardShadow      := BGRA(112, 98, 80, 42);    // Bayangan lembut kartu simpul

  ThemeBGRA.CorridorTrack   := BGRA(236, 228, 212, 245); // #ECE4D4
  ThemeBGRA.CorridorBorder  := BGRA(176, 162, 142, 255); // #B0A28E
  ThemeBGRA.CorridorArrow   := BGRA(112, 108, 102, 255); // #706C66
  ThemeBGRA.MururLane       := BGRA(67, 140, 136, 255);  // #438C88
  ThemeBGRA.PriorityLane    := BGRA(59, 122, 168, 255);  // #3B7AA8

  ThemeBGRA.TextPrimary     := BGRA(35, 39, 42, 255);    // #23272A
  ThemeBGRA.TextSecondary   := BGRA(87, 94, 98, 255);    // #575E62
  ThemeBGRA.TextMuted       := BGRA(127, 133, 136, 255); // #7F8588
  ThemeBGRA.LegendBg        := BGRA(250, 246, 238, 242); // #FAF6EE
  ThemeBGRA.LegendBorder    := BGRA(196, 184, 166, 255); // #C4B8A6

  // Aksen solid & lembut (untuk tenda terisi di Mina vs Arafah)
  ThemeBGRA.MaktabSolid[mkA] := BGRA(62, 120, 173, 255);  // #3E78AD
  ThemeBGRA.MaktabSolid[mkB] := BGRA(63, 135, 130, 255);  // #3F8782
  ThemeBGRA.MaktabSolid[mkC] := BGRA(185, 138, 70, 255);  // #B98A46

  ThemeBGRA.MaktabSoft[mkA]  := BGRA(146, 178, 206, 255); // #92B2CE
  ThemeBGRA.MaktabSoft[mkB]  := BGRA(145, 187, 183, 255); // #91BBB7
  ThemeBGRA.MaktabSoft[mkC]  := BGRA(217, 189, 144, 255); // #D9BD90
  ThemeBGRA.MaktabEmptyTent  := BGRA(235, 229, 217, 255); // #EBE5D9

  // 4 Tingkat status
  ThemeBGRA.Status[slSafe]          := BGRA(93, 156, 118, 255);  // #5D9C76
  ThemeBGRA.Status[slCaution]       := BGRA(209, 154, 54, 255);  // #D19A36
  ThemeBGRA.Status[slCritical]      := BGRA(209, 110, 63, 255);  // #D16E3F
  ThemeBGRA.Status[slEmergency]     := BGRA(181, 69, 69, 255);   // #B54545

  ThemeBGRA.StatusSoft[slSafe]      := BGRA(93, 156, 118, 65);
  ThemeBGRA.StatusSoft[slCaution]   := BGRA(209, 154, 54, 75);
  ThemeBGRA.StatusSoft[slCritical]  := BGRA(209, 110, 63, 85);
  ThemeBGRA.StatusSoft[slEmergency] := BGRA(181, 69, 69, 95);

  ThemeBGRA.GoldValid          := BGRA(214, 175, 84, 255);  // #D6AF54
  ThemeBGRA.AmbulanceCross     := BGRA(194, 59, 59, 255);   // #C23B3B
  ThemeBGRA.AmbulanceBg        := BGRA(255, 255, 255, 255); // #FFFFFF
  ThemeBGRA.BreakdownBadge     := BGRA(196, 86, 48, 255);   // #C45630
  ThemeBGRA.RistiDiamondBorder := BGRA(43, 98, 95, 255);    // #2B625F
  ThemeBGRA.PreviewDash        := BGRA(70, 128, 176, 200);

  // Palet Topografi Gurun Tanah Suci (selaras dengan relief bukit & landmark)
  ThemeBGRA.DesertGradTop      := BGRA(246, 238, 221, 255); // Pasir gurun atas (terang)
  ThemeBGRA.DesertGradBottom   := BGRA(236, 224, 200, 255); // Pasir gurun bawah (hangat)
  ThemeBGRA.DesertDuneLight    := BGRA(241, 232, 214, 125); // Bukit pasir terang
  ThemeBGRA.DesertDuneShadow   := BGRA(220, 207, 184, 120); // Lereng bayangan gumuk
  ThemeBGRA.DesertContour      := BGRA(192, 174, 146, 72);  // Garis kontur lembah tipis
  ThemeBGRA.DesertContourBold  := BGRA(178, 160, 134, 108); // Garis kontur mayor
  ThemeBGRA.DesertRoad         := BGRA(184, 166, 138, 92);  // Jaringan jalan gurun halus
  ThemeBGRA.DesertWadiFill     := BGRA(231, 220, 199, 95);  // Cekungan lembah wadi
  ThemeBGRA.DesertRidgeRock    := BGRA(180, 164, 142, 96);  // Punggung bukit batu (Jabal)

  // Relief Pegunungan Batu 3D
  ThemeBGRA.MountainLight      := BGRA(206, 190, 165, 225); // Lereng kena cahaya (barat)
  ThemeBGRA.MountainDark       := BGRA(156, 138, 114, 225); // Lereng bayangan (timur)
  ThemeBGRA.MountainShadow     := BGRA(148, 130, 106, 52);  // Bayangan dasar gunung
  ThemeBGRA.MountainRidge      := BGRA(230, 218, 198, 125); // Garis punggungan puncak

  // Palet Landmark Ikonik Tanah Suci
  ThemeBGRA.KabahLeft          := BGRA(52, 46, 42, 225);    // Kiswah sisi kiri
  ThemeBGRA.KabahRight         := BGRA(36, 32, 30, 235);    // Kiswah sisi kanan
  ThemeBGRA.KabahTop           := BGRA(76, 70, 64, 225);    // Atap Ka'bah
  ThemeBGRA.KabahGoldLight     := BGRA(212, 174, 88, 230);  // Hizam emas terang
  ThemeBGRA.KabahGoldDark      := BGRA(184, 148, 70, 230);  // Hizam emas teduh
  ThemeBGRA.MosqueWall         := BGRA(242, 238, 228, 225); // Dinding masjid gading
  ThemeBGRA.MosqueBorder       := BGRA(176, 166, 150, 200); // Garis tepi masjid
  ThemeBGRA.MosqueDome         := BGRA(88, 138, 112, 225);  // Kubah zamrud teduh
  ThemeBGRA.PillarWhite        := BGRA(246, 244, 238, 240); // Tugu Jabal Rahmah

  // Palet Partikel Pasir Terbawa Angin
  ThemeBGRA.SandParticleLight  := BGRA(232, 216, 188, 120);
  ThemeBGRA.SandParticleMid    := BGRA(209, 186, 149, 145);
  ThemeBGRA.SandParticleWarm   := BGRA(194, 156, 108, 155);

  // Palet Tint Ambien Waktu (Malam pekat mendekati Dark Mode pada kanvas peta)
  ThemeBGRA.AmbientNight       := BGRA(14, 22, 38, 188);    // Malam / Mabit (dark mode pekat)
  ThemeBGRA.AmbientNightSky    := BGRA(8, 14, 28, 110);     // Gradasi langit malam utara
  ThemeBGRA.AmbientDawn        := BGRA(196, 132, 86, 62);   // Fajar / Subuh (hangat lembut)
  ThemeBGRA.AmbientDay         := BGRA(250, 244, 228, 0);   // Siang terang (netral transparan)
  ThemeBGRA.AmbientDusk        := BGRA(186, 98, 54, 84);    // Senja / Maghrib (jingga gurun)
  ThemeBGRA.HeatHazeTint       := BGRA(224, 132, 58, 36);   // Bias panas ekstrem (>= 38°C)
end;

function StatusToColor(ALevel: TStatusLevel): TColor;
const
  MAP: array[TStatusLevel] of TColor = (
    CL_STATUS_SAFE,
    CL_STATUS_CAUTION,
    CL_STATUS_CRITICAL,
    CL_STATUS_EMERGENCY
  );
begin
  Result := MAP[ALevel];
end;

function StatusToBGRA(ALevel: TStatusLevel; AAlpha: Byte): TBGRAPixel;
begin
  Result := ThemeBGRA.Status[ALevel];
  Result.alpha := AAlpha;
end;

function MaktabToColor(AMaktab: TMaktabID): TColor;
const
  MAP: array[TMaktabID] of TColor = (
    CL_MAKTAB_A,
    CL_MAKTAB_B,
    CL_MAKTAB_C
  );
begin
  Result := MAP[AMaktab];
end;

function MaktabToBGRA(AMaktab: TMaktabID; AAlpha: Byte): TBGRAPixel;
begin
  Result := ThemeBGRA.MaktabSolid[AMaktab];
  Result.alpha := AAlpha;
end;

function MaktabToSoftBGRA(AMaktab: TMaktabID; AAlpha: Byte): TBGRAPixel;
begin
  Result := ThemeBGRA.MaktabSoft[AMaktab];
  Result.alpha := AAlpha;
end;

function MetricToColor(AValue: Double): TColor;
begin
  if AValue >= 80.0 then
    Result := CL_STATUS_SAFE
  else if AValue >= 65.0 then
    Result := CL_STATUS_CAUTION
  else if AValue >= 45.0 then
    Result := CL_STATUS_CRITICAL
  else
    Result := CL_STATUS_EMERGENCY;
end;

function MetricToBGRA(AValue: Double): TBGRAPixel;
begin
  if AValue >= 80.0 then
    Result := ThemeBGRA.Status[slSafe]
  else if AValue >= 65.0 then
    Result := ThemeBGRA.Status[slCaution]
  else if AValue >= 45.0 then
    Result := ThemeBGRA.Status[slCritical]
  else
    Result := ThemeBGRA.Status[slEmergency];
end;

function StaminaToColor(AStaminaPct: Double): TColor;
begin
  if AStaminaPct >= 75.0 then
    Result := CL_STATUS_SAFE
  else if AStaminaPct >= 58.0 then
    Result := CL_STATUS_CAUTION
  else if AStaminaPct >= 40.0 then
    Result := CL_STATUS_CRITICAL
  else
    Result := CL_STATUS_EMERGENCY;
end;

function WithAlpha(const AColor: TBGRAPixel; AAlpha: Byte): TBGRAPixel;
begin
  Result := AColor;
  Result.alpha := AAlpha;
end;

function LerpBGRA(const A, B: TBGRAPixel; T: Single): TBGRAPixel;
var
  InvT: Single;
begin
  if T <= 0.0 then
    Exit(A);
  if T >= 1.0 then
    Exit(B);
  InvT := 1.0 - T;
  Result.red   := Round(A.red * InvT + B.red * T);
  Result.green := Round(A.green * InvT + B.green * T);
  Result.blue  := Round(A.blue * InvT + B.blue * T);
  Result.alpha := Round(A.alpha * InvT + B.alpha * T);
end;

function ComputeTimeTintBGRA(AMinuteOfDay: Integer): TBGRAPixel;
var
  M: Integer;
begin
  M := AMinuteOfDay mod 1440;
  if M < 0 then
    Inc(M, 1440);

  // 00:00 - 04:30 : Malam pekat (Dark Mode)
  if M < 270 then
    Result := ThemeBGRA.AmbientNight
  // 04:30 - 05:30 : Transisi Malam -> Fajar
  else if M < 330 then
    Result := LerpBGRA(ThemeBGRA.AmbientNight, ThemeBGRA.AmbientDawn, (M - 270) / 60.0)
  // 05:30 - 07:00 : Transisi Fajar -> Pagi/Siang
  else if M < 420 then
    Result := LerpBGRA(ThemeBGRA.AmbientDawn, ThemeBGRA.AmbientDay, (M - 330) / 90.0)
  // 07:00 - 16:30 : Siang hari
  else if M < 990 then
    Result := ThemeBGRA.AmbientDay
  // 16:30 - 18:15 : Transisi Sore -> Senja/Maghrib
  else if M < 1095 then
    Result := LerpBGRA(ThemeBGRA.AmbientDay, ThemeBGRA.AmbientDusk, (M - 990) / 105.0)
  // 18:15 - 19:45 : Transisi Senja -> Malam (Dark Mode)
  else if M < 1185 then
    Result := LerpBGRA(ThemeBGRA.AmbientDusk, ThemeBGRA.AmbientNight, (M - 1095) / 90.0)
  // 19:45 - 24:00 : Malam pekat (Dark Mode)
  else
    Result := ThemeBGRA.AmbientNight;
end;

function ComputeNightFactor(AMinuteOfDay: Integer): Single;
var
  M: Integer;
begin
  M := AMinuteOfDay mod 1440;
  if M < 0 then
    Inc(M, 1440);

  // 00:00 - 04:30 : Malam penuh (1.0)
  if M < 270 then
    Result := 1.0
  // 04:30 - 06:30 : Pudar menuju pagi (1.0 -> 0.0)
  else if M < 390 then
    Result := 1.0 - ((M - 270) / 120.0)
  // 06:30 - 17:30 : Siang (0.0)
  else if M < 1050 then
    Result := 0.0
  // 17:30 - 19:45 : Gelap menuju malam (0.0 -> 1.0)
  else if M < 1185 then
    Result := (M - 1050) / 135.0
  // 19:45 - 24:00 : Malam penuh (1.0)
  else
    Result := 1.0;
end;

function ComputeHeatTintBGRA(ATempC: Double): TBGRAPixel;
var
  T: Single;
begin
  if ATempC <= 36.5 then
  begin
    Result := BGRA(0, 0, 0, 0);
    Exit;
  end;

  T := (ATempC - 36.5) / 9.5; // Mencapai intensitas penuh di ~46°C
  if T > 1.0 then
    T := 1.0;

  Result := ThemeBGRA.HeatHazeTint;
  Result.alpha := Round(ThemeBGRA.HeatHazeTint.alpha * T);
end;

initialization
  InitThemePalette;

end.
