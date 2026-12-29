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
    ResumoPainel: TPanel;
    Cartoes: array[0..3] of TPanel;
    TitulosResumo, ValoresResumo: array[0..3] of TLabel;
    ExibirManutencao: Boolean;
    procedure Atualizar(Sender: TObject);
    procedure CriarColunas;
    procedure AjustarLayout(Sender: TObject);
  public
    procedure Abrir(Manutencao: Boolean);
  end;
procedure AbrirPainel(Manutencao: Boolean);
implementation
uses uUtilitariosUI;

procedure TPainelF.CriarColunas;
begin
  Lista.Columns.Clear;
  if ExibirManutencao then
  begin
    with Lista.Columns.Add do Caption := 'Ve' + #237 + 'culo';
    with Lista.Columns.Add do Caption := 'Modelo';
    with Lista.Columns.Add do Caption := 'Item / servi' + #231 + 'o';
    with Lista.Columns.Add do Caption := 'Situa' + #231 + #227 + 'o';
    with Lista.Columns.Add do Caption := 'Refer' + #234 + 'ncia';
  end
  else
  begin
    with Lista.Columns.Add do Caption := 'Placa';
    with Lista.Columns.Add do Caption := 'Ve' + #237 + 'culo';
    with Lista.Columns.Add do Caption := 'Situa' + #231 + #227 + 'o';
    with Lista.Columns.Add do Caption := 'Km atual';
    with Lista.Columns.Add do Caption := 'M' + #233 + 'dia km/l';
    with Lista.Columns.Add do Caption := 'Trocas';
  end;
end;

procedure TPainelF.AjustarLayout(Sender: TObject);
var
  I, Margem, Espaco, LarguraCartao, AreaLista: Integer;
begin
  Margem := 14;
  Espaco := 10;
  LarguraCartao := (ResumoPainel.ClientWidth - (Margem * 2) -
    (Espaco * 3)) div 4;
  if LarguraCartao < 80 then LarguraCartao := 80;
  for I := 0 to 3 do
    Cartoes[I].SetBounds(Margem + I * (LarguraCartao + Espaco),
      8, LarguraCartao, 60);
  AreaLista := Lista.ClientWidth - 8;
  if AreaLista < 620 then AreaLista := 620;
  if ExibirManutencao then
  begin
    Lista.Columns[0].Width := AreaLista * 14 div 100;
    Lista.Columns[1].Width := AreaLista * 17 div 100;
    Lista.Columns[2].Width := AreaLista * 25 div 100;
    Lista.Columns[3].Width := AreaLista * 21 div 100;
    Lista.Columns[4].Width := AreaLista -
      Lista.Columns[0].Width - Lista.Columns[1].Width -
      Lista.Columns[2].Width - Lista.Columns[3].Width;
  end
  else
  begin
    Lista.Columns[0].Width := AreaLista * 12 div 100;
    Lista.Columns[1].Width := AreaLista * 17 div 100;
    Lista.Columns[2].Width := AreaLista * 17 div 100;
    Lista.Columns[3].Width := AreaLista * 12 div 100;
    Lista.Columns[4].Width := AreaLista * 14 div 100;
    Lista.Columns[5].Width := AreaLista -
      Lista.Columns[0].Width - Lista.Columns[1].Width -
      Lista.Columns[2].Width - Lista.Columns[3].Width -
      Lista.Columns[4].Width;
  end;
  if Atualizacao <> nil then
    Atualizacao.Width := ClientWidth - 200;
end;

procedure TPainelF.Abrir(Manutencao: Boolean);
var
  Cabecalho, Rodape, Cartao: TPanel;
  Titulo, Texto: TLabel;
  I: Integer;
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
  Color := CorFundo;
  Font.Name := 'Tahoma';
  Font.Size := 9;
  if ExibirManutencao then Caption := 'Painel de manuten' + #231 + #227 + 'o'
  else Caption := 'Disponibilidade da frota';

  Cabecalho := TPanel.Create(Self);
  Cabecalho.Parent := Self;
  Cabecalho.Align := alTop;
  Cabecalho.Height := 56;
  Cabecalho.BevelOuter := bvNone;
  Cabecalho.Color := CorInstitucional;
  Titulo := TLabel.Create(Self);
  Titulo.Parent := Cabecalho;
  Titulo.Font.Name := 'Tahoma';
  Titulo.Font.Size := 13;
  Titulo.Font.Style := [fsBold];
  Titulo.Font.Color := clWhite;
  Titulo.SetBounds(18, 6, 700, 22);
  if ExibirManutencao then Titulo.Caption := 'Painel de manuten' + #231 + #227 + 'o'
  else Titulo.Caption := 'Disponibilidade da frota';
  Texto := TLabel.Create(Self);
  Texto.Parent := Cabecalho;
  Texto.Font.Name := 'Tahoma';
  Texto.Font.Size := 8;
  Texto.Font.Color := RGB(232, 235, 239);
  if ExibirManutencao then
    Texto.Caption := 'Intervalos de troca, ordens em aberto e manuten' + #231 +
    #245 + 'es conclu' + #237 + 'das.'
  else
    Texto.Caption := 'Situa' + #231 + #227 + 'o dos ve' + #237 + 'culos e consumo m' +
      #233 + 'dio das ' + #250 + 'ltimas viagens.';
  Texto.SetBounds(20, 32, 820, 16);

  ResumoPainel := TPanel.Create(Self);
  ResumoPainel.Parent := Self;
  ResumoPainel.Align := alTop;
  ResumoPainel.Height := 76;
  ResumoPainel.BevelOuter := bvNone;
  ResumoPainel.Color := CorFundo;
  for I := 0 to 3 do
  begin
    Cartao := TPanel.Create(Self);
    Cartao.Parent := ResumoPainel;
    Cartao.BevelOuter := bvNone;
    Cartao.Color := clWhite;
    Cartoes[I] := Cartao;
    TitulosResumo[I] := TLabel.Create(Self);
    TitulosResumo[I].Parent := Cartao;
    TitulosResumo[I].Font.Name := 'Tahoma';
    TitulosResumo[I].Font.Size := 8;
    TitulosResumo[I].Font.Color := clGray;
    TitulosResumo[I].SetBounds(10, 7, 180, 16);
    ValoresResumo[I] := TLabel.Create(Self);
    ValoresResumo[I].Parent := Cartao;
    ValoresResumo[I].Font.Name := 'Tahoma';
    ValoresResumo[I].Font.Size := 14;
    ValoresResumo[I].Font.Style := [fsBold];
    ValoresResumo[I].Font.Color := CorInstitucional;
    ValoresResumo[I].SetBounds(10, 27, 180, 24);
  end;
  if ExibirManutencao then
  begin
    TitulosResumo[0].Caption := 'Ve' + #237 + 'culos';
    TitulosResumo[1].Caption := 'Ordens em aberto';
    TitulosResumo[2].Caption := 'Trocas vencidas';
    TitulosResumo[3].Caption := 'Intervalos configurados';
  end
  else
  begin
    TitulosResumo[0].Caption := 'Frota total';
    TitulosResumo[1].Caption := 'Dispon' + #237 + 'veis';
    TitulosResumo[2].Caption := 'Em viagem';
    TitulosResumo[3].Caption := 'Em manuten' + #231 + #227 + 'o';
  end;

  Rodape := TPanel.Create(Self);
  Rodape.Parent := Self;
  Rodape.Align := alBottom;
  Rodape.Height := 46;
  Rodape.BevelOuter := bvNone;
  Rodape.Color := clWhite;
  Atualizacao := TLabel.Create(Self);
  Atualizacao.Parent := Rodape;
  Atualizacao.SetBounds(16, 15, ClientWidth - 190, 18);
  Atualizacao.Anchors := [akLeft, akTop, akRight];
  with Botao(Self, Rodape, 'Atualizar agora', ClientWidth - 166,
    7, 150, 32, Atualizar) do Anchors := [akTop, akRight];

  Lista := TListView.Create(Self);
  Lista.Parent := Self;
  Lista.Align := alClient;
  Lista.ViewStyle := vsReport;
  Lista.Font.Name := 'Tahoma';
  Lista.Font.Size := 9;
  Lista.Color := clWhite;
  Lista.ReadOnly := True;
  Lista.RowSelect := True;
  Lista.GridLines := False;
  Lista.HideSelection := False;
  CriarColunas;
  OnResize := AjustarLayout;
  AjustarLayout(Self);

  Relogio := TTimer.Create(Self);
  Relogio.Interval := 30000;
  Relogio.OnTimer := Atualizar;
  Atualizar(Self);
  Relogio.Enabled := True;
  ShowModal;
end;

procedure TPainelF.Atualizar(Sender: TObject);
var
  S, P, PneuStatus, Status, Modelo, KmL, KmAtualTexto: string;
  FreiosStatus, FiltrosStatus: string;
  Falta, Intervalo, Ultima, Km: Double;
  TotalVeiculos, Disponiveis, EmViagem, EmManutencao,
    OrdensAbertas, TrocasVencidas, ItensMonitorados: Integer;
  KmIncompleto: Boolean;
  Item: TListItem;
  Historico: TADODataSet;
  function Troca(const Rotulo, IntervaloCampo, UltimaCampo: string): string;
  begin
    Intervalo := T[0].FieldByName(IntervaloCampo).AsFloat;
    Ultima := T[0].FieldByName(UltimaCampo).AsFloat;
    if Intervalo <= 0 then
      Result := 'Intervalo n' + #227 + 'o configurado'
    else if T[0].FieldByName('KmAtual').IsNull then
      Result := 'Od' + #244 + 'metro n' + #227 + 'o informado'
    else if T[0].FieldByName(UltimaCampo).IsNull then
      Result := 'Km da ' + #250 + 'ltima troca n' + #227 + 'o informado'
    else
    begin
      Falta := Ultima + Intervalo - Km;
      if Falta <= 0 then
      begin
        Inc(TrocasVencidas);
        Result := 'Troca necess' + #225 + 'ria'
      end
      else
        Result := Format('Faltam %.0f km', [Falta]);
      Result := Rotulo + ': ' + Result;
    end;
  end;
begin
  TotalVeiculos := 0;
  Disponiveis := 0;
  EmViagem := 0;
  EmManutencao := 0;
  OrdensAbertas := 0;
  TrocasVencidas := 0;
  ItensMonitorados := 0;
  T[0].Requery;
  T[6].Requery;
  T[8].Requery;
  Lista.Items.BeginUpdate;
  try
    Lista.Items.Clear;
    T[0].First;
    while not T[0].Eof do
    begin
      Inc(TotalVeiculos);
      P := T[0].FieldByName('Placa').AsString;
      Modelo := T[0].FieldByName('Modelo').AsString;
      Km := T[0].FieldByName('KmAtual').AsFloat;
      if T[0].FieldByName('KmAtual').IsNull then
        KmAtualTexto := 'N' + #227 + 'o informado'
      else
        KmAtualTexto := FormatFloat('0', Km);
      if ExibirManutencao then
      begin
        if T[0].FieldByName('TrocaOleoKm').AsFloat > 0 then
          Inc(ItensMonitorados);
        if T[0].FieldByName('TrocaPneuKm').AsFloat > 0 then
          Inc(ItensMonitorados);
        if T[0].FieldByName('TrocaFreiosKm').AsFloat > 0 then
          Inc(ItensMonitorados);
        if T[0].FieldByName('TrocaFiltrosKm').AsFloat > 0 then
          Inc(ItensMonitorados);
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de ' + #243 + 'leo');
        Item.SubItems.Add(Troca(#211 + 'leo', 'TrocaOleoKm', 'UltOleoKm'));
        Item.SubItems.Add('Km atual: ' + KmAtualTexto);
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de pneus');
        Item.SubItems.Add(Troca('Pneus', 'TrocaPneuKm', 'UltPneuKm'));
        Item.SubItems.Add('Km atual: ' + KmAtualTexto);
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de freios');
        Item.SubItems.Add(Troca('Freios', 'TrocaFreiosKm', 'UltFreiosKm'));
        Item.SubItems.Add('Km atual: ' + KmAtualTexto);
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add('Troca de filtros');
        Item.SubItems.Add(Troca('Filtros', 'TrocaFiltrosKm', 'UltFiltrosKm'));
        Item.SubItems.Add('Km atual: ' + KmAtualTexto);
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
        KmIncompleto := Pos('n' + #227 + 'o informado',
          AnsiLowerCase(S)) > 0;
        if Pos('Troca necess' + #225 + 'ria', S) > 0 then S := #211 + 'leo'
        else if Pos('Intervalo n' + #227 + 'o configurado', S) > 0 then
          S := 'Configurar intervalo'
        else S := '';
        PneuStatus := Troca('Pneus', 'TrocaPneuKm', 'UltPneuKm');
        if Pos('n' + #227 + 'o informado',
          AnsiLowerCase(PneuStatus)) > 0 then
          KmIncompleto := True;
        if Pos('Troca necess' + #225 + 'ria', PneuStatus) > 0 then
        begin
          if S <> '' then S := S + ', ';
          S := S + 'Pneus';
        end;
        if (S = '') and (Pos('Intervalo n' + #227 + 'o configurado', PneuStatus) > 0) then
          S := 'Configurar intervalo';
        if S = '' then S := 'Em dia';
        FreiosStatus := Troca('Freios', 'TrocaFreiosKm', 'UltFreiosKm');
        FiltrosStatus := Troca('Filtros', 'TrocaFiltrosKm', 'UltFiltrosKm');
        if (Pos('n' + #227 + 'o informado',
          AnsiLowerCase(FreiosStatus)) > 0) or
          (Pos('n' + #227 + 'o informado',
          AnsiLowerCase(FiltrosStatus)) > 0) then
          KmIncompleto := True;
        if Pos('Troca necess' + #225 + 'ria', FreiosStatus) > 0 then
        begin
          if (S <> '') and (S <> 'Em dia') then S := S + ', ';
          if S = 'Em dia' then S := '';
          S := S + 'Freios';
        end;
        if Pos('Troca necess' + #225 + 'ria', FiltrosStatus) > 0 then
        begin
          if (S <> '') and (S <> 'Em dia') then S := S + ', ';
          if S = 'Em dia' then S := '';
          S := S + 'Filtros';
        end;
        if KmIncompleto then
        begin
          if (S = '') or (S = 'Em dia') then S := 'Conferir dados de km'
          else S := S + ', conferir dados de km';
        end;
        if TextoIgual(Status, 'Disponivel') then Inc(Disponiveis)
        else if TextoIgual(Status, 'Em viagem') then Inc(EmViagem)
        else if TextoIgual(Status, 'Em manutencao') then Inc(EmManutencao);
        if Status = 'Disponivel' then Status := 'Dispon' + #237 + 'vel'
        else if Status = 'Em manutencao' then
          Status := 'Em manuten' + #231 + #227 + 'o';
        Item := Lista.Items.Add;
        Item.Caption := P;
        Item.SubItems.Add(Modelo);
        Item.SubItems.Add(Status);
        Item.SubItems.Add(KmAtualTexto);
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
          Inc(OrdensAbertas);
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
  if ExibirManutencao then
  begin
    ValoresResumo[0].Caption := IntToStr(TotalVeiculos);
    ValoresResumo[1].Caption := IntToStr(OrdensAbertas);
    ValoresResumo[2].Caption := IntToStr(TrocasVencidas);
    ValoresResumo[3].Caption := IntToStr(ItensMonitorados);
  end
  else
  begin
    ValoresResumo[0].Caption := IntToStr(TotalVeiculos);
    ValoresResumo[1].Caption := IntToStr(Disponiveis);
    ValoresResumo[2].Caption := IntToStr(EmViagem);
    ValoresResumo[3].Caption := IntToStr(EmManutencao);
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
