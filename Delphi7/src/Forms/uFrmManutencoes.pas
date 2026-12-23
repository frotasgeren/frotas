unit uFrmManutencoes;
interface
uses uFrmCadastroBase;
type
  TFrmManutencoes = class(TFrmCadastroBase)
  end;
procedure AbrirManutencoes;
implementation
procedure AbrirManutencoes;
begin
  AbrirTabela(TFrmManutencoes, 8);
end;
end.
