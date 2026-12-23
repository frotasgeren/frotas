unit uFrmAuditoria;
interface
uses uFrmCadastroBase;
type
  TFrmAuditoria = class(TFrmCadastroBase)
  end;
procedure AbrirAuditoria;
implementation
procedure AbrirAuditoria;
begin
  AbrirTabela(TFrmAuditoria, 11);
end;
end.
