unit uFrmLogin;
interface
function Entrar(var Login, Senha: string): Boolean;
implementation
uses Windows, SysUtils, Classes, Controls, Forms, Graphics, StdCtrls, uUtilitariosUI;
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
    F.Color := clBtnFace;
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
end.
