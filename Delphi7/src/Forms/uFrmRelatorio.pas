unit uFrmRelatorio;
interface
procedure GerarRelatorio;
implementation
uses Windows, SysUtils, DateUtils, Classes, Controls, Forms, Dialogs, DB, ADODB,
  ComCtrls, Graphics, StdCtrls, uDados, uUtilitariosUI;
type
  TVeiculoResumo = record
    Placa: string;
    Viagens, Km, Media, Receita, Despesas, Manutencao, CustoKm, Saldo: Double;
  end;
  TVeiculosResumo = array of TVeiculoResumo;
var
  DIni, DFim: TDateTime;

function SelecionarPeriodo(var Ini, Fim: TDateTime): Boolean;
var
  F: TForm;
  Rotulo: TLabel;
  DataInicio, DataFim: TDateTimePicker;
  B: TButton;
begin
  F := TForm.CreateNew(nil);
  try
    F.Caption := 'Per' + #237 + 'odo do relat' + #243 + 'rio';
    F.Position := poScreenCenter;
    F.BorderStyle := bsDialog;
    F.ClientWidth := 430;
    F.ClientHeight := 145;
    F.Font.Name := 'Tahoma';
    F.Font.Size := 9;
    F.Color := clBtnFace;
    Rotulo := TLabel.Create(F);
    Rotulo.Parent := F;
    Rotulo.Caption := 'Data inicial';
    Rotulo.SetBounds(20, 17, 150, 18);
    DataInicio := TDateTimePicker.Create(F);
    DataInicio.Parent := F;
    DataInicio.Date := EncodeDate(YearOf(Date), 1, 1);
    DataInicio.SetBounds(20, 38, 170, 26);
    Rotulo := TLabel.Create(F);
    Rotulo.Parent := F;
    Rotulo.Caption := 'Data final';
    Rotulo.SetBounds(210, 17, 150, 18);
    DataFim := TDateTimePicker.Create(F);
    DataFim.Parent := F;
    DataFim.Date := Date;
    DataFim.SetBounds(210, 38, 170, 26);
    B := Botao(F, F, 'Gerar relat' + #243 + 'rio', 190, 94, 120, 30, nil);
    B.Default := True;
    B.ModalResult := mrOk;
    B := Botao(F, F, 'Cancelar', 320, 94, 90, 30, nil);
    B.Cancel := True;
    B.ModalResult := mrCancel;
    Result := F.ShowModal = mrOk;
    if Result then
    begin
      Ini := DataInicio.Date;
      Fim := DataFim.Date;
    end;
  finally
    F.Free;
  end;
end;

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
  function DataValida: Boolean;
  begin
    if Tb = 8 then Result := not D.FieldByName('Entrada').IsNull
    else if Tb = 6 then Result := not D.FieldByName('Inicio').IsNull
    else Result := not D.FieldByName('Data').IsNull;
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
      if DataValida then
        if ((Placa = '') or
          (AnsiCompareText(D.FieldByName('Veiculo').AsString, Placa) = 0)) and
          (Data >= DIni) and (Data < DFim + 1) then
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

function BarraCusto(const Valor, Maximo: Double): string;
var
  Percentual: Integer;
begin
  Percentual := 0;
  if (Maximo > 0) and (Valor > 0) then
    Percentual := Round(Valor * 100 / Maximo);
  Result := '<td class="chart-cell"><div class="chart-track">' +
    '<div class="chart-fill" style="width:' + IntToStr(Percentual) +
    '%"></div></div><span class="chart-value">R$ ' +
    Html(FormatFloat('#,##0.00', Valor)) + '</span></td>';
end;

procedure GerarRelatorio;
var
  A, B, P, H, Media: string;
  G, KmVeiculo, ReceitaVeiculo, CustoKm, SaldoVeiculo: Double;
  TotalViagens, TotalKm, TotalReceitas, TotalDespesas, TotalManutencao,
    TotalCustos, Saldo: Double;
  MaxCusto: Double;
  Mes, Ini, Fim: TDateTime;
  AnoInicial, AnoFinal, AnoRelatorio, An, Me, Di: Word;
  Veiculos: TVeiculosResumo;
  Resumo: TVeiculoResumo;
  I, N: Integer;
begin
  if not SelecionarPeriodo(Ini, Fim) then Exit;
  if Ini > Fim then
  begin
    ShowMessage('Informe um per' + #237 + 'odo v' + #225 + 'lido.');
    Exit;
  end;
  A := FormatDateTime('dd/mm/yyyy', Ini);
  B := FormatDateTime('dd/mm/yyyy', Fim);
  DIni := Ini;
  DFim := Fim;
  TotalViagens := Soma(6, '', 'n');
  TotalKm := Soma(6, '', 'km');
  TotalReceitas := Soma(6, '', 'r');
  TotalDespesas := Soma(7, '', '');
  TotalManutencao := Soma(8, '', '');
  TotalCustos := TotalDespesas + TotalManutencao;
  Saldo := TotalReceitas - TotalCustos;
  SetLength(Veiculos, 0);
  MaxCusto := 0;
  T[0].First;
  while not T[0].Eof do
  begin
    P := T[0].FieldByName('Placa').AsString;
    Resumo.Placa := P;
    Resumo.Viagens := Soma(6, P, 'n');
    Resumo.Km := Soma(6, P, 'km');
    Resumo.Receita := Soma(6, P, 'r');
    Resumo.Despesas := Soma(7, P, '');
    Resumo.Manutencao := Soma(8, P, '');
    Resumo.CustoKm := 0;
    if Resumo.Km > 0 then
      Resumo.CustoKm := (Resumo.Despesas + Resumo.Manutencao) / Resumo.Km;
    Resumo.Saldo := Resumo.Receita - Resumo.Despesas - Resumo.Manutencao;
    if T[0].FieldByName('KmL').IsNull then Resumo.Media := 0
    else Resumo.Media := T[0].FieldByName('KmL').AsFloat;
    G := Resumo.Despesas + Resumo.Manutencao;
    if G > MaxCusto then MaxCusto := G;
    N := Length(Veiculos);
    SetLength(Veiculos, N + 1);
    Veiculos[N] := Resumo;
    T[0].Next;
  end;
  H := '<div class="report-wide"><h1>Relat&oacute;rio de utiliza&ccedil;&atilde;o e despesas da frota</h1>' +
    '<p class="small">Per&iacute;odo: ' + Html(A) + ' a ' + Html(B) + '</p>' +
    '<p class="small">Emitido em: ' + Html(DateTimeToStr(Now)) + '</p>' +
    '<table class="finance summary"><thead><tr><th>Viagens</th><th>Km registrados</th>' +
    '<th>Receitas (R$)</th><th>Custos (R$)</th><th>Saldo (R$)</th></tr></thead><tbody><tr>' +
    Format('<td class="num">%.0f</td><td class="num">%.0f</td>' +
      '<td class="num">%.2f</td><td class="num">%.2f</td><td class="num">%.2f</td>',
      [TotalViagens, TotalKm, TotalReceitas, TotalCustos, Saldo]) +
    '</tr></tbody></table>' +
    '<h2>Detalhamento por ve&iacute;culo</h2>' +
    '<table class="finance"><thead><tr><th>Placa</th>' +
    '<th class="num">Viagens</th><th class="num">Km</th>' +
    '<th class="num">M&eacute;dia km/l</th><th class="num">Receitas (R$)</th>' +
    '<th class="num">Despesas (R$)</th><th class="num">Manuten&ccedil;&atilde;o (R$)</th>' +
    '<th class="num">Custo/km (R$)</th><th class="num">Saldo (R$)</th>' +
    '<th>Gastos comparativos</th></tr></thead><tbody>';
  for I := 0 to High(Veiculos) do
  begin
    P := Veiculos[I].Placa;
    KmVeiculo := Veiculos[I].Km;
    ReceitaVeiculo := Veiculos[I].Receita;
    CustoKm := Veiculos[I].CustoKm;
    SaldoVeiculo := Veiculos[I].Saldo;
    G := Veiculos[I].Despesas + Veiculos[I].Manutencao;
    if Veiculos[I].Media <= 0 then Media := 'Sem m' + #233 + 'dia'
    else Media := FormatFloat('0.00', Veiculos[I].Media);
    H := H + Format('<tr><td>%s</td><td class="num">%.0f</td>' +
      '<td class="num">%.0f</td><td class="num">%s</td>' +
      '<td class="num">%.2f</td><td class="num">%.2f</td>' +
      '<td class="num">%.2f</td><td class="num">%.4f</td>' +
      '<td class="num">%.2f</td>',
      [Html(P), Veiculos[I].Viagens, KmVeiculo, Html(Media), ReceitaVeiculo,
       Veiculos[I].Despesas, Veiculos[I].Manutencao, CustoKm, SaldoVeiculo]) +
      BarraCusto(G, MaxCusto) + '</tr>';
  end;
  DecodeDate(Ini, AnoInicial, Me, Di);
  DecodeDate(Fim, AnoFinal, Me, Di);
  H := H + '</tbody></table><h2>Resultado anual</h2>' +
    '<table class="finance"><thead><tr><th>Ano</th><th class="num">Viagens</th>' +
    '<th class="num">Km</th><th class="num">Receitas (R$)</th>' +
    '<th class="num">Custos (R$)</th><th class="num">Saldo (R$)</th></tr></thead><tbody>';
  AnoRelatorio := AnoInicial;
  while AnoRelatorio <= AnoFinal do
  begin
    DIni := EncodeDate(AnoRelatorio, 1, 1);
    DFim := EncodeDate(AnoRelatorio, 12, 31);
    if DIni < Ini then DIni := Ini;
    if DFim > Fim then DFim := Fim;
    G := Soma(7, '', '') + Soma(8, '', '');
    H := H + Format('<tr><td>%d</td><td class="num">%.0f</td>' +
      '<td class="num">%.0f</td><td class="num">%.2f</td>' +
      '<td class="num">%.2f</td><td class="num">%.2f</td></tr>',
      [AnoRelatorio, Soma(6, '', 'n'), Soma(6, '', 'km'),
       Soma(6, '', 'r'), G, Soma(6, '', 'r') - G]);
    Inc(AnoRelatorio);
  end;
  H := H + '</tbody></table><h2>Resultado mensal</h2>' +
    '<table class="finance"><thead><tr><th>M&ecirc;s</th>' +
    '<th class="num">Viagens</th><th class="num">Km</th>' +
    '<th class="num">Receitas (R$)</th><th class="num">Custos (R$)</th>' +
    '<th class="num">Saldo (R$)</th></tr></thead><tbody>';
  DecodeDate(Ini, An, Me, Di);
  Mes := EncodeDate(An, Me, 1);
  while Mes <= Fim do
  begin
    DIni := Mes;
    if Ini > DIni then DIni := Ini;
    DFim := IncMonth(Mes, 1) - 1;
    if Fim < DFim then DFim := Fim;
    G := Soma(7, '', '') + Soma(8, '', '');
    H := H + Format('<tr><td>%s</td><td class="num">%.0f</td>' +
      '<td class="num">%.0f</td><td class="num">%.2f</td>' +
      '<td class="num">%.2f</td><td class="num">%.2f</td></tr>',
      [FormatDateTime('mm/yyyy', Mes), Soma(6, '', 'n'), Soma(6, '', 'km'),
       Soma(6, '', 'r'), G, Soma(6, '', 'r') - G]);
    Mes := IncMonth(Mes, 1);
  end;
  DIni := Ini;
  DFim := Fim;
  H := H + Format('</tbody><tfoot><tr><th>Total</th><th class="num">%.0f</th>' +
    '<th class="num">%.0f</th><th class="num">%.2f</th>' +
    '<th class="num">%.2f</th><th class="num">%.2f</th></tr></tfoot></table></div>',
    [Soma(6, '', 'n'), Soma(6, '', 'km'), TotalReceitas, TotalCustos, Saldo]);
  Imprimir('relatorio.html', H);
end;


end.
