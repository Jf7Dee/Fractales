unit ResumePartsFrm;

// « Reprendre des morceaux » : la plage à calculer dans un dossier de morceaux copié, celle d'une machine de
// repartition.txt, une plage d'images saisie, ou toute la vidéo

interface

uses
  Windows, Messages, SysUtils, Classes, Math, Graphics, Controls, Forms, Dialogs, StdCtrls,
  Fractal.VideoRender, Fractal.VideoSplit
  {$IFDEF VER210} // Delphi 2010,
  ;
  {$ELSE}         // Delphi XE2 et plus récent (incluant Delphi 13)
    ,UITypes;
  {$ENDIF}

type
  TResumePartsForm = class(TForm)
    rbMachine: TRadioButton;
    cbMachine: TComboBox;
    rbRange: TRadioButton;
    lblFirst: TLabel;
    edFirst: TEdit;
    lblLast: TLabel;
    edLast: TEdit;
    lblRangeNote: TLabel;
    rbWhole: TRadioButton;
    lblNote: TLabel;
    lblThisMachine: TLabel;
    btnOk: TButton;
    btnCancel: TButton;
    procedure ModeChange(Sender: TObject);
    procedure btnOkClick(Sender: TObject);
  private
    FMachines: TSplitMachines;
    FFirstSegment, FLastSegment: Integer;
  public
    // Remplit la fenêtre ; à appeler avant ShowModal. Machines : celles de repartition.txt, vide sans ce fichier
    procedure Prepare(const Machines: TSplitMachines);
    // la plage choisie, en morceaux ; LastSegment = -1 : jusqu'au dernier
    property FirstSegment: Integer read FFirstSegment;
    property LastSegment: Integer read FLastSegment;
  end;

// Choisit le dossier des morceaux (*.morceaux, par son scenario.txt), puis la plage à calculer : une machine de
// repartition.txt s'il existe, une plage d'images saisie, ou toute la vidéo (LastSegment = -1 : jusqu'au dernier).
// Folder sans séparateur final. Faux si l'utilisateur renonce
function ShowResumePartsDialog(out Folder: string; out FirstSegment, LastSegment: Integer): Boolean;

implementation

{$R *.dfm}

const
  kMsgNotParts = 'Ce n''est pas un dossier de morceaux : son nom doit se terminer par %s.';
  kMsgBadSplitFile = '%s est illisible (%s) : une plage est à saisir.';
  kMsgBadRange = 'La plage est invalide : la première image doit être un nombre, la dernière un nombre au moins égal ' +
    '(ou vide pour aller jusqu''à la fin).';

{------------------------------------------------------------------------------}

procedure TResumePartsForm.Prepare(const Machines: TSplitMachines);
var
  I: Integer;
begin
  FMachines := Machines;
  FFirstSegment := 0;
  FLastSegment := -1;
  cbMachine.Items.Clear;
  for I := 0 to High(Machines) do
    cbMachine.Items.Add(Format('%s : images %d à %d', [Machines[I].Name, Machines[I].FirstSegment * kSegmentFrames,
      (Machines[I].LastSegment + 1) * kSegmentFrames - 1]));
  if cbMachine.Items.Count > 0 then
    cbMachine.ItemIndex := Max(0, MachineIndexByName(Machines, LocalComputerName));
  rbMachine.Enabled := Length(Machines) > 0;
  rbMachine.Checked := Length(Machines) > 0;
  rbWhole.Checked := Length(Machines) = 0;
  lblRangeNote.Caption := 'Dernière vide : jusqu''à la fin. Arrondi aux morceaux de ' + IntToStr(kSegmentFrames) +
    ' images.';
  lblThisMachine.Caption := 'Cette machine : ' + LocalComputerName;
  ModeChange(nil);
end;

{------------------------------------------------------------------------------}

procedure TResumePartsForm.ModeChange(Sender: TObject);
begin
  cbMachine.Enabled := rbMachine.Checked;
  edFirst.Enabled := rbRange.Checked;
  edLast.Enabled := rbRange.Checked;
end;

{------------------------------------------------------------------------------}

procedure TResumePartsForm.btnOkClick(Sender: TObject);
var
  First, Last: Integer;
begin
  if rbMachine.Checked then
  begin
    if cbMachine.ItemIndex < 0 then
      Exit;
    FFirstSegment := FMachines[cbMachine.ItemIndex].FirstSegment;
    FLastSegment := FMachines[cbMachine.ItemIndex].LastSegment;
  end
  else if rbRange.Checked then
  begin
    First := StrToIntDef(Trim(edFirst.Text), -1);
    if Trim(edLast.Text) = '' then
      Last := MaxInt
    else
      Last := StrToIntDef(Trim(edLast.Text), -1);
    if (First < 0) or (Last < First) then
    begin
      MessageDlg(kMsgBadRange, mtWarning, [mbOK], 0);
      Exit;
    end;
    FFirstSegment := First div kSegmentFrames;
    if Last = MaxInt then
      FLastSegment := -1
    else
      FLastSegment := Last div kSegmentFrames;
  end
  else
  begin
    FFirstSegment := 0;
    FLastSegment := -1;
  end;
  ModalResult := mrOk;
end;

{------------------------------------------------------------------------------}

function ShowResumePartsDialog(out Folder: string; out FirstSegment, LastSegment: Integer): Boolean;
var
  Open: TOpenDialog;
  Machines: TSplitMachines;
  Form: TResumePartsForm;
  SplitFile: string;
begin
  Result := False;
  Folder := '';
  FirstSegment := 0;
  LastSegment := -1;
  Open := TOpenDialog.Create(nil);
  try
    Open.Title := 'Dossier des morceaux : choisir son scenario.txt';
    Open.Filter := 'Tampon des morceaux (' + kStampName + ')|' + kStampName;
    Open.Options := [ofHideReadOnly, ofFileMustExist, ofEnableSizing];
    if not Open.Execute then
      Exit;
    Folder := ExcludeTrailingPathDelimiter(ExtractFilePath(Open.FileName));
  finally
    Open.Free;
  end;
  if not SameText(Copy(Folder, Length(Folder) - Length(kPartsSuffix) + 1, MaxInt), kPartsSuffix) then
  begin
    MessageDlg(Format(kMsgNotParts, [kPartsSuffix]), mtWarning, [mbOK], 0);
    Exit;
  end;
  Machines := nil;
  SplitFile := Folder + PathDelim + kSplitFileName;
  if FileExists(SplitFile) then
  try
    Machines := LoadSplitFile(SplitFile, kSegmentFrames);
  except
    on E: Exception do
    begin
      MessageDlg(Format(kMsgBadSplitFile, [kSplitFileName, E.Message]), mtWarning, [mbOK], 0);
      Machines := nil;
    end;
  end;
  Form := TResumePartsForm.Create(nil);
  try
    Form.Prepare(Machines);
    Result := Form.ShowModal = mrOk;
    FirstSegment := Form.FirstSegment;
    LastSegment := Form.LastSegment;
  finally
    Form.Free;
  end;
end;

{------------------------------------------------------------------------------}

end.
