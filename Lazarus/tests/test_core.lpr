program test_core;

{$mode objfpc}{$H+}
{$codepage utf8}

uses
  Classes, SysUtils, SQLDB, SQLite3Conn, LConvEncoding, uDatabase,
  uLegacyImport, uModules, uSecurity;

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

procedure WriteCP1252File(const AFileName, AContents: string);
var
  Stream: TFileStream;
  Bytes: string;
begin
  Bytes := UTF8ToCP1252(AContents);
  Stream := TFileStream.Create(AFileName, fmCreate);
  try
    if Length(Bytes) > 0 then Stream.WriteBuffer(Bytes[1], Length(Bytes));
  finally
    Stream.Free;
  end;
end;

var
  Database: TDatabase;
  Params: TStringList;
  Module: TModuleSpec;
  HashOne, HashTwo: string;
  QueryText: string;
  DatabasePath, ImportFolder, LegacyPath: string;
  ImportedCount, SkippedCount: Integer;
  ImportErrors: TStringList;
  ImportQuery: TSQLQuery;
  LegacyConnection: TSQLite3Connection;
  LegacyTransaction: TSQLTransaction;
  LegacyQuery: TSQLQuery;
  HasMigratedColumn: Boolean;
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
  procedure CreateWeakUser;
  begin
    Database.CreateUser('weak', 'short', 'edit');
  end;
begin
  DatabasePath := IncludeTrailingPathDelimiter(GetTempDir(False)) +
    'frotas-lazarus-test-' + IntToStr(GetProcessID) + '.sqlite3';
  LegacyPath := IncludeTrailingPathDelimiter(GetTempDir(False)) +
    'frotas-lazarus-upgrade-' + IntToStr(GetProcessID) + '.sqlite3';
  ImportFolder := IncludeTrailingPathDelimiter(GetTempDir(False)) +
    'frotas-lazarus-import-' + IntToStr(GetProcessID);
  DeleteFile(DatabasePath);
  DeleteFile(LegacyPath);
  DeleteFile(DatabasePath + '-wal');
  DeleteFile(DatabasePath + '-shm');
  try
    Database := TDatabase.Create(DatabasePath);
    try
      Check(Database.UserCount = 0, 'banco novo inicia sem conta padrao');
      Database.CreateUser('admin', 'senha-segura-123', 'admin');
      Check(Database.UserCount = 1, 'cria a primeira conta');
      ExpectFailure(@CreateWeakUser, 'recusa senha abaixo do minimo de tamanho');
      Check(Database.Authenticate('admin', 'senha-segura-123', HashOne),
        'autentica senha correta');
      Check(HashOne = 'admin', 'retorna papel administrativo');
      Check(not Database.Authenticate('admin', 'senha-errada-123', HashTwo),
        'rejeita senha incorreta');
      ForceDirectories(ImportFolder);
      WriteCP1252File(ImportFolder + DirectorySeparator + 'Veiculos.csv',
        'Tipo;Marca;Placa;Modelo;Combustivel;KmL;KmAtual;Status' + LineEnding +
        'Van;Renault;ABC-1234;"Master ""Executivo""";Diesel;8,5;' +
        '12.345,6;Disponível' + LineEnding);
      WriteCP1252File(ImportFolder + DirectorySeparator + 'Motoristas.csv',
        'Nome;Endereco;Telefone;Identidade;Categoria' + LineEnding +
        '"João da Silva";Rua Central;111;RG1;B' + LineEnding);
      WriteCP1252File(ImportFolder + DirectorySeparator + 'Postos.csv',
        'Nome' + LineEnding + 'Posto Central' + LineEnding);
      WriteCP1252File(ImportFolder + DirectorySeparator + 'Viagens.csv',
        'Numero;Inicio;Termino;Saida;Retorno;Veiculo;Motorista;Origem;' +
        'Destino;Status;KmIni;KmFim' + LineEnding +
        '44;31/12/2025;01/01/2026;08:00;14:00;ABC-1234;' +
        'João da Silva;Recife;Olinda;Atendida;12345,6;12400,0' + LineEnding);
      WriteCP1252File(ImportFolder + DirectorySeparator + 'Despesas.csv',
        'Data;NumeroPRIME;Veiculo;Posto;NumeroViagem;Combustivel;Litros;' +
        'ValorLitro;Pedagio;Multa;Outros' + LineEnding +
        '01/01/2026;PR-1;ABC-1234;Posto Central;44;Diesel;10,5;5,75;0;0;0' +
        LineEnding +
        '02/01/2026;PR-2;NAO-EXISTE;;44;Diesel;1;2;0;0;0' + LineEnding);
      ImportErrors := TStringList.Create;
      try
        ImportLegacyFolder(Database, ImportFolder, ImportedCount, SkippedCount,
          ImportErrors);
        Check(ImportedCount = 5, 'importa cinco registros relacionados');
        Check(SkippedCount = 1, 'reporta linha com relacionamento ausente');
        Check(ImportErrors.Count = 1, 'registra detalhe da linha invalida');
        ImportQuery := Database.NewQuery;
        try
          ImportQuery.SQL.Text :=
            'SELECT model, km_per_liter, km_current FROM vehicles ' +
            'WHERE plate=''ABC-1234''';
          ImportQuery.Open;
          Check(ImportQuery.FieldByName('model').AsString =
            'Master "Executivo"', 'preserva aspas duplas do CSV');
          Check(Abs(ImportQuery.FieldByName('km_per_liter').AsFloat - 8.5) < 0.0001,
            'interpreta decimal com virgula');
          Check(Abs(ImportQuery.FieldByName('km_current').AsFloat - 12345.6) <
            0.0001, 'interpreta separador de milhar brasileiro');
          ImportQuery.Close;
          Database.CloseReadTransaction;
          ImportQuery.SQL.Text :=
            'SELECT status,start_date FROM trips WHERE trip_number=44';
          ImportQuery.Open;
          Check(ImportQuery.FieldByName('status').AsString = 'Concluida',
            'mapeia status Atendida para viagem concluida');
          Check(ImportQuery.FieldByName('start_date').AsString = '2025-12-31',
            'converte data brasileira sem depender da localidade');
          ImportQuery.Close;
          Database.CloseReadTransaction;
          ImportQuery.SQL.Text :=
            'SELECT liters,unit_price FROM expenses WHERE prime_number=''PR-1''';
          ImportQuery.Open;
          Check(Abs(ImportQuery.FieldByName('liters').AsFloat - 10.5) < 0.0001,
            'preserva decimal brasileiro em despesas');
          Check(Abs(ImportQuery.FieldByName('unit_price').AsFloat - 5.75) <
            0.0001,
            'preserva preco decimal brasileiro');
          ImportQuery.Close;
          Database.CloseReadTransaction;
        finally
          ImportQuery.Free;
        end;
        ImportLegacyFolder(Database, ImportFolder, ImportedCount, SkippedCount,
          ImportErrors);
        Check(ImportedCount = 0, 'importacao repetida nao duplica dados');
        Check(SkippedCount = 6,
          'importacao repetida ignora linhas importadas e reporta linha ruim');
      finally
        ImportErrors.Free;
      end;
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

    LegacyConnection := TSQLite3Connection.Create(nil);
    LegacyTransaction := TSQLTransaction.Create(nil);
    LegacyQuery := TSQLQuery.Create(nil);
    try
      LegacyConnection.DatabaseName := LegacyPath;
      LegacyConnection.Transaction := LegacyTransaction;
      LegacyTransaction.Database := LegacyConnection;
      LegacyConnection.Open;
      LegacyQuery.DataBase := LegacyConnection;
      LegacyQuery.Transaction := LegacyTransaction;
      LegacyTransaction.StartTransaction;
      LegacyQuery.SQL.Text :=
        'CREATE TABLE vehicles (' +
        'id INTEGER PRIMARY KEY AUTOINCREMENT, vehicle_type TEXT NOT NULL,' +
        'make TEXT, plate TEXT NOT NULL UNIQUE COLLATE NOCASE, model TEXT,' +
        'fuel TEXT, km_current REAL, manufacture_year INTEGER, color TEXT,' +
        'ipva_status TEXT, insurance_status TEXT, gas_kit_status TEXT,' +
        'oil_interval REAL, oil_last_km REAL, tire_interval REAL, tire_last_km REAL,' +
        'brake_interval REAL, brake_last_km REAL, filter_interval REAL,' +
        'filter_last_km REAL, status TEXT NOT NULL DEFAULT ''Disponivel'')';
      LegacyQuery.ExecSQL;
      LegacyQuery.SQL.Text :=
        'INSERT INTO vehicles(vehicle_type,plate,km_current) ' +
        'VALUES (''Van'',''LEGADO-1'',999)';
      LegacyQuery.ExecSQL;
      LegacyTransaction.Commit;
    finally
      LegacyQuery.Free;
      LegacyConnection.Free;
      LegacyTransaction.Free;
    end;
    Database := TDatabase.Create(LegacyPath);
    try
      LegacyQuery := Database.NewQuery;
      try
        LegacyQuery.SQL.Text := 'PRAGMA table_info(vehicles)';
        LegacyQuery.Open;
        HasMigratedColumn := False;
        while not LegacyQuery.EOF do
        begin
          if LegacyQuery.FieldByName('name').AsString = 'km_per_liter' then
            HasMigratedColumn := True;
          LegacyQuery.Next;
        end;
        Check(HasMigratedColumn, 'migracao adiciona nova coluna de consumo');
        LegacyQuery.Close;
        Database.CloseReadTransaction;
        LegacyQuery.SQL.Text :=
          'SELECT plate,km_current FROM vehicles WHERE plate=''LEGADO-1''';
        LegacyQuery.Open;
        Check(not LegacyQuery.EOF, 'migracao preserva linha legada');
        Check(LegacyQuery.FieldByName('km_current').AsInteger = 999,
          'migracao preserva valor legado');
        LegacyQuery.Close;
        Database.CloseReadTransaction;
        LegacyQuery.SQL.Text :=
          'SELECT COUNT(*) AS total FROM schema_version WHERE version=2';
        LegacyQuery.Open;
        Check(LegacyQuery.FieldByName('total').AsInteger = 1,
          'registra versao do esquema migrado');
      finally
        LegacyQuery.Free;
      end;
    finally
      Database.Free;
    end;
    WriteLn('PASS: database schema, authentication, uniqueness, foreign keys, query joins and PBKDF2');
  finally
    DeleteFile(DatabasePath);
    DeleteFile(DatabasePath + '-wal');
    DeleteFile(DatabasePath + '-shm');
    DeleteFile(LegacyPath);
    DeleteFile(LegacyPath + '-wal');
    DeleteFile(LegacyPath + '-shm');
    DeleteFile(ImportFolder + DirectorySeparator + 'Veiculos.csv');
    DeleteFile(ImportFolder + DirectorySeparator + 'Motoristas.csv');
    DeleteFile(ImportFolder + DirectorySeparator + 'Postos.csv');
    DeleteFile(ImportFolder + DirectorySeparator + 'Viagens.csv');
    DeleteFile(ImportFolder + DirectorySeparator + 'Despesas.csv');
    RemoveDir(ImportFolder);
  end;
end.
