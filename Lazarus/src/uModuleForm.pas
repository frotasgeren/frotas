unit uModuleForm;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, DBGrids, DB,
  SQLDB, Dialogs, uDatabase, uModules;

type
  TModuleForm = class(TForm)
  private
    FDatabase: TDatabase;
    FModule: TModuleSpec;
    FRole: string;
    FQuery: TSQLQuery;
    FSource: TDataSource;
    FGrid: TDBGrid;
    FSearch: TEdit;
    FStatus: TLabel;
    FCanEdit: Boolean;
    procedure RefreshList;
    procedure SearchChanged(Sender: TObject);
    procedure AddRecord(Sender: TObject);
    procedure EditRecord(Sender: TObject);
    procedure DeleteRecord(Sender: TObject);
    procedure PrintTable(Sender: TObject);
    procedure SetFieldLabels;
    procedure ShowEditor(ARecordID: Int64);
    function RecordExists(const ASQL: string; AParams: TStrings): Boolean;
    function ValidateTrip(ARecordID: Int64; AValues: TStrings): Boolean;
    function SaveValues(ARecordID: Int64; AValues: TStrings): Boolean;
  public
    procedure Initialize(ADatabase: TDatabase; const AModule: TModuleSpec;
      const ARole: string);
  end;

procedure OpenModule(ADatabase: TDatabase; const AModule: TModuleSpec;
  const ARole: string);

implementation

uses
  StrUtils;

type
  TRecordEditor = class
  private
    FDialog: TForm;
    FScroll: TScrollBox;
    FModule: TModuleSpec;
    FDatabase: TDatabase;
    FControls: array of TWinControl;
    FValues: TStringList;
    function LookupID(AIndex: Integer): string;
    procedure LoadLookups(AIndex: Integer; ACombo: TComboBox;
      ACurrentValue: Int64);
    procedure Populate(ARecordID: Int64);
    function BuildValues: Boolean;
  public
    constructor Create(ADatabase: TDatabase; const AModule: TModuleSpec;
      ARecordID: Int64);
    destructor Destroy; override;
    function Execute: Boolean;
    property Values: TStringList read FValues;
  end;

function NormalizeNumber(const AValue: string): string;
var
  S: string;
begin
  S := Trim(AValue);
  if (Pos(',', S) > 0) and (Pos('.', S) > 0) then
  begin
    S := StringReplace(S, '.', '', [rfReplaceAll]);
    S := StringReplace(S, ',', '.', [rfReplaceAll]);
  end
  else if Pos(',', S) > 0 then
    S := StringReplace(S, ',', '.', [rfReplaceAll]);
  Result := S;
end;

function NormalizeDate(const AValue: string; out AISODate: string): Boolean;
var
  DateValue: TDateTime;
  S: string;
begin
  Result := False;
  S := Trim(AValue);
  if S = '' then
  begin
    AISODate := '';
    Exit(True);
  end;
  if (Length(S) = 10) and (S[5] = '-') and (S[8] = '-') then
    Result := TryEncodeDate(StrToIntDef(Copy(S, 1, 4), 0),
      StrToIntDef(Copy(S, 6, 2), 0), StrToIntDef(Copy(S, 9, 2), 0), DateValue)
  else
    Result := TryStrToDate(S, DateValue);
  if Result then AISODate := FormatDateTime('yyyy"-"mm"-"dd', DateValue);
end;

function ModuleDescription(const AModule: TModuleSpec): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(AModule.Fields) do
  begin
    if Result <> '' then Result := Result + ', ';
    Result := Result + AModule.Fields[I].Caption;
  end;
end;

procedure TModuleForm.Initialize(ADatabase: TDatabase;
  const AModule: TModuleSpec; const ARole: string);
var
  Header, Toolbar, Footer: TPanel;
  TitleLabel, SearchLabel: TLabel;
  Button: TButton;
begin
  FDatabase := ADatabase;
  FModule := AModule;
  FRole := ARole;
  FCanEdit := ARole <> 'view';
  Caption := 'Frotas | ' + FModule.Title;
  Position := poScreenCenter;
  Width := 1120;
  Height := 720;
  Constraints.MinWidth := 760;
  Constraints.MinHeight := 480;
  Color := RGBToColor(246, 246, 244);
  Font.Name := 'Noto Sans';
  Font.Size := 10;

  Header := TPanel.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  Header.Height := 64;
  Header.BevelOuter := bvNone;
  Header.Color := RGBToColor(38, 57, 79);
  TitleLabel := TLabel.Create(Self);
  TitleLabel.Parent := Header;
  TitleLabel.Caption := FModule.Title;
  TitleLabel.Font.Name := Font.Name;
  TitleLabel.Font.Size := 16;
  TitleLabel.Font.Style := [fsBold];
  TitleLabel.Font.Color := clWhite;
  TitleLabel.SetBounds(20, 17, 600, 28);

  Toolbar := TPanel.Create(Self);
  Toolbar.Parent := Self;
  Toolbar.Align := alTop;
  Toolbar.Height := 52;
  Toolbar.BevelOuter := bvNone;
  Toolbar.Color := RGBToColor(238, 240, 242);
  SearchLabel := TLabel.Create(Self);
  SearchLabel.Parent := Toolbar;
  SearchLabel.Caption := 'Pesquisar';
  SearchLabel.SetBounds(16, 17, 75, 20);
  FSearch := TEdit.Create(Self);
  FSearch.Parent := Toolbar;
  FSearch.SetBounds(96, 11, 330, 28);
  FSearch.Anchors := [akLeft, akTop, akRight];
  FSearch.OnChange := @SearchChanged;

  Footer := TPanel.Create(Self);
  Footer.Parent := Self;
  Footer.Align := alBottom;
  Footer.Height := 56;
  Footer.BevelOuter := bvNone;
  Footer.Color := clWhite;
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Footer;
  FStatus.SetBounds(16, 19, 400, 18);
  FStatus.Anchors := [akLeft, akTop, akRight];
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Imprimir';
  Button.SetBounds(Width - 428, 11, 92, 32);
  Button.Anchors := [akTop, akRight];
  Button.OnClick := @PrintTable;
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Excluir';
  Button.SetBounds(Width - 328, 11, 92, 32);
  Button.Anchors := [akTop, akRight];
  Button.Enabled := FCanEdit;
  Button.OnClick := @DeleteRecord;
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Editar';
  Button.SetBounds(Width - 228, 11, 92, 32);
  Button.Anchors := [akTop, akRight];
  Button.Enabled := FCanEdit;
  Button.OnClick := @EditRecord;
  Button := TButton.Create(Self);
  Button.Parent := Footer;
  Button.Caption := 'Novo registro';
  Button.SetBounds(Width - 128, 11, 112, 32);
  Button.Anchors := [akTop, akRight];
  Button.Enabled := FCanEdit;
  Button.OnClick := @AddRecord;

  FGrid := TDBGrid.Create(Self);
  FGrid.Parent := Self;
  FGrid.Align := alClient;
  FGrid.ReadOnly := True;
  FGrid.Options := [dgTitles, dgIndicator, dgColumnResize, dgColLines,
    dgRowLines, dgRowSelect, dgConfirmDelete, dgCancelOnExit];
  FGrid.Color := clWhite;
  FGrid.Font.Name := Font.Name;
  FGrid.Font.Size := 10;

  FSource := TDataSource.Create(Self);
  FQuery := FDatabase.NewQuery;
  FQuery.DataSource := nil;
  FSource.DataSet := FQuery;
  FGrid.DataSource := FSource;
  RefreshList;
end;

procedure TModuleForm.SetFieldLabels;
var
  I: Integer;
  FieldName: string;
begin
  if not FQuery.Active then Exit;
  FQuery.Fields[0].DisplayLabel := 'ID';
  for I := 0 to High(FModule.Fields) do
  begin
    if FModule.Fields[I].Kind = fkLookup then
      FieldName := FModule.Fields[I].Name + '_display'
    else
      FieldName := FModule.Fields[I].Name;
    if FQuery.FindField(FieldName) <> nil then
      FQuery.FieldByName(FieldName).DisplayLabel := FModule.Fields[I].Caption;
  end;
end;

procedure TModuleForm.RefreshList;
var
  SearchText: string;
begin
  if FQuery.Active then FQuery.Close;
  FDatabase.CloseReadTransaction;
  FQuery.SQL.Text := BuildModuleSelect(FModule, Trim(FSearch.Text));
  if Pos(' WHERE ', FQuery.SQL.Text) > 0 then
    FQuery.Params.ParamByName('search').AsString := '%' + Trim(FSearch.Text) + '%';
  FQuery.Open;
  SetFieldLabels;
  SearchText := Trim(FSearch.Text);
  FStatus.Caption := Format('%d registro(s)%s', [FQuery.RecordCount,
    IfThen(SearchText <> '', ' encontrados', '')]);
end;

procedure TModuleForm.SearchChanged(Sender: TObject);
begin
  RefreshList;
end;

function TModuleForm.RecordExists(const ASQL: string; AParams: TStrings): Boolean;
var
  Query: TSQLQuery;
  I: Integer;
begin
  Query := FDatabase.NewQuery;
  try
    Query.SQL.Text := ASQL;
    for I := 0 to AParams.Count - 1 do
      Query.Params.ParamByName(AParams.Names[I]).AsString :=
        AParams.ValueFromIndex[I];
    Query.Open;
    Result := not Query.EOF and (Query.Fields[0].AsInteger > 0);
    Query.Close;
    FDatabase.CloseReadTransaction;
  finally
    Query.Free;
  end;
end;

function TModuleForm.ValidateTrip(ARecordID: Int64;
  AValues: TStrings): Boolean;
var
  Params: TStringList;
  StartDate, EndDate, StartTime, ReturnTime, Status: string;
  StartStamp, EndStamp: string;
  WarningText: string;
begin
  Result := True;
  if FModule.TableName <> 'trips' then Exit;

  StartDate := AValues.Values['start_date'];
  EndDate := AValues.Values['end_date'];
  StartTime := Trim(AValues.Values['departure_time']);
  ReturnTime := Trim(AValues.Values['return_time']);
  if EndDate = '' then EndDate := StartDate;
  if (StartTime <> '') and (Length(StartTime) <> 5) then
    raise Exception.Create('Hora de saida deve usar HH:MM.');
  if (ReturnTime <> '') and (Length(ReturnTime) <> 5) then
    raise Exception.Create('Hora de retorno deve usar HH:MM.');

  if (AValues.Values['km_start'] <> '') and
    (AValues.Values['km_end'] <> '') and
    (StrToFloat(NormalizeNumber(AValues.Values['km_end'])) <
     StrToFloat(NormalizeNumber(AValues.Values['km_start']))) then
    if MessageDlg('O odometro final e menor que o inicial. Deseja salvar mesmo assim?',
      mtWarning, [mbYes, mbNo], 0) <> mrYes then Exit(False);

  Status := AValues.Values['status'];
  if (StartTime <> '') and (ReturnTime = '') and (Status <> 'Cancelada') then
    AValues.Values['status'] := 'Em andamento'
  else if (ReturnTime <> '') and (Status <> 'Cancelada') then
    AValues.Values['status'] := 'Concluida';

  Params := TStringList.Create;
  try
    if AValues.Values['status'] <> 'Cancelada' then
    begin
      Params.Values['vehicle_id'] := AValues.Values['vehicle_id'];
      Params.Values['start_date'] := StartDate;
      if RecordExists(
        'SELECT COUNT(*) FROM maintenance WHERE vehicle_id = :vehicle_id ' +
        'AND entry_date <= :start_date AND (release_date IS NULL OR release_date >= :start_date)',
        Params) then
        raise Exception.Create('Veiculo com manutencao no periodo nao pode ser reservado.');
    end;

    StartStamp := StartDate + ' ' + StartTime;
    if ReturnTime = '' then
      EndStamp := '9999-12-31 23:59'
    else
      EndStamp := EndDate + ' ' + ReturnTime;
    Params.Values['id'] := IntToStr(ARecordID);
    Params.Values['vehicle_id'] := AValues.Values['vehicle_id'];
    Params.Values['driver_id'] := AValues.Values['driver_id'];
    Params.Values['start_stamp'] := StartStamp;
    Params.Values['end_stamp'] := EndStamp;
    if RecordExists(
      'SELECT COUNT(*) FROM trips WHERE id <> :id AND status <> ''Cancelada'' ' +
      'AND (vehicle_id = :vehicle_id OR driver_id = :driver_id) ' +
      'AND datetime(start_date || '' '' || COALESCE(NULLIF(departure_time, ''''), ''00:00'')) < datetime(:end_stamp) ' +
      'AND datetime(COALESCE(end_date,start_date) || '' '' || ' +
      'CASE WHEN return_time IS NULL OR return_time = '''' THEN ''23:59'' ELSE return_time END) > datetime(:start_stamp)',
      Params) then
    begin
      WarningText := 'Ja existe viagem sobreposta para o veiculo ou motorista. Deseja continuar?';
      if MessageDlg(WarningText, mtWarning, [mbYes, mbNo], 0) <> mrYes then
        Exit(False);
    end;
  finally
    Params.Free;
  end;
end;

function TModuleForm.SaveValues(ARecordID: Int64;
  AValues: TStrings): Boolean;
var
  SQL, ColumnList, ParameterList, SetList, FieldName: string;
  Params: TStringList;
  I: Integer;
begin
  Result := False;
  if not ValidateTrip(ARecordID, AValues) then Exit;
  Params := TStringList.Create;
  try
    ColumnList := '';
    ParameterList := '';
    SetList := '';
    for I := 0 to High(FModule.Fields) do
    begin
      FieldName := FModule.Fields[I].Name;
      if ColumnList <> '' then
      begin
        ColumnList := ColumnList + ',';
        ParameterList := ParameterList + ',';
        SetList := SetList + ',';
      end;
      ColumnList := ColumnList + FieldName;
      ParameterList := ParameterList + ':' + FieldName;
      SetList := SetList + FieldName + '=:' + FieldName;
      if AValues.Values[FieldName] = '' then
        Params.Values[FieldName] := '#NULL'
      else
        Params.Values[FieldName] := AValues.Values[FieldName];
    end;
    if ARecordID = 0 then
      SQL := 'INSERT INTO ' + FModule.TableName + '(' + ColumnList +
        ') VALUES (' + ParameterList + ')'
    else
    begin
      SQL := 'UPDATE ' + FModule.TableName + ' SET ' + SetList + ' WHERE id=:record_id';
      Params.Values['record_id'] := IntToStr(ARecordID);
    end;
    if FQuery.Active then FQuery.Close;
    FDatabase.CloseReadTransaction;
    FDatabase.Execute(SQL, Params);
    FDatabase.WriteAudit(FRole, 'Salvou ' + FModule.TableName);
    Result := True;
    if FModule.TableName = 'trips' then
      if (AValues.Values['km_end'] <> '') and
        (AValues.Values['status'] = 'Concluida') then
      begin
        Params.Clear;
        Params.Values['km_end'] := AValues.Values['km_end'];
        Params.Values['vehicle_id'] := AValues.Values['vehicle_id'];
        FDatabase.Execute(
          'UPDATE vehicles SET km_current = CASE WHEN km_current IS NULL OR km_current < :km_end ' +
          'THEN :km_end ELSE km_current END WHERE id=:vehicle_id', Params);
      end;
  finally
    Params.Free;
  end;
end;

procedure TModuleForm.AddRecord(Sender: TObject);
begin
  ShowEditor(0);
end;

procedure TModuleForm.EditRecord(Sender: TObject);
begin
  if FQuery.IsEmpty then Exit;
  ShowEditor(FQuery.FieldByName('id').AsLargeInt);
end;

procedure TModuleForm.ShowEditor(ARecordID: Int64);
var
  Editor: TRecordEditor;
begin
  Editor := TRecordEditor.Create(FDatabase, FModule, ARecordID);
  try
    if Editor.Execute and SaveValues(ARecordID, Editor.Values) then
      RefreshList;
  except
    on E: Exception do
      MessageDlg('Nao foi possivel salvar: ' + E.Message, mtError, [mbOK], 0);
  end;
  Editor.Free;
end;

procedure TModuleForm.DeleteRecord(Sender: TObject);
var
  RecordID: Int64;
  Params: TStringList;
begin
  if FQuery.IsEmpty then Exit;
  if MessageDlg('Excluir o registro selecionado?', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then Exit;
  RecordID := FQuery.FieldByName('id').AsLargeInt;
  Params := TStringList.Create;
  try
    Params.Values['id'] := IntToStr(RecordID);
    if FQuery.Active then FQuery.Close;
    FDatabase.CloseReadTransaction;
    FDatabase.Execute('DELETE FROM ' + FModule.TableName + ' WHERE id=:id', Params);
    FDatabase.WriteAudit(FRole, 'Excluiu ' + FModule.TableName);
    RefreshList;
  except
    on E: Exception do
      MessageDlg('Nao foi possivel excluir: ' + E.Message, mtError, [mbOK], 0);
  end;
  Params.Free;
end;

procedure TModuleForm.PrintTable(Sender: TObject);
begin
  MessageDlg('A impressao sera disponibilizada apos a revisao dos modelos institucionais.',
    mtInformation, [mbOK], 0);
end;

constructor TRecordEditor.Create(ADatabase: TDatabase;
  const AModule: TModuleSpec; ARecordID: Int64);
var
  I, Y, EditorHeight: Integer;
  LabelControl: TLabel;
  EditorControl: TWinControl;
  Combo: TComboBox;
  Edit: TEdit;
  Memo: TMemo;
  SaveButton, CancelButton: TButton;
begin
  inherited Create;
  FDatabase := ADatabase;
  FModule := AModule;
  FValues := TStringList.Create;
  FDialog := TForm.CreateNew(nil);
  FDialog.Caption := 'Frotas | ' + FModule.Title;
  FDialog.Position := poScreenCenter;
  FDialog.BorderStyle := bsSizeable;
  FDialog.Width := 620;
  FDialog.Height := 700;
  FDialog.Constraints.MinWidth := 500;
  FDialog.Constraints.MinHeight := 420;
  FDialog.Font.Name := 'Noto Sans';
  FDialog.Font.Size := 10;
  FDialog.Color := RGBToColor(246, 246, 244);
  FScroll := TScrollBox.Create(FDialog);
  FScroll.Parent := FDialog;
  FScroll.Align := alClient;
  FScroll.BorderSpacing.Around := 12;

  SetLength(FControls, Length(FModule.Fields));
  Y := 8;
  for I := 0 to High(FModule.Fields) do
  begin
    LabelControl := TLabel.Create(FDialog);
    LabelControl.Parent := FScroll;
    LabelControl.Caption := FModule.Fields[I].Caption;
    LabelControl.SetBounds(8, Y, 500, 20);
    Inc(Y, 22);
    EditorHeight := 28;
    if FModule.Fields[I].Kind = fkLookup then
    begin
      Combo := TComboBox.Create(FDialog);
      Combo.Parent := FScroll;
      Combo.Style := csDropDownList;
      Combo.SetBounds(8, Y, 540, 28);
      LoadLookups(I, Combo, 0);
      EditorControl := Combo;
    end
    else if FModule.Fields[I].Kind = fkMemo then
    begin
      Memo := TMemo.Create(FDialog);
      Memo.Parent := FScroll;
      Memo.ScrollBars := ssVertical;
      Memo.SetBounds(8, Y, 540, 90);
      EditorControl := Memo;
      EditorHeight := 90;
    end
    else
    begin
      Edit := TEdit.Create(FDialog);
      Edit.Parent := FScroll;
      Edit.SetBounds(8, Y, 540, 28);
      if (FModule.Fields[I].Name = 'status') then
      begin
        Combo := TComboBox.Create(FDialog);
        Combo.Parent := FScroll;
        Combo.Style := csDropDownList;
        Combo.SetBounds(8, Y, 540, 28);
        if FModule.TableName = 'vehicles' then
          Combo.Items.AddStrings(['Disponivel', 'Reservado', 'Em viagem', 'Em manutencao'])
        else
          Combo.Items.AddStrings(['Agendada', 'Em andamento', 'Concluida', 'Cancelada']);
        EditorControl := Combo;
      end
      else if (FModule.Fields[I].Name = 'kind') then
      begin
        Combo := TComboBox.Create(FDialog);
        Combo.Parent := FScroll;
        Combo.Style := csDropDownList;
        Combo.Items.AddStrings(['Preventiva', 'Corretiva']);
        Combo.SetBounds(8, Y, 540, 28);
        EditorControl := Combo;
      end
      else if (FModule.Fields[I].Name = 'fuel') then
      begin
        Combo := TComboBox.Create(FDialog);
        Combo.Parent := FScroll;
        Combo.Style := csDropDown;
        Combo.Items.AddStrings(['Diesel', 'Gasolina', 'Etanol', 'GNV', 'Flex']);
        Combo.SetBounds(8, Y, 540, 28);
        EditorControl := Combo;
      end
      else if (FModule.Fields[I].Name = 'ipva_status') or
        (FModule.Fields[I].Name = 'insurance_status') or
        (FModule.Fields[I].Name = 'gas_kit_status') then
      begin
        Combo := TComboBox.Create(FDialog);
        Combo.Parent := FScroll;
        Combo.Style := csDropDown;
        Combo.Items.AddStrings(['Pago', 'Pendente', 'Nao possui']);
        Combo.SetBounds(8, Y, 540, 28);
        EditorControl := Combo;
      end
      else
        EditorControl := Edit;
    end;
    EditorControl.Anchors := [akLeft, akTop, akRight];
    FControls[I] := EditorControl;
    Inc(Y, EditorHeight + 10);
  end;
  FScroll.VertScrollBar.Range := Y + 8;

  SaveButton := TButton.Create(FDialog);
  SaveButton.Parent := FDialog;
  SaveButton.Caption := 'Salvar';
  SaveButton.ModalResult := mrOk;
  SaveButton.Default := True;
  SaveButton.SetBounds(360, 12, 88, 32);
  SaveButton.Anchors := [akRight, akBottom];
  CancelButton := TButton.Create(FDialog);
  CancelButton.Parent := FDialog;
  CancelButton.Caption := 'Cancelar';
  CancelButton.ModalResult := mrCancel;
  CancelButton.Cancel := True;
  CancelButton.SetBounds(458, 12, 92, 32);
  CancelButton.Anchors := [akRight, akBottom];
  if ARecordID <> 0 then Populate(ARecordID);
end;

destructor TRecordEditor.Destroy;
begin
  FValues.Free;
  FDialog.Free;
  inherited Destroy;
end;

function TRecordEditor.LookupID(AIndex: Integer): string;
var
  Combo: TComboBox;
  ID: PtrInt;
begin
  Result := '';
  Combo := TComboBox(FControls[AIndex]);
  if Combo.ItemIndex < 0 then Exit;
  ID := PtrInt(Combo.Items.Objects[Combo.ItemIndex]);
  if ID > 0 then Result := IntToStr(ID);
end;

procedure TRecordEditor.LoadLookups(AIndex: Integer; ACombo: TComboBox;
  ACurrentValue: Int64);
var
  Query: TSQLQuery;
  I: Integer;
begin
  ACombo.Items.AddObject('', TObject(PtrInt(0)));
  Query := FDatabase.NewQuery;
  try
    if FModule.Fields[AIndex].LookupTable = 'trips' then
      Query.SQL.Text := 'SELECT id, trip_number FROM trips ORDER BY id DESC'
    else
      Query.SQL.Text := 'SELECT id, ' + FModule.Fields[AIndex].LookupLabel +
        ' FROM ' + FModule.Fields[AIndex].LookupTable + ' ORDER BY ' +
        FModule.Fields[AIndex].LookupLabel;
    Query.Open;
    while not Query.EOF do
    begin
      if FModule.Fields[AIndex].LookupTable = 'trips' then
        ACombo.Items.AddObject(Query.FieldByName(FModule.Fields[AIndex].LookupLabel)
          .AsString, TObject(PtrInt(Query.FieldByName('id').AsLargeInt)))
      else
        ACombo.Items.AddObject(Query.Fields[1].AsString,
          TObject(PtrInt(Query.FieldByName('id').AsLargeInt)));
      Query.Next;
    end;
    Query.Close;
    FDatabase.CloseReadTransaction;
  finally
    Query.Free;
  end;
  ACombo.ItemIndex := 0;
  if ACurrentValue > 0 then
    for I := 1 to ACombo.Items.Count - 1 do
      if PtrInt(ACombo.Items.Objects[I]) = ACurrentValue then
      begin
        ACombo.ItemIndex := I;
        Exit;
      end;
  ACombo.ItemIndex := 0;
end;

procedure TRecordEditor.Populate(ARecordID: Int64);
var
  Query: TSQLQuery;
  I: Integer;
  Field: TField;
  DateValue, DateText: string;
  Combo: TComboBox;
begin
  Query := FDatabase.NewQuery;
  try
    Query.SQL.Text := 'SELECT * FROM ' + FModule.TableName + ' WHERE id=:id';
    Query.Params.ParamByName('id').AsLargeInt := ARecordID;
    Query.Open;
    if Query.EOF then
      raise Exception.Create('O registro selecionado nao foi encontrado.');
    for I := 0 to High(FModule.Fields) do
    begin
      Field := Query.FieldByName(FModule.Fields[I].Name);
      if FModule.Fields[I].Kind = fkLookup then
      begin
        Combo := TComboBox(FControls[I]);
        LoadLookups(I, Combo, Field.AsLargeInt);
      end
      else if FControls[I] is TMemo then
        TMemo(FControls[I]).Text := Field.AsString
      else if FControls[I] is TComboBox then
      begin
        Combo := TComboBox(FControls[I]);
        Combo.Text := Field.AsString;
        if Combo.Style = csDropDownList then
          Combo.ItemIndex := Combo.Items.IndexOf(Field.AsString);
      end
      else if FControls[I] is TEdit then
      begin
        DateText := Field.AsString;
        if (FModule.Fields[I].Kind = fkDate) and
          NormalizeDate(DateText, DateValue) and (DateText <> '') then
          DateText := Copy(DateValue, 9, 2) + '/' + Copy(DateValue, 6, 2) +
            '/' + Copy(DateValue, 1, 4);
        TEdit(FControls[I]).Text := DateText;
      end;
    end;
    Query.Close;
    FDatabase.CloseReadTransaction;
  finally
    Query.Free;
  end;
end;

function TRecordEditor.BuildValues: Boolean;
var
  I, IntegerValue: Integer;
  Field: TFieldSpec;
  Value, ISODate: string;
  Number: Double;
begin
  Result := False;
  FValues.Clear;
  for I := 0 to High(FModule.Fields) do
  begin
    Field := FModule.Fields[I];
    if Field.Kind = fkLookup then
      Value := LookupID(I)
    else if FControls[I] is TMemo then
      Value := Trim(TMemo(FControls[I]).Text)
    else if FControls[I] is TComboBox then
      Value := Trim(TComboBox(FControls[I]).Text)
    else
      Value := Trim(TEdit(FControls[I]).Text);

    if Field.Required and (Value = '') then
      raise Exception.Create('Preencha o campo ' + Field.Caption + '.');
    if (Field.Kind = fkDate) and (Value <> '') then
    begin
      if not NormalizeDate(Value, ISODate) then
        raise Exception.Create('Data invalida em ' + Field.Caption +
          '. Use dd/mm/aaaa.');
      Value := ISODate;
    end;
    if (Field.Kind = fkInteger) and (Value <> '') then
      if not TryStrToInt(Value, IntegerValue) then
        raise Exception.Create('Informe um numero inteiro valido em ' + Field.Caption + '.');
    if (Field.Kind = fkNumber) and (Value <> '') then
      if not TryStrToFloat(NormalizeNumber(Value), Number) then
        raise Exception.Create('Informe um valor numerico valido em ' + Field.Caption + '.')
      else
        Value := NormalizeNumber(Value);
    FValues.Values[Field.Name] := Value;
  end;
  if (FModule.TableName = 'trips') and
    (FValues.Values['end_date'] <> '') and
    (FValues.Values['end_date'] < FValues.Values['start_date']) then
    raise Exception.Create('A data final nao pode ser anterior a data inicial.');
  Result := True;
end;

function TRecordEditor.Execute: Boolean;
begin
  Result := FDialog.ShowModal = mrOk;
  if Result then Result := BuildValues;
end;

procedure OpenModule(ADatabase: TDatabase; const AModule: TModuleSpec;
  const ARole: string);
var
  Form: TModuleForm;
begin
  Form := TModuleForm.CreateNew(nil);
  try
    Form.Initialize(ADatabase, AModule, ARole);
    Form.ShowModal;
  finally
    Form.Free;
  end;
end;

end.
