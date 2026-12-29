unit uAudioManager;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Math,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  bass, uMasyairConst, uMasyairTypes, uConfigLoader;

type
  // =========================================================================
  // Pengelola Audio Ringan Berbasis BASS 2.4 (Static Linking / Vendor Unit)
  // Mendukung ambience loop dengan crossfade saat Pause, SFX preloaded,
  // pengulangan lonceng kritis terukur, serta fallback senyap otomatis.
  // =========================================================================
  TAudioManager = class
  private
    FBaseDir: string;
    FConfig: TAppConfig;
    FInitialized: Boolean;
    FMuted: Boolean;
    FIsPausedAmbience: Boolean;
    FAmbienceStarted: Boolean;

    FMasterVolume: Single;
    FAmbienceVolume: Single;
    FAmbiencePausedVolume: Single;
    FSfxVolume: Single;
    FCrossfadeMs: DWORD;

    FAmbDesertStream: HSTREAM;
    FAmbPausedStream: HSTREAM;
    FSfxSamples: array[TSfxKind] of HSAMPLE;

    FCriticalRepeatAccumSec: Double;
    FLastError: string;

    function Clamp01(AVol: Single): Single; inline;
    function EffectiveAmbDesertVol: Single; inline;
    function EffectiveAmbPausedVol: Single; inline;
    function EffectiveSfxVol: Single; inline;

    function LoadLoopStream(const ARelPath: string): HSTREAM;
    function LoadSfxSample(const ARelPath: string): HSAMPLE;
    procedure ApplyAmbienceVolumes(AUseSlide: Boolean);
  public
    constructor Create(const ABaseDir: string);
    destructor Destroy; override;

    // Inisialisasi perangkat audio dan preload seluruh aset MP3.
    // Mengembalikan False (mode senyap aman) bila audio nonaktif atau gagal init.
    function Initialize(const AConfig: TAppConfig; AWindowHandle: HWND = 0): Boolean;
    procedure Shutdown;

    // Mulai pemutaran loop ambience latar (normal & versi redam saat Pause)
    procedure StartAmbience(AStartPaused: Boolean = False);

    // Transisi crossfade halus antara ambience aktif dan ambience jeda taktis
    procedure SetPausedMode(APaused: Boolean);

    // Putar efek suara pendek (rutin, waspada, kritis, klik UI)
    procedure PlaySfx(AKind: TSfxKind);

    // Dipanggil pada loop utama untuk mengulang lonceng kritis secara terukur
    procedure Update(ARealDeltaSec: Double; AHasCriticalAlert: Boolean);
    procedure ResetCriticalTimer; inline;

    // Kontrol mute & volume master
    procedure SetMuted(AMuted: Boolean);
    procedure ToggleMute;
    procedure SetMasterVolume(AVol: Single);

    property IsInitialized: Boolean read FInitialized;
    property IsMuted: Boolean read FMuted;
    property MasterVolume: Single read FMasterVolume;
    property LastError: string read FLastError;
  end;

implementation

const
  MAX_CONCURRENT_SFX_CHANNELS = 4;

constructor TAudioManager.Create(const ABaseDir: string);
var
  Kind: TSfxKind;
begin
  inherited Create;
  FBaseDir := IncludeTrailingPathDelimiter(ABaseDir);
  InitDefaultAppConfig(FConfig);

  FInitialized := False;
  FMuted := False;
  FIsPausedAmbience := False;
  FAmbienceStarted := False;

  FMasterVolume := 0.85;
  FAmbienceVolume := 0.35;
  FAmbiencePausedVolume := 0.22;
  FSfxVolume := 0.75;
  FCrossfadeMs := 350;

  FAmbDesertStream := 0;
  FAmbPausedStream := 0;
  for Kind := Low(TSfxKind) to High(TSfxKind) do
    FSfxSamples[Kind] := 0;

  FCriticalRepeatAccumSec := 0.0;
  FLastError := '';
end;

destructor TAudioManager.Destroy;
begin
  Shutdown;
  inherited Destroy;
end;

function TAudioManager.Clamp01(AVol: Single): Single;
begin
  if AVol < 0.0 then
    Result := 0.0
  else if AVol > 1.0 then
    Result := 1.0
  else
    Result := AVol;
end;

function TAudioManager.EffectiveAmbDesertVol: Single;
begin
  if FMuted or FIsPausedAmbience then
    Result := 0.0
  else
    Result := Clamp01(FMasterVolume * FAmbienceVolume);
end;

function TAudioManager.EffectiveAmbPausedVol: Single;
begin
  if FMuted or (not FIsPausedAmbience) then
    Result := 0.0
  else
    Result := Clamp01(FMasterVolume * FAmbiencePausedVolume);
end;

function TAudioManager.EffectiveSfxVol: Single;
begin
  if FMuted then
    Result := 0.0
  else
    Result := Clamp01(FMasterVolume * FSfxVolume);
end;

function TAudioManager.LoadLoopStream(const ARelPath: string): HSTREAM;
var
  FullPath: string;
  {$IFDEF MSWINDOWS}
  WidePath: UnicodeString;
  {$ENDIF}
begin
  Result := 0;
  if (not FInitialized) or (ARelPath = '') then
    Exit;

  FullPath := ResolveAssetPath(FBaseDir, ARelPath);
  if (FullPath = '') or (not FileExists(FullPath)) then
  begin
    FLastError := 'Ambience tidak ditemukan: ' + ARelPath;
    Exit;
  end;

  {$IFDEF MSWINDOWS}
  WidePath := UnicodeString(FullPath);
  Result := BASS_StreamCreateFile(False, PWideChar(WidePath), 0, 0,
    BASS_SAMPLE_LOOP or BASS_UNICODE);
  {$ELSE}
  Result := BASS_StreamCreateFile(False, PAnsiChar(FullPath), 0, 0,
    BASS_SAMPLE_LOOP);
  {$ENDIF}

  if Result = 0 then
    FLastError := Format('Gagal memuat ambience (%s): BASS code %d',
      [ARelPath, BASS_ErrorGetCode()]);
end;

function TAudioManager.LoadSfxSample(const ARelPath: string): HSAMPLE;
var
  FullPath: string;
  {$IFDEF MSWINDOWS}
  WidePath: UnicodeString;
  {$ENDIF}
begin
  Result := 0;
  if not FInitialized then
    Exit;

  FullPath := ResolveAssetPath(FBaseDir, ARelPath);
  if (FullPath = '') or (not FileExists(FullPath)) then
    Exit;

  // Preload ke memori (HSAMPLE) agar latensi rendah & bebas disk-I/O saat klik
  {$IFDEF MSWINDOWS}
  WidePath := UnicodeString(FullPath);
  Result := BASS_SampleLoad(False, PWideChar(WidePath), 0, 0,
    MAX_CONCURRENT_SFX_CHANNELS, BASS_SAMPLE_OVER_POS or BASS_UNICODE);
  {$ELSE}
  Result := BASS_SampleLoad(False, PAnsiChar(FullPath), 0, 0,
    MAX_CONCURRENT_SFX_CHANNELS, BASS_SAMPLE_OVER_POS);
  {$ENDIF}
end;

procedure TAudioManager.ApplyAmbienceVolumes(AUseSlide: Boolean);
var
  VolDesert, VolPaused: Single;
  SlideMs: DWORD;
begin
  if (not FInitialized) or (not FAmbienceStarted) then
    Exit;

  VolDesert := EffectiveAmbDesertVol;
  VolPaused := EffectiveAmbPausedVol;
  if AUseSlide then
    SlideMs := FCrossfadeMs
  else
    SlideMs := 0;

  // Jika file ambience_paused.mp3 tidak tersedia, cukup redam ambience utama saat Pause
  if (FAmbPausedStream = 0) and (FAmbDesertStream <> 0) then
  begin
    if FMuted then
      VolDesert := 0.0
    else if FIsPausedAmbience then
      VolDesert := Clamp01(FMasterVolume * FAmbiencePausedVolume)
    else
      VolDesert := Clamp01(FMasterVolume * FAmbienceVolume);
  end;

  if FAmbDesertStream <> 0 then
  begin
    if BASS_ChannelIsActive(FAmbDesertStream) = BASS_ACTIVE_STOPPED then
      BASS_ChannelPlay(FAmbDesertStream, False);

    if SlideMs > 0 then
      BASS_ChannelSlideAttribute(FAmbDesertStream, BASS_ATTRIB_VOL, VolDesert, SlideMs)
    else
      BASS_ChannelSetAttribute(FAmbDesertStream, BASS_ATTRIB_VOL, VolDesert);
  end;

  if FAmbPausedStream <> 0 then
  begin
    if BASS_ChannelIsActive(FAmbPausedStream) = BASS_ACTIVE_STOPPED then
      BASS_ChannelPlay(FAmbPausedStream, False);

    if SlideMs > 0 then
      BASS_ChannelSlideAttribute(FAmbPausedStream, BASS_ATTRIB_VOL, VolPaused, SlideMs)
    else
      BASS_ChannelSetAttribute(FAmbPausedStream, BASS_ATTRIB_VOL, VolPaused);
  end;
end;

function TAudioManager.Initialize(const AConfig: TAppConfig;
  AWindowHandle: HWND): Boolean;
var
  SampleRate: DWORD;
begin
  Shutdown;
  FConfig := AConfig;
  FLastError := '';
  Result := False;

  FMuted := FConfig.AudioMuted;
  FMasterVolume := Clamp01(FConfig.MasterVolume);
  FAmbienceVolume := Clamp01(FConfig.AmbienceVolume);
  FAmbiencePausedVolume := Clamp01(FConfig.AmbiencePausedVolume);
  FSfxVolume := Clamp01(FConfig.SfxVolume);
  if FConfig.CrossfadeMs > 0 then
    FCrossfadeMs := DWORD(FConfig.CrossfadeMs)
  else
    FCrossfadeMs := 350;

  if not FConfig.AudioEnabled then
    Exit(False);

  if FConfig.AudioSampleRate >= 22050 then
    SampleRate := DWORD(FConfig.AudioSampleRate)
  else
    SampleRate := DEFAULT_AUDIO_RATE;

  if not BASS_Init(FConfig.AudioDeviceIndex, SampleRate, 0, AWindowHandle, nil) then
  begin
    FLastError := Format('BASS_Init error code %d', [BASS_ErrorGetCode()]);
    Exit(False);
  end;

  // Gunakan kurva volume linear (0) agar ambience di 0.22..0.35 tetap terdengar jelas
  BASS_SetConfig(BASS_CONFIG_CURVE_VOL, 0);

  FInitialized := True;

  // Muat stream ambience (gagal memuat file kosong/placeholder tetap aman)
  FAmbDesertStream := LoadLoopStream(FConfig.AmbienceDesertFile);
  FAmbPausedStream := LoadLoopStream(FConfig.AmbiencePausedFile);

  // Preload 4 kategori SFX
  FSfxSamples[sfxRoutine]  := LoadSfxSample(FConfig.SfxRoutineFile);
  FSfxSamples[sfxCaution]  := LoadSfxSample(FConfig.SfxCautionFile);
  FSfxSamples[sfxCritical] := LoadSfxSample(FConfig.SfxCriticalFile);
  FSfxSamples[sfxClick]    := LoadSfxSample(FConfig.SfxClickFile);

  Result := True;
end;

procedure TAudioManager.Shutdown;
var
  Kind: TSfxKind;
begin
  if FInitialized then
  begin
    if FAmbDesertStream <> 0 then
      BASS_StreamFree(FAmbDesertStream);
    if FAmbPausedStream <> 0 then
      BASS_StreamFree(FAmbPausedStream);

    for Kind := Low(TSfxKind) to High(TSfxKind) do
    begin
      if FSfxSamples[Kind] <> 0 then
        BASS_SampleFree(FSfxSamples[Kind]);
      FSfxSamples[Kind] := 0;
    end;

    BASS_Free();
  end;

  FAmbDesertStream := 0;
  FAmbPausedStream := 0;
  FInitialized := False;
  FAmbienceStarted := False;
  FCriticalRepeatAccumSec := 0.0;
end;

procedure TAudioManager.StartAmbience(AStartPaused: Boolean);
begin
  if not FInitialized then
    Exit;

  FIsPausedAmbience := AStartPaused;
  FAmbienceStarted := True;

  ApplyAmbienceVolumes(False);
end;

procedure TAudioManager.SetPausedMode(APaused: Boolean);
begin
  if FIsPausedAmbience = APaused then
    Exit;

  FIsPausedAmbience := APaused;
  if FInitialized and FAmbienceStarted then
    ApplyAmbienceVolumes(True);
end;

procedure TAudioManager.PlaySfx(AKind: TSfxKind);
var
  SampleH: HSAMPLE;
  ChanH: HCHANNEL;
  Vol: Single;
begin
  if (not FInitialized) or FMuted then
    Exit;

  SampleH := FSfxSamples[AKind];
  if SampleH = 0 then
    Exit;

  Vol := EffectiveSfxVol;
  if Vol <= 0.001 then
    Exit;

  ChanH := BASS_SampleGetChannel(SampleH, False);
  if ChanH = 0 then
    Exit;

  BASS_ChannelSetAttribute(ChanH, BASS_ATTRIB_VOL, Vol);
  BASS_ChannelPlay(ChanH, True);
end;

procedure TAudioManager.Update(ARealDeltaSec: Double; AHasCriticalAlert: Boolean);
var
  RepeatSec: Double;
begin
  if (not FInitialized) or FMuted then
    Exit;

  if (not AHasCriticalAlert) or FIsPausedAmbience then
  begin
    FCriticalRepeatAccumSec := 0.0;
    Exit;
  end;

  RepeatSec := FConfig.CriticalAlertRepeatSec;
  if RepeatSec < 3.0 then
    RepeatSec := 6.0;

  FCriticalRepeatAccumSec := FCriticalRepeatAccumSec + ARealDeltaSec;
  if FCriticalRepeatAccumSec >= RepeatSec then
  begin
    FCriticalRepeatAccumSec := 0.0;
    PlaySfx(sfxCritical);
  end;
end;

procedure TAudioManager.ResetCriticalTimer;
begin
  FCriticalRepeatAccumSec := 0.0;
end;

procedure TAudioManager.SetMuted(AMuted: Boolean);
begin
  if FMuted = AMuted then
    Exit;

  FMuted := AMuted;
  if FInitialized and FAmbienceStarted then
    ApplyAmbienceVolumes(True);
end;

procedure TAudioManager.ToggleMute;
begin
  SetMuted(not FMuted);
end;

procedure TAudioManager.SetMasterVolume(AVol: Single);
begin
  FMasterVolume := Clamp01(AVol);
  if FInitialized and FAmbienceStarted then
    ApplyAmbienceVolumes(False);
end;

end.
