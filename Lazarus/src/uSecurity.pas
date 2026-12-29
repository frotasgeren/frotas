unit uSecurity;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

function HashPassword(const APassword: string): string;
function VerifyPassword(const APassword, AStoredHash: string): Boolean;

implementation

uses
  Classes, SysUtils, DynLibs;

const
  KDFIterations = 210000;
  SaltLength = 16;
  KeyLength = 32;

type
  PEVP_MD = Pointer;
  TRandBytes = function(ABuffer: PByte; ACount: LongInt): LongInt; cdecl;
  TEvpGetDigestByName = function(const AName: PChar): PEVP_MD; cdecl;
  TPbkdf2Hmac = function(APassword: PChar; APasswordLength: LongInt;
    ASalt: PByte; ASaltLength, AIterations: LongInt; ADigest: PEVP_MD;
    AKeyLength: LongInt; AOutput: PByte): LongInt; cdecl;

var
  CryptoHandle: TLibHandle = NilHandle;
  RandBytes: TRandBytes = nil;
  EvpGetDigestByName: TEvpGetDigestByName = nil;
  Pbkdf2Hmac: TPbkdf2Hmac = nil;

procedure LoadCrypto;
const
  Libraries: array[0..3] of string = (
    'libcrypto.so.3', 'libcrypto.so.1.1', 'libcrypto-3-x64.dll',
    'libcrypto.dylib');
var
  I: Integer;
begin
  if CryptoHandle <> NilHandle then Exit;
  for I := Low(Libraries) to High(Libraries) do
  begin
    CryptoHandle := LoadLibrary(Libraries[I]);
    if CryptoHandle <> NilHandle then Break;
  end;
  if CryptoHandle = NilHandle then
    raise Exception.Create(
      'OpenSSL libcrypto nao foi encontrado. Instale OpenSSL 3 e reinicie o sistema.');
  RandBytes := TRandBytes(GetProcedureAddress(CryptoHandle, 'RAND_bytes'));
  EvpGetDigestByName := TEvpGetDigestByName(
    GetProcedureAddress(CryptoHandle, 'EVP_get_digestbyname'));
  Pbkdf2Hmac := TPbkdf2Hmac(
    GetProcedureAddress(CryptoHandle, 'PKCS5_PBKDF2_HMAC'));
  if not Assigned(RandBytes) or not Assigned(EvpGetDigestByName) or
    not Assigned(Pbkdf2Hmac) then
    raise Exception.Create(
      'A biblioteca OpenSSL encontrada nao expoe as funcoes criptograficas necessarias.');
end;

function HexEncode(const ABytes: array of Byte): string;
const
  Digits = '0123456789abcdef';
var
  I: Integer;
begin
  Result := '';
  SetLength(Result, Length(ABytes) * 2);
  for I := 0 to High(ABytes) do
  begin
    Result[(I * 2) + 1] := Digits[(ABytes[I] shr 4) + 1];
    Result[(I * 2) + 2] := Digits[(ABytes[I] and $0F) + 1];
  end;
end;

function HexDecode(const AValue: string; out ABytes: TBytes): Boolean;
var
  I, HiNibble, LoNibble: Integer;
begin
  Result := False;
  SetLength(ABytes, 0);
  if (Length(AValue) mod 2) <> 0 then Exit;
  SetLength(ABytes, Length(AValue) div 2);
  for I := 0 to High(ABytes) do
  begin
    HiNibble := Pos(LowerCase(AValue[(I * 2) + 1]), '0123456789abcdef') - 1;
    LoNibble := Pos(LowerCase(AValue[(I * 2) + 2]), '0123456789abcdef') - 1;
    if (HiNibble < 0) or (LoNibble < 0) then Exit;
    ABytes[I] := (HiNibble shl 4) or LoNibble;
  end;
  Result := True;
end;

function DeriveKey(const APassword: string; ASalt: PByte;
  ASaltLength, AIterations: LongInt; out AKey: TBytes): Boolean;
var
  Digest: PEVP_MD;
  PasswordUTF8: UTF8String;
begin
  SetLength(AKey, 0);
  LoadCrypto;
  Digest := EvpGetDigestByName('SHA256');
  if Digest = nil then
    raise Exception.Create('OpenSSL nao disponibilizou SHA-256.');
  PasswordUTF8 := UTF8Encode(APassword);
  SetLength(AKey, KeyLength);
  Result := Pbkdf2Hmac(PChar(PasswordUTF8), Length(PasswordUTF8), ASalt,
    ASaltLength, AIterations, Digest, KeyLength, @AKey[0]) = 1;
end;

function HashPassword(const APassword: string): string;
var
  Salt: array[0..SaltLength - 1] of Byte;
  Key: TBytes;
begin
  if Length(APassword) < 12 then
    raise Exception.Create('A senha deve ter pelo menos 12 caracteres.');
  LoadCrypto;
  if RandBytes(@Salt[0], Length(Salt)) <> 1 then
    raise Exception.Create('OpenSSL nao conseguiu gerar sal criptografico.');
  if not DeriveKey(APassword, @Salt[0], Length(Salt), KDFIterations, Key) then
    raise Exception.Create('Falha ao derivar hash seguro para a senha.');
  Result := 'pbkdf2-sha256$' + IntToStr(KDFIterations) + '$' +
    HexEncode(Salt) + '$' + HexEncode(Key);
end;

function ConstantTimeEqual(const A, B: TBytes): Boolean;
var
  I: Integer;
  Difference: Byte;
begin
  if Length(A) <> Length(B) then Exit(False);
  Difference := 0;
  for I := 0 to High(A) do
    Difference := Difference or (A[I] xor B[I]);
  Result := Difference = 0;
end;

function VerifyPassword(const APassword, AStoredHash: string): Boolean;
var
  Parts: TStringList;
  Salt, Expected, Actual: TBytes;
  Iterations: LongInt;
begin
  Result := False;
  Iterations := 0;
  SetLength(Salt, 0);
  SetLength(Expected, 0);
  SetLength(Actual, 0);
  Parts := TStringList.Create;
  try
    Parts.Delimiter := '$';
    Parts.StrictDelimiter := True;
    Parts.DelimitedText := AStoredHash;
    if (Parts.Count <> 4) or (Parts[0] <> 'pbkdf2-sha256') then Exit;
    if not TryStrToInt(Parts[1], Iterations) or
      (Iterations < 100000) or (Iterations > 2000000) then Exit;
    if not HexDecode(Parts[2], Salt) or
      (Length(Salt) <> SaltLength) then Exit;
    if not HexDecode(Parts[3], Expected) or
      (Length(Expected) <> KeyLength) then Exit;
    if not DeriveKey(APassword, @Salt[0], Length(Salt), Iterations, Actual) then
      raise Exception.Create('Falha ao verificar senha com PBKDF2.');
    Result := ConstantTimeEqual(Expected, Actual);
  finally
    Parts.Free;
  end;
end;

end.
