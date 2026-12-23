unit uFrmPermissoes;
interface
uses uFrmCadastroBase;
type
  TFrmPermissoes = class(TFrmCadastroBase)
  end;
procedure AbrirPermissoes;
implementation
procedure AbrirPermissoes;
begin
  AbrirTabela(TFrmPermissoes, 10);
end;
end.
