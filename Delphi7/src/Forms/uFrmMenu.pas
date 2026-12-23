unit uFrmMenu;
interface
procedure Iniciar;
implementation
uses Windows, SysUtils, Classes, Controls, Forms, Dialogs, Graphics, StdCtrls, ExtCtrls,
  ComCtrls,
  uDados, uUIUtils, uFrmLogin, uFrmViagens, uFrmVeiculos, uFrmMotoristas,
  uFrmOficinas, uFrmPostos, uFrmServicos, uFrmCausas, uFrmUsuarios,
  uFrmPermissoes, uFrmAuditoria, uFrmDespesas, uFrmManutencoes, uFrmPainel,
  uFrmRelatorio, uFrmImportacoes, uFleetMetrics;
type
  TFrmMenu = class(TForm)
  private
    procedure AbrirCadastro(Sender: TObject);
    procedure Painel(Sender: TObject);
    procedure PainelManutencao(Sender: TObject);
    procedure Relatorio(Sender: TObject);
    procedure Copiar(Sender: TObject);
    procedure Prime(Sender: TObject);
    procedure Historico(Sender: TObject);
  end;

procedure TFrmMenu.AbrirCadastro(Sender: TObject);
var
  I: Integer;
begin
  I := TButton(Sender).Tag;
  case I of
    0: AbrirVeiculos;
    1: AbrirMotoristas;
    2: AbrirOficinas;
    3: AbrirPostos;
    4: AbrirServicos;
    5: AbrirCausas;
    6: AbrirViagens;
    7: AbrirDespesas;
    8: AbrirManutencoes;
    9: AbrirUsuarios;
    10: AbrirPermissoes;
    11: AbrirAuditoria;
  end;
end;

procedure TFrmMenu.Painel(Sender: TObject);
begin
  AbrirPainel(False);
end;

procedure TFrmMenu.PainelManutencao(Sender: TObject);
begin
  AbrirPainel(True);
end;

procedure TFrmMenu.Relatorio(Sender: TObject);
begin
  GerarRelatorio;
end;

procedure TFrmMenu.Copiar(Sender: TObject);
var
  Destino: string;
begin
  Destino := Pasta + 'backup\frotas_' + FormatDateTime('yyyymmdd_hhnn', Now) + '.mdb';
  Backup(Destino);
  ShowMessage('Backup salvo em ' + Destino);
end;

procedure TFrmMenu.Prime(Sender: TObject);
begin
  ImportarPrime;
end;

procedure TFrmMenu.Historico(Sender: TObject);
begin
  ImportarHistorico;
end;

procedure Iniciar;
var
  Login, Senha, Destino: string;
  F: TFrmMenu;
  Header: TPanel;
  Pages: TPageControl;
  Pagina: array[0..2] of TTabSheet;
  Conteudo: array[0..2] of TPanel;
  Titulo, Subtitulo: TLabel;
  B: TButton;
  I: Integer;
  procedure CriarBotao(P: TWinControl; const Texto: string; Tag, X, Y,
    W, H: Integer; Evento: TNotifyEvent);
  begin
    B := Botao(F, P, Texto, X, Y, W, H, Evento);
    B.Tag := Tag;
    B.Font.Name := 'Tahoma';
    B.Font.Size := 9;
  end;
  procedure CriarSecao(P: TWinControl; const Texto: string; Y: Integer);
  begin
    Titulo := TLabel.Create(F);
    Titulo.Parent := P;
    Titulo.Caption := Texto;
    Titulo.Font.Name := 'Tahoma';
    Titulo.Font.Size := 11;
    Titulo.Font.Style := [fsBold];
    Titulo.Font.Color := clNavy;
    Titulo.SetBounds(24, Y, 760, 24);
  end;
begin
  Carregar;
  Login := '';
  Senha := '';
  if not Entrar(Login, Senha) then Exit;
  if not T[9].Locate('Login', Login, []) then
  begin
    ShowMessage('Acesso negado.');
    Exit;
  end;
  if (T[9].FieldByName('Hash').AsString <> Hash(Senha)) or
    (T[9].FieldByName('Bloqueado').AsString = 'S') then
  begin
    ShowMessage('Acesso negado.');
    Exit;
  end;
  Usuario := Login;
  Nivel := T[9].FieldByName('Nivel').AsString;
  Registrar('Login');
  try
    AtualizarMediaKmLFrota;
  except
    on E: Exception do
      ShowMessage('N' + #227 + 'o foi poss' + #237 + 'vel recalcular o consumo m' +
        #233 + 'dio da frota: ' +
        E.Message);
  end;
  Destino := Pasta + 'backup\auto_' + FormatDateTime('yyyymmdd', Date) + '.mdb';
  if not FileExists(Destino) then Backup(Destino);
  F := TFrmMenu.CreateNew(nil);
  try
    F.Caption := 'Controle de Frotas - ' + Usuario;
    F.Position := poScreenCenter;
    F.ClientWidth := 900;
    F.ClientHeight := 620;
    F.Font.Name := 'Tahoma';
    F.Color := clBtnFace;

    Header := TPanel.Create(F);
    Header.Parent := F;
    Header.Align := alTop;
    Header.Height := 82;
    Header.BevelOuter := bvNone;
    Header.Color := clNavy;
    Titulo := TLabel.Create(F);
    Titulo.Parent := Header;
    Titulo.Caption := 'IF BAIANO  |  CONTROLE DE FROTAS';
    Titulo.Font.Name := 'Tahoma';
    Titulo.Font.Size := 18;
    Titulo.Font.Style := [fsBold];
    Titulo.Font.Color := clWhite;
    Titulo.SetBounds(24, 13, 700, 30);
    Subtitulo := TLabel.Create(F);
    Subtitulo.Parent := Header;
    Subtitulo.Caption := 'Campus Santa In' + #234 + 's  -  Usu' + #225 +
      'rio: ' + Usuario;
    Subtitulo.Font.Name := 'Tahoma';
    Subtitulo.Font.Size := 10;
    Subtitulo.Font.Color := clWhite;
    Subtitulo.SetBounds(26, 49, 700, 20);

    Pages := TPageControl.Create(F);
    Pages.Parent := F;
    Pages.Align := alClient;
    for I := 0 to 2 do
    begin
      Pagina[I] := TTabSheet.Create(F);
      Pagina[I].PageControl := Pages;
      Conteudo[I] := TPanel.Create(F);
      Conteudo[I].Parent := Pagina[I];
      Conteudo[I].Align := alClient;
      Conteudo[I].BevelOuter := bvNone;
      Conteudo[I].Color := clWhite;
    end;
    Pages.ActivePage := Pagina[0];

    Pagina[0].Caption := 'Cadastros';
    CriarSecao(Conteudo[0], 'Frota e pessoas', 20);
    CriarBotao(Conteudo[0], 'Ve' + #237 + 'culos', 0, 24, 58, 205, 48, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Motoristas', 1, 245, 58, 205, 48, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Oficinas', 2, 466, 58, 205, 48, F.AbrirCadastro);
    CriarSecao(Conteudo[0], 'Apoio operacional', 128);
    CriarBotao(Conteudo[0], 'Postos de abastecimento', 3, 24, 166, 205, 48, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Servi' + #231 + 'os de manuten' + #231 + #227 + 'o',
      4, 245, 166, 205, 48, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Causas de defeito', 5, 466, 166, 205, 48, F.AbrirCadastro);
    if Nivel = 'Administrador' then
    begin
      CriarSecao(Conteudo[0], 'Administra' + #231 + #227 + 'o', 236);
      CriarBotao(Conteudo[0], 'Usuarios', 9, 24, 274, 205, 48, F.AbrirCadastro);
      CriarBotao(Conteudo[0], 'Permiss' + #245 + 'es de acesso', 10, 245, 274, 205, 48, F.AbrirCadastro);
    end;

    Pagina[1].Caption := 'Consultas';
    CriarSecao(Conteudo[1], 'Consultar registros', 20);
    CriarBotao(Conteudo[1], 'Viagens', 6, 24, 58, 205, 48, F.AbrirCadastro);
    CriarBotao(Conteudo[1], 'Despesas', 7, 245, 58, 205, 48, F.AbrirCadastro);
    CriarBotao(Conteudo[1], 'Manuten' + #231 + #245 + 'es', 8, 466, 58, 205, 48, F.AbrirCadastro);
    if Nivel = 'Administrador' then
      CriarBotao(Conteudo[1], 'Auditoria', 11, 24, 116, 205, 48, F.AbrirCadastro);

    Pagina[2].Caption := 'Visualiza' + #231 + #227 + 'o';
    CriarSecao(Conteudo[2], 'Acompanhar a operacao', 20);
    CriarBotao(Conteudo[2], 'Disponibilidade da frota', -1, 24, 58, 250, 58, F.Painel);
    if Nivel <> 'Vigilante' then
    begin
      CriarBotao(Conteudo[2], 'Painel de manuten' + #231 + #227 + 'o', -1,
        292, 58, 250, 58, F.PainelManutencao);
      CriarSecao(Conteudo[2], 'Relat' + #243 + 'rios', 150);
      CriarBotao(Conteudo[2], 'Despesas, viagens e gr' + #225 + 'ficos', -1,
        24, 186, 250, 58, F.Relatorio);
    end;
    if Nivel = 'Administrador' then
    begin
      CriarSecao(Conteudo[2], 'Ferramentas administrativas', 278);
      CriarBotao(Conteudo[2], 'Backup', -1, 24, 314, 205, 48, F.Copiar);
      CriarBotao(Conteudo[2], 'Importar manutencoes', -1, 245, 314, 205, 48, F.Historico);
      CriarBotao(Conteudo[2], 'Importar PRIME', -1, 466, 314, 205, 48, F.Prime);
    end;
    F.ShowModal;
  finally
    F.Free;
  end;
end;
end.
