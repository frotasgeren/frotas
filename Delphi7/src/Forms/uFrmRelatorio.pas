unit uFrmRelatorio;
interface
procedure GerarRelatorio;
implementation
uses Windows, SysUtils, DateUtils, Classes, Dialogs, DB, ADODB, uDados, uUIUtils;
var
  DIni, DFim: TDateTime;
function Soma(Tb: Integer; const Placa, Formula: string): Double;
var
  D: TADODataSet;
  function V(const N: string): Double;
  begin
    Result := D.FieldByName(N).AsFloat;
  end;
  function Data: TDateTime;
  begin
    if Tb = 8 then Result := D.FieldByName('Entrada').AsDateTime
    else if Tb = 6 then Result := D.FieldByName('Inicio').AsDateTime
    else Result := D.FieldByName('Data').AsDateTime;
  end;
begin
  Result := 0;
  D := Copia(Tb);
  try
    while not D.Eof do
    begin
      if (Tb = 6) and
        (AnsiCompareText(D.FieldByName('Status').AsString, 'Cancelada') = 0) then
      begin
        D.Next;
        Continue;
      end;
      if ((Placa = '') or
        (AnsiCompareText(D.FieldByName('Veiculo').AsString, Placa) = 0)) and
        (Data >= DIni) and (Data <= DFim) then
        if Tb = 7 then
          Result := Result + V('Litros') * V('ValorLitro') + V('Pedagio') +
            V('Multa') + V('Outros')
        else if Tb = 8 then Result := Result + V('Valor')
        else if Formula = 'n' then Result := Result + 1
        else if Formula = 'r' then Result := Result + V('Receita')
        else if V('KmFim') > V('KmIni') then
          Result := Result + V('KmFim') - V('KmIni');
      D.Next;
    end;
  finally
    D.Free;
  end;
end;

procedure GerarRelatorio;
var
  A, B, P, H, Media: string;
  G, KmVeiculo, ReceitaVeiculo, CustoKm, SaldoVeiculo: Double;
  TotalViagens, TotalKm, TotalReceitas, TotalDespesas, TotalManutencao,
    TotalCustos, Saldo: Double;
  Bar: Integer;
  Mes, Ini, Fim: TDateTime;
  AnoInicial, AnoFinal, AnoRelatorio, An, Me, Di: Word;
begin
  A := '01/01/' + FormatDateTime('yyyy', Date);
  B := DateToStr(Date);
  if not (InputQuery('Relat' + #243 + 'rio', 'De:', A) and
    InputQuery('Relat' + #243 + 'rio', 'At' + #233 + ':', B)) then Exit;
  if not TryStrToDate(A, Ini) or not TryStrToDate(B, Fim) or (Ini > Fim) then
  begin
    ShowMessage('Informe um per' + #237 + 'odo v' + #225 + 'lido.');
    Exit;
  end;
  DIni := Ini;
  DFim := Fim;
  TotalViagens := Soma(6, '', 'n');
  TotalKm := Soma(6, '', 'km');
  TotalReceitas := Soma(6, '', 'r');
  TotalDespesas := Soma(7, '', '');
  TotalManutencao := Soma(8, '', '');
  TotalCustos := TotalDespesas + TotalManutencao;
  Saldo := TotalReceitas - TotalCustos;
  H := '<div class="report-wide"><h1>Relat&oacute;rio de utiliza&ccedil;&atilde;o e despesas da frota</h1>' +
    '<p class="small">Per&iacute;odo: ' + Html(A) + ' a ' + Html(B) + '</p>' +
    '<p class="small">Emitido em: ' + Html(DateTimeToStr(Now)) + '</p>' +
    '<table class="summary"><thead><tr><th>Viagens</th><th>Km registrados</th>' +
    '<th>Receitas (R$)</th><th>Custos (R$)</th><th>Saldo (R$)</th></tr></thead><tbody><tr>' +
    Format('<td>%.0f</td><td>%.0f</td><td>%.2f</td><td>%.2f</td><td>%.2f</td>',
      [TotalViagens, TotalKm, TotalReceitas, TotalCustos, Saldo]) +
    '</tr></tbody></table>' +
    '<h2>Detalhamento por ve&iacute;culo</h2>' +
    '<table><thead><tr><th>Placa</th><th>Viagens</th><th>Km</th>' +
    '<th>M&eacute;dia km/l</th><th>Receitas (R$)</th><th>Despesas (R$)</th>' +
    '<th>Manuten&ccedil;&atilde;o (R$)</th><th>Custo/km (R$)</th>' +
    '<th>Saldo (R$)</th><th>Custo relativo</th></tr></thead><tbody>';
  T[0].First;
  while not T[0].Eof do
  begin
    P := T[0].FieldByName('Placa').AsString;
    KmVeiculo := Soma(6, P, 'km');
    ReceitaVeiculo := Soma(6, P, 'r');
    G := Soma(7, P, '') + Soma(8, P, '');
    CustoKm := 0;
    if KmVeiculo > 0 then CustoKm := G / KmVeiculo;
    SaldoVeiculo := ReceitaVeiculo - G;
    if T[0].FieldByName('KmL').IsNull or
      (T[0].FieldByName('KmL').AsFloat <= 0) then Media := 'Sem m' + #233 + 'dia'
    else Media := FormatFloat('0.00', T[0].FieldByName('KmL').AsFloat);
    Bar := Round(G / 100);
    if Bar > 400 then Bar := 400;
    if Bar < 0 then Bar := 0;
    H := H + Format('<tr><td>%s</td><td>%.0f</td><td>%.0f</td><td>%s</td>' +
      '<td>%.2f</td><td>%.2f</td><td>%.2f</td><td>%.4f</td><td>%.2f</td>' +
      '<td><div class="bar" style="width:%dpx"></div></td></tr>',
      [Html(P), Soma(6, P, 'n'), KmVeiculo, Html(Media), ReceitaVeiculo,
       Soma(7, P, ''), Soma(8, P, ''), CustoKm, SaldoVeiculo, Bar]);
    T[0].Next;
  end;
  DecodeDate(Ini, AnoInicial, Me, Di);
  DecodeDate(Fim, AnoFinal, Me, Di);
  H := H + '</tbody></table><h2>Resultado anual</h2>' +
    '<table><thead><tr><th>Ano</th><th>Viagens</th><th>Km</th>' +
    '<th>Receitas (R$)</th><th>Custos (R$)</th><th>Saldo (R$)</th></tr></thead><tbody>';
  AnoRelatorio := AnoInicial;
  while AnoRelatorio <= AnoFinal do
  begin
    DIni := EncodeDate(AnoRelatorio, 1, 1);
    DFim := EncodeDate(AnoRelatorio, 12, 31);
    if DIni < Ini then DIni := Ini;
    if DFim > Fim then DFim := Fim;
    G := Soma(7, '', '') + Soma(8, '', '');
    H := H + Format('<tr><td>%d</td><td>%.0f</td><td>%.0f</td>' +
      '<td>%.2f</td><td>%.2f</td><td>%.2f</td></tr>',
      [AnoRelatorio, Soma(6, '', 'n'), Soma(6, '', 'km'),
       Soma(6, '', 'r'), G, Soma(6, '', 'r') - G]);
    Inc(AnoRelatorio);
  end;
  H := H + '</tbody></table><h2>Resultado mensal</h2>' +
    '<table><thead><tr><th>M&ecirc;s</th><th>Viagens</th><th>Km</th>' +
    '<th>Receitas (R$)</th><th>Custos (R$)</th><th>Saldo (R$)</th></tr></thead><tbody>';
  DecodeDate(Ini, An, Me, Di);
  Mes := EncodeDate(An, Me, 1);
  while Mes <= Fim do
  begin
    DIni := Mes;
    if Ini > DIni then DIni := Ini;
    DFim := IncMonth(Mes, 1) - 1;
    if Fim < DFim then DFim := Fim;
    G := Soma(7, '', '') + Soma(8, '', '');
    H := H + Format('<tr><td>%s</td><td>%.0f</td><td>%.0f</td>' +
      '<td>%.2f</td><td>%.2f</td><td>%.2f</td></tr>',
      [FormatDateTime('mm/yyyy', Mes), Soma(6, '', 'n'), Soma(6, '', 'km'),
       Soma(6, '', 'r'), G, Soma(6, '', 'r') - G]);
    Mes := IncMonth(Mes, 1);
  end;
  DIni := Ini;
  DFim := Fim;
  H := H + Format('<tr><th>Total</th><th>%.0f</th><th>%.0f</th>' +
    '<th>%.2f</th><th>%.2f</th><th>%.2f</th></tr></tbody></table></div>',
    [Soma(6, '', 'n'), Soma(6, '', 'km'), TotalReceitas, TotalCustos, Saldo]);
  Imprimir('relatorio.html', H);
end;


end.
