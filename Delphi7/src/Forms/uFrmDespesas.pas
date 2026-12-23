unit uFrmDespesas;
interface
uses uFrmCadastroBase;
type
  TFrmDespesas = class(TFrmCadastroBase)
  end;
procedure AbrirDespesas;
implementation
procedure AbrirDespesas;
begin
  AbrirTabela(TFrmDespesas, 7);
end;
end.
