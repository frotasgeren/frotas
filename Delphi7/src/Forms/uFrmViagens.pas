unit uFrmViagens;
interface
uses uFrmCadastroBase;
type
  TFrmViagens = class(TFrmCadastroBase)
  end;
procedure AbrirViagens;
implementation
procedure AbrirViagens;
begin
  AbrirTabela(TFrmViagens, 6);
end;
end.
