unit uLegacyImport;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, uDatabase;

procedure ImportLegacyFolder(ADatabase: uDatabase.TDatabase; const AFolder: string;
  out AImported, ASkipped: Integer; AErrors: TStrings);

implementation

uses
  SysUtils, DB, SQLDB, LConvEncoding;

type
  TStringArray = array of string;

function SplitCSV(const ALine: string): TStringArray;
var
  I, N: Integer;
  InQuotes: Boolean;
  Value: string;
begin
  Result := nil;
  Value := '';
  InQuotes := False;
  I := 1;
  while I <= Length(ALine) do
  begin
    if ALine[I] = '"' then
    begin
      if InQuotes and (I < Length(ALine)) and (ALine[I + 1] = '"') then
      begin
        Value := Value + '"';
        Inc(I);
      end
      else
        InQuotes := not InQuotes;
    end
    else if (ALine[I] = ';') and not InQuotes then
    begin
      N := Length(Result);
      SetLength(Result, N + 1);
      Result[N] := Value;
      Value := '';
    end
    else
      Value := Value + ALine[I];
    Inc(I);
  end;
  if InQuotes then
    raise Exception.Create('Campo CSV com aspas sem fechamento.');
  N := Length(Result);
  SetLength(Result, N + 1);
  Result[N] := Value;
end;

function ConvertField(const AHeader, AValue: string): string;
var
  DateValue: TDateTime;
  Number: Double;
  Value: string;
  FormatSettings: TFormatSettings;
begin
  Value := Trim(AValue);
  if Value = '' then Exit('#NULL');
  if (AHeader = 'Data') or (AHeader = 'Inicio') or
    (AHeader = 'Termino') or (AHeader = 'Entrada') or
    (AHeader = 'Liberacao') then
  begin
    FormatSettings := DefaultFormatSettings;
    FormatSettings.DateSeparator := '/';
    FormatSettings.ShortDateFormat := 'dd/mm/yyyy';
    if (Length(Value) = 10) and (Value[5] = '-') and (Value[8] = '-') then
    begin
      if not TryEncodeDate(StrToIntDef(Copy(Value, 1, 4), 0),
        StrToIntDef(Copy(Value, 6, 2), 0),
        StrToIntDef(Copy(Value, 9, 2), 0), DateValue) then
        raise Exception.Create('Data invalida: ' + Value);
    end
    else if not TryStrToDate(Value, DateValue, FormatSettings) then
      raise Exception.Create('Data invalida: ' + Value);
    Exit(FormatDateTime('yyyy"-"mm"-"dd', DateValue));
  end;
  if (AHeader = 'KmL') or (AHeader = 'KmAtual') or (AHeader = 'KmIni') or
    (AHeader = 'KmFim') or (AHeader = 'PesoCarga') or (AHeader = 'Receita') or
    (AHeader = 'Litros') or (AHeader = 'ValorLitro') or (AHeader = 'Pedagio') or
    (AHeader = 'Multa') or (AHeader = 'Outros') or (AHeader = 'Valor') or
    (Pos('Km', AHeader) > 0) then
  begin
    if (Pos(',', Value) > 0) and (Pos('.', Value) > 0) then
    begin
      Value := StringReplace(Value, '.', '', [rfReplaceAll]);
      Value := StringReplace(Value, ',', '.', [rfReplaceAll]);
    end
    else if Pos(',', Value) > 0 then
      Value := StringReplace(Value, ',', '.', [rfReplaceAll]);
    FormatSettings := DefaultFormatSettings;
    FormatSettings.DecimalSeparator := '.';
    FormatSettings.ThousandSeparator := #0;
    if not TryStrToFloat(Value, Number, FormatSettings) then
      raise Exception.Create('Numero invalido em ' + AHeader + ': ' + AValue);
    Exit(FloatToStr(Number, FormatSettings));
  end;
  Result := Value;
end;

function HeaderIndex(const AHeaders: TStringArray; const AName: string): Integer;
var
  I: Integer;
  Header: string;
begin
  Result := -1;
  for I := 0 to High(AHeaders) do
  begin
    Header := Trim(AHeaders[I]);
    if (I = 0) and (Length(Header) > 0) and (Header[1] = #$EF) then
      Delete(Header, 1, 3);
    if SameText(Header, AName) then Exit(I);
  end;
end;

function Cell(const AHeaders, ARow: TStringArray; const AName: string): string;
var
  I: Integer;
begin
  I := HeaderIndex(AHeaders, AName);
  if (I < 0) or (I >= Length(ARow)) then Result := ''
  else Result := Trim(ARow[I]);
end;

function FindID(ADatabase: uDatabase.TDatabase; const ATable, AField,
  AValue: string): Int64;
var
  Query: TSQLQuery;
begin
  Result := 0;
  if AValue = '' then Exit;
  Query := ADatabase.NewQuery;
  try
    Query.SQL.Text := 'SELECT id FROM ' + ATable + ' WHERE ' +
      AField + ' = :value COLLATE NOCASE LIMIT 1';
    Query.Params.ParamByName('value').AsString := AValue;
    Query.Open;
    if not Query.EOF then Result := Query.FieldByName('id').AsLargeInt;
    Query.Close;
    ADatabase.CloseReadTransaction;
  finally
    Query.Free;
  end;
end;

function SourceImported(ADatabase: uDatabase.TDatabase;
  const ASourceKey: string): Boolean;
var
  Query: TSQLQuery;
begin
  Query := ADatabase.NewQuery;
  try
    Query.SQL.Text :=
      'SELECT 1 FROM legacy_import_rows WHERE source_key=:source_key';
    Query.Params.ParamByName('source_key').AsString := ASourceKey;
    Query.Open;
    Result := not Query.EOF;
    Query.Close;
    ADatabase.CloseReadTransaction;
  finally
    Query.Free;
  end;
end;

procedure SetValue(AParams: TStrings; const AName, AValue: string);
begin
  AParams.Values[AName] := AValue;
end;

procedure MapValue(AParams: TStrings; const AHeaders, ARow: TStringArray;
  const ASourceName, ATargetName: string);
var
  Value: string;
begin
  Value := Cell(AHeaders, ARow, ASourceName);
  if Value <> '' then SetValue(AParams, ATargetName,
    ConvertField(ASourceName, Value));
end;

procedure AddRow(ADatabase: uDatabase.TDatabase; const ATable, ASourceKey: string;
  AValues: TStrings);
var
  Query: TSQLQuery;
  Columns, Placeholders: string;
  I: Integer;
begin
  Columns := '';
  Placeholders := '';
  for I := 0 to AValues.Count - 1 do
  begin
    if Columns <> '' then
    begin
      Columns := Columns + ',';
      Placeholders := Placeholders + ',';
    end;
    Columns := Columns + AValues.Names[I];
    Placeholders := Placeholders + ':' + AValues.Names[I];
  end;

  ADatabase.CloseReadTransaction;
  Query := ADatabase.NewQuery;
  try
    ADatabase.Transaction.StartTransaction;
    try
      Query.SQL.Text := 'INSERT INTO ' + ATable + '(' + Columns +
        ') VALUES (' + Placeholders + ')';
      for I := 0 to AValues.Count - 1 do
        if AValues.ValueFromIndex[I] = '#NULL' then
          Query.Params.ParamByName(AValues.Names[I]).Clear
        else
          Query.Params.ParamByName(AValues.Names[I]).AsString :=
            AValues.ValueFromIndex[I];
      Query.ExecSQL;
      Query.SQL.Text :=
        'INSERT INTO legacy_import_rows(source_key) VALUES (:source_key)';
      Query.Params.ParamByName('source_key').AsString := ASourceKey;
      Query.ExecSQL;
      ADatabase.Transaction.Commit;
    except
      if ADatabase.Transaction.Active then ADatabase.Transaction.Rollback;
      raise;
    end;
  finally
    Query.Free;
  end;
end;

function SourceTable(const AFileName: string): string;
begin
  Result := '';
  if SameText(AFileName, 'Veiculos.csv') then Result := 'vehicles'
  else if SameText(AFileName, 'Motoristas.csv') then Result := 'drivers'
  else if SameText(AFileName, 'Oficinas.csv') then Result := 'workshops'
  else if SameText(AFileName, 'Postos.csv') then Result := 'fuel_stations'
  else if SameText(AFileName, 'Servicos.csv') then Result := 'services'
  else if SameText(AFileName, 'Causas.csv') then Result := 'causes'
  else if SameText(AFileName, 'Viagens.csv') then Result := 'trips'
  else if SameText(AFileName, 'Despesas.csv') then Result := 'expenses';
end;

procedure MapRow(ADatabase: uDatabase.TDatabase; const ATable: string;
  const AHeaders, ARow: TStringArray; AValues: TStrings);
var
  Value, Status, TripNumber: string;
  RelatedID: Int64;
begin
  if ATable = 'vehicles' then
  begin
    MapValue(AValues, AHeaders, ARow, 'Tipo', 'vehicle_type');
    MapValue(AValues, AHeaders, ARow, 'Marca', 'make');
    MapValue(AValues, AHeaders, ARow, 'Placa', 'plate');
    MapValue(AValues, AHeaders, ARow, 'Modelo', 'model');
    MapValue(AValues, AHeaders, ARow, 'Combustivel', 'fuel');
    MapValue(AValues, AHeaders, ARow, 'KmL', 'km_per_liter');
    MapValue(AValues, AHeaders, ARow, 'KmAtual', 'km_current');
    MapValue(AValues, AHeaders, ARow, 'Ano', 'manufacture_year');
    MapValue(AValues, AHeaders, ARow, 'Cor', 'color');
    MapValue(AValues, AHeaders, ARow, 'IPVA', 'ipva_status');
    MapValue(AValues, AHeaders, ARow, 'Seguro', 'insurance_status');
    MapValue(AValues, AHeaders, ARow, 'KitGas', 'gas_kit_status');
    MapValue(AValues, AHeaders, ARow, 'TrocaOleoKm', 'oil_interval');
    MapValue(AValues, AHeaders, ARow, 'UltOleoKm', 'oil_last_km');
    MapValue(AValues, AHeaders, ARow, 'TrocaPneuKm', 'tire_interval');
    MapValue(AValues, AHeaders, ARow, 'UltPneuKm', 'tire_last_km');
    MapValue(AValues, AHeaders, ARow, 'TrocaFreiosKm', 'brake_interval');
    MapValue(AValues, AHeaders, ARow, 'UltFreiosKm', 'brake_last_km');
    MapValue(AValues, AHeaders, ARow, 'TrocaFiltrosKm', 'filter_interval');
    MapValue(AValues, AHeaders, ARow, 'UltFiltrosKm', 'filter_last_km');
    Status := LowerCase(Cell(AHeaders, ARow, 'Status'));
    if (Status = '') or (Pos('dispon', Status) > 0) then Status := 'Disponivel'
    else if Pos('reserv', Status) > 0 then Status := 'Reservado'
    else if Pos('viagem', Status) > 0 then Status := 'Em viagem'
    else if Pos('manuten', Status) > 0 then Status := 'Em manutencao'
    else Status := 'Disponivel';
    SetValue(AValues, 'status', Status);
  end
  else if ATable = 'drivers' then
  begin
    MapValue(AValues, AHeaders, ARow, 'Nome', 'name');
    MapValue(AValues, AHeaders, ARow, 'Endereco', 'address');
    MapValue(AValues, AHeaders, ARow, 'Telefone', 'phone');
    MapValue(AValues, AHeaders, ARow, 'Identidade', 'identity_number');
    MapValue(AValues, AHeaders, ARow, 'Categoria', 'license_categories');
  end
  else if ATable = 'workshops' then
  begin
    MapValue(AValues, AHeaders, ARow, 'Nome', 'name');
    MapValue(AValues, AHeaders, ARow, 'Endereco', 'address');
    MapValue(AValues, AHeaders, ARow, 'Telefone', 'phone');
    MapValue(AValues, AHeaders, ARow, 'Telefone2', 'phone2');
    MapValue(AValues, AHeaders, ARow, 'Contato', 'contact');
  end
  else if (ATable = 'fuel_stations') or (ATable = 'services') or
    (ATable = 'causes') then
    MapValue(AValues, AHeaders, ARow, 'Nome', 'name')
  else if ATable = 'trips' then
  begin
    MapValue(AValues, AHeaders, ARow, 'Numero', 'trip_number');
    MapValue(AValues, AHeaders, ARow, 'Inicio', 'start_date');
    MapValue(AValues, AHeaders, ARow, 'Termino', 'end_date');
    MapValue(AValues, AHeaders, ARow, 'Saida', 'departure_time');
    MapValue(AValues, AHeaders, ARow, 'Retorno', 'return_time');
    Value := Cell(AHeaders, ARow, 'Veiculo');
    RelatedID := FindID(ADatabase, 'vehicles', 'plate', Value);
    if RelatedID = 0 then raise Exception.Create('Veiculo nao localizado: ' + Value);
    SetValue(AValues, 'vehicle_id', IntToStr(RelatedID));
    Value := Cell(AHeaders, ARow, 'Motorista');
    RelatedID := FindID(ADatabase, 'drivers', 'name', Value);
    if RelatedID = 0 then raise Exception.Create('Motorista nao localizado: ' + Value);
    SetValue(AValues, 'driver_id', IntToStr(RelatedID));
    MapValue(AValues, AHeaders, ARow, 'Origem', 'origin');
    MapValue(AValues, AHeaders, ARow, 'Destino', 'destination');
    MapValue(AValues, AHeaders, ARow, 'Categoria', 'category');
    MapValue(AValues, AHeaders, ARow, 'Curso', 'course');
    MapValue(AValues, AHeaders, ARow, 'Motivo', 'purpose');
    MapValue(AValues, AHeaders, ARow, 'Solicitante', 'requester');
    MapValue(AValues, AHeaders, ARow, 'Ocupantes', 'occupants');
    MapValue(AValues, AHeaders, ARow, 'KmIni', 'km_start');
    MapValue(AValues, AHeaders, ARow, 'KmFim', 'km_end');
    MapValue(AValues, AHeaders, ARow, 'PesoCarga', 'cargo_weight');
    MapValue(AValues, AHeaders, ARow, 'NoPrazo', 'on_time');
    MapValue(AValues, AHeaders, ARow, 'Receita', 'revenue');
    MapValue(AValues, AHeaders, ARow, 'Observacoes', 'notes');
    MapValue(AValues, AHeaders, ARow, 'AutDAP', 'dap_authorization');
    MapValue(AValues, AHeaders, ARow, 'AutSTO', 'workshop_authorization');
    MapValue(AValues, AHeaders, ARow, 'Vigilante', 'guard_name');
    MapValue(AValues, AHeaders, ARow, 'SUAP', 'suap_reference');
    Status := Cell(AHeaders, ARow, 'Status');
    if Pos('Cancel', Status) > 0 then Status := 'Cancelada'
    else if (Pos('Atendid', Status) > 0) or
      (Cell(AHeaders, ARow, 'Retorno') <> '') then Status := 'Concluida'
    else if Cell(AHeaders, ARow, 'Saida') <> '' then Status := 'Em andamento'
    else Status := 'Agendada';
    SetValue(AValues, 'status', Status);
  end
  else if ATable = 'expenses' then
  begin
    MapValue(AValues, AHeaders, ARow, 'Data', 'expense_date');
    MapValue(AValues, AHeaders, ARow, 'NumeroPRIME', 'prime_number');
    Value := Cell(AHeaders, ARow, 'Veiculo');
    RelatedID := FindID(ADatabase, 'vehicles', 'plate', Value);
    if RelatedID = 0 then raise Exception.Create('Veiculo nao localizado: ' + Value);
    SetValue(AValues, 'vehicle_id', IntToStr(RelatedID));
    Value := Cell(AHeaders, ARow, 'Posto');
    if Value <> '' then
    begin
      RelatedID := FindID(ADatabase, 'fuel_stations', 'name', Value);
      if RelatedID = 0 then raise Exception.Create('Posto nao localizado: ' + Value);
      SetValue(AValues, 'station_id', IntToStr(RelatedID));
    end;
    TripNumber := Cell(AHeaders, ARow, 'NumeroViagem');
    if TripNumber <> '' then
    begin
      RelatedID := FindID(ADatabase, 'trips', 'trip_number', TripNumber);
      if RelatedID = 0 then raise Exception.Create('Viagem nao localizada: ' + TripNumber);
      SetValue(AValues, 'trip_id', IntToStr(RelatedID));
    end;
    MapValue(AValues, AHeaders, ARow, 'Combustivel', 'fuel');
    MapValue(AValues, AHeaders, ARow, 'Litros', 'liters');
    MapValue(AValues, AHeaders, ARow, 'ValorLitro', 'unit_price');
    MapValue(AValues, AHeaders, ARow, 'Pedagio', 'toll');
    MapValue(AValues, AHeaders, ARow, 'Multa', 'fine');
    MapValue(AValues, AHeaders, ARow, 'Outros', 'other_cost');
  end;
end;

procedure ImportFile(ADatabase: uDatabase.TDatabase; const AFileName: string;
  out AImported, ASkipped: Integer; AErrors: TStrings);
var
  Lines: TStringList;
  Headers, Row: TStringArray;
  Values: TStringList;
  TableName, FullPath, SourceKey: string;
  I: Integer;
begin
  AImported := 0;
  ASkipped := 0;
  TableName := SourceTable(ExtractFileName(AFileName));
  if TableName = '' then Exit;
  FullPath := AFileName;
  Lines := TStringList.Create;
  Values := TStringList.Create;
  try
    Lines.LoadFromFile(FullPath);
    if Lines.Count = 0 then Exit;
    Headers := SplitCSV(CP1252ToUTF8(Lines[0]));
    for I := 1 to Lines.Count - 1 do
    begin
      if Trim(Lines[I]) = '' then Continue;
      SourceKey := ExpandFileName(FullPath) + ':' + IntToStr(I + 1);
      if SourceImported(ADatabase, SourceKey) then
      begin
        Inc(ASkipped);
        Continue;
      end;
      try
        Row := SplitCSV(CP1252ToUTF8(Lines[I]));
        Values.Clear;
        MapRow(ADatabase, TableName, Headers, Row, Values);
        if Values.Count = 0 then
          raise Exception.Create('Linha sem campos reconhecidos.');
        AddRow(ADatabase, TableName, SourceKey, Values);
        Inc(AImported);
      except
        on E: Exception do
        begin
          Inc(ASkipped);
          AErrors.Add(ExtractFileName(FullPath) + ' linha ' +
            IntToStr(I + 1) + ': ' + E.Message);
        end;
      end;
    end;
  finally
    Values.Free;
    Lines.Free;
  end;
end;

procedure ImportLegacyFolder(ADatabase: uDatabase.TDatabase; const AFolder: string;
  out AImported, ASkipped: Integer; AErrors: TStrings);
const
  Files: array[0..7] of string = (
    'Veiculos.csv', 'Motoristas.csv', 'Oficinas.csv', 'Postos.csv',
    'Servicos.csv', 'Causas.csv', 'Viagens.csv', 'Despesas.csv');
var
  I, FileImported, FileSkipped: Integer;
  Path: string;
begin
  AImported := 0;
  ASkipped := 0;
  AErrors.Clear;
  for I := Low(Files) to High(Files) do
  begin
    Path := IncludeTrailingPathDelimiter(AFolder) + Files[I];
    if not FileExists(Path) then Continue;
    ImportFile(ADatabase, Path, FileImported, FileSkipped, AErrors);
    Inc(AImported, FileImported);
    Inc(ASkipped, FileSkipped);
  end;
end;

end.
