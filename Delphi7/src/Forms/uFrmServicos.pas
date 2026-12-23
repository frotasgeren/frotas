unit uFrmServicos;
interface
uses uFrmCadastroBase;
type
  TFrmServicos = class(TFrmCadastroBase)
  end;
procedure AbrirServicos;
implementation
procedure AbrirServicos;
begin
  AbrirTabela(TFrmServicos, 4);
end;
end.
