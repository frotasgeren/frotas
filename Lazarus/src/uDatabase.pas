unit uDatabase;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, DB, SQLDB, SQLite3Conn;

type
  TDatabase = class
  private
    FConnection: TSQLite3Connection;
    FTransaction: TSQLTransaction;
    FFileName: string;
    procedure ConfigureQuery(AQuery: TSQLQuery);
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    procedure Initialize;
    procedure Execute(const ASQL: string; AParams: TStrings = nil);
    function NewQuery: TSQLQuery;
    function UserCount: Integer;
    function Authenticate(const ALogin, APassword: string;
      out ARole: string): Boolean;
    procedure CreateUser(const ALogin, APassword, ARole: string);
    procedure WriteAudit(const ALogin, AAction: string);
    procedure CloseReadTransaction;
    property Connection: TSQLite3Connection read FConnection;
    property Transaction: TSQLTransaction read FTransaction;
    property FileName: string read FFileName;
  end;

implementation

uses
  uSecurity;

constructor TDatabase.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := ExpandFileName(AFileName);
  ForceDirectories(ExtractFilePath(FFileName));
  FConnection := TSQLite3Connection.Create(nil);
  FTransaction := TSQLTransaction.Create(nil);
  FConnection.DatabaseName := FFileName;
  FConnection.Params.Values['foreign_keys'] := 'ON';
  FConnection.Transaction := FTransaction;
  FTransaction.Database := FConnection;
  FConnection.Open;
  Initialize;
end;

destructor TDatabase.Destroy;
begin
  if FTransaction.Active then FTransaction.Rollback;
  FConnection.Close;
  FTransaction.Free;
  FConnection.Free;
  inherited Destroy;
end;

procedure TDatabase.ConfigureQuery(AQuery: TSQLQuery);
begin
  AQuery.DataBase := FConnection;
  AQuery.Transaction := FTransaction;
end;

function TDatabase.NewQuery: TSQLQuery;
begin
  Result := TSQLQuery.Create(nil);
  ConfigureQuery(Result);
end;

procedure TDatabase.CloseReadTransaction;
begin
  if FTransaction.Active then FTransaction.Commit;
end;

procedure TDatabase.Execute(const ASQL: string; AParams: TStrings);
var
  Query: TSQLQuery;
  I: Integer;
  Value: string;
begin
  CloseReadTransaction;
  Query := NewQuery;
  try
    try
      FTransaction.StartTransaction;
      Query.SQL.Text := ASQL;
      if AParams <> nil then
        for I := 0 to AParams.Count - 1 do
        begin
          Value := AParams.ValueFromIndex[I];
          if Value = '#NULL' then
            Query.Params.ParamByName(AParams.Names[I]).Clear
          else
            Query.Params.ParamByName(AParams.Names[I]).AsString := Value;
        end;
      Query.ExecSQL;
      FTransaction.Commit;
    except
      if FTransaction.Active then FTransaction.Rollback;
      raise;
    end;
  finally
    Query.Free;
  end;
end;

procedure TDatabase.Initialize;
const
  Statements: array[0..14] of string = (
    'CREATE TABLE IF NOT EXISTS app_users (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, login TEXT NOT NULL UNIQUE COLLATE NOCASE,' +
      'password_hash TEXT NOT NULL, role TEXT NOT NULL CHECK(role IN (''view'',''edit'',''admin'')),' +
      'active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1)), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)',
    'CREATE TABLE IF NOT EXISTS vehicles (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, vehicle_type TEXT NOT NULL,' +
      'make TEXT, plate TEXT NOT NULL UNIQUE COLLATE NOCASE, model TEXT,' +
      'fuel TEXT, km_per_liter REAL, km_current REAL, manufacture_year INTEGER, color TEXT,' +
      'ipva_status TEXT, insurance_status TEXT, gas_kit_status TEXT,' +
      'oil_interval REAL, oil_last_km REAL, tire_interval REAL, tire_last_km REAL,' +
      'brake_interval REAL, brake_last_km REAL, filter_interval REAL, filter_last_km REAL,' +
      'status TEXT NOT NULL DEFAULT ''Disponivel'',' +
      'CHECK(status IN (''Disponivel'',''Reservado'',''Em viagem'',''Em manutencao'')))',
    'CREATE TABLE IF NOT EXISTS drivers (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL COLLATE NOCASE,' +
      'address TEXT, phone TEXT, identity_number TEXT, license_categories TEXT)',
    'CREATE TABLE IF NOT EXISTS workshops (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL COLLATE NOCASE,' +
      'address TEXT, phone TEXT, phone2 TEXT, contact TEXT)',
    'CREATE TABLE IF NOT EXISTS fuel_stations (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL COLLATE NOCASE)',
    'CREATE TABLE IF NOT EXISTS services (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL COLLATE NOCASE)',
    'CREATE TABLE IF NOT EXISTS causes (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL COLLATE NOCASE)',
    'CREATE TABLE IF NOT EXISTS trips (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, trip_number INTEGER UNIQUE,' +
      'start_date TEXT NOT NULL, end_date TEXT, departure_time TEXT, return_time TEXT,' +
      'vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON UPDATE CASCADE ON DELETE RESTRICT,' +
      'driver_id INTEGER NOT NULL REFERENCES drivers(id) ON UPDATE CASCADE ON DELETE RESTRICT,' +
      'origin TEXT, destination TEXT, category TEXT, course TEXT, purpose TEXT,' +
      'requester TEXT, occupants INTEGER, km_start REAL, km_end REAL, cargo_weight REAL,' +
      'on_time TEXT, revenue REAL, notes TEXT, status TEXT NOT NULL DEFAULT ''Agendada'',' +
      'dap_authorization TEXT, workshop_authorization TEXT, guard_name TEXT, suap_reference TEXT,' +
      'CHECK(status IN (''Agendada'',''Em andamento'',''Concluida'',''Cancelada'')))',
    'CREATE TABLE IF NOT EXISTS expenses (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, expense_date TEXT NOT NULL,' +
      'prime_number TEXT, trip_id INTEGER REFERENCES trips(id) ON UPDATE CASCADE ON DELETE RESTRICT,' +
      'vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON UPDATE CASCADE ON DELETE RESTRICT,' +
      'station_id INTEGER REFERENCES fuel_stations(id) ON UPDATE CASCADE ON DELETE SET NULL,' +
      'fuel TEXT, liters REAL, unit_price REAL, toll REAL, fine REAL, other_cost REAL)',
    'CREATE TABLE IF NOT EXISTS maintenance (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, entry_date TEXT NOT NULL, release_date TEXT,' +
      'vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON UPDATE CASCADE ON DELETE RESTRICT,' +
      'kind TEXT NOT NULL CHECK(kind IN (''Preventiva'',''Corretiva'')),' +
      'service TEXT NOT NULL, cause_id INTEGER REFERENCES causes(id) ON UPDATE CASCADE ON DELETE SET NULL,' +
      'workshop_id INTEGER REFERENCES workshops(id) ON UPDATE CASCADE ON DELETE SET NULL, cost REAL)',
    'CREATE TABLE IF NOT EXISTS audit_log (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT, happened_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,' +
      'login TEXT NOT NULL, action TEXT NOT NULL)',
    'CREATE TABLE IF NOT EXISTS schema_version (' +
      'version INTEGER PRIMARY KEY, applied_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)',
    'CREATE TABLE IF NOT EXISTS legacy_import_rows (' +
      'source_key TEXT PRIMARY KEY, imported_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)',
    'CREATE INDEX IF NOT EXISTS idx_trips_vehicle_dates ON trips(vehicle_id,start_date,end_date)',
    'CREATE INDEX IF NOT EXISTS idx_trips_driver_dates ON trips(driver_id,start_date,end_date)'
  );
var
  I: Integer;
  Query: TSQLQuery;
  HasKmPerLiter: Boolean;
begin
  CloseReadTransaction;
  FTransaction.StartTransaction;
  Query := NewQuery;
  try
    try
      for I := Low(Statements) to High(Statements) do
      begin
        Query.SQL.Text := Statements[I];
        Query.ExecSQL;
      end;
      Query.SQL.Text := 'PRAGMA table_info(vehicles)';
      Query.Open;
      HasKmPerLiter := False;
      while not Query.EOF do
      begin
        if SameText(Query.FieldByName('name').AsString, 'km_per_liter') then
          HasKmPerLiter := True;
        Query.Next;
      end;
      Query.Close;
      if not HasKmPerLiter then
      begin
        Query.SQL.Text := 'ALTER TABLE vehicles ADD COLUMN km_per_liter REAL';
        Query.ExecSQL;
      end;
      Query.SQL.Text :=
        'INSERT OR IGNORE INTO schema_version(version) VALUES (1),(2)';
      Query.ExecSQL;
      FTransaction.Commit;
    except
      if FTransaction.Active then FTransaction.Rollback;
      raise;
    end;
  finally
    Query.Free;
  end;
end;

function TDatabase.UserCount: Integer;
var
  Query: TSQLQuery;
begin
  Query := NewQuery;
  try
    Query.SQL.Text := 'SELECT COUNT(*) AS total FROM app_users';
    Query.Open;
    Result := Query.FieldByName('total').AsInteger;
    Query.Close;
    CloseReadTransaction;
  finally
    Query.Free;
  end;
end;

function TDatabase.Authenticate(const ALogin, APassword: string;
  out ARole: string): Boolean;
var
  Query: TSQLQuery;
begin
  Result := False;
  ARole := '';
  Query := NewQuery;
  try
    Query.SQL.Text :=
      'SELECT password_hash, role FROM app_users WHERE login = :login AND active = 1';
    Query.Params.ParamByName('login').AsString := Trim(ALogin);
    Query.Open;
    if not Query.EOF then
    begin
      Result := VerifyPassword(APassword, Query.FieldByName('password_hash').AsString);
      if Result then ARole := Query.FieldByName('role').AsString;
    end;
    Query.Close;
    CloseReadTransaction;
  finally
    Query.Free;
  end;
end;

procedure TDatabase.CreateUser(const ALogin, APassword, ARole: string);
var
  Query: TSQLQuery;
begin
  if Trim(ALogin) = '' then
    raise Exception.Create('Informe o login.');
  if Length(APassword) < 12 then
    raise Exception.Create('A senha deve ter pelo menos 12 caracteres.');
  if (ARole <> 'view') and (ARole <> 'edit') and (ARole <> 'admin') then
    raise Exception.Create('Nivel de acesso invalido.');
  CloseReadTransaction;
  Query := NewQuery;
  try
    try
      FTransaction.StartTransaction;
      Query.SQL.Text :=
        'INSERT INTO app_users(login,password_hash,role) VALUES (:login,:hash,:role)';
      Query.Params.ParamByName('login').AsString := Trim(ALogin);
      Query.Params.ParamByName('hash').AsString := HashPassword(APassword);
      Query.Params.ParamByName('role').AsString := ARole;
      Query.ExecSQL;
      FTransaction.Commit;
    except
      if FTransaction.Active then FTransaction.Rollback;
      raise;
    end;
  finally
    Query.Free;
  end;
end;

procedure TDatabase.WriteAudit(const ALogin, AAction: string);
var
  Params: TStringList;
begin
  Params := TStringList.Create;
  try
    Params.Values['login'] := ALogin;
    Params.Values['action'] := AAction;
    Execute('INSERT INTO audit_log(login,action) VALUES (:login,:action)', Params);
  finally
    Params.Free;
  end;
end;

end.
