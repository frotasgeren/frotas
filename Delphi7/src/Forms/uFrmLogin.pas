unit uFrmLogin;
interface
function Entrar(var Login, Senha: string): Boolean;
function AlterarSenhaPadrao(const Login: string): Boolean;
implementation
uses Windows, SysUtils, Classes, Controls, Forms, Graphics, StdCtrls, Dialogs,
  DB, uDados, uUtilitariosUI;
function Entrar(var Login, Senha: string): Boolean;
var
  F: TForm;
  ELogin, ESenha: TEdit;
  B: TButton;
  L: TLabel;
begin
  F := TForm.CreateNew(nil);
  try
    F.Caption := 'Controle de Frotas - Login';
    F.Position := poScreenCenter;
    F.BorderStyle := bsDialog;
    F.ClientWidth := 300;
    F.ClientHeight := 140;
    F.Font.Name := 'Tahoma';
    F.Font.Size := 9;
    F.Color := CorFundo;
    L := TLabel.Create(F);
    L.Parent := F;
    L.Caption := 'Usu' + #225 + 'rio:';
    L.SetBounds(18, 19, 65, 18);
    ELogin := TEdit.Create(F);
    ELogin.Parent := F;
    ELogin.SetBounds(90, 15, 185, 24);
    L := TLabel.Create(F);
    L.Parent := F;
    L.Caption := 'Senha:';
    L.SetBounds(18, 55, 65, 18);
    ESenha := TEdit.Create(F);
    ESenha.Parent := F;
    ESenha.PasswordChar := '*';
    ESenha.SetBounds(90, 51, 185, 24);
    B := Botao(F, F, 'Entrar', 90, 91, 100, 30, nil);
    B.Default := True;
    B.ModalResult := mrOk;
    Result := F.ShowModal = mrOk;
    Login := ELogin.Text;
    Senha := ESenha.Text;
  finally
    F.Free;
  end;
end;

function AlterarSenhaPadrao(const Login: string): Boolean;
var
  F: TForm;
  NovaSenha, Confirmacao: TEdit;
  Rotulo: TLabel;
  Salvar, Cancelar: TButton;
  Modal: TModalResult;
begin
  Result := False;
  F := TForm.CreateNew(nil);
  try
    F.Caption := 'Definir senha inicial';
    F.Position := poScreenCenter;
    F.BorderStyle := bsDialog;
    F.ClientWidth := 370;
    F.ClientHeight := 205;
    F.Font.Name := 'Tahoma';
    F.Font.Size := 9;
    F.Color := CorFundo;

    Rotulo := TLabel.Create(F);
    Rotulo.Parent := F;
    Rotulo.Caption := 'A senha inicial precisa ser substitu' + #237 + 'da.';
    Rotulo.SetBounds(18, 16, 330, 20);
    Rotulo := TLabel.Create(F);
    Rotulo.Parent := F;
    Rotulo.Caption := 'Nova senha (m' + #237 + 'nimo 8 caracteres):';
    Rotulo.SetBounds(18, 48, 330, 18);
    NovaSenha := TEdit.Create(F);
    NovaSenha.Parent := F;
    NovaSenha.PasswordChar := '*';
    NovaSenha.MaxLength := 128;
    NovaSenha.SetBounds(18, 69, 334, 24);
    Rotulo := TLabel.Create(F);
    Rotulo.Parent := F;
    Rotulo.Caption := 'Confirme a nova senha:';
    Rotulo.SetBounds(18, 103, 330, 18);
    Confirmacao := TEdit.Create(F);
    Confirmacao.Parent := F;
    Confirmacao.PasswordChar := '*';
    Confirmacao.MaxLength := 128;
    Confirmacao.SetBounds(18, 124, 334, 24);
    Salvar := Botao(F, F, 'Salvar senha', 142, 162, 105, 30, nil);
    Salvar.Default := True;
    Salvar.ModalResult := mrOk;
    Cancelar := Botao(F, F, 'Cancelar', 257, 162, 95, 30, nil);
    Cancelar.Cancel := True;
    Cancelar.ModalResult := mrCancel;

    while True do
    begin
      Modal := F.ShowModal;
      if Modal <> mrOk then Exit;
      if Length(NovaSenha.Text) < 8 then
      begin
        ShowMessage('A senha deve ter pelo menos 8 caracteres.');
        Continue;
      end;
      if AnsiCompareText(NovaSenha.Text, 'admin') = 0 then
      begin
        ShowMessage('A senha inicial nao pode ser reutilizada.');
        NovaSenha.Clear;
        Confirmacao.Clear;
        Continue;
      end;
      if NovaSenha.Text <> Confirmacao.Text then
      begin
        ShowMessage('As senhas informadas nao correspondem.');
        Confirmacao.Clear;
        Continue;
      end;
      if not T[9].Locate('Login', Login, [loCaseInsensitive]) then
      begin
        ShowMessage('A conta nao foi encontrada; a senha nao foi alterada.');
        Exit;
      end;
      try
        T[9].Edit;
        T[9].FieldByName('Hash').AsString := Hash(NovaSenha.Text);
        T[9].Post;
      except
        on E: Exception do
        begin
          if T[9].State in dsEditModes then T[9].Cancel;
          ShowMessage('Nao foi possivel atualizar a senha: ' + E.Message);
          Exit;
        end;
      end;
      Result := True;
      Exit;
    end;
  finally
    F.Free;
  end;
end;

end.
