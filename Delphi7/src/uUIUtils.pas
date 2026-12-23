unit uUIUtils;
interface
uses Windows, SysUtils, Classes, Controls, Forms, StdCtrls, ShellAPI, uDados;
function Botao(F: TForm; P: TWinControl; const S: string; X, Y, W, H: Integer;
  E: TNotifyEvent): TButton;
function TextoIgual(const A, B: string): Boolean;
function Html(const S: string): string;
procedure Imprimir(const Nome, Conteudo: string);
implementation
function Botao(F: TForm; P: TWinControl; const S: string; X, Y, W, H: Integer;
  E: TNotifyEvent): TButton;
begin
  Result := TButton.Create(F);
  Result.Parent := P;
  Result.Caption := S;
  Result.SetBounds(X, Y, W, H);
  Result.Font.Name := 'Tahoma';
  Result.Font.Size := 9;
  Result.OnClick := E;
end;

function TextoIgual(const A, B: string): Boolean;
begin
  Result := AnsiCompareText(A, B) = 0;
end;

function Html(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

procedure Imprimir(const Nome, Conteudo: string);
var
  L: TStringList;
  Caminho: string;
begin
  L := TStringList.Create;
  try
    L.Text := '<!DOCTYPE html><html><head><meta http-equiv="Content-Type" ' +
      'content="text/html; charset=windows-1252"><meta name="viewport" ' +
      'content="width=device-width, initial-scale=1"><style>' +
      'body{font-family:Arial,sans-serif;color:#202820;margin:28px auto;' +
      'max-width:980px;line-height:1.4;padding:0 24px}' +
      '.instituto{border-bottom:3px solid #28583c;padding:0 0 12px;margin-bottom:22px;' +
      'font-size:11px;line-height:1.5;color:#35443a}' +
      '.instituto strong{display:block;font-size:17px;color:#214b33;letter-spacing:.3px}' +
      'h1,h2,h3{color:#214b33}h1{font-size:22px}h2{font-size:17px}' +
      'table{border-collapse:collapse;width:100%;margin:12px 0 20px}' +
      'th,td{border:1px solid #aeb8af;padding:7px 8px;text-align:left}' +
      'th{background:#e8eee9;color:#203b2a}' +
      '.summary{background:#f3f6f3;padding:10px 14px;border-left:4px solid #527b5d}' +
      '.form-row{display:flex;gap:14px;margin:12px 0}' +
      '.field{border-bottom:1px solid #637067;min-height:30px;padding:4px 3px;flex:1}' +
      '.field label{display:block;text-transform:uppercase;font-size:9px;color:#536157}' +
      '.field strong{display:block;font-size:13px;font-weight:normal;min-height:18px}' +
      '.signature{border-top:1px solid #333;text-align:center;padding-top:6px;margin:52px 10px 0;flex:1}' +
      '.signatures{display:flex;gap:18px;margin-top:22px}' +
      '.document-title{text-align:center;margin:20px 0 24px}' +
      '.small{font-size:10px;color:#555}.bar{height:10px;background:#477b52}' +
      '.report-wide{page:wide}' +
      '@media print{@page{size:A4 portrait;margin:14mm}' +
      '@page wide{size:A4 landscape;margin:12mm}body{max-width:none;margin:0;padding:0}' +
      'a{color:inherit;text-decoration:none}.no-print{display:none!important}' +
      'thead{display:table-header-group}tr{page-break-inside:avoid}' +
      'h1,h2,h3{page-break-after:avoid}}' +
      '</style></head><body><header class="instituto">' +
      'MINIST&Eacute;RIO DA EDUCA&Ccedil;&Atilde;O<br>' +
      'SECRETARIA DE EDUCA&Ccedil;&Atilde;O PROFISSIONAL E TECNOL&Oacute;GICA' +
      '<strong>INSTITUTO FEDERAL DE EDUCA&Ccedil;&Atilde;O, CI&Ecirc;NCIA E TECNOLOGIA BAIANO</strong>' +
      'Campus Santa In&ecirc;s &nbsp;|&nbsp; Setor de Transportes</header>' +
      Conteudo + '</body></html>';
    Caminho := Pasta + Nome;
    L.SaveToFile(Caminho);
  finally
    L.Free;
  end;
  if ShellExecute(0, 'open', PChar(Caminho), nil, nil, SW_SHOW) <= 32 then
    raise Exception.Create('Nao foi possivel abrir o arquivo ' + Caminho);
end;

end.
