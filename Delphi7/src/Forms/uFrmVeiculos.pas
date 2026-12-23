unit uFrmVeiculos;
interface
uses uFrmCadastroBase;
type
  TFrmVeiculos = class(TFrmCadastroBase)
  end;
procedure AbrirVeiculos;
implementation
procedure AbrirVeiculos;
begin
  AbrirTabela(TFrmVeiculos, 0);
end;
end.
