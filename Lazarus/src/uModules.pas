unit uModules;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

type
  TFieldKind = (fkText, fkInteger, fkNumber, fkDate, fkMemo, fkLookup);

  TFieldSpec = record
    Name: string;
    Caption: string;
    Kind: TFieldKind;
    Required: Boolean;
    LookupTable: string;
    LookupLabel: string;
  end;
  TFieldSpecArray = array of TFieldSpec;

  TModuleSpec = record
    TableName: string;
    Title: string;
    Fields: TFieldSpecArray;
  end;

function ModuleCount: Integer;
function ModuleAt(AIndex: Integer): TModuleSpec;
function BuildModuleSelect(const AModule: TModuleSpec;
  const ASearch: string): string;

implementation

uses
  Classes, SysUtils;

procedure AddField(var AModule: TModuleSpec; const AName, ACaption: string;
  AKind: TFieldKind; ARequired: Boolean = False;
  const ALookupTable: string = ''; const ALookupLabel: string = '');
var
  N: Integer;
begin
  N := Length(AModule.Fields);
  SetLength(AModule.Fields, N + 1);
  AModule.Fields[N].Name := AName;
  AModule.Fields[N].Caption := ACaption;
  AModule.Fields[N].Kind := AKind;
  AModule.Fields[N].Required := ARequired;
  AModule.Fields[N].LookupTable := ALookupTable;
  AModule.Fields[N].LookupLabel := ALookupLabel;
end;

function ModuleCount: Integer;
begin
  Result := 9;
end;

function ModuleAt(AIndex: Integer): TModuleSpec;
begin
  Result.TableName := '';
  Result.Title := '';
  SetLength(Result.Fields, 0);
  case AIndex of
    0:
      begin
        Result.TableName := 'vehicles';
        Result.Title := 'Veiculos';
        AddField(Result, 'vehicle_type', 'Tipo', fkText, True);
        AddField(Result, 'make', 'Marca', fkText);
        AddField(Result, 'plate', 'Placa', fkText, True);
        AddField(Result, 'model', 'Modelo', fkText);
        AddField(Result, 'fuel', 'Combustivel', fkText);
        AddField(Result, 'km_per_liter', 'Consumo medio (km/l)', fkNumber);
        AddField(Result, 'km_current', 'Odometro atual', fkNumber);
        AddField(Result, 'manufacture_year', 'Ano de fabricacao', fkInteger);
        AddField(Result, 'color', 'Cor', fkText);
        AddField(Result, 'ipva_status', 'Situacao do IPVA', fkText);
        AddField(Result, 'insurance_status', 'Situacao do seguro', fkText);
        AddField(Result, 'gas_kit_status', 'Kit gas', fkText);
        AddField(Result, 'oil_interval', 'Intervalo de oleo (km)', fkNumber);
        AddField(Result, 'oil_last_km', 'Ultima troca de oleo (km)', fkNumber);
        AddField(Result, 'tire_interval', 'Intervalo de pneus (km)', fkNumber);
        AddField(Result, 'tire_last_km', 'Ultima troca de pneus (km)', fkNumber);
        AddField(Result, 'brake_interval', 'Intervalo de freios (km)', fkNumber);
        AddField(Result, 'brake_last_km', 'Ultima troca de freios (km)', fkNumber);
        AddField(Result, 'filter_interval', 'Intervalo de filtros (km)', fkNumber);
        AddField(Result, 'filter_last_km', 'Ultima troca de filtros (km)', fkNumber);
        AddField(Result, 'status', 'Situacao', fkText, True);
      end;
    1:
      begin
        Result.TableName := 'drivers';
        Result.Title := 'Motoristas';
        AddField(Result, 'name', 'Nome', fkText, True);
        AddField(Result, 'address', 'Endereco', fkText);
        AddField(Result, 'phone', 'Telefone', fkText);
        AddField(Result, 'identity_number', 'Documento de identidade', fkText);
        AddField(Result, 'license_categories', 'Categorias de habilitacao', fkText);
      end;
    2:
      begin
        Result.TableName := 'workshops';
        Result.Title := 'Oficinas';
        AddField(Result, 'name', 'Nome', fkText, True);
        AddField(Result, 'address', 'Endereco', fkText);
        AddField(Result, 'phone', 'Telefone', fkText);
        AddField(Result, 'phone2', 'Telefone 2', fkText);
        AddField(Result, 'contact', 'Contato', fkText);
      end;
    3:
      begin
        Result.TableName := 'fuel_stations';
        Result.Title := 'Postos';
        AddField(Result, 'name', 'Nome', fkText, True);
      end;
    4:
      begin
        Result.TableName := 'services';
        Result.Title := 'Servicos';
        AddField(Result, 'name', 'Nome', fkText, True);
      end;
    5:
      begin
        Result.TableName := 'causes';
        Result.Title := 'Causas de manutencao';
        AddField(Result, 'name', 'Nome', fkText, True);
      end;
    6:
      begin
        Result.TableName := 'trips';
        Result.Title := 'Viagens';
        AddField(Result, 'trip_number', 'Numero da viagem', fkInteger);
        AddField(Result, 'start_date', 'Data inicial (dd/mm/aaaa)', fkDate, True);
        AddField(Result, 'end_date', 'Data prevista de retorno (dd/mm/aaaa)', fkDate);
        AddField(Result, 'departure_time', 'Hora de saida (HH:MM)', fkText);
        AddField(Result, 'return_time', 'Hora de retorno (HH:MM)', fkText);
        AddField(Result, 'vehicle_id', 'Veiculo', fkLookup, True, 'vehicles', 'plate');
        AddField(Result, 'driver_id', 'Motorista', fkLookup, True, 'drivers', 'name');
        AddField(Result, 'origin', 'Origem', fkText);
        AddField(Result, 'destination', 'Destino', fkText);
        AddField(Result, 'category', 'Categoria do motivo', fkText);
        AddField(Result, 'course', 'Curso', fkText);
        AddField(Result, 'purpose', 'Finalidade', fkText);
        AddField(Result, 'requester', 'Solicitante', fkText);
        AddField(Result, 'occupants', 'Ocupantes', fkInteger);
        AddField(Result, 'km_start', 'Odometro inicial', fkNumber);
        AddField(Result, 'km_end', 'Odometro final', fkNumber);
        AddField(Result, 'cargo_weight', 'Peso da carga (kg)', fkNumber);
        AddField(Result, 'on_time', 'Realizada no prazo (Sim/Nao)', fkText);
        AddField(Result, 'revenue', 'Receita (R$)', fkNumber);
        AddField(Result, 'notes', 'Observacoes', fkMemo);
        AddField(Result, 'status', 'Situacao', fkText, True);
        AddField(Result, 'dap_authorization', 'Autorizacao DAP', fkText);
        AddField(Result, 'workshop_authorization', 'Autorizacao STO', fkText);
        AddField(Result, 'guard_name', 'Vigilante', fkText);
        AddField(Result, 'suap_reference', 'Processo SUAP', fkText);
      end;
    7:
      begin
        Result.TableName := 'expenses';
        Result.Title := 'Despesas';
        AddField(Result, 'expense_date', 'Data (dd/mm/aaaa)', fkDate, True);
        AddField(Result, 'prime_number', 'Numero interno PRIME', fkText);
        AddField(Result, 'trip_id', 'Viagem vinculada', fkLookup, False, 'trips', 'trip_number');
        AddField(Result, 'vehicle_id', 'Veiculo', fkLookup, True, 'vehicles', 'plate');
        AddField(Result, 'station_id', 'Posto', fkLookup, False, 'fuel_stations', 'name');
        AddField(Result, 'fuel', 'Combustivel', fkText);
        AddField(Result, 'liters', 'Litros', fkNumber);
        AddField(Result, 'unit_price', 'Valor por litro (R$)', fkNumber);
        AddField(Result, 'toll', 'Pedagio (R$)', fkNumber);
        AddField(Result, 'fine', 'Multa (R$)', fkNumber);
        AddField(Result, 'other_cost', 'Outras despesas (R$)', fkNumber);
      end;
    8:
      begin
        Result.TableName := 'maintenance';
        Result.Title := 'Manutencoes';
        AddField(Result, 'entry_date', 'Data de entrada (dd/mm/aaaa)', fkDate, True);
        AddField(Result, 'release_date', 'Data de liberacao (dd/mm/aaaa)', fkDate);
        AddField(Result, 'vehicle_id', 'Veiculo', fkLookup, True, 'vehicles', 'plate');
        AddField(Result, 'kind', 'Tipo (Preventiva/Corretiva)', fkText, True);
        AddField(Result, 'service', 'Servico', fkText, True);
        AddField(Result, 'cause_id', 'Causa', fkLookup, False, 'causes', 'name');
        AddField(Result, 'workshop_id', 'Oficina', fkLookup, False, 'workshops', 'name');
        AddField(Result, 'cost', 'Valor (R$)', fkNumber);
      end;
  end;
end;

function BuildModuleSelect(const AModule: TModuleSpec;
  const ASearch: string): string;
var
  I, SearchCount: Integer;
  Field: TFieldSpec;
  SearchFields: TStringList;
begin
  Result := 'SELECT t.id';
  for I := 0 to High(AModule.Fields) do
  begin
    Field := AModule.Fields[I];
    if Field.Kind = fkLookup then
      Result := Result + ', l' + IntToStr(I) + '.' + Field.LookupLabel +
        ' AS ' + Field.Name + '_display'
    else
      Result := Result + ', t.' + Field.Name;
  end;
  Result := Result + ' FROM ' + AModule.TableName + ' t';
  for I := 0 to High(AModule.Fields) do
  begin
    Field := AModule.Fields[I];
    if Field.Kind = fkLookup then
      Result := Result + ' LEFT JOIN ' + Field.LookupTable + ' l' +
        IntToStr(I) + ' ON l' + IntToStr(I) + '.id = t.' + Field.Name;
  end;
  if ASearch <> '' then
  begin
    SearchFields := TStringList.Create;
    try
      for I := 0 to High(AModule.Fields) do
      begin
        Field := AModule.Fields[I];
        if Field.Kind = fkText then
          SearchFields.Add('t.' + Field.Name + ' LIKE :search');
        if Field.Kind = fkLookup then
          SearchFields.Add('l' + IntToStr(I) + '.' + Field.LookupLabel +
            ' LIKE :search');
      end;
      if SearchFields.Count > 0 then
      begin
        Result := Result + ' WHERE (' + SearchFields[0];
        for SearchCount := 1 to SearchFields.Count - 1 do
          Result := Result + ' OR ' + SearchFields[SearchCount];
        Result := Result + ')';
      end;
    finally
      SearchFields.Free;
    end;
  end;
  Result := Result + ' ORDER BY t.id DESC';
end;

end.
