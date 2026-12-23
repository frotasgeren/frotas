unit uFrmOficinas;
interface
uses uFrmCadastroBase;
type
  TFrmOficinas = class(TFrmCadastroBase)
  end;
procedure AbrirOficinas;
implementation
procedure AbrirOficinas;
begin
  AbrirTabela(TFrmOficinas, 2);
end;
end.
