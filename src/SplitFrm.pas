unit SplitFrm;

// « Répartir » : le nombre de machines, puis pour chacune son nom, sa vitesse, sa plage (en images) et son temps
// estimé. Le cadre est dans le .dfm ; les lignes des machines, de 2 à kMaxMachines, sont créées à l'ouverture.
// OK crée le dossier des morceaux avec son tampon et repartition.txt ; aucune image n'est calculée ici.

interface

uses
  Windows, Messages, SysUtils, Classes, Math, Graphics, Controls, Forms, Dialogs, StdCtrls, Types,
  Fractal.Types, Fractal.Palette, Fractal.Engine, Fractal.VideoScenario, Fractal.VideoRender, Fractal.VideoSplit
  {$IFDEF VER210} // Delphi 2010,
  ;
  {$ELSE}         // Delphi XE2 et plus récent (incluant Delphi 13)
    ,UITypes;
  {$ENDIF}

const
  kMaxMachines = 8;

type
  TMachineRow = record
    NameEdit, SpeedEdit, FirstEdit: TEdit;
    LastLabel, TimeLabel: TLabel;
  end;

  TSplitForm = class(TForm)
    lblCount: TLabel;
    cbCount: TComboBox;
    lblName: TLabel;
    lblSpeed: TLabel;
    lblFirst: TLabel;
    lblLast: TLabel;
    lblTime: TLabel;
    lblSummary: TLabel;
    lblNote: TLabel;
    btnOk: TButton;
    btnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure cbCountChange(Sender: TObject);
    procedure btnOkClick(Sender: TObject);
  private
    FCost: TDoubleDynArray;
    FFramesTotal: Integer;
    FSegmentCount: Integer;
    FSmoothing: Integer;
    FRows: array[0..kMaxMachines - 1] of TMachineRow;
    FSpeeds: array[0..kMaxMachines - 1] of Double;
    FMachines: TSplitMachines;
    FIsUpdating: Boolean;
    FOutputFile: string;
    FStampText: string;
    FScenarioFile: string;
    function MachineCount: Integer;
    procedure Repropose;
    procedure RefreshRows;
    procedure SpeedExit(Sender: TObject);
    procedure FirstExit(Sender: TObject);
    function PrepareFolder: Boolean;
    function GetRow(Index: Integer): TMachineRow;
  public
    // Remplit la fenêtre ; à appeler avant ShowModal. Cost : profil de coût cumulé de la vidéo (FramesTotal + 1
    // valeurs), Smoothing : lissage du scénario
    procedure Prepare(FramesTotal, Smoothing: Integer; const Cost: TDoubleDynArray; const OutputFile,
      StampText: string);
    property Machines: TSplitMachines read FMachines;
    property Rows[Index: Integer]: TMachineRow read GetRow;
    // le fichier du scénario réparti, écrit dans repartition.txt ; vide : scénario non enregistré
    property ScenarioFile: string read FScenarioFile write FScenarioFile;
  end;

// Calcule le profil de coût de la vidéo (progression et bouton Annuler), montre les plages proposées par machine, et
// à la validation crée le dossier des morceaux de OutputFile avec son tampon et repartition.txt. Aucune image n'est
// calculée. Faux si l'utilisateur annule, si le profil échoue, ou si le dossier existe avec le tampon d'un autre rendu.
// ScenarioFile : le fichier du scénario, vide s'il n'est pas enregistré
function ShowSplitDialog(Scenario: TVideoScenario; Palette: TGradientPalette; const Mapping: TColorMapping;
  Kernel: TEngineKernelType; IsBla, IsAdaptive: Boolean; const FfmpegExe, OutputFile, ScenarioFile: string): Boolean;

implementation

uses
  SplitCostFrm;

{$R *.dfm}

const
  kDefaultMachines = 3;
  kRowTop = 72;
  kRowHeight = 30;
  kMsgTooShort = 'La vidéo est trop courte pour être répartie : il faut au moins deux morceaux de %d images.';
  kMsgProfileFailed = 'Le profil de coût n''a pas pu être calculé :'#13#10'%s';
  kMsgOtherRender = 'Ces morceaux viennent d''un autre rendu (%s) : %s'#13#10#13#10'Rien n''est modifié. ' +
    'Choisissez une autre vidéo, ou effacez ce dossier.';
  kMsgNoStamp = 'Ce dossier contient des morceaux sans tampon (%s) : ils viennent peut-être d''un autre rendu.';
  kMsgSplitFailed = 'La répartition n''a pas pu être enregistrée :'#13#10'%s';

{------------------------------------------------------------------------------}

// Heures:minutes, comme l'estimation d'une plage de plusieurs heures
function HoursText(Seconds: Double): string;
var
  Minutes: Int64;
begin
  Minutes := Round(Seconds / 60);
  Result := Format('%d:%.2d', [Minutes div 60, Minutes mod 60]);
end;

{------------------------------------------------------------------------------}

// Les lignes des machines, sous les titres de colonnes du .dfm ; les boutons restent les derniers de la tabulation
procedure TSplitForm.FormCreate(Sender: TObject);

  function NewEdit(Left, Width: Integer; Row: Integer): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.SetBounds(Left, kRowTop + Row * kRowHeight, Width, 23);
    Result.Tag := Row;
  end;

  function NewLabel(Left, Width: Integer; Row: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    Result.AutoSize := False;
    Result.SetBounds(Left, kRowTop + 4 + Row * kRowHeight, Width, 18);
  end;

var
  I: Integer;
begin
  for I := 0 to kMaxMachines - 1 do
  begin
    FRows[I].NameEdit := NewEdit(lblName.Left, lblName.Width, I);
    FRows[I].NameEdit.Text := Format('Machine %d', [I + 1]);
    FRows[I].SpeedEdit := NewEdit(lblSpeed.Left, lblSpeed.Width, I);
    FRows[I].SpeedEdit.OnExit := SpeedExit;
    FRows[I].FirstEdit := NewEdit(lblFirst.Left, lblFirst.Width, I);
    FRows[I].FirstEdit.OnExit := FirstExit;
    FRows[I].LastLabel := NewLabel(lblLast.Left, lblLast.Width, I);
    FRows[I].TimeLabel := NewLabel(lblTime.Left, lblTime.Width, I);
    FSpeeds[I] := 1;
  end;
  // la première ligne : cet ordinateur, que la reprise reconnaîtra à son nom
  if LocalComputerName <> '' then
    FRows[0].NameEdit.Text := LocalComputerName;
  btnOk.TabOrder := ControlCount - 1;
  btnCancel.TabOrder := ControlCount - 1;
  lblNote.Caption := 'Les plages sont en morceaux entiers de ' + IntToStr(kSegmentFrames) + ' images. OK crée le ' +
    'dossier des morceaux et son repartition.txt ; aucune image n''est calculée ici.';
end;

{------------------------------------------------------------------------------}

procedure TSplitForm.Prepare(FramesTotal, Smoothing: Integer; const Cost: TDoubleDynArray; const OutputFile,
  StampText: string);
var
  I, MaxCount: Integer;
begin
  FCost := Cost;
  FOutputFile := OutputFile;
  FStampText := StampText;
  FFramesTotal := FramesTotal;
  FSegmentCount := (FFramesTotal - 1) div kSegmentFrames + 1;
  FSmoothing := Smoothing;
  MaxCount := Min(kMaxMachines, FSegmentCount);
  FIsUpdating := True;
  try
    cbCount.Items.Clear;
    for I := 2 to MaxCount do
      cbCount.Items.Add(IntToStr(I));
    cbCount.ItemIndex := Min(kDefaultMachines, MaxCount) - 2;
  finally
    FIsUpdating := False;
  end;
  Repropose;
end;

{------------------------------------------------------------------------------}

function TSplitForm.GetRow(Index: Integer): TMachineRow;
begin
  Result := FRows[Index];
end;

{------------------------------------------------------------------------------}

function TSplitForm.MachineCount: Integer;
begin
  Result := StrToIntDef(cbCount.Text, kDefaultMachines);
end;

{------------------------------------------------------------------------------}

// Nouvelles plages d'après le nombre de machines et leurs vitesses
procedure TSplitForm.Repropose;
var
  Speeds: array of Double;
  I: Integer;
begin
  SetLength(Speeds, MachineCount);
  for I := 0 to High(Speeds) do
    Speeds[I] := FSpeeds[I];
  FMachines := ProposeSplit(FCost, kSegmentFrames, Speeds);
  RefreshRows;
end;

{------------------------------------------------------------------------------}

procedure TSplitForm.RefreshRows;
var
  I, N: Integer;
  Longest, Seconds: Double;
begin
  N := Length(FMachines);
  Longest := 0;
  FIsUpdating := True;
  try
    for I := 0 to kMaxMachines - 1 do
    begin
      FRows[I].NameEdit.Visible := I < N;
      FRows[I].SpeedEdit.Visible := I < N;
      FRows[I].FirstEdit.Visible := I < N;
      FRows[I].LastLabel.Visible := I < N;
      FRows[I].TimeLabel.Visible := I < N;
      if I >= N then
        Continue;
      FRows[I].SpeedEdit.Text := FloatToInvariant(FSpeeds[I]);
      FRows[I].FirstEdit.Text := IntToStr(FMachines[I].FirstSegment * kSegmentFrames);
      FRows[I].FirstEdit.Enabled := I > 0;  // la première plage commence à l'image 0
      FRows[I].LastLabel.Caption := IntToStr(Min((FMachines[I].LastSegment + 1) * kSegmentFrames, FFramesTotal) - 1);
      Seconds := SplitSeconds(FCost, kSegmentFrames, FMachines[I].FirstSegment, FMachines[I].LastSegment,
        FSpeeds[I], FSmoothing);
      FRows[I].TimeLabel.Caption := HoursText(Seconds);
      Longest := Max(Longest, Seconds);
    end;
  finally
    FIsUpdating := False;
  end;
  lblSummary.Caption := Format('Vidéo : %d images en %d morceaux de %d. Temps estimé le plus long : %s (h:mm, ' +
    'prudent).', [FFramesTotal, FSegmentCount, kSegmentFrames, HoursText(Longest)]);
end;

{------------------------------------------------------------------------------}

procedure TSplitForm.cbCountChange(Sender: TObject);
begin
  if not FIsUpdating then
    Repropose;
end;

{------------------------------------------------------------------------------}

// Une vitesse modifiée redistribue toutes les plages ; une vitesse illisible est remise à sa valeur
procedure TSplitForm.SpeedExit(Sender: TObject);
var
  Row: Integer;
  Value: Double;
begin
  Row := TComponent(Sender).Tag;
  if Row >= Length(FMachines) then
    Exit;
  Value := InvariantToFloat(StringReplace(Trim(TEdit(Sender).Text), ',', '.', []), NaN);
  if IsNan(Value) or (Value <= 0) or (SameValue(Value, FSpeeds[Row])) then
  begin
    RefreshRows;
    Exit;
  end;
  FSpeeds[Row] := Value;
  Repropose;
end;

{------------------------------------------------------------------------------}

// Une première image modifiée déplace la limite avec la plage précédente, arrondie au morceau le plus proche ; une
// limite qui viderait une plage est refusée
procedure TSplitForm.FirstExit(Sender: TObject);
var
  Row, Frame: Integer;
begin
  Row := TComponent(Sender).Tag;
  Frame := StrToIntDef(Trim(TEdit(Sender).Text), -1);
  if (Row > 0) and (Row < Length(FMachines)) and (Frame >= 0) then
    MoveSplitBoundary(FMachines, Row, Round(Frame / kSegmentFrames));
  RefreshRows;
end;

{------------------------------------------------------------------------------}

// Le dossier des morceaux avec son tampon, sauf s'il porte déjà celui de ce rendu ; refus si c'est celui d'un autre
function TSplitForm.PrepareFolder: Boolean;
var
  Folder, Difference: string;
  Stamp: TStringList;
  Found: TSearchRec;
  HasParts: Boolean;
begin
  Result := False;
  Folder := FOutputFile + kPartsSuffix + PathDelim;
  Difference := PartsStampDifference(FOutputFile, FStampText);
  if Difference <> '' then
  begin
    MessageDlg(Format(kMsgOtherRender, [Difference, Folder]), mtWarning, [mbOK], 0);
    Exit;
  end;
  if not FileExists(Folder + kStampName) then
  begin
    HasParts := False;
    if FindFirst(Folder + 'morceau*.mp4', faAnyFile and not faDirectory, Found) = 0 then
    begin
      HasParts := True;
      SysUtils.FindClose(Found);
    end;
    if HasParts then
    begin
      MessageDlg(Format(kMsgNoStamp, [Folder]), mtWarning, [mbOK], 0);
      Exit;
    end;
    if not ForceDirectories(Folder) then
      raise EInOutError.CreateFmt('dossier impossible à créer : %s', [Folder]);
    Stamp := TStringList.Create;
    try
      Stamp.Text := FStampText;
      Stamp.SaveToFile(Folder + kStampName, TEncoding.UTF8);
    finally
      Stamp.Free;
    end;
  end;
  Result := True;
end;

{------------------------------------------------------------------------------}

procedure TSplitForm.btnOkClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to High(FMachines) do
  begin
    FMachines[I].Name := Trim(FRows[I].NameEdit.Text);
    if FMachines[I].Name = '' then
      FMachines[I].Name := Format('Machine %d', [I + 1]);
    FMachines[I].Speed := FSpeeds[I];
    FMachines[I].EstimatedSeconds := SplitSeconds(FCost, kSegmentFrames, FMachines[I].FirstSegment,
      FMachines[I].LastSegment, FSpeeds[I], FSmoothing);  // gardé pour comparer au temps réel à l'assemblage
  end;
  try
    if not PrepareFolder then
      Exit;
    SaveSplitFile(FOutputFile + kPartsSuffix + PathDelim + kSplitFileName, FMachines, kSegmentFrames, FFramesTotal,
      FScenarioFile);
  except
    on E: Exception do
    begin
      MessageDlg(Format(kMsgSplitFailed, [E.Message]), mtError, [mbOK], 0);
      Exit;
    end;
  end;
  ModalResult := mrOk;
end;

{------------------------------------------------------------------------------}

function ShowSplitDialog(Scenario: TVideoScenario; Palette: TGradientPalette; const Mapping: TColorMapping;
  Kernel: TEngineKernelType; IsBla, IsAdaptive: Boolean; const FfmpegExe, OutputFile, ScenarioFile: string): Boolean;
var
  Renderer: TVideoRenderer;
  CostForm: TSplitCostForm;
  Form: TSplitForm;
  Cost: TDoubleDynArray;
  ErrorText, StampText: string;
  Width, Height: Integer;
begin
  Result := False;
  if (Scenario = nil) or (Palette = nil) then
    raise EArgumentException.Create('ShowSplitDialog : scénario ou palette nil');
  if (OutputFile = '') or (Scenario.TotalFrames <= kSegmentFrames) then
  begin
    MessageDlg(Format(kMsgTooShort, [kSegmentFrames]), mtWarning, [mbOK], 0);
    Exit;
  end;
  Renderer := TVideoRenderer.Create(Scenario, Palette, Mapping, Kernel, FfmpegExe, '', False, nil, 0, 0, IsBla,
    IsAdaptive, 0, -1, True);
  try
    CostForm := TSplitCostForm.Create(nil);
    try
      if not CostForm.Run(Renderer, ErrorText) then
      begin
        if ErrorText <> '' then
          MessageDlg(Format(kMsgProfileFailed, [ErrorText]), mtError, [mbOK], 0);
        Exit;
      end;
    finally
      CostForm.Free;
    end;
    Cost := Renderer.Cost;
  finally
    Renderer.Free;
  end;
  VideoFormatSize(Scenario.Format, Width, Height);  // vidéo entière : pas de réduction
  StampText := RenderStamp(Scenario, Palette, Mapping, Width, Height, kSegmentFrames, IsBla, IsAdaptive, Kernel);
  Form := TSplitForm.Create(nil);
  try
    Form.Prepare(Scenario.TotalFrames, Scenario.Smoothing, Cost, OutputFile, StampText);
    Form.ScenarioFile := ScenarioFile;
    Result := Form.ShowModal = mrOk;
  finally
    Form.Free;
  end;
end;

{------------------------------------------------------------------------------}

end.
