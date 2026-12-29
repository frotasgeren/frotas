unit uMain;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls,
  DB, DBGrids, SQLDB, uDatabase, uModules;

type
  TMainForm = class(TForm)
  private
    FDatabase: TDatabase;
    FLogin: string;
    FRole: string;
    FPages: TPageControl;
    FHome: TTabSheet;
    FSummary: array[0..3] of TLabel;
    FVehicleGrid: TDBGrid;
    FVehicleQuery: TSQLQuery;
    FVehicleSource: TDataSource;
    procedure OpenModuleClick(Sender: TObject);
    procedure OpenReferenceClick(Sender: TObject);
    procedure RefreshDashboard(Sender: TObject);
    procedure OpenUsers(Sender: TObject);
    procedure ShowDashboard;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Initialize(ADatabase: TDatabase; const ALogin, ARole: string);
  end;

procedure RunFrotas;

implementation

uses
  Dialogs, Graphics, StrUtils, uModuleForm, uLegacyImport, uUserManager;

function RoleLabel(const ARole: string): string; forward;

type
  TLoginDialog = class
  private
    FForm: TForm;
    FLogin: TEdit;
    FPassword: TEdit;
    FConfirmPassword: TEdit;
    FRole: TComboBox;
  public
    constructor Create(ASetup: Boolean);
    destructor Destroy; override;
    function Execute(out ALogin, APassword, ARole: string): Boolean;
  end;

constructor TLoginDialog.Create(ASetup: Boolean);
var
  LabelControl: TLabel;
  Button: TButton;
  TopPos: Integer;
begin
  inherited Create;
  FForm := TForm.CreateNew(nil);
  FForm.Position := poScreenCenter;
  FForm.BorderStyle := bsDialog;
  FForm.Width := 410;
  if ASetup then FForm.Height := 320 else FForm.Height := 205;
  FForm.Caption := IfThen(ASetup, 'Configuracao inicial', 'Acesso ao sistema');
  FForm.Font.Name := 'Noto Sans';
  FForm.Font.Size := 10;
  FForm.Color := RGBToColor(246, 246, 244);
  TopPos := 18;

  LabelControl := TLabel.Create(FForm);
  LabelControl.Parent := FForm;
  LabelControl.Caption := IfThen(ASetup,
    'Crie a primeira conta administradora.',
    'Informe suas credenciais para continuar.');
  LabelControl.SetBounds(20, TopPos, 365, 20);
  Inc(TopPos, 34);

  LabelControl := TLabel.Create(FForm);
  LabelControl.Parent := FForm;
  LabelControl.Caption := 'Usuario';
  LabelControl.SetBounds(20, TopPos, 350, 18);
  Inc(TopPos, 20);
  FLogin := TEdit.Create(FForm);
  FLogin.Parent := FForm;
  FLogin.SetBounds(20, TopPos, 360, 28);
  Inc(TopPos, 36);

  LabelControl := TLabel.Create(FForm);
  LabelControl.Parent := FForm;
  LabelControl.Caption := 'Senha';
  LabelControl.SetBounds(20, TopPos, 350, 18);
  Inc(TopPos, 20);
  FPassword := TEdit.Create(FForm);
  FPassword.Parent := FForm;
  FPassword.PasswordChar := '*';
  FPassword.SetBounds(20, TopPos, 360, 28);
  Inc(TopPos, 36);

  if ASetup then
  begin
    LabelControl := TLabel.Create(FForm);
    LabelControl.Parent := FForm;
    LabelControl.Caption := 'Confirme a senha (minimo 12 caracteres)';
    LabelControl.SetBounds(20, TopPos, 350, 18);
    Inc(TopPos, 20);
    FConfirmPassword := TEdit.Create(FForm);
    FConfirmPassword.Parent := FForm;
    FConfirmPassword.PasswordChar := '*';
    FConfirmPassword.SetBounds(20, TopPos, 360, 28);
    Inc(TopPos, 38);
    FRole := TComboBox.Create(FForm);
    FRole.Parent := FForm;
    FRole.Style := csDropDownList;
    FRole.Items.Add('Administrador');
    FRole.Items.Add('Edicao');
    FRole.Items.Add('Visualizacao');
    FRole.ItemIndex := 0;
    FRole.Visible := False;
  end;

  Button := TButton.Create(FForm);
  Button.Parent := FForm;
  Button.Caption := IfThen(ASetup, 'Criar administrador', 'Entrar');
  Button.Default := True;
  Button.ModalResult := mrOk;
  Button.SetBounds(185, TopPos + 3, 195, 32);
  Button.Anchors := [akRight, akBottom];
  Button := TButton.Create(FForm);
  Button.Parent := FForm;
  Button.Caption := 'Cancelar';
  Button.Cancel := True;
  Button.ModalResult := mrCancel;
  Button.SetBounds(85, TopPos + 3, 92, 32);
  Button.Anchors := [akRight, akBottom];
end;

destructor TLoginDialog.Destroy;
begin
  FForm.Free;
  inherited Destroy;
end;

function TLoginDialog.Execute(out ALogin, APassword, ARole: string): Boolean;
begin
  ALogin := '';
  APassword := '';
  ARole := 'admin';
  Result := FForm.ShowModal = mrOk;
  if not Result then Exit;
  ALogin := Trim(FLogin.Text);
  APassword := FPassword.Text;
  if FRole <> nil then
    case FRole.ItemIndex of
      1: ARole := 'edit';
      2: ARole := 'view';
    else
      ARole := 'admin';
    end;
  if FConfirmPassword <> nil then
    if FConfirmPassword.Text <> APassword then
      raise Exception.Create('As senhas informadas nao correspondem.');
end;

constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 1);
end;

destructor TMainForm.Destroy;
begin
  if FVehicleQuery <> nil then
  begin
    if FVehicleQuery.Active then FVehicleQuery.Close;
    if FVehicleSource <> nil then FVehicleSource.DataSet := nil;
    FDatabase.CloseReadTransaction;
    FVehicleQuery.Free;
  end;
  inherited Destroy;
end;

procedure TMainForm.Initialize(ADatabase: TDatabase; const ALogin, ARole: string);
var
  Header, Nav, Content: TPanel;
  TitleLabel, UserLabel: TLabel;
  Button: TButton;
  I: Integer;
  procedure AddNavButton(const ACaption: string; ATag: Integer);
  begin
    Button := TButton.Create(Self);
    Button.Parent := Nav;
    Button.Caption := ACaption;
    Button.Tag := ATag;
    Button.Align := alTop;
    Button.Height := 42;
    Button.BorderSpacing.Around := 4;
    Button.OnClick := @OpenModuleClick;
  end;
begin
  FDatabase := ADatabase;
  FLogin := ALogin;
  FRole := ARole;
  Caption := 'Sistema de Controle de Frotas';
  Position := poScreenCenter;
  Width := 1220;
  Height := 790;
  Constraints.MinWidth := 960;
  Constraints.MinHeight := 620;
  Color := clWhite;
  Font.Name := 'Noto Sans';
  Font.Size := 10;

  Header := TPanel.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  Header.Height := 72;
  Header.BevelOuter := bvNone;
  Header.Color := RGBToColor(38, 57, 79);
  TitleLabel := TLabel.Create(Self);
  TitleLabel.Parent := Header;
  TitleLabel.Caption := 'GESTAO DE FROTAS';
  TitleLabel.Font.Name := Font.Name;
  TitleLabel.Font.Size := 16;
  TitleLabel.Font.Style := [fsBold];
  TitleLabel.Font.Color := clWhite;
  TitleLabel.SetBounds(22, 14, 550, 28);
  UserLabel := TLabel.Create(Self);
  UserLabel.Parent := Header;
  UserLabel.Caption := FLogin + '  |  ' + RoleLabel(FRole);
  UserLabel.Font.Color := clWhite;
  UserLabel.SetBounds(22, 44, 500, 18);

  Nav := TPanel.Create(Self);
  Nav.Parent := Self;
  Nav.Align := alLeft;
  Nav.Width := 210;
  Nav.BevelOuter := bvNone;
  Nav.Color := RGBToColor(238, 240, 242);
  Button := TButton.Create(Self);
  Button.Parent := Nav;
  Button.Caption := 'Visao geral';
  Button.Align := alTop;
  Button.Height := 44;
  Button.OnClick := @RefreshDashboard;
  AddNavButton('Veiculos', 0);
  AddNavButton('Motoristas', 1);
  AddNavButton('Oficinas', 2);
  AddNavButton('Postos', 3);
  AddNavButton('Servicos', 4);
  AddNavButton('Causas', 5);
  AddNavButton('Viagens', 6);
  AddNavButton('Despesas', 7);
  AddNavButton('Manutencoes', 8);
  if FRole = 'admin' then
  begin
    Button := TButton.Create(Self);
    Button.Parent := Nav;
    Button.Caption := 'Usuarios';
    Button.Align := alTop;
    Button.Height := 42;
    Button.OnClick := @OpenUsers;
  end;
  Button := TButton.Create(Self);
  Button.Parent := Nav;
  Button.Caption := 'Importar CSV legado';
  Button.Align := alBottom;
  Button.Height := 42;
  Button.OnClick := @OpenReferenceClick;
  Button.Enabled := FRole = 'admin';

  Content := TPanel.Create(Self);
  Content.Parent := Self;
  Content.Align := alClient;
  Content.BevelOuter := bvNone;
  Content.Color := clWhite;
  FPages := TPageControl.Create(Self);
  FPages.Parent := Content;
  FPages.Align := alClient;
  FHome := TTabSheet.Create(Self);
  FHome.PageControl := FPages;
  FHome.Caption := 'Visao geral';
  FHome.Color := clWhite;
  for I := 0 to 3 do
  begin
    FSummary[I] := TLabel.Create(Self);
    FSummary[I].Parent := FHome;
    FSummary[I].Font.Size := 13;
    FSummary[I].Font.Style := [fsBold];
    FSummary[I].Font.Color := RGBToColor(38, 57, 79);
    FSummary[I].SetBounds(24 + (I mod 2) * 300,
      24 + (I div 2) * 90, 260, 42);
  end;
  FVehicleGrid := TDBGrid.Create(Self);
  FVehicleGrid.Parent := FHome;
  FVehicleGrid.SetBounds(24, 220, 900, 420);
  FVehicleGrid.Anchors := [akLeft, akTop, akRight, akBottom];
  FVehicleGrid.ReadOnly := True;
  FVehicleGrid.Options := [dgTitles, dgIndicator, dgColLines, dgRowLines,
    dgRowSelect];
  FVehicleSource := TDataSource.Create(Self);
  FVehicleQuery := FDatabase.NewQuery;
  FVehicleSource.DataSet := FVehicleQuery;
  FVehicleGrid.DataSource := FVehicleSource;
  ShowDashboard;
end;

function RoleLabel(const ARole: string): string;
begin
  if ARole = 'admin' then Result := 'Administrador'
  else if ARole = 'edit' then Result := 'Edicao'
  else Result := 'Visualizacao';
end;

procedure TMainForm.ShowDashboard;
var
  Query: TSQLQuery;
begin
  FDatabase.CloseReadTransaction;
  Query := FDatabase.NewQuery;
  try
    Query.SQL.Text := 'SELECT COUNT(*) AS total FROM vehicles';
    Query.Open;
    FSummary[0].Caption := 'Veiculos cadastrados: ' + Query.FieldByName('total').AsString;
    Query.Close;
    FDatabase.CloseReadTransaction;

    Query.SQL.Text :=
      'SELECT COUNT(*) AS total FROM trips WHERE status = ''Em andamento''';
    Query.Open;
    FSummary[1].Caption := 'Viagens em andamento: ' + Query.FieldByName('total').AsString;
    Query.Close;
    FDatabase.CloseReadTransaction;

    Query.SQL.Text :=
      'SELECT COUNT(*) AS total FROM maintenance WHERE release_date IS NULL';
    Query.Open;
    FSummary[2].Caption := 'Manutencoes abertas: ' + Query.FieldByName('total').AsString;
    Query.Close;
    FDatabase.CloseReadTransaction;

    Query.SQL.Text :=
      'SELECT COALESCE(SUM(COALESCE(liters,0)*COALESCE(unit_price,0)+' +
      'COALESCE(toll,0)+COALESCE(fine,0)+COALESCE(other_cost,0)),0) AS total ' +
      'FROM expenses WHERE substr(expense_date,1,7)=strftime(''%Y-%m'',''now'')';
    Query.Open;
    FSummary[3].Caption := 'Despesas no mes: R$ ' +
      FormatFloat('#,##0.00', Query.FieldByName('total').AsFloat);
    Query.Close;
    FDatabase.CloseReadTransaction;
  finally
    Query.Free;
  end;
  if FVehicleQuery.Active then FVehicleQuery.Close;
  FDatabase.CloseReadTransaction;
  FVehicleQuery.SQL.Text :=
    'SELECT plate AS Placa, vehicle_type AS Tipo, model AS Modelo, ' +
    'km_current AS Odometro, status AS Situacao FROM vehicles ORDER BY plate';
  FVehicleQuery.Open;
end;

procedure TMainForm.RefreshDashboard(Sender: TObject);
begin
  ShowDashboard;
end;

procedure TMainForm.OpenModuleClick(Sender: TObject);
var
  Module: TModuleSpec;
begin
  Module := ModuleAt(TButton(Sender).Tag);
  if Module.TableName = '' then Exit;
  FPages.ActivePage := FHome;
  OpenModule(FDatabase, Module, FLogin, FRole);
  ShowDashboard;
end;

procedure TMainForm.OpenReferenceClick(Sender: TObject);
var
  Folder: string;
  ImportedCount, SkippedCount: Integer;
  Errors: TStringList;
  ReportForm: TForm;
  ReportMemo: TMemo;
  CloseButton: TButton;
begin
  if FRole <> 'admin' then
  begin
    MessageDlg('Somente um administrador pode importar dados.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  if not SelectDirectory('Selecione a pasta dos CSVs legados', '', Folder) then
    Exit;
  if MessageDlg('Os registros validos dos arquivos CSV serao adicionados ao ' +
    'banco. Os arquivos originais nao serao alterados. Continuar?',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;

  Errors := TStringList.Create;
  try
    try
      ImportLegacyFolder(FDatabase, Folder, ImportedCount, SkippedCount, Errors);
      ShowDashboard;
      ReportForm := TForm.CreateNew(nil);
      try
        ReportForm.Caption := 'Resultado da importacao';
        ReportForm.Position := poScreenCenter;
        ReportForm.Width := 760;
        ReportForm.Height := 480;
        ReportForm.Constraints.MinWidth := 540;
        ReportForm.Constraints.MinHeight := 360;
        ReportMemo := TMemo.Create(ReportForm);
        ReportMemo.Parent := ReportForm;
        ReportMemo.Align := alClient;
        ReportMemo.ReadOnly := True;
        ReportMemo.ScrollBars := ssAutoBoth;
        ReportMemo.Lines.Add('Registros importados: ' + IntToStr(ImportedCount));
        ReportMemo.Lines.Add('Registros ignorados/com erro: ' +
          IntToStr(SkippedCount));
        ReportMemo.Lines.Add('');
        if Errors.Count = 0 then
          ReportMemo.Lines.Add('Nenhum erro encontrado.')
        else
        begin
          ReportMemo.Lines.Add('Detalhes:');
          ReportMemo.Lines.AddStrings(Errors);
        end;
        CloseButton := TButton.Create(ReportForm);
        CloseButton.Parent := ReportForm;
        CloseButton.Align := alBottom;
        CloseButton.Height := 36;
        CloseButton.Caption := 'Fechar';
        CloseButton.ModalResult := mrOk;
        ReportForm.ShowModal;
      finally
        ReportForm.Free;
      end;
    except
      on E: Exception do
        MessageDlg('A importacao foi interrompida: ' + E.Message,
          mtError, [mbOK], 0);
    end;
  finally
    Errors.Free;
  end;
end;

procedure TMainForm.OpenUsers(Sender: TObject);
begin
  if FRole <> 'admin' then
  begin
    MessageDlg('Somente um administrador pode gerenciar usuarios.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  OpenUserManager(FDatabase, FLogin);
end;

procedure RunFrotas;
var
  Database: TDatabase;
  Dialog: TLoginDialog;
  LoginName, Password, Role: string;
  MainForm: TMainForm;
  DataDirectory: string;
begin
  DataDirectory := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) +
    'Frotas' + DirectorySeparator;
  ForceDirectories(DataDirectory);
  Database := TDatabase.Create(DataDirectory + 'frotas.sqlite3');
  try
    if Database.UserCount = 0 then
    begin
      Dialog := TLoginDialog.Create(True);
      try
        while True do
        begin
          try
            if not Dialog.Execute(LoginName, Password, Role) then Exit;
            Database.CreateUser(LoginName, Password, 'admin');
            Break;
          except
            on E: Exception do
              MessageDlg('Nao foi possivel criar a conta: ' + E.Message,
                mtError, [mbOK], 0);
          end;
        end;
      finally
        Dialog.Free;
      end;
    end;

    Dialog := TLoginDialog.Create(False);
    try
      while True do
      begin
        if not Dialog.Execute(LoginName, Password, Role) then Exit;
        if Database.Authenticate(LoginName, Password, Role) then Break;
        MessageDlg('Credenciais invalidas ou conta bloqueada.',
          mtError, [mbOK], 0);
      end;
    finally
      Dialog.Free;
    end;
    Database.WriteAudit(LoginName, 'Entrou no sistema');
    Application.CreateForm(TMainForm, MainForm);
    try
      MainForm.Initialize(Database, LoginName, Role);
      Application.Run;
    finally
      MainForm.Free;
    end;
  finally
    Database.Free;
  end;
end;

end.
