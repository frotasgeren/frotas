unit uUtilitariosUI;
interface
uses Windows, SysUtils, Classes, Controls, Forms, Graphics, StdCtrls, ShellAPI,
  uDados;
function Botao(F: TForm; P: TWinControl; const S: string; X, Y, W, H: Integer;
  E: TNotifyEvent): TButton;
function CorInstitucional: TColor;
function CorFundo: TColor;
function CorFundoSecundario: TColor;
function TextoIgual(const A, B: string): Boolean;
function Html(const S: string): string;
procedure Imprimir(const Nome, Conteudo: string);
implementation
function CorInstitucional: TColor;
begin
  Result := RGB(38, 57, 79);
end;

function CorFundo: TColor;
begin
  Result := RGB(246, 246, 244);
end;

function CorFundoSecundario: TColor;
begin
  Result := RGB(238, 240, 242);
end;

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
      'body{font-family:Arial,sans-serif;color:#111;font-size:10pt;' +
      'margin:18px auto;max-width:980px;line-height:1.35;padding:0 12px}' +
      '.instituto{border-collapse:collapse;width:100%;margin:0 0 16px;' +
      'border-bottom:1px solid #333}' +
      '.instituto td{border:0;padding:3px 6px;vertical-align:middle}' +
      '.instituto .brasao{width:60px;text-align:center}' +
      '.instituto .brasao img{width:48px;height:auto;max-height:48px;' +
      'display:block;margin:0 auto}' +
      '.instituto .texto{text-align:center;font-size:8pt;line-height:1.25}' +
      '.instituto strong{display:block;font-size:10pt;font-weight:bold}' +
      'h1,h2,h3{color:#111}h1{font-size:15pt}h2{font-size:11pt}' +
      'table{border-collapse:collapse;width:100%;margin:10px 0 16px}' +
      'th,td{border:1px solid #777;padding:5px 6px;text-align:left}' +
      'th{background:#e8e9eb;color:#111}' +
      '.finance th{background:#26394f;color:#fff;font-weight:bold}' +
      '.finance tbody tr:nth-child(even){background:#f3f4f5}' +
      '.finance .num{text-align:right;white-space:nowrap}' +
      '.finance tfoot th,.finance tfoot td{background:#e9ecef;' +
      'font-weight:bold;border-top:2px solid #26394f}' +
      '.summary{margin:8px 0 14px}.summary th{background:#26394f}' +
      '.summary td{text-align:right;font-size:11pt;font-weight:bold}' +
      '.form-row{table-layout:fixed;margin:8px 0 12px}' +
      '.field{height:42px;vertical-align:bottom}' +
      '.field label{display:block;text-transform:uppercase;font-size:8pt;color:#333}' +
      '.field strong{display:block;font-size:10pt;font-weight:normal;min-height:16px}' +
      '.signature{border:0;border-top:1px solid #333;text-align:center;' +
      'padding:5px 8px;height:44px;vertical-align:bottom}' +
      '.signatures{margin-top:18px;border:0}' +
      '.document-title{text-align:center;border-bottom:1px solid #777;' +
      'padding-bottom:8px;margin:12px 0 16px}' +
      '.small{font-size:9pt;color:#333}' +
      '.chart-cell{min-width:145px}.chart-track{height:12px;width:100%;' +
      'box-sizing:border-box;background:#e9ecef;border:1px solid #d2d6da;' +
      'border-radius:2px;overflow:hidden}' +
      '.chart-fill{height:12px;background:#26394f}' +
      '.chart-value{display:block;text-align:right;font-size:8pt;' +
      'margin-top:3px;white-space:nowrap}' +
      '.brand-footer{text-align:right;margin:20px 0 0}' +
      '.brand-footer table{width:auto;margin:0 0 0 auto;border:0}' +
      '.brand-footer td{border:0;padding:0 0 0 10px;vertical-align:middle}' +
      '.brand-footer .transport{width:50px;height:auto}' +
      '.brand-footer .transport-label{display:block;font-size:8pt;' +
      'text-align:center;color:#444}' +
      '.brand-footer .ifbaiano{height:48px;width:auto}' +
      '.report-wide{page:wide}' +
      '@media print{@page{size:A4 portrait;margin:14mm}' +
      '@page wide{size:A4 landscape;margin:12mm}' +
      'body{max-width:none;margin:0;padding:0}' +
      '.finance th,.summary th{background:#e9ecef;color:#26394f;' +
      'border-bottom:2px solid #26394f}' +
      '.chart-track{background:#fff;border-color:#7d8b80}' +
      '.chart-fill{-webkit-print-color-adjust:exact;print-color-adjust:exact}' +
      'a{color:inherit;text-decoration:none}.no-print{display:none!important}' +
      'thead{display:table-header-group}tr{page-break-inside:avoid}' +
      'h1,h2,h3{page-break-after:avoid}}' +
      '</style></head><body><table class="instituto"><tr>' +
      '<td class="brasao"><img src="../imagens/brasao-republica.jpg" ' +
      'alt="Brasao da Republica Federativa do Brasil"></td>' +
      '<td class="texto">SERVI&Ccedil;O P&Uacute;BLICO FEDERAL<br>' +
      'MINIST&Eacute;RIO DA EDUCA&Ccedil;&Atilde;O<br>' +
      'SECRETARIA DE EDUCA&Ccedil;&Atilde;O PROFISSIONAL E TECNOL&Oacute;GICA<br>' +
      '<strong>INSTITUTO FEDERAL DE EDUCA&Ccedil;&Atilde;O, CI&Ecirc;NCIA E ' +
      'TECNOLOGIA BAIANO - CAMPUS SANTA IN&Ecirc;S</strong>' +
      '<br>SETOR DE TRANSPORTES</td>' +
      '</tr></table>' +
      Conteudo +
      '<div class="brand-footer"><table><tr>' +
      '<td><img class="transport" src="../imagens/logo-setor-transportes.png" ' +
      'alt="Setor de Transportes"><span class="transport-label">' +
      'Setor de Transportes</span></td>' +
      '<td><img class="ifbaiano" src="../imagens/logo-ifbaiano.png" ' +
      'alt="IF Baiano"></td></tr></table></div></body></html>';
    Caminho := Pasta + Nome;
    L.SaveToFile(Caminho);
  finally
    L.Free;
  end;
  if ShellExecute(0, 'open', PChar(Caminho), nil, nil, SW_SHOW) <= 32 then
    raise Exception.Create('Nao foi possivel abrir o arquivo ' + Caminho);
end;

end.
