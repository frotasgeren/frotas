unit uFrmPostos;
interface
uses uFrmCadastroBase;
type
  TFrmPostos = class(TFrmCadastroBase)
  end;
procedure AbrirPostos;
implementation
procedure AbrirPostos;
begin
  AbrirTabela(TFrmPostos, 3);
end;
end.
