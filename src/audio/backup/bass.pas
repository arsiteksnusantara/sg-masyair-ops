unit bass;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, dynlibs
  {$IFDEF MSWINDOWS}, Windows{$ENDIF};

const
  BASSVERSION     = $204; // BASS API v2.4
  BASSVERSIONTEXT = '2.4';

  // =========================================================================
  // Kode Error BASS_ErrorGetCode
  // =========================================================================
  BASS_OK                 = 0;
  BASS_ERROR_MEM          = 1;
  BASS_ERROR_FILEOPEN     = 2;
  BASS_ERROR_DRIVER       = 3;
  BASS_ERROR_BUFLOST      = 4;
  BASS_ERROR_HANDLE       = 5;
  BASS_ERROR_FORMAT       = 6;
  BASS_ERROR_POSITION     = 7;
  BASS_ERROR_INIT         = 8;
  BASS_ERROR_START        = 9;
  BASS_ERROR_ALREADY      = 14;
  BASS_ERROR_NOCHAN       = 18;
  BASS_ERROR_ILLTYPE      = 19;
  BASS_ERROR_ILLPARAM     = 20;
  BASS_ERROR_NO3D         = 21;
  BASS_ERROR_NOEAX        = 22;
  BASS_ERROR_DEVICE       = 23;
  BASS_ERROR_NOPLAY       = 24;
  BASS_ERROR_FREQ         = 25;
  BASS_ERROR_NOTFILE      = 27;
  BASS_ERROR_NOHW         = 29;
  BASS_ERROR_EMPTY        = 31;
  BASS_ERROR_NONET        = 32;
  BASS_ERROR_CREATE       = 33;
  BASS_ERROR_NOFX         = 34;
  BASS_ERROR_NOTAVAIL     = 37;
  BASS_ERROR_DECODE       = 38;
  BASS_ERROR_DX           = 39;
  BASS_ERROR_TIMEOUT      = 40;
  BASS_ERROR_FILEFORM     = 41;
  BASS_ERROR_SPEAKER      = 42;
  BASS_ERROR_VERSION      = 43;
  BASS_ERROR_CODEC        = 44;
  BASS_ERROR_ENDED        = 45;
  BASS_ERROR_BUSY         = 46;
  BASS_ERROR_UNKNOWN      = -1;

  // =========================================================================
  // Flag Inisialisasi, Stream, Sample & Channel
  // =========================================================================
  BASS_DEVICE_8BITS       = 1;
  BASS_DEVICE_MONO        = 2;
  BASS_DEVICE_3D          = 4;
  BASS_DEVICE_LATENCY     = $100;
  BASS_DEVICE_FREQ        = $4000;

  BASS_SAMPLE_8BITS       = 1;
  BASS_SAMPLE_FLOAT       = 256;
  BASS_SAMPLE_MONO        = 2;
  BASS_SAMPLE_LOOP        = 4;
  BASS_SAMPLE_3D          = 8;
  BASS_SAMPLE_SOFTWARE    = 16;
  BASS_SAMPLE_MUTEMAX     = 32;
  BASS_SAMPLE_VAM         = 64;
  BASS_SAMPLE_FX          = 128;
  BASS_SAMPLE_OVER_VOL    = $10000;
  BASS_SAMPLE_OVER_POS    = $20000;
  BASS_SAMPLE_OVER_DIST   = $30000;

  BASS_STREAM_PRESCAN     = $20000;
  BASS_STREAM_AUTOFREE    = $40000;
  BASS_STREAM_DECODE      = $200000;
  BASS_UNICODE            = DWORD($80000000);

  // Status BASS_ChannelIsActive
  BASS_ACTIVE_STOPPED     = 0;
  BASS_ACTIVE_PLAYING     = 1;
  BASS_ACTIVE_STALLED     = 2;
  BASS_ACTIVE_PAUSED      = 3;

  // Atribut Channel (Volume, Frekuensi, Panning)
  BASS_ATTRIB_FREQ        = 1;
  BASS_ATTRIB_VOL         = 2;
  BASS_ATTRIB_PAN         = 3;
  BASS_ATTRIB_NOBUFFER    = 5;

  // Opsi Konfigurasi Global BASS_SetConfig
  BASS_CONFIG_BUFFER      = 0;
  BASS_CONFIG_UPDATEPERIOD = 1;
  BASS_CONFIG_GVOL_SAMPLE = 4;
  BASS_CONFIG_GVOL_STREAM = 5;
  BASS_CONFIG_GVOL_MUSIC  = 6;
  BASS_CONFIG_CURVE_VOL   = 7;
  BASS_CONFIG_PAUSE_NOPLAY = 13;

  // Mode Posisi BASS_ChannelSetPosition
  BASS_POS_BYTE           = 0;

type
  DWORD    = LongWord;
  BOOL     = LongBool;
  QWORD    = UInt64;
  HSAMPLE  = DWORD;
  HSTREAM  = DWORD;
  HCHANNEL = DWORD;
  {$IFNDEF MSWINDOWS}
  HWND     = PtrUInt;
  {$ENDIF}

  // =========================================================================
  // Deklarasi Pointer Fungsi BASS 2.4 (Dynamic Loading Win32 stdcall)
  // =========================================================================
  TBASS_GetVersion           = function: DWORD; stdcall;
  TBASS_ErrorGetCode         = function: LongInt; stdcall;
  TBASS_Init                 = function(device: LongInt; freq, flags: DWORD; win: HWND; clsid: Pointer): BOOL; stdcall;
  TBASS_Free                 = function: BOOL; stdcall;
  TBASS_Pause                = function: BOOL; stdcall;
  TBASS_Start                = function: BOOL; stdcall;
  TBASS_SetConfig            = function(option, value: DWORD): BOOL; stdcall;
  TBASS_GetConfig            = function(option: DWORD): DWORD; stdcall;
  TBASS_SetVolume            = function(volume: Single): BOOL; stdcall;
  TBASS_GetVolume            = function: Single; stdcall;

  TBASS_StreamCreateFile     = function(mem: BOOL; f: Pointer; offset, length: QWORD; flags: DWORD): HSTREAM; stdcall;
  TBASS_StreamFree           = function(handle: HSTREAM): BOOL; stdcall;

  TBASS_SampleLoad           = function(mem: BOOL; f: Pointer; offset: QWORD; length, max, flags: DWORD): HSAMPLE; stdcall;
  TBASS_SampleFree           = function(handle: HSAMPLE): BOOL; stdcall;
  TBASS_SampleGetChannel     = function(handle: HSAMPLE; flags: DWORD): DWORD; stdcall;

  TBASS_ChannelPlay          = function(handle: DWORD; restart: BOOL): BOOL; stdcall;
  TBASS_ChannelStop          = function(handle: DWORD): BOOL; stdcall;
  TBASS_ChannelPause         = function(handle: DWORD): BOOL; stdcall;
  TBASS_ChannelIsActive      = function(handle: DWORD): DWORD; stdcall;
  TBASS_ChannelFlags         = function(handle, flags, mask: DWORD): DWORD; stdcall;
  TBASS_ChannelSetAttribute  = function(handle, attrib: DWORD; value: Single): BOOL; stdcall;
  TBASS_ChannelGetAttribute  = function(handle, attrib: DWORD; var value: Single): BOOL; stdcall;
  TBASS_ChannelSlideAttribute = function(handle, attrib: DWORD; value: Single; time: DWORD): BOOL; stdcall;
  TBASS_ChannelIsSliding     = function(handle, attrib: DWORD): BOOL; stdcall;
  TBASS_ChannelSetPosition   = function(handle: DWORD; pos: QWORD; mode: DWORD): BOOL; stdcall;

var
  BASS_GetVersion:            TBASS_GetVersion = nil;
  BASS_ErrorGetCode:          TBASS_ErrorGetCode = nil;
  BASS_Init:                  TBASS_Init = nil;
  BASS_Free:                  TBASS_Free = nil;
  BASS_Pause:                 TBASS_Pause = nil;
  BASS_Start:                 TBASS_Start = nil;
  BASS_SetConfig:             TBASS_SetConfig = nil;
  BASS_GetConfig:             TBASS_GetConfig = nil;
  BASS_SetVolume:             TBASS_SetVolume = nil;
  BASS_GetVolume:             TBASS_GetVolume = nil;

  BASS_StreamCreateFile:      TBASS_StreamCreateFile = nil;
  BASS_StreamFree:            TBASS_StreamFree = nil;

  BASS_SampleLoad:            TBASS_SampleLoad = nil;
  BASS_SampleFree:            TBASS_SampleFree = nil;
  BASS_SampleGetChannel:      TBASS_SampleGetChannel = nil;

  BASS_ChannelPlay:           TBASS_ChannelPlay = nil;
  BASS_ChannelStop:           TBASS_ChannelStop = nil;
  BASS_ChannelPause:          TBASS_ChannelPause = nil;
  BASS_ChannelIsActive:       TBASS_ChannelIsActive = nil;
  BASS_ChannelFlags:          TBASS_ChannelFlags = nil;
  BASS_ChannelSetAttribute:   TBASS_ChannelSetAttribute = nil;
  BASS_ChannelGetAttribute:   TBASS_ChannelGetAttribute = nil;
  BASS_ChannelSlideAttribute: TBASS_ChannelSlideAttribute = nil;
  BASS_ChannelIsSliding:      TBASS_ChannelIsSliding = nil;
  BASS_ChannelSetPosition:    TBASS_ChannelSetPosition = nil;

// Muat bass.dll secara dinamis (aman untuk fallback mode senyap bila DLL tidak ada)
function Load_BASSDLL(const ALibPath: string = 'bass.dll'): Boolean;
procedure Unload_BASSDLL;
function IsBASSLoaded: Boolean; inline;

implementation

var
  BASSHandle: TLibHandle = NilHandle;

procedure ClearBASSProcs;
begin
  BASS_GetVersion            := nil;
  BASS_ErrorGetCode          := nil;
  BASS_Init                  := nil;
  BASS_Free                  := nil;
  BASS_Pause                 := nil;
  BASS_Start                 := nil;
  BASS_SetConfig             := nil;
  BASS_GetConfig             := nil;
  BASS_SetVolume             := nil;
  BASS_GetVolume             := nil;
  BASS_StreamCreateFile      := nil;
  BASS_StreamFree            := nil;
  BASS_SampleLoad            := nil;
  BASS_SampleFree            := nil;
  BASS_SampleGetChannel      := nil;
  BASS_ChannelPlay           := nil;
  BASS_ChannelStop           := nil;
  BASS_ChannelPause          := nil;
  BASS_ChannelIsActive       := nil;
  BASS_ChannelFlags          := nil;
  BASS_ChannelSetAttribute   := nil;
  BASS_ChannelGetAttribute   := nil;
  BASS_ChannelSlideAttribute := nil;
  BASS_ChannelIsSliding      := nil;
  BASS_ChannelSetPosition    := nil;
end;

function IsBASSLoaded: Boolean;
begin
  Result := BASSHandle <> NilHandle;
end;

function Load_BASSDLL(const ALibPath: string): Boolean;
begin
  if BASSHandle <> NilHandle then
    Exit(True);

  BASSHandle := dynlibs.LoadLibrary(ALibPath);
  if BASSHandle = NilHandle then
    Exit(False);

  Pointer(BASS_GetVersion)            := GetProcedureAddress(BASSHandle, 'BASS_GetVersion');
  Pointer(BASS_ErrorGetCode)          := GetProcedureAddress(BASSHandle, 'BASS_ErrorGetCode');
  Pointer(BASS_Init)                  := GetProcedureAddress(BASSHandle, 'BASS_Init');
  Pointer(BASS_Free)                  := GetProcedureAddress(BASSHandle, 'BASS_Free');
  Pointer(BASS_Pause)                 := GetProcedureAddress(BASSHandle, 'BASS_Pause');
  Pointer(BASS_Start)                 := GetProcedureAddress(BASSHandle, 'BASS_Start');
  Pointer(BASS_SetConfig)             := GetProcedureAddress(BASSHandle, 'BASS_SetConfig');
  Pointer(BASS_GetConfig)             := GetProcedureAddress(BASSHandle, 'BASS_GetConfig');
  Pointer(BASS_SetVolume)             := GetProcedureAddress(BASSHandle, 'BASS_SetVolume');
  Pointer(BASS_GetVolume)             := GetProcedureAddress(BASSHandle, 'BASS_GetVolume');

  Pointer(BASS_StreamCreateFile)      := GetProcedureAddress(BASSHandle, 'BASS_StreamCreateFile');
  Pointer(BASS_StreamFree)            := GetProcedureAddress(BASSHandle, 'BASS_StreamFree');

  Pointer(BASS_SampleLoad)            := GetProcedureAddress(BASSHandle, 'BASS_SampleLoad');
  Pointer(BASS_SampleFree)            := GetProcedureAddress(BASSHandle, 'BASS_SampleFree');
  Pointer(BASS_SampleGetChannel)      := GetProcedureAddress(BASSHandle, 'BASS_SampleGetChannel');

  Pointer(BASS_ChannelPlay)           := GetProcedureAddress(BASSHandle, 'BASS_ChannelPlay');
  Pointer(BASS_ChannelStop)           := GetProcedureAddress(BASSHandle, 'BASS_ChannelStop');
  Pointer(BASS_ChannelPause)          := GetProcedureAddress(BASSHandle, 'BASS_ChannelPause');
  Pointer(BASS_ChannelIsActive)       := GetProcedureAddress(BASSHandle, 'BASS_ChannelIsActive');
  Pointer(BASS_ChannelFlags)          := GetProcedureAddress(BASSHandle, 'BASS_ChannelFlags');
  Pointer(BASS_ChannelSetAttribute)   := GetProcedureAddress(BASSHandle, 'BASS_ChannelSetAttribute');
  Pointer(BASS_ChannelGetAttribute)   := GetProcedureAddress(BASSHandle, 'BASS_ChannelGetAttribute');
  Pointer(BASS_ChannelSlideAttribute) := GetProcedureAddress(BASSHandle, 'BASS_ChannelSlideAttribute');
  Pointer(BASS_ChannelIsSliding)      := GetProcedureAddress(BASSHandle, 'BASS_ChannelIsSliding');
  Pointer(BASS_ChannelSetPosition)    := GetProcedureAddress(BASSHandle, 'BASS_ChannelSetPosition');

  // Validasi minimum fungsi inti + versi API 2.4
  if (not Assigned(BASS_GetVersion)) or
     (not Assigned(BASS_Init)) or
     (not Assigned(BASS_Free)) or
     (not Assigned(BASS_StreamCreateFile)) or
     (not Assigned(BASS_SampleLoad)) or
     (not Assigned(BASS_ChannelPlay)) or
     (HiWord(BASS_GetVersion()) <> BASSVERSION) then
  begin
    Unload_BASSDLL;
    Exit(False);
  end;

  Result := True;
end;

procedure Unload_BASSDLL;
begin
  if BASSHandle <> NilHandle then
  begin
    dynlibs.UnloadLibrary(BASSHandle);
    BASSHandle := NilHandle;
  end;
  ClearBASSProcs;
end;

finalization
  Unload_BASSDLL;

end.
