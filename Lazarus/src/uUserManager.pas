unit uUserManager;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, DBGrids, DB,
  SQLDB, uDatabase;

procedure OpenUserManager(ADatabase: TDatabase; const ACurrentLogin: string);

implementation

uses
  Dialogs, Graphics, StrUtils, uSecurity;

type
  TUserManagerForm = class(TForm)
  private
    FDatabase: TDatabase;
    FCurrentLogin: string;
    FQuery: TSQLQuery;
    FSource: TDataSource;
    FGrid: TDBGrid;
    procedure RefreshUsers;
    procedure AddUser(Sender: TObject);
    procedure ToggleActive(Sender: TObject);
    procedure ChangeRole(Sender: TObject);
    procedure ResetPassword(Sender: TObject);
    function SelectedUser(out AID: Int64; out ALogin, ARole: string;
      out AActive: Boolean): Boolean;
    function ActiveAdminCount: Integer;
  public
    destructor Destroy; override;
    procedure Initialize(ADatabase: TDatabase; const ACurrentLogin: string);
  end;

function AskNewUser(out ALogin, APassword, ARole: string): Boolean;
var
  Form: TForm;
  LoginEdit, PasswordEdit, ConfirmEdit: TEdit;
  RoleCombo: TComboBox;
  LabelControl: TLabel;
  Button: TButton;
begin
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Novo usuario';
    Form.Position := poScreenCenter;
    Form.BorderStyle := bsDialog;
    Form.Width := 420;
    Form.Height := 350;
    Form.Font.Name := 'Noto Sans';
    Form.Font.Size := 10;

    LabelControl := TLabel.Create(Form);
    LabelControl.Parent := Form;
    LabelControl.Caption := 'Login';
    LabelControl.SetBounds(18, 18, 360, 20);
    LoginEdit := TEdit.Create(Form);
    LoginEdit.Parent := Form;
    LoginEdit.SetBounds(18, 40, 370, 28);
    LabelControl := TLabel.Create(Form);
    LabelControl.Parent := Form;
    LabelControl.Caption := 'Senha (minimo 12 caracteres)';
    LabelControl.SetBounds(18, 78, 360, 20);
    PasswordEdit := TEdit.Create(Form);
    PasswordEdit.Parent := Form;
    PasswordEdit.PasswordChar := '*';
    PasswordEdit.SetBounds(18, 100, 370, 28);
    LabelControl := TLabel.Create(Form);
    LabelControl.Parent := Form;
    LabelControl.Caption := 'Confirmar senha';
    LabelControl.SetBounds(18, 138, 360, 20);
    ConfirmEdit := TEdit.Create(Form);
    ConfirmEdit.Parent := Form;
    ConfirmEdit.PasswordChar := '*';
    ConfirmEdit.SetBounds(18, 160, 370, 28);
    LabelControl := TLabel.Create(Form);
    LabelControl.Parent := Form;
    LabelControl.Caption := 'Nivel de acesso';
    LabelControl.SetBounds(18, 198, 360, 20);
    RoleCombo := TComboBox.Create(Form);
    RoleCombo.Parent := Form;
    RoleCombo.Style := csDropDownList;
    RoleCombo.Items.AddStrings(['Administrador', 'Edicao', 'Visualizacao']);
    RoleCombo.ItemIndex := 1;
    RoleCombo.SetBounds(18, 220, 370, 28);
    Button := TButton.Create(Form);
    Button.Parent := Form;
    Button.Caption := 'Criar usuario';
    Button.Default := True;
    Button.ModalResult := mrOk;
    Button.SetBounds(205, 275, 183, 32);
    Button := TButton.Create(Form);
    Button.Parent := Form;
    Button.Caption := 'Cancelar';
    Button.Cancel := True;
    Button.ModalResult := mrCancel;
    Button.SetBounds(105, 275, 92, 32);

    Result := Form.ShowModal = mrOk;
    if not Result then Exit;
    ALogin := Trim(LoginEdit.Text);
    APassword := PasswordEdit.Text;
    if ALogin = '' then
      raise Exception.Create('Informe o login.');
    if Length(APassword) < 12 then
      raise Exception.Create('A senha deve ter pelo menos 12 caracteres.');
    if APassword <> ConfirmEdit.Text then
      raise Exception.Create('As senhas informadas nao correspondem.');
    case RoleCombo.ItemIndex of
      0: ARole := 'admin';
      2: ARole := 'view';
    else
      ARole := 'edit';
    end;
  finally
    Form.Free;
  end;
end;

function AskPassword(out APassword: string): Boolean;
var
  Form: TForm;
  PasswordEdit, ConfirmEdit: TEdit;
  LabelControl: TLabel;
  Button: TButton;
begin
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Redefinir senha';
    Form.Position := poScreenCenter;
    Form.BorderStyle := bsDialog;
    Form.Width := 400;
    Form.Height := 220;
    Form.Font.Name := 'Noto Sans';
    Form.Font.Size := 10;
    LabelControl := TLabel.Create(Form);
    LabelControl.Parent := Form;
    LabelControl.Caption := 'Nova senha (minimo 12 caracteres)';
    LabelControl.SetBounds(18, 18, 350, 20);
    PasswordEdit := TEdit.Create(Form);
    PasswordEdit.Parent := Form;
    PasswordEdit.PasswordChar := '*';
    PasswordEdit.SetBounds(18, 42, 350, 28);
    LabelControl := TLabel.Create(Form);
    LabelControl.Parent := Form;
    LabelControl.Caption := 'Confirmar senha';
    LabelControl.SetBounds(18, 82, 350, 20);
    ConfirmEdit := TEdit.Create(Form);
    ConfirmEdit.Parent := Form;
    ConfirmEdit.PasswordChar := '*';
    ConfirmEdit.SetBounds(18, 106, 350, 28);
    Button := TButton.Create(Form);
    Button.Parent := Form;
    Button.Caption := 'Atualizar senha';
    Button.Default := True;
    Button.ModalResult := mrOk;
    Button.SetBounds(180, 155, 188, 32);
    Button := TButton.Create(Form);
    Button.Parent := Form;
    Button.Caption := 'Cancelar';
    Button.Cancel := True;
    Button.ModalResult := mrCancel;
    Button.SetBounds(80, 155, 92, 32);
    Result := Form.ShowModal = mrOk;
    if not Result then Exit;
    APassword := PasswordEdit.Text;
    if Length(APassword) < 12 then
      raise Exception.Create('A senha deve ter pelo menos 12 caracteres.');
    if APassword <> ConfirmEdit.Text then
      raise Exception.Create('As senhas informadas nao correspondem.');
  finally
    Form.Free;
  end;
end;

function AskRole(const ACurrentRole: string; out ARole: string): Boolean;
var
  Form: TForm;
  Combo: TComboBox;
  LabelControl: TLabel;
  Button: TButton;
begin
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Nivel de acesso';
    Form.Position := poScreenCenter;
    Form.BorderStyle := bsDialog;
    Form.Width := 360;
    Form.Height := 160;
    LabelControl := TLabel.Create(Form);
    LabelControl.Parent := Form;
    LabelControl.Caption := 'Selecione o nivel';
    LabelControl.SetBounds(18, 18, 300, 20);
    Combo := TComboBox.Create(Form);
    Combo.Parent := Form;
    Combo.Style := csDropDownList;
    Combo.Items.AddStrings(['Administrador', 'Edicao', 'Visualizacao']);
    if ACurrentRole = 'admin' then Combo.ItemIndex := 0
    else if ACurrentRole = 'view' then Combo.ItemIndex := 2
    else Combo.ItemIndex := 1;
    Combo.SetBounds(18, 42, 310, 28);
    Button := TButton.Create(Form);
    Button.Parent := Form;
    Button.Caption := 'Salvar';
    Button.Default := True;
    Button.ModalResult := mrOk;
    Button.SetBounds(230, 92, 98, 30);
    Result := Form.ShowModal = mrOk;
    if not Result then Exit;
    case Combo.ItemIndex of
      0: ARole := 'admin';
      2: ARole := 'view';
    else
      ARole := 'edit';
    end;
  finally
    Form.Free;
  end;
end;

procedure TUserManagerForm.Initialize(ADatabase: TDatabase;
  const ACurrentLogin: string);
var
  Header, Footer: TPanel;
  Title: TLabel;
  Button: TButton;
begin
  FDatabase := ADatabase;
  FCurrentLogin := ACurrentLogin;
  Caption := 'Administracao de usuarios';
  Position := poScreenCenter;
  Width := 850;
  Height := 560;
  Constraints.MinWidth := 640;
  Constraints.MinHeight := 400;
  Font.Name := 'Noto Sans';
  Font.Size := 10;

  Header := TPanel.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  Header.Height := 58;
  Header.BevelOuter := bvNone;
  Header.Color := RGBToColor(38, 57, 79);
  Title := TLabel.Create(Self);
  Title.Parent := Header;
  Title.Caption := 'Usuarios e niveis de acesso';
  Title.Font.Color := clWhite;
  Title.Font.Size := 15;
  Title.Font.Style := [fsBold];
  Title.SetBounds(18, 15, 700, 28);
  Footer := TPanel.Create(Self);
  Footer.Parent := Self;
  Footer.Align := alBottom;
  Footer.Height := 54;
  Footer.BevelOuter := bvNone;
  Footer.Color := clWhite;

  FGrid := TDBGrid.Create(Self);
  FGrid.Parent := Self;
  FGrid.Align := alClient;
  FGrid.ReadOnly := True;
  FGrid.Options := [dgTitles, dgIndicator, dgColLines, dgRowLines, dgRowSelect];
  FSource := TDataSource.Create(Self);
  FQuery := FDatabase.NewQuery;
  FSource.DataSet := FQuery;
  FGrid.DataSource := FSource;
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Redefinir senha';
  Button.SetBounds(8, 10, 125, 32);
  Button.OnClick := @ResetPassword;
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Nivel';
  Button.SetBounds(141, 10, 82, 32);
  Button.OnClick := @ChangeRole;
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Bloquear / liberar';
  Button.SetBounds(231, 10, 132, 32);
  Button.OnClick := @ToggleActive;
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Novo usuario';
  Button.SetBounds(371, 10, 112, 32);
  Button.OnClick := @AddUser;
  RefreshUsers;
end;

destructor TUserManagerForm.Destroy;
begin
  if FQuery <> nil then
  begin
    if FQuery.Active then FQuery.Close;
    if FSource <> nil then FSource.DataSet := nil;
    FDatabase.CloseReadTransaction;
    FQuery.Free;
  end;
  inherited Destroy;
end;

procedure TUserManagerForm.RefreshUsers;
begin
  if FQuery.Active then FQuery.Close;
  FDatabase.CloseReadTransaction;
  FQuery.SQL.Text :=
    'SELECT id, login AS Usuario, ' +
    'CASE role WHEN ''admin'' THEN ''Administrador'' WHEN ''edit'' THEN ''Edicao'' ' +
    'ELSE ''Visualizacao'' END AS Nivel, ' +
    'CASE active WHEN 1 THEN ''Ativo'' ELSE ''Bloqueado'' END AS Situacao, ' +
    'created_at AS Criado, role, active FROM app_users ORDER BY login COLLATE NOCASE';
  FQuery.Open;
  FQuery.Fields[0].Visible := False;
  FQuery.FieldByName('role').Visible := False;
  FQuery.FieldByName('active').Visible := False;
end;

function TUserManagerForm.SelectedUser(out AID: Int64; out ALogin,
  ARole: string; out AActive: Boolean): Boolean;
begin
  Result := False;
  AID := 0;
  ALogin := '';
  ARole := '';
  AActive := False;
  if FQuery.IsEmpty then Exit;
  AID := FQuery.FieldByName('id').AsLargeInt;
  ALogin := FQuery.FieldByName('Usuario').AsString;
  ARole := FQuery.FieldByName('role').AsString;
  AActive := FQuery.FieldByName('active').AsInteger = 1;
  Result := True;
end;

function TUserManagerForm.ActiveAdminCount: Integer;
var
  Query: TSQLQuery;
begin
  if FQuery.Active then FQuery.Close;
  FDatabase.CloseReadTransaction;
  Query := FDatabase.NewQuery;
  try
    Query.SQL.Text :=
      'SELECT COUNT(*) AS total FROM app_users WHERE role=''admin'' AND active=1';
    Query.Open;
    Result := Query.FieldByName('total').AsInteger;
    Query.Close;
    FDatabase.CloseReadTransaction;
  finally
    Query.Free;
  end;
end;

procedure TUserManagerForm.AddUser(Sender: TObject);
var
  Login, Password, Role: string;
begin
  try
    if not AskNewUser(Login, Password, Role) then Exit;
    FDatabase.CreateUser(Login, Password, Role);
    FDatabase.WriteAudit(FCurrentLogin, 'Criou usuario ' + Login);
    RefreshUsers;
  except
    on E: Exception do
      MessageDlg('Nao foi possivel criar o usuario: ' + E.Message,
        mtError, [mbOK], 0);
  end;
end;

procedure TUserManagerForm.ToggleActive(Sender: TObject);
var
  ID: Int64;
  Login, Role, NewValue: string;
  IsActive: Boolean;
  Params: TStringList;
begin
  if not SelectedUser(ID, Login, Role, IsActive) then Exit;
  if SameText(Login, FCurrentLogin) and IsActive then
  begin
    MessageDlg('Nao e permitido bloquear a propria conta em uso.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  if IsActive and (Role = 'admin') and (ActiveAdminCount <= 1) then
  begin
    MessageDlg('Mantenha pelo menos um administrador ativo.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  if MessageDlg('Confirmar ' + IfThen(IsActive, 'bloqueio', 'liberacao') +
    ' da conta ' + Login + '?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  if IsActive then NewValue := '0' else NewValue := '1';
  Params := TStringList.Create;
  try
    Params.Values['active'] := NewValue;
    Params.Values['id'] := IntToStr(ID);
    FDatabase.Execute('UPDATE app_users SET active=:active WHERE id=:id', Params);
    FDatabase.WriteAudit(FCurrentLogin, 'Alterou bloqueio de usuario ' + Login);
  finally
    Params.Free;
  end;
  RefreshUsers;
end;

procedure TUserManagerForm.ChangeRole(Sender: TObject);
var
  ID: Int64;
  Login, Role, NewRole: string;
  IsActive: Boolean;
  Params: TStringList;
begin
  if not SelectedUser(ID, Login, Role, IsActive) then Exit;
  if not AskRole(Role, NewRole) then Exit;
  if (Role = 'admin') and (NewRole <> 'admin') and IsActive and
    (ActiveAdminCount <= 1) then
  begin
    MessageDlg('Mantenha pelo menos um administrador ativo.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  Params := TStringList.Create;
  try
    Params.Values['role'] := NewRole;
    Params.Values['id'] := IntToStr(ID);
    FDatabase.Execute('UPDATE app_users SET role=:role WHERE id=:id', Params);
    FDatabase.WriteAudit(FCurrentLogin, 'Alterou nivel de usuario ' + Login);
  finally
    Params.Free;
  end;
  RefreshUsers;
end;

procedure TUserManagerForm.ResetPassword(Sender: TObject);
var
  ID: Int64;
  Login, Role, Password: string;
  IsActive: Boolean;
  Params: TStringList;
begin
  if not SelectedUser(ID, Login, Role, IsActive) then Exit;
  if not AskPassword(Password) then Exit;
  Params := TStringList.Create;
  try
    Params.Values['password_hash'] := HashPassword(Password);
    Params.Values['id'] := IntToStr(ID);
    FDatabase.Execute(
      'UPDATE app_users SET password_hash=:password_hash WHERE id=:id', Params);
    FDatabase.WriteAudit(FCurrentLogin, 'Redefiniu senha de usuario ' + Login);
  finally
    Params.Free;
  end;
  RefreshUsers;
end;

procedure OpenUserManager(ADatabase: TDatabase; const ACurrentLogin: string);
var
  Form: TUserManagerForm;
begin
  Form := TUserManagerForm.CreateNew(nil);
  try
    Form.Initialize(ADatabase, ACurrentLogin);
    Form.ShowModal;
  finally
    Form.Free;
  end;
end;

end.
