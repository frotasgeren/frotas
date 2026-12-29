program test_core;

{$mode objfpc}{$H+}
{$codepage utf8}

uses
  Classes, SysUtils, uDatabase, uModules, uSecurity;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create('Falha: ' + AMessage);
end;

procedure ExpectFailure(AProc: TProcedure; const AMessage: string);
var
  Raised: Boolean;
begin
  Raised := False;
  try
    AProc;
  except
    on Exception do Raised := True;
  end;
  Check(Raised, AMessage);
end;

var
  Database: TDatabase;
  Params: TStringList;
  Module: TModuleSpec;
  HashOne, HashTwo: string;
  QueryText: string;
  DatabasePath: string;
  procedure InsertInvalidForeignKey;
  begin
    Database.Execute(
      'INSERT INTO trips(start_date,vehicle_id,driver_id,status) ' +
      'VALUES (''2026-01-01'',99999,99999,''Agendada'')');
  end;
  procedure InsertDuplicatePlate;
  begin
    Database.Execute(
      'INSERT INTO vehicles(vehicle_type,plate,status) ' +
      'VALUES (''Van'',''TESTE-1'',''Disponivel'')');
  end;
begin
  DatabasePath := IncludeTrailingPathDelimiter(GetTempDir(False)) +
    'frotas-lazarus-test-' + IntToStr(GetProcessID) + '.sqlite3';
  DeleteFile(DatabasePath);
  DeleteFile(DatabasePath + '-wal');
  DeleteFile(DatabasePath + '-shm');
  try
    Database := TDatabase.Create(DatabasePath);
    try
      Check(Database.UserCount = 0, 'banco novo inicia sem conta padrao');
      Database.CreateUser('admin', 'senha-segura-123', 'admin');
      Check(Database.UserCount = 1, 'cria a primeira conta');
      Check(Database.Authenticate('admin', 'senha-segura-123', HashOne),
        'autentica senha correta');
      Check(HashOne = 'admin', 'retorna papel administrativo');
      Check(not Database.Authenticate('admin', 'senha-errada-123', HashTwo),
        'rejeita senha incorreta');
      ExpectFailure(@InsertInvalidForeignKey,
        'chave estrangeira invalida deve ser rejeitada');
      Params := TStringList.Create;
      try
        Params.Values['vehicle_type'] := 'Van';
        Params.Values['plate'] := 'TESTE-1';
        Params.Values['status'] := 'Disponivel';
        Database.Execute(
          'INSERT INTO vehicles(vehicle_type,plate,status) ' +
          'VALUES (:vehicle_type,:plate,:status)', Params);
      finally
        Params.Free;
      end;
      ExpectFailure(@InsertDuplicatePlate,
        'placa repetida deve ser rejeitada');
      Database.CloseReadTransaction;
      Database.Initialize;
      Check(Database.UserCount = 1,
        'reaplicar esquema preserva usuarios existentes');
      Module := ModuleAt(6);
      QueryText := BuildModuleSelect(Module, 'van');
      Check(Pos('LEFT JOIN vehicles', QueryText) > 0,
        'consulta de viagens resolve nome do veiculo');
      Check(Pos('LEFT JOIN drivers', QueryText) > 0,
        'consulta de viagens resolve nome do motorista');
      HashOne := HashPassword('senha-segura-123');
      HashTwo := HashPassword('senha-segura-123');
      Check(HashOne <> HashTwo, 'cada hash usa sal aleatorio');
      Check(VerifyPassword('senha-segura-123', HashOne),
        'valida hash PBKDF2');
      Check(not VerifyPassword('senha-errada-123', HashOne),
        'PBKDF2 rejeita senha incorreta');
      Check(not VerifyPassword('senha-segura-123', 'hash-legado-md5'),
        'nao aceita hash legado');
    finally
      Database.Free;
    end;
    WriteLn('PASS: database schema, authentication, uniqueness, foreign keys, query joins and PBKDF2');
  finally
    DeleteFile(DatabasePath);
    DeleteFile(DatabasePath + '-wal');
    DeleteFile(DatabasePath + '-shm');
  end;
end.
