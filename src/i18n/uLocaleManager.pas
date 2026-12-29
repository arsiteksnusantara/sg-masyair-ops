unit uLocaleManager;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Generics.Collections, fpjson, jsonparser,
  uMasyairConst, uMasyairTypes;

type
  TStringDict = specialize TDictionary<string, string>;

  // =========================================================================
  // Pengelola Lokalisasi Bilingual (ID / EN) & Glosarium Operasional
  // Menggunakan dictionary datar (flattened key) agar lookup teks O(1).
  // =========================================================================
  TLocaleManager = class
  private
    FBaseDir: string;
    FCurrentLang: string;
    FFallbackLang: string;
    FLangFileID: string;
    FLangFileEN: string;
    FGlossaryFileID: string;
    FGlossaryFileEN: string;
    FStrings: TStringDict;
    FFallbackStrings: TStringDict;
    FGlossary: TGlossaryTermArray;
    FGlossaryDisclaimer: string;
    FGlossaryCategories: TStringDict;
    FOnLanguageChanged: TNotifyEvent;

    function GetIsIndonesian: Boolean; inline;
    function ResolvePath(const ARelPath: string): string;
    function GetLangFilePath(const ALangCode: string): string;
    function GetGlossaryFilePath(const ALangCode: string): string;
    procedure FlattenJsonObject(AObj: TJSONObject; const APrefix: string;
      ADict: TStringDict);
    function LoadJsonToDict(const AFilePath: string; ADict: TStringDict): Boolean;
    function LoadGlossaryFile(const AFilePath: string): Boolean;
  public
    constructor Create(const ABaseDir: string);
    destructor Destroy; override;

    // Terapkan path file bahasa & glosarium dari TAppConfig (app.ini)
    procedure Configure(const AConfig: TAppConfig);

    // Muat bahasa aktif ('id' atau 'en') beserta glosariumnya
    function LoadLanguage(const ALangCode: string): Boolean;

    // Alihkan cepat antara Bahasa Indonesia dan Bahasa Inggris
    function ToggleLanguage: Boolean;

    // Ambil teks terjemahan berdasarkan kunci datar (mis. 'topbar.pause')
    function Tr(const AKey: string): string;

    // Ambil teks terjemahan sekaligus format argumen secara aman
    function TrFmt(const AKey: string; const AArgs: array of const): string;

    // Periksa keberadaan kunci pada kamus aktif atau fallback
    function HasKey(const AKey: string): Boolean;

    // Pilih langsung string bilingual yang tertanam di struct (mis. event)
    function PickBilingual(const ATextID, ATextEN: string): string; inline;

    // Ambil label kategori glosarium & cari entri istilah berdasarkan ID
    function GetGlossaryCategoryLabel(const ACatID: string): string;
    function FindGlossaryTerm(const ATermID: string;
      out ATerm: TGlossaryTerm): Boolean;

    property CurrentLang: string read FCurrentLang;
    property IsIndonesian: Boolean read GetIsIndonesian;
    property Glossary: TGlossaryTermArray read FGlossary;
    property GlossaryDisclaimer: string read FGlossaryDisclaimer;
    property OnLanguageChanged: TNotifyEvent read FOnLanguageChanged
      write FOnLanguageChanged;
  end;

implementation

constructor TLocaleManager.Create(const ABaseDir: string);
begin
  inherited Create;
  FBaseDir := IncludeTrailingPathDelimiter(ABaseDir);
  FCurrentLang := DEFAULT_LANG;
  FFallbackLang := FALLBACK_LANG;

  FLangFileID := PATH_LANG_ID;
  FLangFileEN := PATH_LANG_EN;
  FGlossaryFileID := PATH_GLOSSARY_ID;
  FGlossaryFileEN := PATH_GLOSSARY_EN;

  // Pre-size kapasitas awal untuk menghindari rehash berulang di Win32
  FStrings := TStringDict.Create(256);
  FFallbackStrings := TStringDict.Create(256);
  FGlossaryCategories := TStringDict.Create(16);
  SetLength(FGlossary, 0);
  FGlossaryDisclaimer := '';
end;

destructor TLocaleManager.Destroy;
begin
  SetLength(FGlossary, 0);
  FGlossaryCategories.Free;
  FFallbackStrings.Free;
  FStrings.Free;
  inherited Destroy;
end;

function TLocaleManager.GetIsIndonesian: Boolean;
begin
  Result := FCurrentLang = 'id';
end;

function TLocaleManager.ResolvePath(const ARelPath: string): string;
begin
  if (ARelPath = '') then
    Exit('');
  // Jika sudah path absolut, kembalikan langsung
  if (Length(ARelPath) >= 2) and (ARelPath[2] = ':') then
    Result := ARelPath
  else
    Result := ExpandFileName(FBaseDir + ARelPath);
end;

function TLocaleManager.GetLangFilePath(const ALangCode: string): string;
begin
  if LowerCase(ALangCode) = 'en' then
    Result := ResolvePath(FLangFileEN)
  else
    Result := ResolvePath(FLangFileID);
end;

function TLocaleManager.GetGlossaryFilePath(const ALangCode: string): string;
begin
  if LowerCase(ALangCode) = 'en' then
    Result := ResolvePath(FGlossaryFileEN)
  else
    Result := ResolvePath(FGlossaryFileID);
end;

procedure TLocaleManager.Configure(const AConfig: TAppConfig);
begin
  if AConfig.LangFileID <> '' then
    FLangFileID := AConfig.LangFileID;
  if AConfig.LangFileEN <> '' then
    FLangFileEN := AConfig.LangFileEN;
  if AConfig.GlossaryFileID <> '' then
    FGlossaryFileID := AConfig.GlossaryFileID;
  if AConfig.GlossaryFileEN <> '' then
    FGlossaryFileEN := AConfig.GlossaryFileEN;
  if AConfig.FallbackLanguage <> '' then
    FFallbackLang := LowerCase(Trim(AConfig.FallbackLanguage));

  // Muat kamus fallback sekali agar selalu siap jika ada kunci yang hilang
  LoadJsonToDict(GetLangFilePath(FFallbackLang), FFallbackStrings);

  if AConfig.Language <> '' then
    LoadLanguage(AConfig.Language)
  else
    LoadLanguage(DEFAULT_LANG);
end;

procedure TLocaleManager.FlattenJsonObject(AObj: TJSONObject;
  const APrefix: string; ADict: TStringDict);
var
  I: Integer;
  ItemKey, FullKey: string;
  Item: TJSONData;
begin
  if AObj = nil then
    Exit;

  for I := 0 to AObj.Count - 1 do
  begin
    ItemKey := AObj.Names[I];
    Item := AObj.Items[I];
    if APrefix = '' then
      FullKey := ItemKey
    else
      FullKey := APrefix + '.' + ItemKey;

    if Item.JSONType = jtObject then
      FlattenJsonObject(TJSONObject(Item), FullKey, ADict)
    else if Item.JSONType in [jtString, jtNumber, jtBoolean] then
      ADict.AddOrSetValue(FullKey, Item.AsString);
  end;
end;

function TLocaleManager.LoadJsonToDict(const AFilePath: string;
  ADict: TStringDict): Boolean;
var
  FS: TFileStream;
  RootData: TJSONData;
begin
  Result := False;
  ADict.Clear;
  if (AFilePath = '') or (not FileExists(AFilePath)) then
    Exit;

  FS := nil;
  RootData := nil;
  try
    try
      FS := TFileStream.Create(AFilePath, fmOpenRead or fmShareDenyNone);
      RootData := GetJSON(FS);
      if (RootData <> nil) and (RootData.JSONType = jtObject) then
      begin
        FlattenJsonObject(TJSONObject(RootData), '', ADict);
        Result := ADict.Count > 0;
      end;
    except
      Result := False;
    end;
  finally
    RootData.Free;
    FS.Free;
  end;
end;

function TLocaleManager.LoadGlossaryFile(const AFilePath: string): Boolean;
var
  FS: TFileStream;
  RootData: TJSONData;
  RootObj, MetaObj, CatsObj, TermObj: TJSONObject;
  TermsArr: TJSONArray;
  I: Integer;
begin
  Result := False;
  SetLength(FGlossary, 0);
  FGlossaryCategories.Clear;
  FGlossaryDisclaimer := '';

  if (AFilePath = '') or (not FileExists(AFilePath)) then
    Exit;

  FS := nil;
  RootData := nil;
  try
    try
      FS := TFileStream.Create(AFilePath, fmOpenRead or fmShareDenyNone);
      RootData := GetJSON(FS);
      if (RootData = nil) or (RootData.JSONType <> jtObject) then
        Exit;

      RootObj := TJSONObject(RootData);

      MetaObj := RootObj.Find('meta', jtObject) as TJSONObject;
      if MetaObj <> nil then
        FGlossaryDisclaimer := MetaObj.Get('disclaimer', '');

      CatsObj := RootObj.Find('categories', jtObject) as TJSONObject;
      if CatsObj <> nil then
      begin
        for I := 0 to CatsObj.Count - 1 do
          if CatsObj.Items[I].JSONType = jtString then
            FGlossaryCategories.AddOrSetValue(CatsObj.Names[I],
              CatsObj.Items[I].AsString);
      end;

      TermsArr := RootObj.Find('terms', jtArray) as TJSONArray;
      if TermsArr <> nil then
      begin
        SetLength(FGlossary, TermsArr.Count);
        for I := 0 to TermsArr.Count - 1 do
        begin
          if TermsArr.Items[I].JSONType <> jtObject then
            Continue;
          TermObj := TJSONObject(TermsArr.Items[I]);
          FGlossary[I].ID := TermObj.Get('id', '');
          FGlossary[I].Term := TermObj.Get('term', '');
          FGlossary[I].Category := TermObj.Get('category', '');
          FGlossary[I].Phase := TermObj.Get('phase', '');
          FGlossary[I].ShortText := TermObj.Get('short', '');
          FGlossary[I].OperationalText := TermObj.Get('operational', '');
          FGlossary[I].SyariNote := TermObj.Get('syari_note', '');
        end;
      end;

      Result := Length(FGlossary) > 0;
    except
      Result := False;
    end;
  finally
    RootData.Free;
    FS.Free;
  end;
end;

function TLocaleManager.LoadLanguage(const ALangCode: string): Boolean;
var
  NormLang: string;
begin
  NormLang := LowerCase(Trim(ALangCode));
  if (NormLang <> 'id') and (NormLang <> 'en') then
    NormLang := FFallbackLang;

  // Pastikan fallback sudah terisi jika LoadLanguage dipanggil sebelum Configure
  if FFallbackStrings.Count = 0 then
    LoadJsonToDict(GetLangFilePath(FFallbackLang), FFallbackStrings);

  Result := LoadJsonToDict(GetLangFilePath(NormLang), FStrings);
  if Result then
    FCurrentLang := NormLang
  else
  begin
    FCurrentLang := FFallbackLang;
    LoadJsonToDict(GetLangFilePath(FFallbackLang), FStrings);
  end;

  if not LoadGlossaryFile(GetGlossaryFilePath(FCurrentLang)) then
    LoadGlossaryFile(GetGlossaryFilePath(FFallbackLang));

  if Assigned(FOnLanguageChanged) then
    FOnLanguageChanged(Self);
end;

function TLocaleManager.ToggleLanguage: Boolean;
begin
  if FCurrentLang = 'id' then
    Result := LoadLanguage('en')
  else
    Result := LoadLanguage('id');
end;

function TLocaleManager.Tr(const AKey: string): string;
begin
  if FStrings.TryGetValue(AKey, Result) then
    Exit;
  if FFallbackStrings.TryGetValue(AKey, Result) then
    Exit;
  // Kembalikan kunci asli sebagai penanda aman bila belum diterjemahkan
  Result := AKey;
end;

function TLocaleManager.TrFmt(const AKey: string;
  const AArgs: array of const): string;
var
  FmtStr: string;
begin
  FmtStr := Tr(AKey);
  try
    Result := Format(FmtStr, AArgs);
  except
    // Hindari crash bila placeholder di file JSON tidak cocok argumen
    Result := FmtStr;
  end;
end;

function TLocaleManager.HasKey(const AKey: string): Boolean;
begin
  Result := FStrings.ContainsKey(AKey) or FFallbackStrings.ContainsKey(AKey);
end;

function TLocaleManager.PickBilingual(const ATextID, ATextEN: string): string;
begin
  if FCurrentLang = 'en' then
  begin
    if ATextEN <> '' then
      Result := ATextEN
    else
      Result := ATextID;
  end
  else
  begin
    if ATextID <> '' then
      Result := ATextID
    else
      Result := ATextEN;
  end;
end;

function TLocaleManager.GetGlossaryCategoryLabel(const ACatID: string): string;
begin
  if not FGlossaryCategories.TryGetValue(ACatID, Result) then
    Result := ACatID;
end;

function TLocaleManager.FindGlossaryTerm(const ATermID: string;
  out ATerm: TGlossaryTerm): Boolean;
var
  I: Integer;
begin
  Result := False;
  FillChar(ATerm, SizeOf(ATerm), 0);
  for I := 0 to High(FGlossary) do
  begin
    if SameText(FGlossary[I].ID, ATermID) then
    begin
      ATerm := FGlossary[I];
      Exit(True);
    end;
  end;
end;

end.

