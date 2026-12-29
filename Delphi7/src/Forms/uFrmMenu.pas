unit uFrmMenu;
interface
procedure Iniciar;
implementation
uses Windows, SysUtils, Classes, Controls, Forms, Dialogs, Graphics, StdCtrls, ExtCtrls,
  ComCtrls, DB,
  uDados, uUtilitariosUI, uFrmLogin, uFrmViagens, uFrmVeiculos, uFrmMotoristas,
  uFrmOficinas, uFrmPostos, uFrmServicos, uFrmCausas, uFrmUsuarios,
  uFrmPermissoes, uFrmAuditoria, uFrmDespesas, uFrmManutencoes, uFrmPainel,
  uFrmRelatorio, uFrmImportacoes, uMetricasFrota;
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
  SenhaInicialAlterada: Boolean;
  F: TFrmMenu;
  Header, Rodape: TPanel;
  Pages: TPageControl;
  Pagina: array[0..2] of TTabSheet;
  Conteudo: array[0..2] of TPanel;
  Titulo, Subtitulo: TLabel;
  TextoRodape: TLabel;
  LogoInstituto, LogoTransportes: TImage;
  B: TButton;
  I: Integer;
  procedure CriarBotao(P: TWinControl; const Texto: string; Tag, X, Y,
    W, H: Integer; Evento: TNotifyEvent);
  begin
    B := Botao(F, P, Texto, X, Y, W, H, Evento);
    B.Tag := Tag;
    B.Font.Name := 'Tahoma';
    B.Font.Size := 9;
    B.Font.Style := [fsBold];
    B.Font.Color := CorInstitucional;
    B.Cursor := crHandPoint;
  end;
  procedure CriarSecao(P: TWinControl; const Texto: string; Y: Integer);
  var
    Cartao: TPanel;
    Altura: Integer;
  begin
    Altura := 68;
    if (P = Conteudo[1]) and (Y = 16) then Altura := 112;
    Cartao := TPanel.Create(F);
    Cartao.Parent := P;
    Cartao.BevelOuter := bvNone;
    Cartao.Color := clWhite;
    Cartao.SetBounds(12, Y - 4, P.ClientWidth - 24, Altura);
    Cartao.Anchors := [akLeft, akTop, akRight];
    Cartao.SendToBack;
    Titulo := TLabel.Create(F);
    Titulo.Parent := P;
    Titulo.Caption := Texto;
    Titulo.Font.Name := 'Tahoma';
    Titulo.Font.Size := 10;
    Titulo.Font.Style := [fsBold];
    Titulo.Font.Color := CorInstitucional;
    Titulo.SetBounds(26, Y + 2, 760, 22);
  end;
begin
  SenhaInicialAlterada := False;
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
  if T[9].FieldByName('Hash').AsString = Hash('admin') then
  begin
    if not AlterarSenhaPadrao(Login) then Exit;
    SenhaInicialAlterada := True;
    if not T[9].Locate('Login', Login, [loCaseInsensitive]) then
    begin
      ShowMessage('A conta nao foi encontrada apos a troca da senha.');
      Exit;
    end;
  end;
  Usuario := Login;
  Nivel := T[9].FieldByName('Nivel').AsString;
  if SenhaInicialAlterada then Registrar('Login e senha inicial alterada')
  else Registrar('Login');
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
    F.ClientWidth := 860;
    if Screen.Width < 900 then F.ClientWidth := Screen.Width - 40;
    if F.ClientWidth < 600 then F.ClientWidth := 600;
    F.ClientHeight := 450;
    if Screen.Height < 500 then F.ClientHeight := Screen.Height - 30;
    if F.ClientHeight < 420 then F.ClientHeight := 420;
    F.Font.Name := 'Tahoma';
    F.Font.Size := 9;
    F.Color := CorFundo;

    Header := TPanel.Create(F);
    Header.Parent := F;
    Header.Align := alTop;
    Header.Height := 58;
    Header.BevelOuter := bvNone;
    Header.Color := CorInstitucional;
    Titulo := TLabel.Create(F);
    Titulo.Parent := Header;
    Titulo.Caption := 'Controle de Frotas - IF Baiano';
    Titulo.Font.Name := 'Tahoma';
    Titulo.Font.Size := 14;
    Titulo.Font.Style := [fsBold];
    Titulo.Font.Color := clWhite;
    Titulo.SetBounds(18, 7, 700, 22);
    Subtitulo := TLabel.Create(F);
    Subtitulo.Parent := Header;
    Subtitulo.Caption := 'Campus Santa In' + #234 + 's  -  Usu' + #225 +
      'rio: ' + Usuario;
    Subtitulo.Font.Name := 'Tahoma';
    Subtitulo.Font.Size := 8;
    Subtitulo.Font.Color := RGB(232, 235, 239);
    Subtitulo.SetBounds(20, 33, 700, 16);

    Rodape := TPanel.Create(F);
    Rodape.Parent := F;
    Rodape.Align := alBottom;
    Rodape.Height := 70;
    Rodape.BevelOuter := bvNone;
    Rodape.Color := clWhite;
    TextoRodape := TLabel.Create(F);
    TextoRodape.Parent := Rodape;
    TextoRodape.Caption := 'Setor de Transportes';
    TextoRodape.Font.Size := 8;
    TextoRodape.Font.Color := clGray;
    TextoRodape.Alignment := taRightJustify;
    TextoRodape.SetBounds(F.ClientWidth - 256, 27, 120, 18);
    TextoRodape.Anchors := [akTop, akRight];
    LogoTransportes := TImage.Create(F);
    LogoTransportes.Parent := Rodape;
    LogoTransportes.SetBounds(F.ClientWidth - 130, 13, 44, 44);
    LogoTransportes.Anchors := [akTop, akRight];
    LogoTransportes.Proportional := True;
    LogoTransportes.Stretch := True;
    LogoTransportes.Center := True;
    LogoTransportes.Picture.LoadFromFile(
      ExtractFilePath(ParamStr(0)) + 'imagens\logo-setor-transportes-menu.bmp');
    LogoInstituto := TImage.Create(F);
    LogoInstituto.Parent := Rodape;
    LogoInstituto.SetBounds(F.ClientWidth - 68, 4, 48, 58);
    LogoInstituto.Anchors := [akTop, akRight];
    LogoInstituto.Proportional := True;
    LogoInstituto.Stretch := True;
    LogoInstituto.Center := True;
    LogoInstituto.Picture.LoadFromFile(
      ExtractFilePath(ParamStr(0)) + 'imagens\logo-ifbaiano-menu.bmp');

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
      Conteudo[I].Color := CorFundo;
    end;
    Pages.ActivePage := Pagina[0];

    Pagina[0].Caption := 'Cadastros';
    CriarSecao(Conteudo[0], 'Frota e pessoas', 16);
    CriarBotao(Conteudo[0], 'Ve' + #237 + 'culos', 0, 20, 44, 176, 32, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Motoristas', 1, 208, 44, 176, 32, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Oficinas', 2, 396, 44, 176, 32, F.AbrirCadastro);
    CriarSecao(Conteudo[0], 'Apoio operacional', 94);
    CriarBotao(Conteudo[0], 'Postos de abastecimento', 3, 20, 122, 176, 32, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Servi' + #231 + 'os de manuten' + #231 + #227 + 'o',
      4, 208, 122, 176, 32, F.AbrirCadastro);
    CriarBotao(Conteudo[0], 'Causas de defeito', 5, 396, 122, 176, 32, F.AbrirCadastro);
    if Nivel = 'Administrador' then
    begin
      CriarSecao(Conteudo[0], 'Administra' + #231 + #227 + 'o', 172);
      CriarBotao(Conteudo[0], 'Usu' + #225 + 'rios', 9, 20, 200, 176, 32, F.AbrirCadastro);
      CriarBotao(Conteudo[0], 'Permiss' + #245 + 'es de acesso', 10, 208, 200, 176, 32, F.AbrirCadastro);
    end;

    Pagina[1].Caption := 'Consultas';
    CriarSecao(Conteudo[1], 'Consultar registros', 16);
    CriarBotao(Conteudo[1], 'Viagens', 6, 20, 44, 176, 32, F.AbrirCadastro);
    CriarBotao(Conteudo[1], 'Despesas', 7, 208, 44, 176, 32, F.AbrirCadastro);
    CriarBotao(Conteudo[1], 'Manuten' + #231 + #245 + 'es', 8, 396, 44, 176, 32, F.AbrirCadastro);
    if Nivel = 'Administrador' then
      CriarBotao(Conteudo[1], 'Auditoria', 11, 20, 84, 176, 32, F.AbrirCadastro);

    Pagina[2].Caption := 'Visualiza' + #231 + #227 + 'o';
    CriarSecao(Conteudo[2], 'Acompanhar a opera' + #231 + #227 + 'o', 16);
    CriarBotao(Conteudo[2], 'Disponibilidade da frota', -1, 20, 44, 220, 32, F.Painel);
    if Nivel <> 'Vigilante' then
    begin
      CriarBotao(Conteudo[2], 'Painel de manuten' + #231 + #227 + 'o', -1,
        260, 44, 220, 32, F.PainelManutencao);
      CriarSecao(Conteudo[2], 'Relat' + #243 + 'rios', 98);
      CriarBotao(Conteudo[2], 'Despesas, viagens e gr' + #225 + 'ficos', -1,
        20, 126, 220, 32, F.Relatorio);
    end;
    if Nivel = 'Administrador' then
    begin
      CriarSecao(Conteudo[2], 'Ferramentas administrativas', 184);
      CriarBotao(Conteudo[2], 'Backup', -1, 20, 212, 176, 32, F.Copiar);
      CriarBotao(Conteudo[2], 'Importar manuten' + #231 + #245 + 'es', -1,
        208, 212, 176, 32, F.Historico);
      CriarBotao(Conteudo[2], 'Importar PRIME', -1, 396, 212, 176, 32, F.Prime);
    end;
    F.ShowModal;
  finally
    F.Free;
  end;
end;
end.
