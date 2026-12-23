unit uFrmUsuarios;
interface
uses uFrmCadastroBase;
type
  TFrmUsuarios = class(TFrmCadastroBase)
  end;
procedure AbrirUsuarios;
implementation
procedure AbrirUsuarios;
begin
  AbrirTabela(TFrmUsuarios, 9);
end;
end.
