unit uFrmCausas;
interface
uses uFrmCadastroBase;
type
  TFrmCausas = class(TFrmCadastroBase)
  end;
procedure AbrirCausas;
implementation
procedure AbrirCausas;
begin
  AbrirTabela(TFrmCausas, 5);
end;
end.
