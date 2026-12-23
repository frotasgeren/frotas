unit uFrmMotoristas;
interface
uses uFrmCadastroBase;
type
  TFrmMotoristas = class(TFrmCadastroBase)
  end;
procedure AbrirMotoristas;
implementation
procedure AbrirMotoristas;
begin
  AbrirTabela(TFrmMotoristas, 1);
end;
end.
