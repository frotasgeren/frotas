unit uFrmCadastroBase;
interface
uses Windows, SysUtils, DateUtils, Classes, Controls, Forms, Dialogs, Graphics,
  StdCtrls,
  ExtCtrls, ComCtrls, Variants, DB, ADODB, ShellAPI, uDados, uUtilitariosUI,
  uMetricasFrota;
type
  TEditorArray = array of TWinControl;
  TFrmCadastroBase = class(TForm)
  protected
    Tab: Integer;
    Perm: string;
    SearchBox: TEdit;
    PeriodFrom, PeriodTo: TDateTimePicker;
    VehicleFilter, TypeFilter, StatusFilter, ContextFilter: TComboBox;
    RecordList: TListBox;
    ListHeading: TLabel;
    FieldPanel: TScrollBox;
    VehicleImages: TImageList;
    VehicleImageIndexes: TStringList;
    PhotoPreview: TImage;
    BPhoto, BRemovePhoto: TButton;
    PendingPhoto: string;
    PhotoChanged, PhotoWarningShown: Boolean;
    PasswordEdit: TEdit;
    IDs: TStringList;
    ListDetails: TStringList;
    Editors: TEditorArray;
    IsNew: Boolean;
    CurrentID: string;
    PreviousVehicle: string;
    BNew, BEdit, BSave, BCancel, BDelete: TButton;
    BApplyPeriod, BClearPeriod, BPrintTable: TButton;
    procedure Build; virtual;
  private
    procedure CreateEditors;
    procedure CreateFieldEditor(F: TField; Y, EditorWidth: Integer;
      var C: TWinControl; var H: Integer);
    function IsComboField(const FieldName: string): Boolean;
    procedure AddOptions(C: TComboBox; const FieldName: string);
    procedure AddTableOptions(C: TComboBox; TableIndex: Integer; const FieldName: string);
    procedure RefreshList;
    procedure SearchChanged(Sender: TObject);
    procedure SelectRecord(Sender: TObject);
    procedure DrawRecordItem(Control: TWinControl; Index: Integer;
      Rect: TRect; State: TOwnerDrawState);
    procedure LoadRecord;
    procedure ClearEditors;
    function VehiclePhotoFolder: string;
    function VehiclePhotoPath(const ID: string): string;
    function AddVehicleThumbnail(const ID: string): Integer;
    procedure LoadVehiclePhoto(const ID: string);
    procedure SelectVehiclePhoto(Sender: TObject);
    procedure RemoveVehiclePhoto(Sender: TObject);
    procedure SaveVehiclePhoto(const ID: string);
    procedure DeleteVehiclePhoto(const ID: string);
    procedure SetEditing(Value: Boolean);
    procedure SaveEditorValue(F: TField; C: TWinControl);
    function CanEditRecord: Boolean;
    procedure NewRecord(Sender: TObject);
    procedure EditRecord(Sender: TObject);
    procedure SaveRecord(Sender: TObject);
    procedure CancelRecord(Sender: TObject);
    procedure DeleteRecord(Sender: TObject);
    procedure PrintTable(Sender: TObject);
    function CanWriteField(const FieldName: string): Boolean;
    function InPeriod(D: TDataSet): Boolean;
    function FiltersMatch(D: TDataSet): Boolean;
    procedure CreateOperationalFilters(P: TPanel);
    procedure AddFilterOptions(C: TComboBox; FilterIndex: Integer);
    procedure FilterChanged(Sender: TObject);
    function RecordTitle(D: TDataSet): string;
    function RecordSubtitle(D: TDataSet): string;
    procedure Filtrar(Sender: TObject);
    procedure LimparPeriodo(Sender: TObject);
    procedure Autorizacao(Sender: TObject);
    procedure Validar(D: TDataSet);
    procedure Gravou(D: TDataSet);
    procedure Apagou(D: TDataSet);
  public
    destructor Destroy; override;
  end;
  TFrmCadastroClass = class of TFrmCadastroBase;

procedure AbrirTabela(AFormClass: TFrmCadastroClass; ATab: Integer);

implementation
uses JPEG;

var
  DIni, DFim: TDateTime;
  PeriodoAtivo: Boolean;

function EhEdicao(const S: string): Boolean;
begin
  Result := TextoIgual(S, 'Edi' + #231 + #227 + 'o');
end;

function RotuloCampo(ATab: Integer; const Campo: string): string;
begin
  Result := Campo;
  if Campo = 'KmL' then Result := 'Consumo m' + #233 + 'dio autom' + #225 + 'tico (km/l)'
  else if (Campo = 'Tipo') and (ATab = 0) then Result := 'Tipo de ve' + #237 + 'culo'
  else if Campo = 'Marca' then Result := 'Marca'
  else if Campo = 'Cor' then Result := 'Cor'
  else if Campo = 'Ano' then Result := 'Ano de fabrica' + #231 + #227 + 'o'
  else if Campo = 'IPVA' then Result := 'Situa' + #231 + #227 + 'o do IPVA'
  else if Campo = 'Seguro' then Result := 'Situa' + #231 + #227 + 'o do seguro'
  else if Campo = 'KitGas' then Result := 'Kit G' + #225 + 's'
  else if Campo = 'Identidade' then Result := 'Documento de identidade'
  else if (Campo = 'Categoria') and (ATab = 1) then
    Result := 'Habilita' + #231 + #227 + 'o para categorias'
  else if Campo = 'Telefone2' then Result := 'Telefone 2'
  else if Campo = 'KmAtual' then Result := 'Od' + #244 + 'metro atual (km)'
  else if Campo = 'TrocaOleoKm' then Result := 'Intervalo de troca do ' + #243 + 'leo (km)'
  else if Campo = 'UltOleoKm' then Result := 'Km da ' + #250 + 'ltima troca do ' + #243 + 'leo'
  else if Campo = 'TrocaPneuKm' then Result := 'Intervalo de troca dos pneus (km)'
  else if Campo = 'UltPneuKm' then Result := 'Km da ' + #250 + 'ltima troca dos pneus'
  else if Campo = 'TrocaFreiosKm' then Result := 'Intervalo de troca dos freios (km)'
  else if Campo = 'UltFreiosKm' then Result := 'Km da ' + #250 + 'ltima troca dos freios'
  else if Campo = 'TrocaFiltrosKm' then Result := 'Intervalo de troca dos filtros (km)'
  else if Campo = 'UltFiltrosKm' then Result := 'Km da ' + #250 + 'ltima troca dos filtros'
  else if Campo = 'Veiculo' then Result := 'Ve' + #237 + 'culo / placa'
  else if Campo = 'Motorista' then Result := 'Motorista'
  else if Campo = 'Oficina' then Result := 'Oficina'
  else if Campo = 'Posto' then Result := 'Posto de abastecimento'
  else if Campo = 'Servico' then Result := 'Servi' + #231 + 'o de manuten' + #231 + #227 + 'o'
  else if Campo = 'Causa' then Result := 'Causa do defeito'
  else if Campo = 'Inicio' then Result := 'Data de in' + #237 + 'cio'
  else if Campo = 'Termino' then Result := 'Data prevista de retorno'
  else if Campo = 'Saida' then Result := 'Hora de sa' + #237 + 'da (HH:MM)'
  else if Campo = 'Retorno' then Result := 'Hora de retorno (HH:MM)'
  else if Campo = 'KmIni' then Result := 'Od' + #244 + 'metro na sa' + #237 + 'da (km)'
  else if Campo = 'KmFim' then Result := 'Od' + #244 + 'metro no retorno (km)'
  else if Campo = 'Categoria' then Result := 'Categoria da viagem'
  else if Campo = 'Motivo' then Result := 'Finalidade / motivo'
  else if Campo = 'Ocupantes' then Result := 'Quantidade de ocupantes'
  else if Campo = 'PesoCarga' then Result := 'Peso da carga (kg)'
  else if Campo = 'NoPrazo' then Result := 'Viagem realizada no prazo'
  else if Campo = 'Receita' then Result := 'Receita da viagem (R$)'
  else if Campo = 'Observacoes' then Result := 'Observa' + #231 + #245 + 'es'
  else if Campo = 'NumeroViagem' then Result := 'N' + #250 + 'mero da viagem vinculada'
  else if Campo = 'NumeroPRIME' then Result := 'N' + #250 + 'mero interno PRIME'
  else if Campo = 'AutDAP' then Result := 'Autoriza' + #231 + #227 + 'o DAP'
  else if Campo = 'AutSTO' then Result := 'Autoriza' + #231 + #227 + 'o do setor de oficina'
  else if Campo = 'Vigilante' then Result := 'Vigilante'
  else if Campo = 'Bloqueado' then Result := 'Usu' + #225 + 'rio bloqueado (S/N)'
  else if Campo = 'Hash' then Result := 'Senha';
  if (ATab = 6) and (Campo = 'Numero') then Result := 'N' + #250 + 'mero da viagem';
  if (ATab = 6) and (Campo = 'Categoria') then Result := 'Categoria do motivo';
  if (ATab = 0) and (Campo = 'KmL') then
    Result := 'Consumo m' + #233 + 'dio autom' + #225 + 'tico (' +
      #250 + 'ltimas 5 viagens, km/l)';
end;

function Permissao(I: Integer): string;
begin
  Result := Nivel;
  if T[10].Locate('Login;Tabela', VarArrayOf([Usuario, Nomes[I]]), [loCaseInsensitive]) then
    Result := T[10].FieldByName('Nivel').AsString;
  if (I >= 9) and (Nivel <> 'Administrador') then Result := 'Nenhum';
  if Nivel = 'Vigilante' then
    if I = 6 then Result := 'Vigilante' else Result := 'Nenhum';
end;

procedure AddItem(C: TComboBox; const S: string);
begin
  if C.Items.IndexOf(S) < 0 then C.Items.Add(S);
end;

procedure TFrmCadastroBase.AddTableOptions(C: TComboBox; TableIndex: Integer;
  const FieldName: string);
var
  D: TADODataSet;
begin
  D := Copia(TableIndex);
  try
    D.First;
    while not D.Eof do
    begin
      if Trim(D.FieldByName(FieldName).AsString) <> '' then
        AddItem(C, D.FieldByName(FieldName).AsString);
      D.Next;
    end;
  finally
    D.Free;
  end;
end;

procedure TFrmCadastroBase.AddOptions(C: TComboBox; const FieldName: string);
var
  I: Integer;
begin
  C.Style := csDropDownList;
  if (FieldName = 'Tipo') and (Tab = 0) then C.Style := csDropDown;
  C.Items.Add('');
  if FieldName = 'Veiculo' then AddTableOptions(C, 0, 'Placa')
  else if FieldName = 'Motorista' then AddTableOptions(C, 1, 'Nome')
  else if FieldName = 'Oficina' then AddTableOptions(C, 2, 'Nome')
  else if FieldName = 'Posto' then AddTableOptions(C, 3, 'Nome')
  else if FieldName = 'Servico' then AddTableOptions(C, 4, 'Nome')
  else if FieldName = 'Causa' then AddTableOptions(C, 5, 'Nome')
  else if (FieldName = 'NumeroViagem') and (Tab = 7) then
    AddTableOptions(C, 6, 'Numero')
  else if (FieldName = 'Login') and (Tab = 10) then AddTableOptions(C, 9, 'Login')
  else if (FieldName = 'Tabela') and (Tab = 10) then
    for I := 0 to NT-1 do C.Items.Add(Nomes[I])
  else if (FieldName = 'Curso') and (Tab = 6) then
  begin
    C.Items.Add('Inform' + #225 + 'tica');
    C.Items.Add('Alimentos');
    C.Items.Add('Zootecnia');
    C.Items.Add('Agro');
  end
  else if (FieldName = 'Categoria') and (Tab = 6) then
  begin
    C.Items.Add('Assist' + #234 + 'ncia ao Aluno');
    C.Items.Add('Viagem T' + #233 + 'cnica');
    C.Items.Add('Refeit' + #233 + 'rio');
    C.Items.Add('EJA');
    C.Items.Add('Extens' + #227 + 'o');
    C.Items.Add('Gabinete');
    C.Items.Add('Jogos Estudantis');
    C.Items.Add('Servi' + #231 + 'o de Apoio');
    C.Items.Add('Outros');
  end
  else if (FieldName = 'Tipo') and (Tab = 8) then
  begin
    C.Items.Add('Preventiva');
    C.Items.Add('Corretiva');
  end
  else if (FieldName = 'Tipo') and (Tab = 0) then
  begin
    C.Items.Add(#212 + 'nibus');
    C.Items.Add('Micro-' + #244 + 'nibus');
    C.Items.Add('Caminh' + #227 + 'o');
    C.Items.Add('Van');
    C.Items.Add('Carro');
    C.Items.Add('Outro');
  end
  else if (FieldName = 'IPVA') or (FieldName = 'Seguro') or
    (FieldName = 'KitGas') then
  begin
    C.Items.Add('Pago');
    C.Items.Add('N' + #227 + 'o possui');
    C.Items.Add('Pendente');
  end
  else if FieldName = 'NoPrazo' then
  begin
    C.Items.Add('Sim');
    C.Items.Add('N' + #227 + 'o');
  end
  else if FieldName = 'Nivel' then
  begin
    C.Items.Add('Visualiza' + #231 + #227 + 'o');
    C.Items.Add('Edi' + #231 + #227 + 'o');
    C.Items.Add('Administrador');
    C.Items.Add('Vigilante');
    C.Items.Add('Nenhum');
  end
  else if (FieldName = 'Status') and (Tab = 6) then
  begin
    C.Items.Add('Pendente');
    C.Items.Add('Reservada');
    C.Items.Add('Atendida');
    C.Items.Add('Cancelada');
  end
  else if (FieldName = 'Status') and (Tab = 0) then
  begin
    C.Items.Add('Dispon' + #237 + 'vel');
    C.Items.Add('Reservado');
    C.Items.Add('Em viagem');
    C.Items.Add('Em manuten' + #231 + #227 + 'o');
  end
  else if FieldName = 'Bloqueado' then
  begin
    C.Items.Add('N');
    C.Items.Add('S');
  end
  else if FieldName = 'Combustivel' then
  begin
    C.Items.Add('Diesel');
    C.Items.Add('Gasolina');
    C.Items.Add('Etanol');
    C.Items.Add('GNV');
    C.Items.Add('Flex');
  end;
end;

procedure TFrmCadastroBase.AddFilterOptions(C: TComboBox; FilterIndex: Integer);
begin
  case FilterIndex of
    0:
      begin
        C.Items.Add('Todos os ve' + #237 + 'culos');
        AddTableOptions(C, Tab, 'Veiculo');
      end;
    1:
      begin
        C.Items.Add('Todos os tipos');
        if Tab = 6 then AddTableOptions(C, Tab, 'Categoria')
        else if Tab = 8 then AddTableOptions(C, Tab, 'Tipo')
        else
        begin
          C.Items.Add('Abastecimento');
          C.Items.Add('Ped' + #225 + 'gio');
          C.Items.Add('Multa');
          C.Items.Add('Outros');
        end;
      end;
    2:
      begin
        if Tab = 8 then
        begin
          C.Items.Add('Todas as situa' + #231 + #245 + 'es');
          C.Items.Add('Em aberto');
          C.Items.Add('Conclu' + #237 + 'da');
        end
        else if Tab = 7 then
        begin
          C.Items.Add('Todos os combust' + #237 + 'veis');
          AddTableOptions(C, Tab, 'Combustivel');
        end
        else
        begin
          C.Items.Add('Todas as situa' + #231 + #245 + 'es');
          AddTableOptions(C, Tab, 'Status');
        end;
      end;
    3:
      begin
        if Tab = 6 then
        begin
          C.Items.Add('Todos os cursos');
          AddTableOptions(C, Tab, 'Curso');
        end
        else if Tab = 7 then
        begin
          C.Items.Add('Todos os postos');
          AddTableOptions(C, Tab, 'Posto');
        end
        else
        begin
          C.Items.Add('Todas as oficinas');
          AddTableOptions(C, Tab, 'Oficina');
        end;
      end;
  end;
  if not ((Tab = 8) and (FilterIndex = 2)) then
    AddItem(C, '(N' + #227 + 'o informado)');
end;

procedure TFrmCadastroBase.CreateOperationalFilters(P: TPanel);
var
  Filtros: array[0..3] of TComboBox;
  Rotulos: array[0..3] of string;
  L: TLabel;
  I, Largura, X: Integer;
begin
  Rotulos[0] := 'Ve' + #237 + 'culo';
  if Tab = 6 then Rotulos[1] := 'Categoria da viagem'
  else if Tab = 7 then Rotulos[1] := 'Natureza da despesa'
  else Rotulos[1] := 'Tipo de manuten' + #231 + #227 + 'o';
  if Tab = 6 then Rotulos[2] := 'Situa' + #231 + #227 + 'o da viagem'
  else if Tab = 7 then Rotulos[2] := 'Combust' + #237 + 'vel'
  else Rotulos[2] := 'Situa' + #231 + #227 + 'o da ordem';
  if Tab = 6 then Rotulos[3] := 'Curso'
  else if Tab = 7 then Rotulos[3] := 'Posto'
  else Rotulos[3] := 'Oficina';

  Largura := (ClientWidth - 30) div 4;
  for I := 0 to 3 do
  begin
    X := 12 + I * Largura;
    L := TLabel.Create(Self);
    L.Parent := P;
    L.Caption := Rotulos[I];
    L.Font.Style := [fsBold];
    L.Font.Color := RGB(49, 92, 70);
    L.SetBounds(X, 76, Largura - 8, 16);
    Filtros[I] := TComboBox.Create(Self);
    Filtros[I].Parent := P;
    Filtros[I].Style := csDropDownList;
    Filtros[I].SetBounds(X, 92, Largura - 8, 25);
    AddFilterOptions(Filtros[I], I);
    Filtros[I].ItemIndex := 0;
    Filtros[I].OnChange := FilterChanged;
  end;
  VehicleFilter := Filtros[0];
  TypeFilter := Filtros[1];
  StatusFilter := Filtros[2];
  ContextFilter := Filtros[3];
end;

function TFrmCadastroBase.IsComboField(const FieldName: string): Boolean;
begin
  Result := (FieldName = 'Veiculo') or (FieldName = 'Motorista') or
    (FieldName = 'Oficina') or (FieldName = 'Posto') or
    (FieldName = 'Servico') or (FieldName = 'Causa') or
    ((FieldName = 'Login') and (Tab = 10)) or
    ((FieldName = 'Tabela') and (Tab = 10)) or
    ((FieldName = 'NumeroViagem') and (Tab = 7)) or
    (FieldName = 'Curso') or (FieldName = 'Nivel') or
    (FieldName = 'Bloqueado') or
    ((FieldName = 'Categoria') and (Tab = 6)) or
    ((FieldName = 'Tipo') and (Tab in [0, 8])) or
    (FieldName = 'IPVA') or (FieldName = 'Seguro') or
    (FieldName = 'KitGas') or (FieldName = 'NoPrazo') or
    ((FieldName = 'Status') and (Tab in [0, 6])) or
    (FieldName = 'Combustivel');
end;

procedure TFrmCadastroBase.CreateFieldEditor(F: TField; Y, EditorWidth: Integer;
  var C: TWinControl; var H: Integer);
var
  Combo: TComboBox;
  Picker: TDateTimePicker;
  Memo: TMemo;
  Edit: TEdit;
begin
  if F.DataType in [ftDate, ftDateTime] then
  begin
    Picker := TDateTimePicker.Create(Self);
    Picker.Parent := FieldPanel;
    Picker.ShowCheckbox := True;
    Picker.Checked := False;
    Picker.SetBounds(18, Y, EditorWidth, 27);
    C := Picker;
    H := 64;
  end
  else if IsComboField(F.FieldName) then
  begin
    Combo := TComboBox.Create(Self);
    Combo.Parent := FieldPanel;
    Combo.SetBounds(18, Y, EditorWidth, 27);
    AddOptions(Combo, F.FieldName);
    C := Combo;
    H := 64;
  end
  else if (F.FieldName = 'Motivo') or (F.FieldName = 'Observacoes') then
  begin
    Memo := TMemo.Create(Self);
    Memo.Parent := FieldPanel;
    Memo.ScrollBars := ssVertical;
    Memo.SetBounds(18, Y, EditorWidth, 84);
    C := Memo;
    H := 122;
  end
  else
  begin
    Edit := TEdit.Create(Self);
    Edit.Parent := FieldPanel;
    Edit.SetBounds(18, Y, EditorWidth, 27);
    if F is TStringField then Edit.MaxLength := TStringField(F).Size;
    C := Edit;
    H := 64;
  end;
  C.Anchors := [akLeft, akTop, akRight];
end;

procedure TFrmCadastroBase.CreateEditors;
var
  I, Y, H, EditorWidth: Integer;
  F: TField;
  L, FotoInfo: TLabel;
  C: TWinControl;
  FotoPainel: TPanel;
begin
  EditorWidth := ClientWidth - RecordList.Parent.Width - 36;
  if EditorWidth < 220 then EditorWidth := 220;
  Y := 18;
  if Tab = 0 then
  begin
    FotoPainel := TPanel.Create(Self);
    FotoPainel.Parent := FieldPanel;
    FotoPainel.SetBounds(18, Y, EditorWidth, 100);
    FotoPainel.Anchors := [akLeft, akTop, akRight];
    FotoPainel.BevelOuter := bvLowered;
    FotoPainel.Color := RGB(244, 246, 244);
    PhotoPreview := TImage.Create(Self);
    PhotoPreview.Parent := FotoPainel;
    PhotoPreview.SetBounds(8, 8, 112, 82);
    PhotoPreview.Proportional := True;
    PhotoPreview.Stretch := True;
    PhotoPreview.Center := True;
    BPhoto := Botao(Self, FotoPainel, 'Selecionar imagem',
      132, 15, 150, 30, SelectVehiclePhoto);
    BRemovePhoto := Botao(Self, FotoPainel, 'Remover imagem',
      132, 53, 150, 30, RemoveVehiclePhoto);
    FotoInfo := TLabel.Create(Self);
    FotoInfo.Parent := FotoPainel;
    FotoInfo.Caption := 'JPG, JPEG ou BMP';
    FotoInfo.Font.Name := 'Tahoma';
    FotoInfo.Font.Size := 8;
    FotoInfo.Font.Color := clGray;
    FotoInfo.SetBounds(296, 21, 180, 18);
    Y := 138;
  end;
  SetLength(Editors, T[Tab].FieldCount);
  for I := 0 to T[Tab].FieldCount-1 do
  begin
    F := T[Tab].Fields[I];
    if (F.FieldName = 'ID') or (F.FieldName = 'Hash') then Continue;
    L := TLabel.Create(Self);
    L.Parent := FieldPanel;
    L.Caption := RotuloCampo(Tab, F.FieldName);
    L.Font.Name := 'Tahoma';
    L.Font.Size := 9;
    L.Font.Style := [fsBold];
    L.Font.Color := RGB(49, 92, 70);
    L.SetBounds(18, Y, EditorWidth, 18);
    L.Anchors := [akLeft, akTop, akRight];
    CreateFieldEditor(F, Y + 24, EditorWidth, C, H);
    Editors[I] := C;
    Inc(Y, H);
  end;
end;

procedure TFrmCadastroBase.Build;
var
  HeaderPanel, TopPanel, LeftPanel, BottomPanel: TPanel;
  L, SubTitle, SearchLabel: TLabel;
begin
  PeriodoAtivo := False;
  PendingPhoto := '';
  PhotoChanged := False;
  PhotoWarningShown := False;
  Caption := Nomes[Tab];
  Position := poScreenCenter;
  BorderStyle := bsSizeable;
  ClientWidth := 1050;
  if Screen.Width < 1090 then ClientWidth := Screen.Width - 40;
  if ClientWidth < 760 then ClientWidth := 760;
  ClientHeight := 680;
  if Screen.Height < 760 then ClientHeight := Screen.Height - 80;
  if ClientHeight < 400 then ClientHeight := 400;
  Color := RGB(244, 246, 244);
  Font.Name := 'Tahoma';
  Font.Size := 9;
  HeaderPanel := TPanel.Create(Self);
  HeaderPanel.Parent := Self;
  HeaderPanel.Align := alTop;
  HeaderPanel.Height := 52;
  HeaderPanel.BevelOuter := bvNone;
  HeaderPanel.Color := RGB(49, 92, 70);
  L := TLabel.Create(Self);
  L.Parent := HeaderPanel;
  L.Caption := Nomes[Tab];
  L.Font.Name := 'Tahoma';
  L.Font.Size := 13;
  L.Font.Style := [fsBold];
  L.Font.Color := clWhite;
  L.SetBounds(18, 6, 700, 22);
  SubTitle := TLabel.Create(Self);
  SubTitle.Parent := HeaderPanel;
  SubTitle.Caption := 'Pesquise um registro, selecione-o para consultar ou use Novo para cadastrar.';
  SubTitle.Font.Name := 'Tahoma';
  SubTitle.Font.Size := 8;
  SubTitle.Font.Color := RGB(230, 238, 232);
  SubTitle.SetBounds(20, 31, 850, 16);

  TopPanel := TPanel.Create(Self);
  TopPanel.Parent := Self;
  TopPanel.Align := alTop;
  TopPanel.Height := 50;
  TopPanel.BevelOuter := bvNone;
  TopPanel.Color := RGB(235, 240, 236);
  SearchLabel := TLabel.Create(Self);
  SearchLabel.Parent := TopPanel;
  SearchLabel.Caption := 'Buscar:';
  SearchLabel.Font.Style := [fsBold];
  SearchLabel.Font.Color := RGB(49, 92, 70);
  SearchLabel.SetBounds(12, 15, 45, 18);
  SearchBox := TEdit.Create(Self);
  SearchBox.Parent := TopPanel;
  SearchBox.SetBounds(60, 10, 230, 28);
  SearchBox.OnChange := SearchChanged;
  if Tab in [6, 7, 8] then
  begin
    TopPanel.Height := 118;
    L := TLabel.Create(Self);
    L.Parent := TopPanel;
    L.Caption := 'Per' + #237 + 'odo:';
    L.Font.Style := [fsBold];
    L.SetBounds(12, 51, 50, 18);
    PeriodFrom := TDateTimePicker.Create(Self);
    PeriodFrom.Parent := TopPanel;
    PeriodFrom.Date := EncodeDate(YearOf(Date), 1, 1);
    PeriodFrom.SetBounds(64, 46, 110, 26);
    L := TLabel.Create(Self);
    L.Parent := TopPanel;
    L.Caption := 'at' + #233;
    L.SetBounds(181, 51, 30, 18);
    PeriodTo := TDateTimePicker.Create(Self);
    PeriodTo.Parent := TopPanel;
    PeriodTo.Date := Date;
    PeriodTo.SetBounds(213, 46, 110, 26);
    BApplyPeriod := Botao(Self, TopPanel, 'Aplicar', 329, 43, 72, 30, Filtrar);
    BClearPeriod := Botao(Self, TopPanel, 'Limpar filtros', 406, 43, 100, 30,
      LimparPeriodo);
    CreateOperationalFilters(TopPanel);
  end;

  LeftPanel := TPanel.Create(Self);
  LeftPanel.Parent := Self;
  LeftPanel.Align := alLeft;
  LeftPanel.Width := 305;
  if ClientWidth < 870 then LeftPanel.Width := 245;
  LeftPanel.BevelOuter := bvNone;
  LeftPanel.Color := clWhite;
  ListHeading := TLabel.Create(Self);
  ListHeading.Parent := LeftPanel;
  ListHeading.Align := alTop;
  ListHeading.Caption := '  Registros encontrados';
  ListHeading.Font.Name := 'Tahoma';
  ListHeading.Font.Size := 9;
  ListHeading.Font.Style := [fsBold];
  ListHeading.Font.Color := RGB(49, 92, 70);
  ListHeading.Color := RGB(235, 240, 236);
  ListHeading.Transparent := False;
  ListHeading.AutoSize := False;
  ListHeading.Height := 38;
  ListHeading.Layout := tlCenter;
  RecordList := TListBox.Create(Self);
  RecordList.Parent := LeftPanel;
  RecordList.Align := alClient;
  RecordList.Font.Name := 'Tahoma';
  RecordList.Style := lbOwnerDrawFixed;
  RecordList.ItemHeight := 54;
  if Tab = 0 then
  begin
    RecordList.ItemHeight := 68;
    VehicleImages := TImageList.Create(Self);
    VehicleImages.Width := 52;
    VehicleImages.Height := 42;
    VehicleImageIndexes := TStringList.Create;
  end;
  RecordList.OnDrawItem := DrawRecordItem;
  RecordList.OnClick := SelectRecord;
  IDs := TStringList.Create;
  ListDetails := TStringList.Create;

  FieldPanel := TScrollBox.Create(Self);
  FieldPanel.Parent := Self;
  FieldPanel.Align := alClient;
  FieldPanel.Color := clWhite;
  FieldPanel.VertScrollBar.Tracking := True;
  CreateEditors;

  BottomPanel := TPanel.Create(Self);
  BottomPanel.Parent := Self;
  BottomPanel.Align := alBottom;
  BottomPanel.Height := 56;
  BottomPanel.BevelOuter := bvNone;
  BottomPanel.Color := clWhite;
  BNew := Botao(Self, BottomPanel, 'Novo', 8, 9, 70, 30, NewRecord);
  BEdit := Botao(Self, BottomPanel, 'Editar', 82, 9, 70, 30, EditRecord);
  BSave := Botao(Self, BottomPanel, 'Salvar', 156, 9, 70, 30, SaveRecord);
  BCancel := Botao(Self, BottomPanel, 'Cancelar', 230, 9, 76, 30, CancelRecord);
  BDelete := Botao(Self, BottomPanel, 'Excluir', 310, 9, 72, 30, DeleteRecord);
  if Tab in [6, 7, 8] then
  begin
    if (Tab = 6) and (ClientWidth < 780) then
      BPrintTable := Botao(Self, BottomPanel, 'Tabela', 388, 9, 88, 30, PrintTable)
    else
      BPrintTable := Botao(Self, BottomPanel, 'Imprimir tabela', 388, 9, 100, 30, PrintTable);
  end;
  if Tab = 6 then
  begin
    Botao(Self, BottomPanel, 'Autoriza' + #231 + #227 + 'o',
      494, 9, 130, 30, Autorizacao);
    with Botao(Self, BottomPanel, 'Form. em branco',
      630, 9, 124, 30, Autorizacao) do Tag := 1;
  end;
  if Tab = 9 then
  begin
    L := TLabel.Create(Self);
    L.Parent := BottomPanel;
    L.Caption := 'Nova senha:';
    PasswordEdit := TEdit.Create(Self);
    PasswordEdit.Parent := BottomPanel;
    PasswordEdit.PasswordChar := '*';
    L.SetBounds(394, 16, 75, 18);
    PasswordEdit.SetBounds(472, 12, ClientWidth - 484, 24);
    if PasswordEdit.Width > 220 then PasswordEdit.Width := 220;
  end;

  T[Tab].BeforePost := Validar;
  T[Tab].AfterPost := Gravou;
  T[Tab].AfterDelete := Apagou;
  SetEditing(False);
  RefreshList;
end;

function TFrmCadastroBase.VehiclePhotoFolder: string;
begin
  Result := ExtractFilePath(Banco);
  if Result = '' then Result := Pasta;
  if Result[Length(Result)] <> '\' then Result := Result + '\';
  Result := Result + 'veiculos\';
end;

function TFrmCadastroBase.VehiclePhotoPath(const ID: string): string;
const
  Extensoes: array[0..2] of string = ('.jpg', '.jpeg', '.bmp');
var
  I: Integer;
  Caminho: string;
begin
  Result := '';
  for I := Low(Extensoes) to High(Extensoes) do
  begin
    Caminho := VehiclePhotoFolder + ID + Extensoes[I];
    if FileExists(Caminho) then
    begin
      Result := Caminho;
      Exit;
    end;
  end;
end;

function TFrmCadastroBase.AddVehicleThumbnail(const ID: string): Integer;
var
  Foto: TPicture;
  Miniatura: TBitmap;
  Retangulo: TRect;
  Largura, Altura: Integer;
  Caminho: string;
begin
  Result := -1;
  Caminho := VehiclePhotoPath(ID);
  if Caminho = '' then Exit;
  Foto := TPicture.Create;
  Miniatura := TBitmap.Create;
  try
    try
      Foto.LoadFromFile(Caminho);
      if (Foto.Graphic = nil) or (Foto.Width <= 0) or (Foto.Height <= 0) then
        raise Exception.Create('A imagem n' + #227 + 'o possui dimens' +
          #245 + 'es v' + #225 + 'lidas.');
      Miniatura.Width := VehicleImages.Width;
      Miniatura.Height := VehicleImages.Height;
      Miniatura.PixelFormat := pf24bit;
      Miniatura.Canvas.Brush.Color := clWhite;
      Miniatura.Canvas.FillRect(Rect(0, 0, Miniatura.Width, Miniatura.Height));
      if Foto.Width / Foto.Height > Miniatura.Width / Miniatura.Height then
      begin
        Largura := Miniatura.Width;
        Altura := Round(Miniatura.Width * (Foto.Height / Foto.Width));
      end
      else
      begin
        Altura := Miniatura.Height;
        Largura := Round(Miniatura.Height * (Foto.Width / Foto.Height));
      end;
      if Largura < 1 then Largura := 1;
      if Altura < 1 then Altura := 1;
      Retangulo := Rect((Miniatura.Width - Largura) div 2,
        (Miniatura.Height - Altura) div 2,
        (Miniatura.Width + Largura) div 2,
        (Miniatura.Height + Altura) div 2);
      Miniatura.Canvas.StretchDraw(Retangulo, Foto.Graphic);
      Result := VehicleImages.Add(Miniatura, nil);
    except
      on E: Exception do
      begin
        if not PhotoWarningShown then
        begin
          ShowMessage('N' + #227 + 'o foi poss' + #237 +
            'vel carregar a imagem do ve' + #237 + 'culo "' +
            ID + '": ' + E.Message);
          PhotoWarningShown := True;
        end;
      end;
    end;
  finally
    Miniatura.Free;
    Foto.Free;
  end;
end;

procedure TFrmCadastroBase.LoadVehiclePhoto(const ID: string);
var
  Caminho: string;
begin
  PendingPhoto := VehiclePhotoPath(ID);
  PhotoChanged := False;
  if PhotoPreview = nil then Exit;
  PhotoPreview.Picture.Graphic := nil;
  if PendingPhoto = '' then Exit;
  try
    PhotoPreview.Picture.LoadFromFile(PendingPhoto);
  except
    on E: Exception do
    begin
      Caminho := PendingPhoto;
      PendingPhoto := '';
      if not PhotoWarningShown then
      begin
        ShowMessage('N' + #227 + 'o foi poss' + #237 +
          'vel abrir a imagem "' + Caminho + '": ' + E.Message);
        PhotoWarningShown := True;
      end;
    end;
  end;
end;

procedure TFrmCadastroBase.SelectVehiclePhoto(Sender: TObject);
var
  Dialogo: TOpenDialog;
  Foto: TPicture;
begin
  Dialogo := TOpenDialog.Create(Self);
  Foto := TPicture.Create;
  try
    Dialogo.Title := 'Selecionar imagem do ve' + #237 + 'culo';
    Dialogo.Filter := 'Imagens JPG, JPEG ou BMP|*.jpg;*.jpeg;*.bmp|' +
      'JPEG|*.jpg;*.jpeg|Bitmap|*.bmp';
    Dialogo.Options := [ofFileMustExist, ofPathMustExist];
    if PendingPhoto <> '' then Dialogo.FileName := PendingPhoto;
    if not Dialogo.Execute then Exit;
    try
      Foto.LoadFromFile(Dialogo.FileName);
      if (Foto.Graphic = nil) or (Foto.Width <= 0) or (Foto.Height <= 0) then
        raise Exception.Create('O arquivo n' + #227 + 'o cont' + #233 +
          'm uma imagem v' + #225 + 'lida.');
    except
      on E: Exception do
      begin
        ShowMessage('N' + #227 + 'o foi poss' + #237 +
          'vel abrir a imagem selecionada: ' + E.Message);
        Exit;
      end;
    end;
    PendingPhoto := Dialogo.FileName;
    PhotoChanged := True;
    PhotoPreview.Picture.Assign(Foto);
  finally
    Foto.Free;
    Dialogo.Free;
  end;
end;

procedure TFrmCadastroBase.RemoveVehiclePhoto(Sender: TObject);
begin
  PendingPhoto := '';
  PhotoChanged := True;
  if PhotoPreview <> nil then PhotoPreview.Picture.Graphic := nil;
end;

procedure TFrmCadastroBase.DeleteVehiclePhoto(const ID: string);
const
  Extensoes: array[0..2] of string = ('.jpg', '.jpeg', '.bmp');
var
  I: Integer;
  Caminho: string;
begin
  for I := Low(Extensoes) to High(Extensoes) do
  begin
    Caminho := VehiclePhotoFolder + ID + Extensoes[I];
    if FileExists(Caminho) and not SysUtils.DeleteFile(Caminho) then
      raise Exception.Create('N' + #227 + 'o foi poss' + #237 +
        'vel apagar a imagem ' + Caminho);
  end;
end;

procedure TFrmCadastroBase.SaveVehiclePhoto(const ID: string);
const
  Extensoes: array[0..2] of string = ('.jpg', '.jpeg', '.bmp');
var
  I: Integer;
  Extensao, PastaFotos, Destino, Caminho: string;
begin
  if not PhotoChanged then Exit;
  if ID = '' then
    raise Exception.Create('O ve' + #237 + 'culo precisa ser salvo antes da imagem.');
  if PendingPhoto = '' then
  begin
    DeleteVehiclePhoto(ID);
    PhotoChanged := False;
    Exit;
  end;
  if not FileExists(PendingPhoto) then
    raise Exception.Create('A imagem selecionada n' + #227 + 'o foi encontrada.');
  Extensao := AnsiLowerCase(ExtractFileExt(PendingPhoto));
  if (Extensao <> '.jpg') and (Extensao <> '.jpeg') and
    (Extensao <> '.bmp') then
    raise Exception.Create('Formato de imagem n' + #227 + 'o suportado.');
  PastaFotos := VehiclePhotoFolder;
  if not ForceDirectories(PastaFotos) and not DirectoryExists(PastaFotos) then
    raise Exception.Create('N' + #227 + 'o foi poss' + #237 +
      'vel criar a pasta de imagens.');
  Destino := PastaFotos + ID + Extensao;
  if AnsiCompareText(ExpandFileName(PendingPhoto),
    ExpandFileName(Destino)) <> 0 then
  begin
    if not CopyFile(PChar(PendingPhoto), PChar(Destino), False) then
      raise Exception.Create('N' + #227 + 'o foi poss' + #237 +
        'vel copiar a imagem selecionada.');
  end;
  for I := Low(Extensoes) to High(Extensoes) do
  begin
    Caminho := PastaFotos + ID + Extensoes[I];
    if (AnsiCompareText(Caminho, Destino) <> 0) and FileExists(Caminho) and
      not SysUtils.DeleteFile(Caminho) then
      raise Exception.Create('A imagem anterior n' + #227 +
        'o pode ser substitu' + #237 + 'da: ' + Caminho);
  end;
  PendingPhoto := Destino;
  PhotoChanged := False;
end;

procedure TFrmCadastroBase.RefreshList;
var
  I: Integer;
  D: TDataSet;
  S, CurrentSearch, VehicleID: string;
begin
  CurrentSearch := UpperCase(Trim(SearchBox.Text));
  if Tab = 0 then
  begin
    VehicleImages.Clear;
    VehicleImageIndexes.Clear;
  end;
  RecordList.Items.BeginUpdate;
  IDs.Clear;
  ListDetails.Clear;
  RecordList.Items.Clear;
  D := T[Tab];
  D.DisableControls;
  try
    D.First;
    while not D.Eof do
    begin
      S := '';
      for I := 0 to D.FieldCount-1 do
        if (D.Fields[I].FieldName <> 'Hash') then
          S := S + ' ' + D.Fields[I].AsString;
      if InPeriod(D) and FiltersMatch(D) and ((CurrentSearch = '') or
        (Pos(CurrentSearch, UpperCase(S)) > 0)) then
      begin
        VehicleID := D.FieldByName('ID').AsString;
        IDs.Add(VehicleID);
        RecordList.Items.Add(RecordTitle(D));
        ListDetails.Add(RecordSubtitle(D));
        if Tab = 0 then
          VehicleImageIndexes.Add(IntToStr(AddVehicleThumbnail(VehicleID)));
      end;
      D.Next;
    end;
  finally
    D.EnableControls;
    RecordList.Items.EndUpdate;
  end;
  if IDs.Count > 0 then
  begin
    ListHeading.Caption := Format('  Registros encontrados (%d)', [IDs.Count]);
    RecordList.ItemIndex := 0;
    SelectRecord(nil);
  end
  else
  begin
    ListHeading.Caption := '  Registros encontrados (0)';
    RecordList.Items.Add('');
    CurrentID := '';
    ClearEditors;
    SetEditing(False);
  end;
  RecordList.Enabled := not IsNew and (IDs.Count > 0);
end;

function TFrmCadastroBase.InPeriod(D: TDataSet): Boolean;
var
  F: TField;
begin
  Result := True;
  if PeriodoAtivo and (Tab in [6, 7, 8]) then
  begin
    if Tab = 6 then F := D.FieldByName('Inicio')
    else if Tab = 7 then F := D.FieldByName('Data')
    else F := D.FieldByName('Entrada');
    Result := not F.IsNull and (F.AsDateTime >= DIni) and
      (F.AsDateTime < DFim + 1);
  end;
end;

function TFrmCadastroBase.FiltersMatch(D: TDataSet): Boolean;
var
  Veiculo, Tipo, Situacao, Contexto, NaoInformado: string;
  F: TField;
  function Selecao(C: TComboBox): string;
  begin
    Result := '';
    if (C <> nil) and (C.ItemIndex > 0) then Result := C.Text;
  end;
  function Corresponde(const Valor: string; Campo: TField): Boolean;
  begin
    if Valor = '' then Result := True
    else if TextoIgual(Valor, NaoInformado) then
      Result := Campo.IsNull or (Trim(Campo.AsString) = '')
    else
      Result := TextoIgual(Valor, Campo.AsString);
  end;
  function TemDadosDeAbastecimento: Boolean;
  begin
    Result := (D.FieldByName('Litros').AsFloat > 0) or
      (D.FieldByName('ValorLitro').AsFloat > 0) or
      (Trim(D.FieldByName('Combustivel').AsString) <> '') or
      (Trim(D.FieldByName('Posto').AsString) <> '');
  end;
begin
  Result := True;
  if not (Tab in [6, 7, 8]) then Exit;

  NaoInformado := '(N' + #227 + 'o informado)';
  Veiculo := Selecao(VehicleFilter);
  Tipo := Selecao(TypeFilter);
  Situacao := Selecao(StatusFilter);
  Contexto := Selecao(ContextFilter);

  if Veiculo <> '' then
  begin
    F := D.FieldByName('Veiculo');
    if not Corresponde(Veiculo, F) then
    begin
      Result := False;
      Exit;
    end;
  end;

  if Tipo <> '' then
  begin
    if Tab = 6 then
      F := D.FieldByName('Categoria')
    else if Tab = 8 then
      F := D.FieldByName('Tipo')
    else
    begin
      Result := False;
      if TextoIgual(Tipo, 'Abastecimento') then
        Result := TemDadosDeAbastecimento
      else if TextoIgual(Tipo, 'Ped' + #225 + 'gio') then
        Result := D.FieldByName('Pedagio').AsFloat <> 0
      else if TextoIgual(Tipo, 'Multa') then
        Result := D.FieldByName('Multa').AsFloat <> 0
      else if TextoIgual(Tipo, 'Outros') then
        Result := D.FieldByName('Outros').AsFloat <> 0
      else if TextoIgual(Tipo, NaoInformado) then
        Result := not TemDadosDeAbastecimento and
          (D.FieldByName('Pedagio').AsFloat = 0) and
          (D.FieldByName('Multa').AsFloat = 0) and
          (D.FieldByName('Outros').AsFloat = 0);
      if not Result then Exit;
      F := nil;
    end;
    if (F <> nil) and not Corresponde(Tipo, F) then
    begin
      Result := False;
      Exit;
    end;
  end;

  if Situacao <> '' then
  begin
    if Tab = 6 then
      F := D.FieldByName('Status')
    else if Tab = 7 then
      F := D.FieldByName('Combustivel')
    else
    begin
      Result := TextoIgual(Situacao, 'Em aberto') and
        D.FieldByName('Liberacao').IsNull;
      if TextoIgual(Situacao, 'Conclu' + #237 + 'da') then
        Result := not D.FieldByName('Liberacao').IsNull;
      if not Result then Exit;
      F := nil;
    end;
    if (F <> nil) and not Corresponde(Situacao, F) then
    begin
      Result := False;
      Exit;
    end;
  end;

  if Contexto <> '' then
  begin
    if Tab = 6 then F := D.FieldByName('Curso')
    else if Tab = 7 then F := D.FieldByName('Posto')
    else F := D.FieldByName('Oficina');
    Result := Corresponde(Contexto, F);
  end;
end;

function TFrmCadastroBase.RecordTitle(D: TDataSet): string;
var
  F: TField;
begin
  Result := '';
  F := D.FindField('Placa');
  if F = nil then F := D.FindField('Numero');
  if F = nil then F := D.FindField('Nome');
  if F = nil then F := D.FindField('Inicio');
  if F = nil then F := D.FindField('Data');
  if F = nil then F := D.Fields[1];
  Result := F.AsString;
  if D.FindField('Modelo') <> nil then
    Result := Result + ' ' + D.FieldByName('Modelo').AsString;
  if D.FindField('Veiculo') <> nil then
    Result := Result + ' - ' + D.FieldByName('Veiculo').AsString;
end;

function TFrmCadastroBase.RecordSubtitle(D: TDataSet): string;
var
  F: TField;
  S: string;
  Valor: Double;
  function Campo(const Nome: string): string;
  var
    CampoAtual: TField;
  begin
    Result := '';
    CampoAtual := D.FindField(Nome);
    if (CampoAtual <> nil) and not CampoAtual.IsNull then
      Result := Trim(CampoAtual.AsString);
  end;
  function Juntar(const A, B: string): string;
  begin
    if A = '' then Result := B
    else if B = '' then Result := A
    else Result := A + '  |  ' + B;
  end;
begin
  case Tab of
    0:
      begin
        S := Campo('Tipo');
        S := Juntar(S, Campo('Status'));
        F := D.FindField('KmAtual');
        if (F <> nil) and not F.IsNull then
          S := Juntar(S, FormatFloat('#,##0', F.AsFloat) + ' km');
        Result := S;
      end;
    1:
      Result := Juntar(Campo('Categoria'), Campo('Telefone'));
    2:
      Result := Juntar(Campo('Contato'), Campo('Telefone'));
    3:
      Result := 'Posto de abastecimento';
    4:
      Result := 'Servi' + #231 + 'o cadastrado';
    5:
      Result := 'Causa cadastrada';
    6:
      begin
        F := D.FindField('Inicio');
        if (F <> nil) and not F.IsNull then
          S := FormatDateTime('dd/mm/yyyy', F.AsDateTime)
        else S := '';
        Result := Juntar(S, Campo('Veiculo'));
        Result := Juntar(Result, Campo('Motorista'));
        Result := Juntar(Result, Campo('Categoria'));
        Result := Juntar(Result, Campo('Status'));
        Result := Juntar(Result, Campo('Destino'));
      end;
    7:
      begin
        F := D.FindField('Data');
        if (F <> nil) and not F.IsNull then
          S := FormatDateTime('dd/mm/yyyy', F.AsDateTime)
        else S := '';
        F := D.FindField('Litros');
        if F <> nil then Valor := F.AsFloat * D.FieldByName('ValorLitro').AsFloat
        else Valor := 0;
        Valor := Valor + D.FieldByName('Pedagio').AsFloat +
          D.FieldByName('Multa').AsFloat + D.FieldByName('Outros').AsFloat;
        S := Juntar(S, Campo('Veiculo'));
        S := Juntar(S, Campo('Combustivel'));
        if F <> nil then
          if F.AsFloat > 0 then
            S := Juntar(S, FormatFloat('#,##0.00', F.AsFloat) + ' L');
        S := Juntar(S, Campo('Posto'));
        if not D.FieldByName('NumeroViagem').IsNull then
          S := Juntar(S, 'Viagem ' + Campo('NumeroViagem'));
        Result := Juntar(S, 'R$ ' + FormatFloat('#,##0.00', Valor));
      end;
    8:
      begin
        F := D.FindField('Entrada');
        if (F <> nil) and not F.IsNull then
          S := FormatDateTime('dd/mm/yyyy', F.AsDateTime)
        else S := '';
        if Campo('Liberacao') = '' then S := Juntar(S, 'Em aberto')
        else S := Juntar(S, 'Conclu' + #237 + 'da');
        S := Juntar(S, Campo('Tipo'));
        S := Juntar(S, Campo('Servico'));
        S := Juntar(S, Campo('Oficina'));
        Result := Juntar(S, 'R$ ' + FormatFloat('#,##0.00',
          D.FieldByName('Valor').AsFloat));
      end;
    9:
      begin
        S := Campo('Nivel');
        if Campo('Bloqueado') = 'S' then S := Juntar(S, 'Bloqueado')
        else S := Juntar(S, 'Ativo');
        Result := S;
      end;
    10:
      Result := Juntar(Campo('Tabela'), Campo('Nivel'));
    11:
      Result := Juntar(Campo('DataHora'), Campo('Login'));
  else
    Result := '';
  end;
end;

procedure TFrmCadastroBase.SearchChanged(Sender: TObject);
begin
  if not IsNew then RefreshList;
end;

procedure TFrmCadastroBase.DrawRecordItem(Control: TWinControl; Index: Integer;
  Rect: TRect; State: TOwnerDrawState);
var
  Lista: TListBox;
  Area, AreaID: TRect;
  CorTexto, CorDetalhe: TColor;
  Titulo, Detalhe, Identificador: string;
  IndiceImagem, Deslocamento: Integer;
begin
  Lista := TListBox(Control);
  Lista.Canvas.Font.Name := 'Tahoma';
  Lista.Canvas.Brush.Style := bsSolid;
  if Index >= ListDetails.Count then
  begin
    Lista.Canvas.Brush.Color := clWhite;
    Lista.Canvas.Font.Size := 9;
    Lista.Canvas.Font.Style := [fsBold];
    Lista.Canvas.Font.Color := clGray;
    Lista.Canvas.FillRect(Rect);
    Titulo := 'Nenhum registro encontrado';
    Area := Rect;
    Area.Top := Rect.Top + 7;
    Area.Bottom := Rect.Top + 27;
    DrawText(Lista.Canvas.Handle, PChar(Titulo), Length(Titulo), Area,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_END_ELLIPSIS);
    Titulo := 'Revise a busca e os filtros';
    Area.Top := Rect.Top + 27;
    Area.Bottom := Rect.Bottom - 4;
    Lista.Canvas.Font.Size := 8;
    Lista.Canvas.Font.Style := [];
    DrawText(Lista.Canvas.Handle, PChar(Titulo), Length(Titulo), Area,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_END_ELLIPSIS);
    Exit;
  end;
  if odSelected in State then
  begin
    Lista.Canvas.Brush.Color := clHighlight;
    CorTexto := clHighlightText;
    CorDetalhe := clHighlightText;
  end
  else
  begin
    if (Index mod 2) = 0 then Lista.Canvas.Brush.Color := clWhite
    else Lista.Canvas.Brush.Color := $00F7F7F7;
    CorTexto := clWindowText;
    CorDetalhe := clGray;
  end;
  Lista.Canvas.FillRect(Rect);
  Deslocamento := 0;
  if Tab = 0 then
  begin
    IndiceImagem := -1;
    if Index < VehicleImageIndexes.Count then
      IndiceImagem := StrToIntDef(VehicleImageIndexes[Index], -1);
    if (IndiceImagem >= 0) and (VehicleImages <> nil) then
      VehicleImages.Draw(Lista.Canvas, Rect.Left + 8,
        Rect.Top + (Rect.Bottom - Rect.Top - VehicleImages.Height) div 2,
        IndiceImagem, True)
    else
    begin
      Area := Rect;
      Area.Left := Rect.Left + 8;
      Area.Right := Area.Left + 52;
      Area.Top := Rect.Top + (Rect.Bottom - Rect.Top - 42) div 2;
      Area.Bottom := Area.Top + 42;
      Lista.Canvas.Brush.Color := RGB(235, 240, 236);
      Lista.Canvas.Pen.Color := RGB(210, 218, 212);
      Lista.Canvas.Rectangle(Area);
      Lista.Canvas.Font.Size := 7;
      Lista.Canvas.Font.Style := [];
      Lista.Canvas.Font.Color := clGray;
      Titulo := 'Sem imagem';
      DrawText(Lista.Canvas.Handle, PChar(Titulo), Length(Titulo), Area,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    end;
    Deslocamento := 60;
  end;
  Area := Rect;
  Inc(Area.Left, 10 + Deslocamento);
  Dec(Area.Right, 8);
  Area.Top := Rect.Top + 7;
  Area.Bottom := Rect.Top + 26;
  Titulo := Lista.Items[Index];
  AreaID := Area;
  AreaID.Left := Rect.Right - 48;
  Area.Right := AreaID.Left - 6;
  Lista.Canvas.Font.Size := 9;
  Lista.Canvas.Font.Style := [fsBold];
  Lista.Canvas.Font.Color := CorTexto;
  DrawText(Lista.Canvas.Handle, PChar(Titulo), Length(Titulo), Area,
    DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_END_ELLIPSIS);
  Identificador := '#' + IDs[Index];
  Lista.Canvas.Font.Size := 8;
  Lista.Canvas.Font.Style := [];
  Lista.Canvas.Font.Color := CorDetalhe;
  DrawText(Lista.Canvas.Handle, PChar(Identificador), Length(Identificador),
    AreaID, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
  Detalhe := ListDetails[Index];
  Area.Right := Rect.Right - 8;
  Area.Top := Rect.Top + 27;
  Area.Bottom := Rect.Bottom - 4;
  Lista.Canvas.Font.Size := 8;
  Lista.Canvas.Font.Style := [];
  Lista.Canvas.Font.Color := CorDetalhe;
  DrawText(Lista.Canvas.Handle, PChar(Detalhe), Length(Detalhe), Area,
    DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_END_ELLIPSIS);
  Lista.Canvas.Pen.Color := $00E6E6E6;
  Lista.Canvas.MoveTo(Rect.Left + 10, Rect.Bottom - 1);
  Lista.Canvas.LineTo(Rect.Right - 8, Rect.Bottom - 1);
end;

procedure TFrmCadastroBase.SelectRecord(Sender: TObject);
begin
  if (RecordList.ItemIndex < 0) or (RecordList.ItemIndex >= IDs.Count) then Exit;
  CurrentID := IDs[RecordList.ItemIndex];
  LoadRecord;
end;

procedure TFrmCadastroBase.LoadRecord;
var
  I: Integer;
  F: TField;
  V: string;
  C: TWinControl;
  Combo: TComboBox;
  Picker: TDateTimePicker;
begin
  if not T[Tab].Locate('ID', StrToInt(CurrentID), []) then Exit;
  for I := 0 to T[Tab].FieldCount-1 do
  begin
    C := Editors[I];
    if C = nil then Continue;
    F := T[Tab].Fields[I];
    if C is TDateTimePicker then
    begin
      Picker := TDateTimePicker(C);
      Picker.Checked := not F.IsNull;
      if not F.IsNull then Picker.Date := F.AsDateTime;
    end
    else if C is TComboBox then
    begin
      Combo := TComboBox(C);
      V := F.AsString;
      if (V <> '') and (Combo.Items.IndexOf(V) < 0) then Combo.Items.Add(V);
      Combo.ItemIndex := Combo.Items.IndexOf(V);
    end
    else if C is TMemo then
      TMemo(C).Lines.Text := F.AsString
    else if C is TEdit then
      TEdit(C).Text := F.AsString;
  end;
  if PasswordEdit <> nil then PasswordEdit.Clear;
  FieldPanel.VertScrollBar.Position := 0;
  if Tab = 0 then LoadVehiclePhoto(CurrentID);
  IsNew := False;
  SetEditing(False);
end;

procedure TFrmCadastroBase.ClearEditors;
var
  I: Integer;
  C: TWinControl;
begin
  for I := 0 to High(Editors) do
  begin
    C := Editors[I];
    if C = nil then Continue;
    if C is TDateTimePicker then TDateTimePicker(C).Checked := False
    else if C is TComboBox then TComboBox(C).ItemIndex := 0
    else if C is TMemo then TMemo(C).Clear
    else if C is TEdit then TEdit(C).Clear;
  end;
  if PasswordEdit <> nil then PasswordEdit.Clear;
  FieldPanel.VertScrollBar.Position := 0;
  if Tab = 0 then
  begin
    PendingPhoto := '';
    PhotoChanged := False;
    if PhotoPreview <> nil then PhotoPreview.Picture.Graphic := nil;
  end;
end;

function TFrmCadastroBase.CanWriteField(const FieldName: string): Boolean;
begin
  Result := (Perm = 'Administrador') or EhEdicao(Perm);
  if (Tab = 0) and (FieldName = 'KmL') then Result := False;
  if (Tab = 6) and (FieldName = 'Numero') then Result := False;
  if Perm = 'Vigilante' then
    Result := (Tab = 6) and
      (Pos(',' + FieldName + ',', ',Saida,Retorno,KmIni,KmFim,Vigilante,') > 0);
end;

function TFrmCadastroBase.CanEditRecord: Boolean;
begin
  Result := (Perm = 'Administrador') or EhEdicao(Perm) or
    ((Perm = 'Vigilante') and (Tab = 6));
end;

procedure TFrmCadastroBase.SetEditing(Value: Boolean);
var
  I: Integer;
  C: TWinControl;
  Writable: Boolean;
begin
  for I := 0 to High(Editors) do
  begin
    C := Editors[I];
    if C = nil then Continue;
    Writable := Value and CanWriteField(T[Tab].Fields[I].FieldName);
    if C is TEdit then
    begin
      TEdit(C).ReadOnly := not Writable;
      C.Enabled := True;
    end
    else
      C.Enabled := Writable;
  end;
  if PasswordEdit <> nil then
    PasswordEdit.Enabled := Value and (Perm = 'Administrador');
  if BPhoto <> nil then BPhoto.Enabled := Value and CanEditRecord;
  if BRemovePhoto <> nil then BRemovePhoto.Enabled := Value and CanEditRecord;
  BNew.Enabled := not Value and
    ((Perm = 'Administrador') or EhEdicao(Perm));
  BEdit.Enabled := not Value and (CurrentID <> '') and CanEditRecord;
  BSave.Enabled := Value and CanEditRecord;
  BCancel.Enabled := Value;
  BDelete.Enabled := not Value and (CurrentID <> '') and
    ((Perm = 'Administrador') or EhEdicao(Perm));
  if Tab = 11 then
  begin
    BNew.Enabled := False;
    BEdit.Enabled := False;
    BSave.Enabled := False;
    BDelete.Enabled := False;
  end;
  SearchBox.Enabled := not Value;
  RecordList.Enabled := not Value and (IDs.Count > 0);
  if PeriodFrom <> nil then PeriodFrom.Enabled := not Value;
  if PeriodTo <> nil then PeriodTo.Enabled := not Value;
  if VehicleFilter <> nil then VehicleFilter.Enabled := not Value;
  if TypeFilter <> nil then TypeFilter.Enabled := not Value;
  if StatusFilter <> nil then StatusFilter.Enabled := not Value;
  if ContextFilter <> nil then ContextFilter.Enabled := not Value;
  if BApplyPeriod <> nil then BApplyPeriod.Enabled := not Value;
  if BClearPeriod <> nil then BClearPeriod.Enabled := not Value;
  if BPrintTable <> nil then BPrintTable.Enabled := not Value;
end;

procedure TFrmCadastroBase.SaveEditorValue(F: TField; C: TWinControl);
var
  S: string;
  X: Double;
  N: Integer;
begin
  if C is TDateTimePicker then
  begin
    if TDateTimePicker(C).Checked then
      F.AsDateTime := TDateTimePicker(C).Date
    else
      F.Clear;
  end
  else if C is TComboBox then
  begin
    S := TComboBox(C).Text;
    if S = '' then F.Clear else F.AsString := S;
  end
  else if C is TMemo then
  begin
    S := TMemo(C).Lines.Text;
    if S = '' then F.Clear else F.AsString := S;
  end
  else if C is TEdit then
  begin
    S := Trim(TEdit(C).Text);
    if S = '' then
      F.Clear
    else if F.DataType in [ftSmallint, ftInteger, ftWord] then
    begin
      if not TryStrToInt(S, N) then
        raise Exception.Create('Valor inteiro inv' + #225 + 'lido em ' +
          F.FieldName + ': ' + S);
      F.AsInteger := N;
    end
    else if F.DataType in [ftFloat, ftCurrency, ftBCD] then
    begin
      if not TryStrToFloat(S, X) then
        raise Exception.Create('Valor num' + #233 + 'rico inv' + #225 +
          'lido em ' + F.FieldName + ': ' + S);
      F.AsFloat := X;
    end
    else
      F.AsString := S;
  end;
end;

procedure TFrmCadastroBase.NewRecord(Sender: TObject);
begin
  IsNew := True;
  CurrentID := '';
  ClearEditors;
  SetEditing(True);
end;

procedure TFrmCadastroBase.EditRecord(Sender: TObject);
begin
  if (CurrentID = '') or not CanEditRecord then Exit;
  IsNew := False;
  SetEditing(True);
end;

procedure TFrmCadastroBase.SaveRecord(Sender: TObject);
var
  I: Integer;
  F: TField;
  C: TWinControl;
  S, SavedID, SavedPhoto, PhotoError: string;
begin
  SavedID := CurrentID;
  SavedPhoto := PendingPhoto;
  PhotoError := '';
  PreviousVehicle := '';
  try
    if IsNew then T[Tab].Append
    else
    begin
      if not T[Tab].Locate('ID', StrToInt(CurrentID), []) then
        raise Exception.Create('O registro selecionado nao foi encontrado.');
      if Tab in [6, 7] then
        PreviousVehicle := T[Tab].FieldByName('Veiculo').AsString;
      T[Tab].Edit;
    end;
    for I := 0 to T[Tab].FieldCount-1 do
    begin
      C := Editors[I];
      if C = nil then Continue;
      F := T[Tab].Fields[I];
      if not CanWriteField(F.FieldName) then Continue;
      SaveEditorValue(F, C);
    end;
    if Tab = 9 then
    begin
      S := Trim(PasswordEdit.Text);
      if IsNew and (S = '') then
        raise Exception.Create('Informe uma senha para o novo usu' + #225 + 'rio.');
      if S <> '' then T[9].FieldByName('Hash').AsString := Hash(S);
    end;
    T[Tab].Post;
    SavedID := T[Tab].FieldByName('ID').AsString;
    if (Tab = 0) and PhotoChanged then
      try
        SaveVehiclePhoto(SavedID);
      except
        on E: Exception do PhotoError := E.Message;
      end;
    IsNew := False;
    CurrentID := SavedID;
    SetEditing(False);
    RefreshList;
    if (SavedID <> '') and T[Tab].Locate('ID', StrToInt(SavedID), []) then
    begin
      CurrentID := SavedID;
      LoadRecord;
    end;
    if PhotoError <> '' then
    begin
      PendingPhoto := SavedPhoto;
      PhotoChanged := True;
      if (PhotoPreview <> nil) and FileExists(PendingPhoto) then
        try
          PhotoPreview.Picture.LoadFromFile(PendingPhoto);
        except
          on E: Exception do
            PhotoError := PhotoError + ' A imagem tamb' + #233 +
              'm n' + #227 + 'o pode ser exibida: ' + E.Message;
        end;
      ShowMessage('O ve' + #237 + 'culo foi salvo, mas a imagem n' + #227 +
        'o foi gravada: ' + PhotoError);
    end;
  except
    on E: Exception do
    begin
      if T[Tab].State in dsEditModes then T[Tab].Cancel;
      IsNew := SavedID = '';
      SetEditing(True);
      ShowMessage('N' + #227 + 'o foi poss' + #237 + 'vel salvar: ' + E.Message);
    end;
  end;
end;

procedure TFrmCadastroBase.CancelRecord(Sender: TObject);
begin
  if IsNew then
  begin
    IsNew := False;
    SetEditing(False);
    RefreshList;
  end
  else if CurrentID <> '' then
    LoadRecord
  else
  begin
    IsNew := False;
    SetEditing(False);
    RefreshList;
  end;
end;

procedure TFrmCadastroBase.DeleteRecord(Sender: TObject);
var
  VeiculoAnterior: string;
  VeiculoExcluido, PlacaExcluida, ErroFoto: string;
  Despesas: TADODataSet;
  Referencias: TADODataSet;
  NumeroViagem, I: Integer;
begin
  if CurrentID = '' then Exit;
  if MessageDlg('Excluir o registro selecionado?', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then Exit;
  try
    VeiculoAnterior := '';
    VeiculoExcluido := '';
    PlacaExcluida := '';
    ErroFoto := '';
    if T[Tab].Locate('ID', StrToInt(CurrentID), []) then
    begin
      if Tab = 0 then
      begin
        VeiculoExcluido := CurrentID;
        PlacaExcluida := T[0].FieldByName('Placa').AsString;
        for I := 6 to 8 do
        begin
          Referencias := Copia(I);
          try
            Referencias.First;
            while not Referencias.Eof do
            begin
              if TextoIgual(Referencias.FieldByName('Veiculo').AsString,
                PlacaExcluida) then
                raise Exception.Create('N' + #227 + 'o ' + #233 +
                  ' poss' + #237 + 'vel excluir o ve' + #237 +
                  'culo: h' + #225 +
                  ' viagens, despesas ou manuten' + #231 + #245 +
                  'es vinculadas. Mantenha o cadastro para preservar o hist' +
                  #243 + 'rico.');
              Referencias.Next;
            end;
          finally
            Referencias.Free;
          end;
        end;
      end;
      if Tab in [6, 7] then
        VeiculoAnterior := T[Tab].FieldByName('Veiculo').AsString;
      if Tab = 6 then
      begin
        NumeroViagem := T[6].FieldByName('Numero').AsInteger;
        Despesas := Copia(7);
        try
          Despesas.First;
          while not Despesas.Eof do
          begin
            if not Despesas.FieldByName('NumeroViagem').IsNull and
              (Despesas.FieldByName('NumeroViagem').AsInteger = NumeroViagem) then
              raise Exception.Create('Remova ou desvincule as despesas antes de excluir a viagem.');
            Despesas.Next;
          end;
        finally
          Despesas.Free;
        end;
      end;
      T[Tab].Delete;
    end;
    if (Tab = 0) and (VeiculoExcluido <> '') then
      try
        DeleteVehiclePhoto(VeiculoExcluido);
      except
        on E: Exception do ErroFoto := E.Message;
      end;
    if (VeiculoAnterior <> '') and (Tab in [6, 7]) then
      try
        AtualizarMediaKmL(VeiculoAnterior);
      except
        on E: Exception do
          ShowMessage('Registro exclu' + #237 + 'do. O consumo m' + #233 +
            'dio n' + #227 + 'o foi atualizado: ' +
            E.Message);
      end;
    RefreshList;
    if ErroFoto <> '' then
      ShowMessage('Ve' + #237 + 'culo exclu' + #237 + 'do, mas n' + #227 +
        'o foi poss' + #237 + 'vel remover sua imagem: ' + ErroFoto);
  except
    on E: Exception do ShowMessage('N' + #227 + 'o foi poss' + #237 +
      'vel excluir: ' + E.Message);
  end;
end;

procedure TFrmCadastroBase.Filtrar(Sender: TObject);
var
  Ini, Fim: TDateTime;
begin
  Ini := PeriodFrom.Date;
  Fim := PeriodTo.Date;
  if Ini > Fim then
  begin
    ShowMessage('A data inicial deve ser anterior ' + #224 + ' data final.');
    Exit;
  end;
  DIni := Ini;
  DFim := Fim;
  PeriodoAtivo := True;
  RefreshList;
end;

procedure TFrmCadastroBase.LimparPeriodo(Sender: TObject);
begin
  PeriodoAtivo := False;
  PeriodFrom.Date := EncodeDate(YearOf(Date), 1, 1);
  PeriodTo.Date := Date;
  SearchBox.OnChange := nil;
  SearchBox.Clear;
  SearchBox.OnChange := SearchChanged;
  if VehicleFilter <> nil then VehicleFilter.OnChange := nil;
  if TypeFilter <> nil then TypeFilter.OnChange := nil;
  if StatusFilter <> nil then StatusFilter.OnChange := nil;
  if ContextFilter <> nil then ContextFilter.OnChange := nil;
  if VehicleFilter <> nil then VehicleFilter.ItemIndex := 0;
  if TypeFilter <> nil then TypeFilter.ItemIndex := 0;
  if StatusFilter <> nil then StatusFilter.ItemIndex := 0;
  if ContextFilter <> nil then ContextFilter.ItemIndex := 0;
  if VehicleFilter <> nil then VehicleFilter.OnChange := FilterChanged;
  if TypeFilter <> nil then TypeFilter.OnChange := FilterChanged;
  if StatusFilter <> nil then StatusFilter.OnChange := FilterChanged;
  if ContextFilter <> nil then ContextFilter.OnChange := FilterChanged;
  RefreshList;
end;

procedure TFrmCadastroBase.FilterChanged(Sender: TObject);
begin
  if not IsNew then RefreshList;
end;

procedure TFrmCadastroBase.Validar(D: TDataSet);
var
  C: TADODataSet;
  A, B: string;
  M: Integer;
  KmIni, KmFim: Double;
  function S(const N: string): string;
  begin
    Result := D.FieldByName(N).AsString;
  end;
  function Momento(X: TDataSet; const Dia, Hora, Padrao: string): string;
  var
    H: string;
  begin
    H := Trim(X.FieldByName(Hora).AsString);
    if H = '' then H := Padrao;
    if Length(H) = 4 then H := '0' + H;
    Delete(H, 3, 1);
    Result := FormatDateTime('yyyymmdd', X.FieldByName(Dia).AsDateTime) + H;
  end;
  function FimMomento(X: TDataSet): string;
  begin
    if (Trim(X.FieldByName('Saida').AsString) <> '') and
      (Trim(X.FieldByName('Retorno').AsString) = '') then
      Result := '999912312359'
    else if X.FieldByName('Termino').IsNull then
      Result := Momento(X, 'Inicio', 'Retorno', '23:59')
    else
      Result := Momento(X, 'Termino', 'Retorno', '23:59');
  end;
  function HoraValida(const H: string): Boolean;
  var
    HH, MM: Integer;
    S: string;
  begin
    Result := True;
    if Trim(H) = '' then Exit;
    S := Trim(H);
    if (Length(S) = 4) and (S[2] = ':') then S := '0' + S;
    Result := (Length(S) = 5) and (S[3] = ':') and
      TryStrToInt(Copy(S, 1, 2), HH) and TryStrToInt(Copy(S, 4, 2), MM) and
      (HH >= 0) and (HH <= 23) and (MM >= 0) and (MM <= 59);
  end;
begin
  if Tab = 7 then
  begin
    if D.FieldByName('Data').IsNull or (S('Veiculo') = '') then
      raise Exception.Create('Informe o ve' + #237 + 'culo e a data da despesa.');
    if not T[0].Locate('Placa', S('Veiculo'), [loCaseInsensitive]) then
      raise Exception.Create('Selecione um ve' + #237 + 'culo cadastrado.');
    if not D.FieldByName('NumeroViagem').IsNull then
    begin
      if not T[6].Locate('Numero', D.FieldByName('NumeroViagem').AsInteger, []) then
        raise Exception.Create('Selecione uma viagem cadastrada.');
      if not TextoIgual(T[6].FieldByName('Veiculo').AsString, S('Veiculo')) then
        raise Exception.Create('A viagem vinculada deve pertencer ao mesmo ve' +
          #237 + 'culo da despesa.');
    end;
    Exit;
  end;
  if Tab = 8 then
  begin
    if (S('Veiculo') = '') or (S('Servico') = '') or
      D.FieldByName('Entrada').IsNull then
      raise Exception.Create('Informe ve' + #237 + 'culo, data de entrada e servi' + #231 + 'o.');
    if not T[0].Locate('Placa', S('Veiculo'), [loCaseInsensitive]) then
      raise Exception.Create('Selecione um ve' + #237 + 'culo cadastrado.');
    if not D.FieldByName('Liberacao').IsNull and
      (D.FieldByName('Liberacao').AsDateTime < D.FieldByName('Entrada').AsDateTime) then
      raise Exception.Create('A libera' + #231 + #227 + 'o n' + #227 + 'o pode ser anterior ' + #224 + ' entrada.');
    Exit;
  end;
  if Tab <> 6 then Exit;
  if (S('Veiculo') = '') or (S('Motorista') = '') or
    D.FieldByName('Inicio').IsNull then
    raise Exception.Create('Informe ve' + #237 + 'culo, motorista e data de in' + #237 + 'cio.');
  if not HoraValida(S('Saida')) or not HoraValida(S('Retorno')) then
    raise Exception.Create('Informe os horarios no formato HH:MM.');
  if not T[0].Locate('Placa', S('Veiculo'), [loCaseInsensitive]) then
    raise Exception.Create('Selecione um ve' + #237 + 'culo cadastrado.');
  if not T[1].Locate('Nome', S('Motorista'), [loCaseInsensitive]) then
    raise Exception.Create('Selecione um motorista cadastrado.');
  if D.FieldByName('Termino').IsNull then
    D.FieldByName('Termino').AsDateTime := D.FieldByName('Inicio').AsDateTime;
  if S('Status') = '' then D.FieldByName('Status').AsString := 'Pendente';
  if (not D.FieldByName('KmIni').IsNull) and (not D.FieldByName('KmFim').IsNull) then
  begin
    KmIni := D.FieldByName('KmIni').AsFloat;
    KmFim := D.FieldByName('KmFim').AsFloat;
    if KmFim < KmIni then
      ShowMessage('Aviso: km final menor que o inicial. O registro ser' + #225 + ' salvo.');
  end;
  if S('Status') = 'Cancelada' then Exit;
  if D.FieldByName('Numero').IsNull or (S('Numero') = '') then
  begin
    M := 0;
    C := Copia(6);
    try
      C.First;
      while not C.Eof do
      begin
        if C.FieldByName('Numero').AsInteger > M then
          M := C.FieldByName('Numero').AsInteger;
        C.Next;
      end;
    finally
      C.Free;
    end;
    D.FieldByName('Numero').AsInteger := M + 1;
  end;
  C := Copia(8);
  try
    C.First;
    while not C.Eof do
    begin
      if TextoIgual(C.FieldByName('Veiculo').AsString, S('Veiculo')) and
        C.FieldByName('Liberacao').IsNull and (S('Status') <> 'Atendida') and
        (C.FieldByName('Entrada').IsNull or
         (C.FieldByName('Entrada').AsDateTime <= D.FieldByName('Inicio').AsDateTime)) then
        raise Exception.Create('Ve' + #237 + 'culo em manuten' + #231 + #227 + 'o: reserva bloqueada.');
      C.Next;
    end;
  finally
    C.Free;
  end;
  C := Copia(6);
  try
    A := Momento(D, 'Inicio', 'Saida', '00:00');
    B := FimMomento(D);
    C.First;
    while not C.Eof do
    begin
      if C.FieldByName('Inicio').IsNull then
      begin
        C.Next;
        Continue;
      end;
      if (not D.FieldByName('ID').IsNull) and
        (C.FieldByName('ID').AsString = D.FieldByName('ID').AsString) then
      begin
        C.Next;
        Continue;
      end;
      if (C.FieldByName('Status').AsString <> 'Cancelada') and
        (TextoIgual(C.FieldByName('Veiculo').AsString, S('Veiculo')) or
         TextoIgual(C.FieldByName('Motorista').AsString, S('Motorista'))) and
        (Momento(C, 'Inicio', 'Saida', '00:00') < B) and (FimMomento(C) > A) then
      begin
        ShowMessage('Aviso: ve' + #237 + 'culo ou motorista j' + #225 +
          ' tem viagem no mesmo per' + #237 + 'odo (n' + #250 + 'mero ' +
          C.FieldByName('Numero').AsString + '). O registro ser' + #225 + ' salvo.');
        Break;
      end;
      C.Next;
    end;
  finally
    C.Free;
  end;
end;

procedure TFrmCadastroBase.Gravou(D: TDataSet);
var
  Servico, CampoTroca: string;
  Km, KmInicial, KmFinal: Double;
begin
  Registrar('Gravou em ' + Nomes[Tab] + ': ' + D.Fields[1].AsString);
  if Tab = 6 then
  begin
    try
      if not D.FieldByName('KmIni').IsNull and
        not D.FieldByName('KmFim').IsNull then
      begin
        KmInicial := D.FieldByName('KmIni').AsFloat;
        KmFinal := D.FieldByName('KmFim').AsFloat;
        if (KmFinal > KmInicial) and
          T[0].Locate('Placa', D.FieldByName('Veiculo').AsString,
            [loCaseInsensitive]) and
          (T[0].FieldByName('KmAtual').IsNull or
           (KmFinal > T[0].FieldByName('KmAtual').AsFloat)) then
        begin
          T[0].Edit;
          T[0].FieldByName('KmAtual').AsFloat := KmFinal;
          T[0].Post;
        end;
      end;
    except
      on E: Exception do
      begin
        if T[0].State in dsEditModes then T[0].Cancel;
        ShowMessage('Viagem salva, mas o od' + #244 +
          'metro atual do ve' + #237 + 'culo n' + #227 +
          'o foi atualizado: ' + E.Message);
      end;
    end;
  end;
  if Tab in [6, 7] then
  begin
    try
      if (PreviousVehicle <> '') and
        not TextoIgual(PreviousVehicle, D.FieldByName('Veiculo').AsString) then
        AtualizarMediaKmL(PreviousVehicle);
      AtualizarMediaKmL(D.FieldByName('Veiculo').AsString);
    except
      on E: Exception do
        ShowMessage('Registro salvo. O consumo m' + #233 + 'dio n' + #227 +
          'o foi atualizado: ' + E.Message);
    end;
  end;
  if Tab <> 8 then Exit;
  if D.FieldByName('Liberacao').IsNull then Exit;
  Servico := AnsiLowerCase(D.FieldByName('Servico').AsString);
  Servico := StringReplace(Servico, #243, 'o', [rfReplaceAll]);
  CampoTroca := '';
  if ((Pos('trocar', Servico) > 0) or (Pos('troca', Servico) > 0)) and
    (Pos('pneu', Servico) > 0) then
    CampoTroca := 'UltPneuKm'
  else if (Pos('oleo do motor', Servico) > 0) or
    TextoIgual(Servico, 'trocar oleo') or
    TextoIgual(Servico, 'troca de oleo') then
    CampoTroca := 'UltOleoKm'
  else if ((Pos('trocar', Servico) > 0) or (Pos('troca', Servico) > 0)) and
    (Pos('freio', Servico) > 0) then
    CampoTroca := 'UltFreiosKm'
  else if ((Pos('trocar', Servico) > 0) or (Pos('troca', Servico) > 0)) and
    (Pos('filtro', Servico) > 0) then
    CampoTroca := 'UltFiltrosKm';
  if CampoTroca = '' then Exit;
  if not T[0].Locate('Placa', D.FieldByName('Veiculo').AsString,
    [loCaseInsensitive]) then
  begin
    ShowMessage('Manuten' + #231 + #227 + 'o salva, mas o ve' + #237 +
      'culo n' + #227 + 'o foi localizado para atualizar a troca.');
    Exit;
  end;
  if T[0].FieldByName('KmAtual').IsNull then
  begin
    ShowMessage('Manuten' + #231 + #227 + 'o salva. Informe KmAtual no cadastro do ve' +
      #237 + 'culo para registrar a troca.');
    Exit;
  end;
  Km := T[0].FieldByName('KmAtual').AsFloat;
  try
    T[0].Edit;
    T[0].FieldByName(CampoTroca).AsFloat := Km;
    T[0].Post;
  except
    on E: Exception do
    begin
      if T[0].State in dsEditModes then T[0].Cancel;
      ShowMessage('Manuten' + #231 + #227 + 'o salva, mas n' + #227 +
        'o foi poss' + #237 + 'vel atualizar ' +
        CampoTroca + ': ' + E.Message);
      Exit;
    end;
  end;
  ShowMessage('Troca registrada em ' + FormatFloat('0', Km) + ' km.');
end;

procedure TFrmCadastroBase.Apagou(D: TDataSet);
begin
  Registrar('Excluiu em ' + Nomes[Tab] + ': ' + D.Fields[1].AsString);
end;

procedure TFrmCadastroBase.Autorizacao(Sender: TObject);
var
  H: string;
  EmBranco: Boolean;
  function Campo(const Nome, Rotulo: string): string;
  var
    Valor: string;
  begin
    Valor := '&nbsp;';
    if not EmBranco and not T[6].FieldByName(Nome).IsNull then
      Valor := Html(T[6].FieldByName(Nome).AsString);
    Result := '<td class="field"><label>' + Rotulo +
      '</label><strong>' + Valor + '</strong></td>';
  end;
  function Linha(const Campos: string): string;
  begin
    Result := '<table class="form-row"><tr>' + Campos + '</tr></table>';
  end;
begin
  EmBranco := TButton(Sender).Tag = 1;
  if not EmBranco and ((CurrentID = '') or not T[6].Locate('ID', StrToInt(CurrentID), [])) then
  begin
    ShowMessage('Selecione uma viagem para imprimir a autoriza' + #231 + #227 + 'o.');
    Exit;
  end;
  H := '<div class="document-title"><h1>AUTORIZA&Ccedil;&Atilde;O DE SA&Iacute;DA E USO DE VE&Iacute;CULO OFICIAL</h1>' +
    '<p>Documento para autoriza&ccedil;&atilde;o e controle da viagem</p></div>' +
    Linha(Campo('Numero', 'N&uacute;mero da viagem') +
    Campo('Solicitante', 'Solicitante / setor')) +
    Linha(Campo('Destino', 'Destino') + Campo('Origem', 'Origem')) +
    Linha(Campo('Motivo', 'Finalidade da viagem')) +
    '<h2>Per&iacute;odo solicitado</h2>' + Linha(
    Campo('Inicio', 'Data de sa&iacute;da') + Campo('Saida', 'Hora de sa&iacute;da') +
    Campo('Termino', 'Data prevista de retorno') +
    Campo('Retorno', 'Hora prevista de retorno')) +
    '<h2>Ve&iacute;culo e execu&ccedil;&atilde;o</h2>' + Linha(
    Campo('Veiculo', 'Ve&iacute;culo / placa') + Campo('Motorista', 'Motorista') +
    Campo('Ocupantes', 'N&uacute;mero de ocupantes')) +
    Linha(Campo('KmIni', 'Od&ocirc;metro na sa&iacute;da (km)') +
    Campo('KmFim', 'Od&ocirc;metro no retorno (km)') +
    Campo('Curso', 'Curso / unidade atendida')) +
    '<h2>Autoriza&ccedil;&otilde;es</h2>' + Linha(
    Campo('AutDAP', 'DAP - autoriza&ccedil;&atilde;o') +
    Campo('AutSTO', 'Setor de Oficina - autoriza&ccedil;&atilde;o') +
    Campo('Vigilante', 'Confer&ecirc;ncia do vigilante')) +
    '<table class="signatures"><tr><td class="signature">Assinatura do solicitante</td>' +
    '<td class="signature">Autoriza&ccedil;&atilde;o DAP</td>' +
    '<td class="signature">Autoriza&ccedil;&atilde;o do Setor de Oficina</td></tr>' +
    '<tr><td class="signature">Motorista</td>' +
    '<td class="signature">Vigilante / controle de sa&iacute;da</td>' +
    '<td class="signature">&nbsp;</td></tr></table>' +
    '<p class="small">Preencher os campos de execu&ccedil;&atilde;o e hod&ocirc;metro no retorno do ve&iacute;culo. ' +
    'Este formul&aacute;rio deve acompanhar a autoriza&ccedil;&atilde;o institucional vigente.</p>';
  Imprimir('autorizacao.html', H);
end;

procedure TFrmCadastroBase.PrintTable(Sender: TObject);
var
  H: string;
  I, Quantidade: Integer;
  SavedID: string;
  CurrentSearch, S: string;
  function Numerico(F: TField): Boolean;
  begin
    Result := F.DataType in [ftSmallint, ftInteger, ftWord, ftFloat,
      ftCurrency, ftBCD, ftAutoInc];
  end;
  function RegistroVisivel(D: TDataSet): Boolean;
  var
    K: Integer;
    Texto: string;
  begin
    Result := False;
    if not InPeriod(D) or not FiltersMatch(D) then Exit;
    if CurrentSearch = '' then
    begin
      Result := True;
      Exit;
    end;
    Texto := '';
    for K := 0 to D.FieldCount-1 do
      if D.Fields[K].FieldName <> 'Hash' then
        Texto := Texto + ' ' + D.Fields[K].AsString;
    Result := Pos(CurrentSearch, UpperCase(Texto)) > 0;
  end;
begin
  CurrentSearch := UpperCase(Trim(SearchBox.Text));
  H := '<h1>' + Html(Nomes[Tab]) + '</h1>' +
    '<p class="small">Emitido em: ' + Html(DateTimeToStr(Now)) + '</p>';
  if PeriodoAtivo then
    H := H + '<p class="small">Per&iacute;odo: ' +
      FormatDateTime('dd/mm/yyyy', DIni) + ' a ' +
      FormatDateTime('dd/mm/yyyy', DFim) + '</p>';
  if CurrentSearch <> '' then
    H := H + '<p class="small">Busca: ' + Html(SearchBox.Text) + '</p>';
  if VehicleFilter.ItemIndex > 0 then
    H := H + '<p class="small">Ve&iacute;culo: ' +
      Html(VehicleFilter.Text) + '</p>';
  if TypeFilter.ItemIndex > 0 then
  begin
    if Tab = 6 then S := 'Categoria'
    else if Tab = 7 then S := 'Natureza da despesa'
    else S := 'Tipo de manuten' + #231 + #227 + 'o';
    H := H + '<p class="small">' + Html(S) + ': ' +
      Html(TypeFilter.Text) + '</p>';
  end;
  if StatusFilter.ItemIndex > 0 then
  begin
    if Tab = 7 then S := 'Combust' + #237 + 'vel'
    else S := 'Situa' + #231 + #227 + 'o';
    H := H + '<p class="small">' + Html(S) + ': ' +
      Html(StatusFilter.Text) + '</p>';
  end;
  if ContextFilter.ItemIndex > 0 then
  begin
    if Tab = 6 then S := 'Curso'
    else if Tab = 7 then S := 'Posto'
    else S := 'Oficina';
    H := H + '<p class="small">' + Html(S) + ': ' +
      Html(ContextFilter.Text) + '</p>';
  end;
  H := H + '<table class="finance"><thead><tr>';
  for I := 1 to T[Tab].FieldCount-1 do
    if (T[Tab].Fields[I].FieldName <> 'Hash') and
      (T[Tab].Fields[I].FieldName <> 'ID') then
    begin
      if Numerico(T[Tab].Fields[I]) then
        H := H + '<th class="num">' + Html(RotuloCampo(Tab,
          T[Tab].Fields[I].FieldName)) + '</th>'
      else
        H := H + '<th>' + Html(RotuloCampo(Tab,
          T[Tab].Fields[I].FieldName)) + '</th>';
    end;
  H := H + '</tr></thead><tbody>';
  SavedID := T[Tab].FieldByName('ID').AsString;
  Quantidade := 0;
  T[Tab].DisableControls;
  try
    T[Tab].First;
    while not T[Tab].Eof do
    begin
      if RegistroVisivel(T[Tab]) then
      begin
        Inc(Quantidade);
        H := H + '<tr>';
        for I := 1 to T[Tab].FieldCount-1 do
          if (T[Tab].Fields[I].FieldName <> 'Hash') and
            (T[Tab].Fields[I].FieldName <> 'ID') then
            if Numerico(T[Tab].Fields[I]) then
              H := H + '<td class="num">' +
                Html(T[Tab].Fields[I].AsString) + '</td>'
            else
              H := H + '<td>' + Html(T[Tab].Fields[I].AsString) + '</td>';
        H := H + '</tr>';
      end;
      T[Tab].Next;
    end;
  finally
    T[Tab].EnableControls;
    if SavedID <> '' then T[Tab].Locate('ID', StrToInt(SavedID), []);
  end;
  S := Format('<p class="small">%d registro(s) exibido(s).</p>', [Quantidade]);
  Imprimir('tabela.html', H + '</tbody></table>' + S);
end;

destructor TFrmCadastroBase.Destroy;
begin
  IDs.Free;
  ListDetails.Free;
  if VehicleImageIndexes <> nil then VehicleImageIndexes.Free;
  inherited Destroy;
end;

procedure AbrirTabela(AFormClass: TFrmCadastroClass; ATab: Integer);
var
  F: TFrmCadastroBase;
  I: Integer;
begin
  F := AFormClass.CreateNew(nil);
  try
    F.Tab := ATab;
    PeriodoAtivo := False;
    for I := 0 to NT-1 do T[I].Requery;
    F.Perm := Permissao(ATab);
    if F.Perm = 'Nenhum' then
    begin
      ShowMessage('Sem permissao.');
      Exit;
    end;
    F.Build;
    F.ShowModal;
  finally
    if T[ATab].State in dsEditModes then T[ATab].Cancel;
    T[ATab].BeforePost := nil;
    T[ATab].AfterPost := nil;
    T[ATab].AfterDelete := nil;
    F.Free;
  end;
end;

end.
