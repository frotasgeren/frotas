unit uMetricasFrota;
interface
function CalcularMediaKmL(const Placa: string; var Media: Double;
  var Quantidade: Integer): Boolean;
procedure AtualizarMediaKmL(const Placa: string);
procedure AtualizarMediaKmLFrota;
implementation
uses SysUtils, Classes, DB, ADODB, uDados;

type
  TViagemConsumo = record
    ID: Integer;
    Inicio, Termino, Distancia: Double;
  end;
  TViagensConsumo = array of TViagemConsumo;

function MaisRecente(const A, B: TViagemConsumo): Boolean;
begin
  Result := (A.Termino > B.Termino) or
    ((A.Termino = B.Termino) and (A.ID > B.ID));
end;

function CalcularMediaKmL(const Placa: string; var Media: Double;
  var Quantidade: Integer): Boolean;
var
  Viagens: TViagensConsumo;
  DViagens, DAbastecimentos: TADODataSet;
  Viagem: TViagemConsumo;
  I, J, N: Integer;
  KmIni, KmFim, Litros, TotalKm, TotalLitros: Double;
  Usados: TStringList;
  IDAbastecimento: string;
begin
  Result := False;
  Media := 0;
  Quantidade := 0;
  TotalKm := 0;
  TotalLitros := 0;
  if Trim(Placa) = '' then Exit;
  SetLength(Viagens, 0);
  DViagens := Copia(6);
  try
    DViagens.First;
    while not DViagens.Eof do
    begin
      if (not DViagens.FieldByName('Inicio').IsNull) and
        (not DViagens.FieldByName('KmIni').IsNull) and
        (not DViagens.FieldByName('KmFim').IsNull) and
        (AnsiCompareText(DViagens.FieldByName('Veiculo').AsString, Placa) = 0) and
        (AnsiCompareText(DViagens.FieldByName('Status').AsString, 'Cancelada') <> 0) then
      begin
        KmIni := DViagens.FieldByName('KmIni').AsFloat;
        KmFim := DViagens.FieldByName('KmFim').AsFloat;
        if KmFim > KmIni then
        begin
          Viagem.ID := DViagens.FieldByName('ID').AsInteger;
          Viagem.Inicio := DViagens.FieldByName('Inicio').AsDateTime;
          if DViagens.FieldByName('Termino').IsNull then
            Viagem.Termino := Viagem.Inicio
          else
            Viagem.Termino := DViagens.FieldByName('Termino').AsDateTime;
          Viagem.Distancia := KmFim - KmIni;
          if Viagem.Termino >= Viagem.Inicio then
          begin
            N := Length(Viagens);
            SetLength(Viagens, N + 1);
            J := N;
            while (J > 0) and MaisRecente(Viagem, Viagens[J-1]) do
            begin
              Viagens[J] := Viagens[J-1];
              Dec(J);
            end;
            Viagens[J] := Viagem;
          end;
        end;
      end;
      DViagens.Next;
    end;
  finally
    DViagens.Free;
  end;

  if Length(Viagens) = 0 then Exit;
  DAbastecimentos := Copia(7);
  Usados := TStringList.Create;
  try
    Usados.Sorted := True;
    Usados.Duplicates := dupIgnore;
    for I := 0 to High(Viagens) do
    begin
      if Quantidade = 5 then Break;
      Litros := 0;
      DAbastecimentos.First;
      while not DAbastecimentos.Eof do
      begin
        if (not DAbastecimentos.FieldByName('Data').IsNull) and
          (not DAbastecimentos.FieldByName('Litros').IsNull) and
          (AnsiCompareText(DAbastecimentos.FieldByName('Veiculo').AsString,
            Placa) = 0) and
          (DAbastecimentos.FieldByName('Data').AsDateTime >= Viagens[I].Inicio) and
          (DAbastecimentos.FieldByName('Data').AsDateTime <= Viagens[I].Termino) then
        begin
          IDAbastecimento := DAbastecimentos.FieldByName('ID').AsString;
          if Usados.IndexOf(IDAbastecimento) < 0 then
          begin
            if DAbastecimentos.FieldByName('Litros').AsFloat > 0 then
            begin
              Litros := Litros + DAbastecimentos.FieldByName('Litros').AsFloat;
              Usados.Add(IDAbastecimento);
            end;
          end;
        end;
        DAbastecimentos.Next;
      end;
      if Litros > 0 then
      begin
        TotalKm := TotalKm + Viagens[I].Distancia;
        TotalLitros := TotalLitros + Litros;
        Inc(Quantidade);
      end;
    end;
  finally
    Usados.Free;
    DAbastecimentos.Free;
  end;

  if (Quantidade > 0) and (TotalLitros > 0) then
  begin
    Media := TotalKm / TotalLitros;
    Result := True;
  end;
end;

procedure AtualizarMediaKmL(const Placa: string);
var
  Media: Double;
  Quantidade: Integer;
begin
  if not CalcularMediaKmL(Placa, Media, Quantidade) then Exit;
  if not T[0].Locate('Placa', Placa, [loCaseInsensitive]) then Exit;
  if (not T[0].FieldByName('KmL').IsNull) and
    (Abs(T[0].FieldByName('KmL').AsFloat - Media) < 0.01) then Exit;
  T[0].Edit;
  try
    T[0].FieldByName('KmL').AsFloat := Media;
    T[0].Post;
  except
    if T[0].State in dsEditModes then T[0].Cancel;
    raise;
  end;
end;

procedure AtualizarMediaKmLFrota;
var
  Veiculos: TADODataSet;
  Placa: string;
begin
  Veiculos := Copia(0);
  try
    Veiculos.First;
    while not Veiculos.Eof do
    begin
      Placa := Veiculos.FieldByName('Placa').AsString;
      AtualizarMediaKmL(Placa);
      Veiculos.Next;
    end;
  finally
    Veiculos.Free;
  end;
end;

end.
