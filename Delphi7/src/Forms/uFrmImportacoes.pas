unit uFrmImportacoes;
interface
procedure ImportarPrime;
procedure ImportarHistorico;
implementation
uses Windows, SysUtils, Classes, Dialogs, DB, ADODB, uDados, uUtilitariosUI;
procedure ImportarPrime;
begin
  ShowMessage('Importa' + #231 + #227 + 'o do PRIME n' + #227 + 'o configurada. ' +
    'Envie um arquivo de exemplo para mapear os campos; nenhum CSV ser' + #225 +
    ' importado como despesa sem essa valida' + #231 + #227 + 'o.');
end;

function CSVFields(const Line: string; Delimiter: Char): TStringList;
var
  I: Integer;
  InQuotes: Boolean;
  Value: string;
begin
  Result := TStringList.Create;
  Value := '';
  InQuotes := False;
  I := 1;
  while I <= Length(Line) do
  begin
    if Line[I] = '"' then
    begin
      if InQuotes and (I < Length(Line)) and (Line[I+1] = '"') then
      begin
        Value := Value + '"';
        Inc(I);
      end
      else
        InQuotes := not InQuotes;
    end
    else if (Line[I] = Delimiter) and not InQuotes then
    begin
      Result.Add(Value);
      Value := '';
    end
    else
      Value := Value + Line[I];
    Inc(I);
  end;
  Result.Add(Value);
end;

function Cabecalho(Campos: TStrings; const Nome: string): Integer;
var
  I: Integer;
  S: string;
begin
  Result := -1;
  for I := 0 to Campos.Count-1 do
  begin
    S := Trim(Campos[I]);
    if (Length(S) >= 3) and (Ord(S[1]) = 239) and
      (Ord(S[2]) = 187) and (Ord(S[3]) = 191) then Delete(S, 1, 3);
    if TextoIgual(S, Nome) then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

function MesNumero(const S: string): Integer;
var
  M: Integer;
  Nome: string;
begin
  if TryStrToInt(Trim(S), M) then
  begin
    if (M >= 1) and (M <= 12) then Result := M else Result := 0;
    Exit;
  end;
  Nome := Trim(S);
  if TextoIgual(Nome, 'Janeiro') then Result := 1
  else if TextoIgual(Nome, 'Fevereiro') then Result := 2
  else if TextoIgual(Nome, 'Marco') or TextoIgual(Nome, 'Mar' + #231 + 'o') then Result := 3
  else if TextoIgual(Nome, 'Abril') then Result := 4
  else if TextoIgual(Nome, 'Maio') then Result := 5
  else if TextoIgual(Nome, 'Junho') then Result := 6
  else if TextoIgual(Nome, 'Julho') then Result := 7
  else if TextoIgual(Nome, 'Agosto') then Result := 8
  else if TextoIgual(Nome, 'Setembro') then Result := 9
  else if TextoIgual(Nome, 'Outubro') then Result := 10
  else if TextoIgual(Nome, 'Novembro') then Result := 11
  else if TextoIgual(Nome, 'Dezembro') then Result := 12
  else Result := 0;
end;

function NumeroCSV(const Texto: string; var Valor: Double): Boolean;
var
  S: string;
begin
  S := Trim(Texto);
  if DecimalSeparator = ',' then
  begin
    if (Pos('.', S) > 0) and (Pos(',', S) = 0) then
      S := StringReplace(S, '.', ',', [rfReplaceAll])
    else if (Pos('.', S) > 0) and (Pos(',', S) > 0) then
      S := StringReplace(S, '.', '', [rfReplaceAll]);
  end;
  Result := TryStrToFloat(S, Valor);
end;

procedure ImportarHistorico;
var
  O: TOpenDialog;
  L, Erros, Campos: TStringList;
  Existentes: TADODataSet;
  Separador: Char;
  LinhaCab, K, I, IndDia, IndMes, IndVeiculo, IndTipo, IndServico,
    IndCausa, IndValor, Ano, Dia, Mes, Importadas, Duplicadas: Integer;
  AnoTexto, VeiculoTexto, Placa, Tipo, Servico, Causa, ValorTexto,
    DiaTexto, MesTexto: string;
  Valor, DiaNumero: Double;
  DataManutencao: TDateTime;
  Repetida, CabecalhoEncontrado, ValorIgual: Boolean;
  function Campo(Indice: Integer): string;
  begin
    if (Indice < 0) or (Indice >= Campos.Count) then Result := ''
    else Result := Trim(Campos[Indice]);
  end;
  function MesValido(const S: string): Integer;
  begin
    Result := MesNumero(S);
  end;
begin
  O := TOpenDialog.Create(nil);
  try
    try
      O.Filter := 'CSV exportado da aba man|*.csv';
      if not O.Execute then Exit;
      L := nil;
      Erros := nil;
      Existentes := nil;
      Campos := nil;
      try
      L := TStringList.Create;
      Erros := TStringList.Create;
      L.LoadFromFile(O.FileName);
      CabecalhoEncontrado := False;
      LinhaCab := -1;
      Separador := ';';
      IndDia := -1;
      IndMes := -1;
      IndVeiculo := -1;
      IndTipo := -1;
      IndServico := -1;
      IndCausa := -1;
      IndValor := -1;
      for K := 0 to L.Count-1 do
      begin
        for I := 1 to 3 do
        begin
          if I = 1 then Separador := ';'
          else if I = 2 then Separador := ','
          else Separador := #9;
          if Campos <> nil then FreeAndNil(Campos);
          Campos := CSVFields(L[K], Separador);
          IndDia := Cabecalho(Campos, 'Dia');
          IndMes := Cabecalho(Campos, 'M' + #234 + 's');
          IndVeiculo := Cabecalho(Campos, 'Ve' + #237 + 'culo');
          IndTipo := Cabecalho(Campos, 'Tipo de Manuten' + #231 + #227 + 'o');
          IndServico := Cabecalho(Campos, 'Manuten' + #231 + #227 + 'o');
          IndCausa := Cabecalho(Campos, 'Causa');
          IndValor := Cabecalho(Campos, 'Valor');
          if (IndDia >= 0) and (IndMes >= 0) and (IndVeiculo >= 0) and
            (IndTipo >= 0) and (IndServico >= 0) and (IndCausa >= 0) and
            (IndValor >= 0) then
          begin
            LinhaCab := K;
            CabecalhoEncontrado := True;
            Break;
          end;
        end;
        if CabecalhoEncontrado then Break;
      end;
      if not CabecalhoEncontrado then
        raise Exception.Create('Cabe' + #231 + 'alho n' + #227 +
          'o reconhecido. Exporte as colunas C:I da aba man.');
      AnoTexto := '';
      if not InputQuery('Ano do hist' + #243 + 'rico',
        'Informe o ano das datas da aba man:', AnoTexto) then Exit;
      if not TryStrToInt(AnoTexto, Ano) or (Ano < 1900) or (Ano > 2200) then
        raise Exception.Create('Informe um ano v' + #225 + 'lido entre 1900 e 2200.');
      Existentes := Copia(8);
      Importadas := 0;
      Duplicadas := 0;
      for K := LinhaCab+1 to L.Count-1 do
      begin
        Campos.Free;
        Campos := CSVFields(L[K], Separador);
        DiaTexto := Campo(IndDia);
        MesTexto := Campo(IndMes);
        VeiculoTexto := Campo(IndVeiculo);
        Tipo := Campo(IndTipo);
        Servico := Campo(IndServico);
        Causa := Campo(IndCausa);
        ValorTexto := Campo(IndValor);
        if (DiaTexto = '') and (MesTexto = '') and (VeiculoTexto = '') and
          (Tipo = '') and (Servico = '') and (Causa = '') and (ValorTexto = '') then Continue;
        try
          if (VeiculoTexto = '') or (Servico = '') or (Tipo = '') then
            raise Exception.Create('faltam veiculo, tipo ou servico');
          if not NumeroCSV(DiaTexto, DiaNumero) or (Trunc(DiaNumero) <> DiaNumero) then
            raise Exception.Create('dia inv' + #225 + 'lido: ' + DiaTexto);
          Dia := Trunc(DiaNumero);
          Mes := MesValido(MesTexto);
          if Mes = 0 then raise Exception.Create('m' + #234 + 's inv' + #225 + 'lido: ' + MesTexto);
          DataManutencao := EncodeDate(Ano, Mes, Dia);
          Placa := VeiculoTexto;
          I := Pos(' - ', Placa);
          if I > 0 then Placa := Trim(Copy(Placa, I+3, Length(Placa)));
          if T[0].Locate('Placa', Placa, [loCaseInsensitive]) then
            Placa := T[0].FieldByName('Placa').AsString;
          Valor := 0;
          if (ValorTexto <> '') and not NumeroCSV(ValorTexto, Valor) then
            raise Exception.Create('valor inv' + #225 + 'lido: ' + ValorTexto);
          Repetida := False;
          Existentes.Requery;
          Existentes.First;
          while not Existentes.Eof do
          begin
            if ValorTexto = '' then
              ValorIgual := Existentes.FieldByName('Valor').IsNull
            else
              ValorIgual := not Existentes.FieldByName('Valor').IsNull and
                (Abs(Existentes.FieldByName('Valor').AsFloat - Valor) < 0.0001);
            if ValorIgual and (not Existentes.FieldByName('Entrada').IsNull) and
              (Existentes.FieldByName('Entrada').AsDateTime = DataManutencao) and
              TextoIgual(Existentes.FieldByName('Veiculo').AsString, Placa) and
              TextoIgual(Existentes.FieldByName('Tipo').AsString, Tipo) and
              TextoIgual(Existentes.FieldByName('Servico').AsString, Servico) then
            begin
              Repetida := True;
              Break;
            end;
            Existentes.Next;
          end;
          if Repetida then
          begin
            Inc(Duplicadas);
            Continue;
          end;
          T[8].Append;
          try
            T[8].FieldByName('Entrada').AsDateTime := DataManutencao;
            T[8].FieldByName('Liberacao').AsDateTime := DataManutencao;
            T[8].FieldByName('Veiculo').AsString := Placa;
            T[8].FieldByName('Tipo').AsString := Tipo;
            T[8].FieldByName('Servico').AsString := Servico;
            if Causa = '' then T[8].FieldByName('Causa').Clear
            else T[8].FieldByName('Causa').AsString := Causa;
            if ValorTexto = '' then T[8].FieldByName('Valor').Clear
            else
            begin
              NumeroCSV(ValorTexto, Valor);
              T[8].FieldByName('Valor').AsFloat := Valor;
            end;
            T[8].Post;
            Inc(Importadas);
          except
            if T[8].State in dsEditModes then T[8].Cancel;
            raise;
          end;
        except
          on E: Exception do
            Erros.Add(Format('linha %d: %s', [K+1, E.Message]));
        end;
      end;
      if Erros.Count > 0 then
        Erros.SaveToFile(Pasta + 'ignorados_historico_manutencoes.txt');
      if Importadas > 0 then
        Registrar('Importou hist' + #243 + 'rico de manuten' + #231 + #245 +
          'es: ' + IntToStr(Importadas));
      ShowMessage(Format('Importadas: %d. Duplicadas: %d. Com erro: %d.',
        [Importadas, Duplicadas, Erros.Count]));
      if Erros.Count > 0 then
        ShowMessage('Consulte dados\ignorados_historico_manutencoes.txt.');
      finally
        if Existentes <> nil then Existentes.Free;
        if Campos <> nil then Campos.Free;
        if L <> nil then L.Free;
        if Erros <> nil then Erros.Free;
      end;
    except
      on E: Exception do ShowMessage('Falha ao importar hist' + #243 +
        'rico: ' + E.Message);
    end;
  finally
    O.Free;
  end;
end;


end.
