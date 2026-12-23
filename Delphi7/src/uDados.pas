unit uDados;
interface
uses SysUtils, Variants, Classes, Forms, Dialogs, Windows, IniFiles, ComObj, DB, ADODB,
  IdHashMessageDigest;
const
  NT = 12;
  Nomes: array[0..NT-1] of string = ('Veiculos','Motoristas','Oficinas','Postos','Servicos',
    'Causas','Viagens','Despesas','Manutencoes','Usuarios','Permissoes','Log');
  // Campo:Tipo (N inteiro, F decimal, D data, M texto longo, outro = texto)
  Specs: array[0..NT-1] of string = (
   'Tipo:25,Marca:30,Placa:10,Modelo:30,Combustivel:15,KmL:F,KmAtual:F,Cor:20,Ano:N,IPVA:20,Seguro:20,KitGas:20,TrocaOleoKm:F,UltOleoKm:F,TrocaPneuKm:F,UltPneuKm:F,TrocaFreiosKm:F,UltFreiosKm:F,TrocaFiltrosKm:F,UltFiltrosKm:F,Status:20',
   'Nome:40,Endereco:80,Telefone:20,Identidade:30,Categoria:15',
   'Nome:40,Endereco:40,Telefone:20,Telefone2:20,Contato:30',
   'Nome:40','Nome:60','Nome:40',
   'Numero:N,Inicio:D,Termino:D,Saida:5,Retorno:5,Veiculo:10,Motorista:40,Origem:30,Destino:40,Categoria:30,Curso:15,Motivo:80,' +
   'Solicitante:40,Ocupantes:N,KmIni:F,KmFim:F,PesoCarga:F,NoPrazo:5,Receita:F,Observacoes:M,Status:12,AutDAP:30,AutSTO:30,Vigilante:30,SUAP:30',
   'Data:D,NumeroPRIME:30,NumeroViagem:N,Veiculo:10,Posto:40,Combustivel:15,Litros:F,ValorLitro:F,Pedagio:F,Multa:F,Outros:F',
   'Entrada:D,Liberacao:D,Veiculo:10,Tipo:10,Servico:60,Causa:40,Oficina:40,Valor:F',
   'Login:20,Hash:32,Nivel:13,Bloqueado:1',
   'Login:20,Tabela:15,Nivel:13',
   'DataHora:20,Login:20,Acao:100');
var
  T: array[0..NT-1] of TADODataSet;
  Con: TADOConnection;
  Banco: string;
  Usuario, Nivel: string;
function Hash(const S: string): string;
procedure Registrar(const Acao: string);
procedure Carregar;
function Copia(I: Integer): TADODataSet;
function Importar(I: Integer; const Arq: string): Integer;
procedure Backup(const Destino: string);
function Pasta: string;
implementation

function Pasta: string;
begin Result := ExtractFilePath(ParamStr(0)) + 'dados\'; end;

function Hash(const S: string): string;
var M: TIdHashMessageDigest5;
begin
  M := TIdHashMessageDigest5.Create;
  try Result := M.AsHex(M.HashValue('frotas#' + S)); finally M.Free; end;
end;

procedure Incluir(I: Integer; const V: array of string);
var K: Integer;
begin
  T[I].Append;
  for K := 0 to High(V) do T[I].Fields[K+1].AsString := V[K];
  T[I].Post;
end;

procedure Registrar(const Acao: string);
begin
  Incluir(11, [DateTimeToStr(Now), Usuario, Copy(Acao,1,100)]);
end;

function Copia(I: Integer): TADODataSet;
begin
  Result := TADODataSet.Create(nil);
  Result.Connection := Con;
  Result.CommandText := 'SELECT * FROM [' + Nomes[I] + ']';
  Result.Open;
end;

procedure Backup(const Destino: string);
var
  Busca: TSearchRec;
  OrigemFotos, DestinoFotos, Extensao: string;
  Encontrado: Integer;
begin
  ForceDirectories(ExtractFilePath(Destino));
  if not CopyFile(PChar(Banco), PChar(Destino), False) then
    raise Exception.Create('Não foi possível copiar o banco.');
  OrigemFotos := ExtractFilePath(Banco);
  if OrigemFotos = '' then OrigemFotos := Pasta;
  if OrigemFotos[Length(OrigemFotos)] <> '\' then
    OrigemFotos := OrigemFotos + '\';
  OrigemFotos := OrigemFotos + 'veiculos\';
  if not DirectoryExists(OrigemFotos) then Exit;
  DestinoFotos := ChangeFileExt(Destino, '') + '_veiculos\';
  if not ForceDirectories(DestinoFotos) and not DirectoryExists(DestinoFotos) then
    raise Exception.Create('Nï¿½o foi possï¿½vel criar a pasta de fotos do backup.');
  Encontrado := FindFirst(OrigemFotos + '*.*', faAnyFile, Busca);
  if Encontrado = 2 then Exit;
  if Encontrado <> 0 then
    raise Exception.Create('Nï¿½o foi possï¿½vel listar as fotos para backup: ' +
      SysErrorMessage(Encontrado));
  try
    repeat
      if ((Busca.Attr and faDirectory) = 0) then
      begin
        Extensao := AnsiLowerCase(ExtractFileExt(Busca.Name));
        if (Extensao = '.jpg') or (Extensao = '.jpeg') or
          (Extensao = '.bmp') then
          if not CopyFile(PChar(OrigemFotos + Busca.Name),
            PChar(DestinoFotos + Busca.Name), False) then
            raise Exception.Create('Nï¿½o foi possï¿½vel copiar a foto ' +
              Busca.Name + ' para o backup.');
      end;
      Encontrado := FindNext(Busca);
    until Encontrado <> 0;
  finally
    SysUtils.FindClose(Busca);
  end;
end;

function Cortar(var S: string; Sep: Char): string;
var P: Integer;
begin
  P := Pos(Sep, S);
  if P = 0 then P := Length(S) + 1;
  Result := Copy(S, 1, P-1);
  Delete(S, 1, P);
end;

procedure Criar(I: Integer);
var S, C, N, Sql: string;
begin
  S := Specs[I]; Sql := '[ID] COUNTER PRIMARY KEY';
  while S <> '' do
  begin
    C := Cortar(S, ','); N := Cortar(C, ':');
    if C = 'N' then C := 'INTEGER' else if C = 'F' then C := 'DOUBLE'
    else if C = 'D' then C := 'DATETIME'
    else if C = 'M' then C := 'MEMO'
    else C := 'VARCHAR(' + C + ')';
    Sql := Sql + ',[' + N + '] ' + C;
  end;
  Con.Execute('CREATE TABLE [' + Nomes[I] + '] (' + Sql + ')');
end;

procedure AtualizarEsquema(I: Integer);
var
  Catalogo, Tabela, Colunas, Coluna: OleVariant;
  Existentes: TStringList;
  J, Quantidade: Integer;
  S, C, N, Tipo: string;
begin
  Catalogo := CreateOleObject('ADOX.Catalog');
  try
    Catalogo.ActiveConnection := Con.ConnectionString;
    Tabela := Catalogo.Tables.Item[Nomes[I]];
    Colunas := Tabela.Columns;
    Existentes := TStringList.Create;
    try
      Existentes.CaseSensitive := False;
      Quantidade := Colunas.Count;
      for J := 0 to Quantidade - 1 do
      begin
        Coluna := Colunas.Item[J];
        Existentes.Add(VarToStr(Coluna.Name));
      end;
      S := Specs[I];
      while S <> '' do
      begin
        C := Cortar(S, ',');
        N := Cortar(C, ':');
        if Existentes.IndexOf(N) < 0 then
        begin
          if C = 'N' then Tipo := 'INTEGER'
          else if C = 'F' then Tipo := 'DOUBLE'
          else if C = 'D' then Tipo := 'DATETIME'
          else if C = 'M' then Tipo := 'MEMO'
          else Tipo := 'VARCHAR(' + C + ')';
          Con.Execute('ALTER TABLE [' + Nomes[I] + '] ADD COLUMN [' + N +
            '] ' + Tipo);
          Existentes.Add(N);
        end;
      end;
    finally
      Existentes.Free;
    end;
  finally
    Coluna := Unassigned;
    Colunas := Unassigned;
    Tabela := Unassigned;
    Catalogo := Unassigned;
  end;
end;

// CSV (;): 1a linha = nomes dos campos; datas dd/mm/aaaa
function Importar(I: Integer; const Arq: string): Integer;
var
  L, Avisos: TStringList;
  K, Num, CamposInvalidos, LinhasFalha: Integer;
  Cab, H, V, N, Resumo: string;
  F: TField;
  X: Double;
  Dt: TDateTime;
  LinhaInvalida: Boolean;
  function NumeroInvalido: string;
  begin
    Inc(CamposInvalidos);
    Result := Format('%s linha %d, %s: "%s" n' + #227 +
      'o ' + #233 + ' um n' + #250 + 'mero; campo deixado vazio.',
      [ExtractFileName(Arq), K+1, N, H]);
  end;
begin
  Result := 0;
  if not FileExists(Arq) then Exit;
  CamposInvalidos := 0;
  LinhasFalha := 0;
  L := TStringList.Create;
  Avisos := TStringList.Create;
  try
    L.LoadFromFile(Arq);
    for K := 1 to L.Count-1 do
    begin
      Cab := L[0]; V := L[K];
      T[I].Append;
      LinhaInvalida := False;
      try
        try
          while Cab <> '' do
          begin
            N := Cortar(Cab, ';');
            H := Cortar(V, ';');
            if SameText(N, 'ID') then Continue;
            F := T[I].FindField(N);
            if (F <> nil) and (H <> '') then
            begin
              if F is TStringField then
              begin
                F.AsString := Copy(H, 1, F.Size);
                Continue;
              end;
              case F.DataType of
                ftSmallint, ftInteger, ftWord:
                  if TryStrToInt(H, Num) then F.AsInteger := Num
                  else Avisos.Add(NumeroInvalido);
                ftFloat, ftCurrency, ftBCD:
                  if TryStrToFloat(H, X) then F.AsFloat := X
                  else Avisos.Add(NumeroInvalido);
                ftDate, ftDateTime:
                  if TryStrToDate(H, Dt) then F.AsDateTime := Dt
                  else
                  begin
                    LinhaInvalida := True;
                    Avisos.Add(Format('%s linha %d: registro n' + #227 +
                      'o importado; %s: "%s" n' + #227 + 'o ' + #233 +
                      ' uma data v' + #225 + 'lida.',
                      [ExtractFileName(Arq), K+1, N, H]));
                  end;
              else
                F.AsString := H;
            end;
            end;
          end;
          if LinhaInvalida then
            Inc(LinhasFalha)
          else
          begin
            T[I].Post;
            Inc(Result);
          end;
        except
          on E: Exception do
          begin
            if T[I].State in dsEditModes then T[I].Cancel;
            Inc(LinhasFalha);
            Avisos.Add(Format('%s linha %d: registro nao importado (%s)',
              [ExtractFileName(Arq), K+1, E.Message]));
          end;
        end;
      finally
        if T[I].State in dsEditModes then T[I].Cancel;
      end;
    end;
    if Avisos.Count > 0 then
    begin
      Avisos.SaveToFile(Pasta + 'avisos_importacao_' + Nomes[I] + '.txt');
      Resumo := Format('Importa' + #231 + #227 + 'o de %s conclu' + #237 +
        'da: %d registro(s) importado(s).',
        [ExtractFileName(Arq), Result]);
      if CamposInvalidos > 0 then
        Resumo := Resumo + Format(' %d valor(es) em campos num' + #233 +
          'ricos n' + #227 + 'o eram n' + #250 + 'meros e ficaram em branco.',
          [CamposInvalidos]);
      if LinhasFalha > 0 then
        Resumo := Resumo + Format(' %d linha(s) n' + #227 +
          'o puderam ser importadas.',
          [LinhasFalha]);
      Resumo := Resumo + ' Detalhes: dados\avisos_importacao_' + Nomes[I] + '.txt.';
      ShowMessage(Resumo);
    end;
  finally
    L.Free;
    Avisos.Free;
  end;
end;

procedure Carregar;
var I: Integer; Ini: TIniFile; Cs: string; Novo: Boolean; Cat: OleVariant;
begin
  ShortDateFormat := 'dd/mm/yyyy'; DateSeparator := '/'; DecimalSeparator := ',';
  Ini := TIniFile.Create(Pasta + '..\frotas.ini');
  try Banco := Ini.ReadString('db', 'path', Pasta + 'frotas.mdb'); finally Ini.Free; end;
  ForceDirectories(Pasta); ForceDirectories(ExtractFilePath(Banco));
  Cs := 'Provider=Microsoft.Jet.OLEDB.4.0;Data Source=' + Banco;
  Novo := not FileExists(Banco);
  if Novo then begin Cat := CreateOleObject('ADOX.Catalog'); Cat.Create(Cs); Cat := Unassigned; end;
  Con := TADOConnection.Create(nil);
  Con.LoginPrompt := False; Con.ConnectionString := Cs; Con.Open;
  for I := 0 to NT-1 do
  begin
    if Novo then Criar(I);
    AtualizarEsquema(I);
    T[I] := Copia(I);
    if Novo then Importar(I, Pasta + Nomes[I] + '.csv');
  end;
  if T[9].IsEmpty then
    Incluir(9, ['admin', Hash('admin'), 'Administrador', 'N']);
end;
end.
