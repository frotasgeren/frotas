unit uFrmPainel;
interface
uses Windows, SysUtils, Classes, Controls, Forms, Graphics, StdCtrls, ExtCtrls,
  ComCtrls, DB, ADODB, uDados;
type
  TPainelF = class(TForm)
  private
    Lista: TListView;
    Atualizacao: TLabel;
    Relogio: TTimer;
    ExibirManutencao: Boolean;
    procedure Atualizar(Sender: TObject);
    procedure CriarColunas;
  public
    procedure Abrir(Manutencao: Boolean);
  end;
procedure AbrirPainel(Manutencao: Boolean);
implementation
uses uUIUtils;

procedure TPainelF.CriarColunas;
begin
  Lista.Columns.Clear;
  if ExibirManutencao then
  begin
    with Lista.Columns.Add do begin Caption := 'Ve' + #237 + 'culo'; Width := 125; end;
    with Lista.Columns.Add do begin Caption := 'Modelo'; Width := 150; end;
    with Lista.Columns.Add do begin Caption := 'Item / servi' + #231 + 'o'; Width := 190; end;
    with Lista.Columns.Add do begin Caption := 'Situa' + #231 + #227 + 'o'; Width := 170; end;
    with Lista.Columns.Add do begin Caption := 'Refer' + #234 + 'ncia'; Width := 190; end;
  end
  else
  begin
    with Lista.Columns.Add do begin Caption := 'Placa'; Width := 110; end;
    with Lista.Columns.Add do begin Caption := 'Ve' + #237 + 'culo'; Width := 150; end;
    with Lista.Columns.Add do begin Caption := 'Situa' + #231 + #227 + 'o'; Width := 130; end;
    with Lista.Columns.Add do begin Caption := 'Km atual'; Width := 100; end;
    with Lista.Columns.Add do begin Caption := 'M' + #233 + 'dia km/l'; Width := 110; end;
    with Lista.Columns.Add do begin Caption := 'Trocas'; Width := 230; end;
  end;
end;

procedure TPainelF.Abrir(Manutencao: Boolean);
var
  Cabecalho, Rodape: TPanel;
  Titulo,   Texto: TLabel;
begin
  ExibirManutencao := Manutencao;
  Position := poScreenCenter;
  BorderStyle := bsSizeable;
  ClientWidth := 960;
  if Screen.Width < 1000 then ClientWidth := Screen.Width - 40;
  if ClientWidth < 760 then ClientWidth := 760;
  ClientHeight := 620;
  if Screen.Height < 700 then ClientHeight := Screen.Height - 80;
  if ClientHeight < 420 then ClientHeight := 420;
  Color := clBtnFace;
  Font.Name := 'Tahoma';
  Font.Size := 9;
  if ExibirManutencao then Caption := 'Painel de manuten' + #231 + #227 + 'o'
  else Caption := 'Disponibilidade da frota';

  Cabecalho := TPanel.Create(Self);
  Cabecalho.Parent := Self;
  Cabecalho.Align := alTop;
  Cabecalho.Height := 56;
  Cabecalho.BevelOuter := bvNone;
  Cabecalho.Color := clBtnFace;
  Titulo := TLabel.Create(Self);
  Titulo.Parent := Cabecalho;
  Titulo.Font.Name := 'Tahoma';
  Titulo.Font.Size := 13;
  Titulo.Font.Style := [fsBold];
  Titulo.Font.Color := clWindowText;
  Titulo.SetBounds(18, 6, 700, 22);
  if ExibirManutencao then Titulo.Caption := 'Painel de manuten' + #231 + #227 + 'o'
  else Titulo.Caption := 'Disponibilidade da frota';
  Texto := TLabel.Create(Self);
  Texto.Parent := Cabecalho;
  Texto.Font.Name := 'Tahoma';
  Texto.Font.Size := 8;
  Texto.Font.Color := clGray;
  if ExibirManutencao then
    Texto.Caption := 'Intervalos de troca, ordens em aberto e manuten' + #231 +
    #245 + 'es conclu' + #237 + 'das.'
  else
    Texto.Caption := 'Situa' + #231 + #227 + 'o dos ve' + #237 + 'culos e consumo m' +
      #233 + 'dio das ' + #250 + 'ltimas viagens.';
  Texto.SetBounds(20, 32, 820, 16);

  Rodape := TPanel.Create(Self);
  Rodape.Parent := Self;
  Rodape.Align := alBottom;
  Rodape.Height := 46;
  Rodape.BevelOuter := bvNone;
  Rodape.Color := clBtnFace;
  Atualizacao := TLabel.Create(Self);
  Atualizacao.Parent := Rodape;
  Atualizacao.SetBounds(16, 15, ClientWidth - 190, 18);
  Botao(Self, Rodape, 'Atualizar agora', ClientWidth - 166, 7, 150, 32, Atualizar);

  Lista := TListView.Create(Self);
  Lista.Parent := Self;
  Lista.Align := alClient;
  Lista.ViewStyle := vsReport;
  Lista.Font.Name := 'Tahoma';
  Lista.Font.Size := 9;
  Lista.ReadOnly := True;
  Lista.RowSelect := True;
  Lista.GridLines := True;
  Lista.HideSelection := False;
  CriarColunas;

  Relogio := TTimer.Create(Self);
  Relogio.Interval := 30000;
  Relogio.OnTimer := Atualizar;
  Atualizar(Self);
  Relogio.Enabled := True;
  ShowModal;
end;

procedure TPainelF.Atualizar(Sender: TObject);
var
  S, P, PneuStatus, Status, Modelo, KmL: string;
  Falta, Intervalo, Ultima, Km: Double;
  I: Integer;
  Item: TListItem;
  Historico: TADODataSet;
  function Troca(const Rotulo, IntervaloCampo, UltimaCampo: string): string;
  begin
    Intervalo := T[0].FieldByName(IntervaloCampo).AsFloat;
    Ultima := T[0].FieldByName(UltimaCampo).AsFloat;
    if Intervalo <= 0 then
      Result := 'Intervalo n' + #227 + 'o configurado'
    else
    begin
      Falta := Ultima + Intervalo - Km;
      if Falta <= 0 then
        Result := 'Troca necess' + #225 + 'ria'
      else
        Result := Format('Faltam %.0f km', [Falta]);
      Result := Rotulo + ': ' + Result;
    end;
  end;
begin
  T[0].Requery;
  T[6].Requery;
  T[8].Requery;
  Lista.Items.BeginUpdate;
  try
    Lista.Items.Clear;
    T[0].First;
    while not T[0].Eof do
    begin
      P := T[0].FieldByName('Placa').AsString;
      Modelo := T[0].FieldByName('Modelo').AsString;
      Km := T[0].FieldByName('KmAtual').AsFloat;
      if ExibirManutencao then
      begin
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de ' + #243 + 'leo');
        Item.SubItems.Add(Troca(#211 + 'leo', 'TrocaOleoKm', 'UltOleoKm'));
        Item.SubItems.Add(Format('Km atual: %.0f', [Km]));
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de pneus');
        Item.SubItems.Add(Troca('Pneus', 'TrocaPneuKm', 'UltPneuKm'));
        Item.SubItems.Add(Format('Km atual: %.0f', [Km]));
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de freios');
        Item.SubItems.Add(Troca('Freios', 'TrocaFreiosKm', 'UltFreiosKm'));
        Item.SubItems.Add(Format('Km atual: %.0f', [Km]));
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de filtros');
        Item.SubItems.Add(Troca('Filtros', 'TrocaFiltrosKm', 'UltFiltrosKm'));
        Item.SubItems.Add(Format('Km atual: %.0f', [Km]));
      end
      else
      begin
        Status := 'Disponivel';
        T[6].First;
        while not T[6].Eof do
        begin
          if not TextoIgual(T[6].FieldByName('Status').AsString, 'Cancelada') and
            TextoIgual(T[6].FieldByName('Veiculo').AsString, P) then
          begin
            if (not T[6].FieldByName('Inicio').IsNull) and
              (T[6].FieldByName('Inicio').AsDateTime <= Date) and
              (T[6].FieldByName('Saida').AsString <> '') and
              (T[6].FieldByName('Retorno').AsString = '') then
              Status := 'Em viagem'
            else if (not T[6].FieldByName('Inicio').IsNull) and
              (T[6].FieldByName('Inicio').AsDateTime <= Date) and
              (T[6].FieldByName('Termino').AsDateTime >= Date) then
            begin
              if (Status = 'Disponivel') and
                (T[6].FieldByName('Status').AsString = 'Reservada') then Status := 'Reservado';
              if (Status = 'Disponivel') and
                (T[6].FieldByName('Status').AsString = 'Pendente') then Status := 'Agendado';
            end;
          end;
          T[6].Next;
        end;
        T[8].First;
        while not T[8].Eof do
        begin
          if TextoIgual(T[8].FieldByName('Veiculo').AsString, P) and
            T[8].FieldByName('Liberacao').IsNull and
            (T[8].FieldByName('Entrada').IsNull or
             (T[8].FieldByName('Entrada').AsDateTime <= Date)) then
            Status := 'Em manutencao';
          T[8].Next;
        end;
        if T[0].FieldByName('KmL').IsNull or
          (T[0].FieldByName('KmL').AsFloat <= 0) then KmL := 'Sem m' + #233 + 'dia'
        else KmL := FormatFloat('0.00', T[0].FieldByName('KmL').AsFloat) + ' km/l';
        S := Troca(#211 + 'leo', 'TrocaOleoKm', 'UltOleoKm');
        if Pos('Troca necess' + #225 + 'ria', S) > 0 then S := #211 + 'leo'
        else if Pos('Intervalo n' + #227 + 'o configurado', S) > 0 then
          S := 'Configurar intervalo'
        else S := '';
        PneuStatus := Troca('Pneus', 'TrocaPneuKm', 'UltPneuKm');
        if Pos('Troca necess' + #225 + 'ria', PneuStatus) > 0 then
        begin
          if S <> '' then S := S + ', ';
          S := S + 'Pneus';
        end;
        if (S = '') and (Pos('Intervalo n' + #227 + 'o configurado', PneuStatus) > 0) then
          S := 'Configurar intervalo';
        if S = '' then S := 'Em dia';
        if Status = 'Disponivel' then Status := 'Dispon' + #237 + 'vel'
        else if Status = 'Em manutencao' then
          Status := 'Em manuten' + #231 + #227 + 'o';
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add(Status);
        Item.SubItems.Add(FormatFloat('0', Km));
        Item.SubItems.Add(KmL);
        Item.SubItems.Add(S);
      end;
      T[0].Next;
    end;
    if ExibirManutencao then
    begin
      T[8].First;
      while not T[8].Eof do
      begin
        if T[8].FieldByName('Liberacao').IsNull then
        begin
          Item := Lista.Items.Add;
          Item.Caption := T[8].FieldByName('Veiculo').AsString;
          Item.SubItems.Add('');
          Item.SubItems.Add(T[8].FieldByName('Servico').AsString);
          Item.SubItems.Add('Em manuten' + #231 + #227 + 'o');
          Item.SubItems.Add(T[8].FieldByName('Entrada').AsString +
            ' | ' + T[8].FieldByName('Oficina').AsString);
        end;
        T[8].Next;
      end;
      Historico := TADODataSet.Create(nil);
      try
        Historico.Connection := Con;
        Historico.CommandText :=
          'SELECT TOP 30 * FROM [Manutencoes] WHERE [Liberacao] IS NOT NULL ' +
          'ORDER BY [Liberacao] DESC, [ID] DESC';
        Historico.Open;
        while not Historico.Eof do
        begin
          Item := Lista.Items.Add;
          Item.Caption := Historico.FieldByName('Veiculo').AsString;
          Item.SubItems.Add('');
          Item.SubItems.Add(Historico.FieldByName('Servico').AsString);
          Item.SubItems.Add('Conclu' + #237 + 'da');
          Item.SubItems.Add(Historico.FieldByName('Entrada').AsString +
            ' | ' + Historico.FieldByName('Oficina').AsString);
          Historico.Next;
        end;
      finally
        Historico.Free;
      end;
    end;
  finally
    Lista.Items.EndUpdate;
  end;
  Atualizacao.Caption := 'Atualizado em ' + DateTimeToStr(Now) +
    '  |  ' + IntToStr(Lista.Items.Count) +
    ' item(ns)  |  Atualiza' + #231 + #227 + 'o autom' + #225 +
    'tica a cada 30 segundos';
end;

procedure AbrirPainel(Manutencao: Boolean);
var
  F: TPainelF;
begin
  F := TPainelF.CreateNew(nil);
  try
    F.Abrir(Manutencao);
  finally
    F.Free;
  end;
end;
end.
