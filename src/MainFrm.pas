unit MainFrm;

interface

uses
  Windows, Messages, SysUtils, Classes, Types, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls, Buttons,
  AppEvnts, Math, Contnrs, Fractal.Types, Fractal.HighFloat, Fractal.Formulas, Fractal.Engine, Fractal.Palette,
  Fractal.Navigation,

  Fractal.Persistence, Fractal.Png, Fractal.View, Fractal.RustKernel, Fractal.Settings, ImgList, Menus, ToolWin,
  HelpFrm, ActnList, Fractal.Update
  {$IFDEF VER210} // Delphi 2010,
  //Action,ImageList;
  ;
  {$ELSE}         // Delphi XE2 et plus récent (incluant Delphi 13)
    ,UITypes,System.Actions, System.ImageList;
  {$ENDIF}

const
  kJuliaPreviewWidth = 240;
  kJuliaPreviewHeight = 180;
  kJuliaPreviewMaxIter = 300;
  kJuliaPreviewViewWidth = 3.5;
  kJuliaThreadCount = 2;
  kKeyZoomFactor = 2.0;
  kSmokeTimeoutMs = 30000;
  kSmokeDeepPixelSize = 1e-30;
  kSmokeBurningShipCenterX = -2;   // pointe de l'axe réel : Burning Ship = x² + c, point du bord exact (voir tests)
  // bord de l'ensemble de Julia de c par défaut (copie de kJuliaBorderX/Y de tests/TestFractalPerturbation.pas, que
  // l'application ne peut pas utiliser), arrondi à la précision Extended
  kSmokeJuliaCenterX = -1.43989885350280045967;
  kSmokeJuliaCenterY = 0.0599979357857714378993;
  kPerturbationDoneText = '%s · perturbation : terminé en %d ms';
  kPerturbationProgressText = '%s · perturbation : passe %d/%d   %d ms';
  kPerturbationReferenceText = '%s · perturbation : orbite de référence…';
  kRenderPollMs = 20;
  // éditeur d'un paramètre de formule : libellé et champ sur une ligne, curseur sur toute la largeur en dessous
  kParamRowHeight = 56;
  kParamLabelWidth = 150;
  kParamEditLeft = 160;
  kParamEditWidth = 94;
  kParamSliderTop = 26;
  kParamSliderHeight = 26;
  kExportWaitMs = 60000;
  kFracFilter = 'Lieu fractal (*.frac)|*.frac';
  kPngFilter = 'Image PNG (*.png)|*.png';
  kModeSmoothIndex = 0;  // ordre des éléments de cbColoringMode
  kModeBandsIndex = 1;
  // notes de la vérification de mise à jour, dans la barre d'état (les échecs : Fractal.Update)
  kUpdateAvailableFormat = 'Version %s disponible.';
  // résultat de la vérification, traité hors du OnTerminate du fil (une exception y tuerait le programme)
  WM_UPDATE_CHECKED = WM_USER + 1;
  WM_OFFER_RESUME = WM_USER + 2;

type
  TMainForm = class(TForm)
    lblNavMode: TLabel;
    cbNavMode: TComboBox;
    btnBack: TBitBtn;
    btnForward: TBitBtn;
    sbStatus: TStatusBar;
    pnlSide: TPanel;
    lblMaxIter: TLabel;
    cbFormula: TComboBox;
    pnlParams: TPanel;
    edMaxIter: TEdit;
    chkAutoIter: TCheckBox;
    lblOffset: TLabel;
    lblRepeats: TLabel;
    lblStretch: TLabel;
    cbPalette: TComboBox;
    btnEditPalette: TButton;
    tbOffset: TTrackBar;
    tbRepeats: TTrackBar;
    tbStretch: TTrackBar;
    chkInvert: TCheckBox;
    CategoryPanelEffects: TCategoryPanel;
    lblEffectMode: TLabel;
    cbColoringMode: TComboBox;
    lblBandWidth: TLabel;
    tbBandWidth: TTrackBar;
    lblShading: TLabel;
    tbShading: TTrackBar;
    chkContours: TCheckBox;
    lblContourWidth: TLabel;
    tbContourWidth: TTrackBar;
    chkRelief: TCheckBox;
    lblLightAngle: TLabel;
    tbLightAngle: TTrackBar;
    lblReliefIntensity: TLabel;
    tbReliefIntensity: TTrackBar;
    lblReliefHeight: TLabel;
    tbReliefHeight: TTrackBar;
    lbFavorites: TListBox;
    splSide: TSplitter;
    pnlCollapse: TPanel;
    btnCollapse: TSpeedButton;
    tmrDisplay: TTimer;
    ImageList1: TImageList;
    MainMenu1: TMainMenu;
    MenuTopFichier1: TMenuItem;
    MenuOuvrirFractale: TMenuItem;
    MenuEnregistrerFractale: TMenuItem;
    MenuTopImage1: TMenuItem;
    MenuSauverEnPNG1: TMenuItem;
    MenuSauverRenduEnHD1: TMenuItem;
    PanelCategories: TCategoryPanelGroup;
    CategoryPanelNavigation: TCategoryPanel;
    CategoryPanelFavorites: TCategoryPanel;
    Panel2: TPanel;
    CategoryPanelColors: TCategoryPanel;
    CategoryPanelFormulas: TCategoryPanel;
    Label1: TLabel;
    Fin1: TMenuItem;
    MenuReinitialiserTout: TMenuItem;
    N1: TMenuItem;
    btnHome: TBitBtn;
    btnResetFormula: TBitBtn;
    btnResetColors: TBitBtn;
    btnResetEffects: TBitBtn;
    ToolBar1: TToolBar;
    ToolButton2: TToolButton;
    ImageList2: TImageList;
    btnAddFavorite: TToolButton;
    ToolButton3: TToolButton;
    btnDeleteFavorite: TToolButton;
    ToolButton5: TToolButton;
    btnEditFavoriteName: TToolButton;
    Aide1: TMenuItem;
    MenuAideClavier: TMenuItem;
    MenuAideSouris: TMenuItem;
    MenuAideGestes: TMenuItem;
    MenuAideEffets: TMenuItem;
    N2: TMenuItem;
    ActionList1: TActionList;
    Action_DelphiEngine: TAction;
    Action_RustEngine: TAction;
    EngindecalculDelphi1: TMenuItem;
    EngindecalculeRust1: TMenuItem;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);

    procedure BackClick(Sender: TObject);
    procedure ForwardClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure ExportPngClick(Sender: TObject);
    procedure HiResClick(Sender: TObject);
    procedure AddFavoriteClick(Sender: TObject);
    procedure FavoritesDblClick(Sender: TObject);
    procedure FavoritesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TogglePanelClick(Sender: TObject);
    procedure EditPaletteClick(Sender: TObject);
    procedure ColorSliderChange(Sender: TObject);
    procedure EffectChange(Sender: TObject);
    procedure MaxIterEditExit(Sender: TObject);
    procedure MaxIterEditKeyPress(Sender: TObject; var Key: Char);
    procedure AutoIterClick(Sender: TObject);
    procedure btnHomeClick(Sender: TObject);
    procedure btnResetFormulaClick(Sender: TObject);
    procedure btnResetColorsClick(Sender: TObject);
    procedure btnResetEffectsClick(Sender: TObject);
    procedure btnDeleteFavoriteClick(Sender: TObject);
    procedure btnEditFavoriteNameClick(Sender: TObject);
    procedure MenuAideClavierClick(Sender: TObject);
    procedure MenuAideSourisClick(Sender: TObject);
    procedure MenuAideGestesClick(Sender: TObject);
    procedure MenuAideEffetsClick(Sender: TObject);
    procedure MenuAideAProposClick(Sender: TObject);
    procedure MenuImageVideoClick(Sender: TObject);
    procedure Fin1Click(Sender: TObject);
    procedure Action_RustEngineExecute(Sender: TObject);
    procedure ResetAllClick(Sender: TObject);
  private
    FView: TFractalView;
    FEngine: TRenderEngine;
    FJuliaEngine: TRenderEngine;
    FJuliaFormula: TJuliaFormula;
    FNavigator: TNavigator;
    FFormula: TFractalFormula;
    FPalette: TGradientPalette;
    FMapping: TColorMapping;
    FMapper: TColorMapper;
    FAppEvents: TApplicationEvents;
    FIsAutoIter: Boolean;
    FAreColorsChanged: Boolean;
    FIsUpdating: Boolean;
    FParamEdits: array of TEdit;          // un champ et un curseur par paramètre de la formule courante
    FParamSliders: array of TTrackBar;
    FMouseX: Integer;
    FMouseY: Integer;
    FStatusMessage: string;
    FIsFullScreen: Boolean;
    FSavedBounds: TRect;
    FSavedWindowState: TWindowState;
    FWasSidePanelVisible: Boolean;
    FPalettes: TObjectList;
    FFavorites: TFavoriteStore;
    FHiResForm: TForm;  // THiResForm, déclaré dans l'implémentation pour éviter une dépendance d'interface
    FVideoForm: TForm;  // TVideoForm, idem ; non modale, gardée pour conserver le scénario
    FSmokeLog: TStringList;
    FHasSmokeFailure: Boolean;
    FSettings: TAppSettings;
    FIsSessionEnabled: Boolean;  // vrai après RestoreSession : le test de fumée ne lit ni n'écrit la session
    FUpdateConfig: TUpdateConfig;
    FInstalledVersion: TFileVersion;
    FUpdateThread: TUpdateCheckThread;  // libéré dans FormDestroy, jamais dans son propre OnTerminate
    FIsUpdateCheckHandled: Boolean;
    FUpdateCheckResult: TUpdateCheckResult;  // copies des résultats du fil, lues par WMUpdateChecked
    FUpdateManifest: TUpdateManifest;
    FUpdateErrorText: string;
    FShouldRestart: Boolean;
    FIsAboutShowing: Boolean;  // la fenêtre « À propos » fait sa propre recherche : pas de seconde proposition
    procedure WMUpdateChecked(var Message: TMessage); message WM_UPDATE_CHECKED;
    procedure WMOfferResume(var Message: TMessage); message WM_OFFER_RESUME;
    procedure InitNavigation;
    procedure AppMessage(var Msg: TMsg; var Handled: Boolean);
    procedure ViewMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure ViewMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure ViewMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure ViewGesture(Sender: TObject; const EventInfo: TGestureEventInfo; var Handled: Boolean);
    procedure ViewResize(Sender: TObject);
    procedure NavigatorViewChanged(Sender: TObject; const Change: TViewChange);
    procedure NavigatorSelectionChanged(Sender: TObject);
    procedure NavigatorPrecisionLimit(Sender: TObject);
    procedure NavigatorJuliaPoint(Sender: TObject; const P: TComplexPoint);
    procedure RenderJuliaPreview;
    procedure InitKernelPanel;
    procedure UpdateKernelEpsilon;
    procedure RefreshPerturbationAllowed;
    procedure NavigatorHistoryChanged(Sender: TObject);
    procedure NavigatorZoomPreview(Sender: TObject; X, Y: Integer; Factor: TFloat);
    procedure NavModeChange(Sender: TObject);
    procedure DisplayTimer(Sender: TObject);
    procedure RenderCurrent;
    procedure RebuildMapper;
    procedure ColorsChanged;
    procedure ColorizeBuffer(Engine: TRenderEngine; Bitmap: TBitmap);
    procedure SetPanelText(Index: Integer; const Text: string);
    procedure UpdateStatus;
    function PerturbationStatusText(const S: TRenderStatus): string;
    procedure UpdateHistoryButtons;
    function WaitForRender(TimeoutMs: Cardinal): Boolean;
    procedure InitFormulaPanel;
    procedure FormulaComboChange(Sender: TObject);
    procedure SetFormula(AFormula: TFractalFormula; IsResetView: Boolean);
    procedure BuildParamEditors;

    procedure ParamEditExit(Sender: TObject);
    procedure ParamEditKeyPress(Sender: TObject; var Key: Char);
    procedure ApplyParamEdit(Edit: TEdit);
    procedure ParamSliderChange(Sender: TObject);
    procedure UpdateParamSlider(Index: Integer);
    procedure ApplyMaxIterEdit;
    procedure UpdateMaxIterControls;

    procedure SetSidePanelVisible(IsVisible: Boolean);
    procedure ToggleFullScreen;
    procedure InitColorPanel;
    procedure FillPaletteCombo;
    procedure SelectMatchingPalette;
    procedure PaletteComboChange(Sender: TObject);

    procedure UpdateColorControls;
    procedure UpdateEffectControls;
    procedure UpdateEffectEnabling;
    procedure PaletteEditorChange(Sender: TObject);
    procedure InitFilePanel;
    function CaptureLocation: TFractalLocation;
    function CurrentSuggestedName: string;
    procedure ApplyLocation(Location: TFractalLocation);
    function LocationAsPngText(Location: TFractalLocation): RawByteString;
    procedure ExportViewPng(const FileName: string);
    procedure RefreshFavorites;
    procedure DeleteSelectedFavorite;
    procedure PrepareHiResForm(Sender: TObject);
    procedure PrepareVideoForm(Sender: TObject);
    procedure ShowVideoStep(Sender: TObject; Index: Integer);
    procedure ShowHelp(Topic: THelpTopic);

    procedure CheckSmokeStep(const StepName: string);
    procedure CheckEffectsSmoke;
    procedure CheckResetAllSmoke;
    procedure CheckUpdateFormSmoke;
    procedure CheckAboutFormSmoke;
    procedure CheckSplitFormsSmoke;
    procedure CheckVideoFormSmoke;
    procedure SmokeException(Sender: TObject; E: Exception);

    procedure SelectKernel(Kernel: TEngineKernelType);
    procedure ApplyNavMode;
    procedure ResetAll;
    procedure SaveSession;
    function FolderOrDefault(const Folder: string): string;
    procedure UpdateCheckDone(Sender: TObject);
    procedure ShowUpdateForm(const Manifest: TUpdateManifest);
  public
    function RunSmokeTest(const OutputFile: string): Integer;
    procedure RestoreSession;
    procedure StartUpdateCheck;
    procedure OfferInterruptedRenders;  // une fois la fenêtre affichée
    property ShouldRestart: Boolean read FShouldRestart;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.dfm}

uses
  PaletteEditorFrm, HiResFrm, UpdateFrm, AboutFrm, VideoFrm, Fractal.VideoScenario, Fractal.VideoEncoder,
  Fractal.VideoRender, Fractal.VideoSplit, SplitCostFrm, SplitFrm, ResumePartsFrm;

{------------------------------------------------------------------------------}

function ToNavButton(Button: TMouseButton): TNavButton;
begin
  case Button of
    mbRight: Result := nbRight;
    mbMiddle: Result := nbMiddle;
  else
    Result := nbLeft;
  end;
end;

{------------------------------------------------------------------------------}

function CountLitPixels(Bitmap: TBitmap): Integer;
var
  X, Y: Integer;
  P: PCardinal;
begin
  Result := 0;
  for Y := 0 to Bitmap.Height - 1 do
  begin
    P := Bitmap.ScanLine[Y];
    for X := 0 to Bitmap.Width - 1 do
    begin
      if P^ and $FFFFFF <> 0 then
        Inc(Result);
      Inc(P);
    end;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FView := TFractalView.Create(Self);
  FView.Parent := Self;
  FView.Align := alClient;
  FView.OnMouseDown := ViewMouseDown;
  FView.OnMouseMove := ViewMouseMove;
  FView.OnMouseUp := ViewMouseUp;
  FView.OnGesture := ViewGesture;

  FEngine := TRenderEngine.Create(CpuCount);
  FJuliaEngine := TRenderEngine.Create(kJuliaThreadCount);
  FJuliaFormula := TJuliaFormula.Create;
  FJuliaFormula.MaxIter := kJuliaPreviewMaxIter;
  FFormula := TMandelbrotFormula.Create;
  FIsAutoIter := True;
  FPalette := CreateBuiltInPalette(0);
  FMapping := DefaultColorMapping;
  RebuildMapper;
  FSettings := DefaultAppSettings;

  FAppEvents := TApplicationEvents.Create(Self);
  FAppEvents.OnMessage := AppMessage;
  tmrDisplay.OnTimer := DisplayTimer;
  InitNavigation;
  InitFormulaPanel;
  InitColorPanel;
  InitFilePanel;
  InitKernelPanel;
  UpdateKernelEpsilon;
  FView.OnResize := ViewResize;

  FNavigator.Reset(MakeViewport(FFormula.DefaultCenterX, FFormula.DefaultCenterY, FFormula.DefaultWidth,
    Max(1, FView.ClientWidth), Max(1, FView.ClientHeight)));
  // après Reset, qui efface le message d'état
  if not IsRustKernelAvailable then
    FStatusMessage := RustKernelStatus;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  if FUpdateThread <> nil then
  begin
    // WaitFor depuis le fil principal traite les Synchronize : OnTerminate ne doit plus être appelé
    FUpdateThread.OnTerminate := nil;
    Hide;  // une vérification lente (délais de 10 s) ne laisse pas une fenêtre figée à l'écran
    FUpdateThread.WaitFor;
    FreeAndNil(FUpdateThread);
  end;
  tmrDisplay.Enabled := False;
  FView.OnResize := nil;
  FView.OnMouseDown := nil;
  FView.OnMouseMove := nil;
  FView.OnMouseUp := nil;
  FView.OnGesture := nil;
  FAppEvents.OnMessage := nil;
  FreeAndNil(FEngine);
  FreeAndNil(FJuliaEngine);
  FreeAndNil(FNavigator);
  FreeAndNil(FMapper);
  FreeAndNil(FPalette);
  FreeAndNil(FPalettes);
  FreeAndNil(FFavorites);
  FreeAndNil(FJuliaFormula);
  FreeAndNil(FFormula);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.InitNavigation;
var
  I: Integer;
begin
  FNavigator := TNavigator.Create;
  FNavigator.OnViewChanged := NavigatorViewChanged;
  FNavigator.OnSelectionChanged := NavigatorSelectionChanged;
  FNavigator.OnPrecisionLimit := NavigatorPrecisionLimit;
  FNavigator.OnJuliaPoint := NavigatorJuliaPoint;
  FNavigator.OnHistoryChanged := NavigatorHistoryChanged;
  FNavigator.OnZoomPreview := NavigatorZoomPreview;
  for I := 0 to High(kNavigationModes) do
    cbNavMode.Items.Add(kNavigationModes[I].DisplayName);
  cbNavMode.ItemIndex := 0;
  cbNavMode.OnChange := NavModeChange;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_F11 then
  begin
    ToggleFullScreen;
    Key := 0;
    Exit;
  end;

  if Key = VK_ESCAPE then
  begin
    FNavigator.CancelSelection;
    Key := 0;
    Exit;
  end;

  // les touches de navigation ne doivent pas voler la saisie dans les champs du panneau
  if (ActiveControl is TCustomEdit) or (ActiveControl is TCustomComboBox) or (ActiveControl is TCustomListBox)
    or (ActiveControl is TTrackBar) then
    Exit;

  case Key of
    VK_ADD, VK_OEM_PLUS:
      FNavigator.ZoomCenter(kKeyZoomFactor);
    VK_SUBTRACT, VK_OEM_MINUS:
      FNavigator.ZoomCenter(1 / kKeyZoomFactor);
    VK_LEFT:
      FNavigator.KeyPan(-1, 0);
    VK_RIGHT:
      FNavigator.KeyPan(1, 0);
    VK_UP:
      FNavigator.KeyPan(0, -1);
    VK_DOWN:
      FNavigator.KeyPan(0, 1);
    VK_BACK:
      FNavigator.GoBack;
  else
    Exit;
  end;
  Key := 0;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.AppMessage(var Msg: TMsg; var Handled: Boolean);
var
  P: TPoint;
begin
  // la molette va au contrôle sous le curseur, pas à celui qui a le focus
  if (Msg.message <> WM_MOUSEWHEEL) or not FView.HandleAllocated then
    Exit;
  P := Point(SmallInt(LoWord(Msg.lParam)), SmallInt(HiWord(Msg.lParam)));
  if WindowFromPoint(P) <> FView.Handle then
    Exit;
  P := FView.ScreenToClient(P);
  FNavigator.MouseWheel(SmallInt(HiWord(Msg.wParam)), P.X, P.Y);
  Handled := True;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ViewMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FNavigator.MouseDown(ToNavButton(Button), X, Y);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ViewMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  FMouseX := X;
  FMouseY := Y;
  FNavigator.MouseMove(X, Y, ssLeft in Shift);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ViewMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FNavigator.MouseUp(ToNavButton(Button), X, Y);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ViewGesture(Sender: TObject; const EventInfo: TGestureEventInfo; var Handled: Boolean);
begin
  // tablette : pincement = zoom, glisser à un doigt = déplacement ; les autres gestes restent à Windows
  case EventInfo.GestureID of
    igiZoom:
      FNavigator.PinchGesture(EventInfo.Location.X, EventInfo.Location.Y, EventInfo.Distance,
        gfBegin in EventInfo.Flags, gfEnd in EventInfo.Flags);
    igiPan:
      FNavigator.PanGesture(EventInfo.Location.X, EventInfo.Location.Y, gfBegin in EventInfo.Flags,
        gfEnd in EventInfo.Flags);
  else
    Exit;
  end;
  Handled := True;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ViewResize(Sender: TObject);
begin
  FNavigator.SetPixelSize(Max(1, FView.ClientWidth), Max(1, FView.ClientHeight));
end;

{------------------------------------------------------------------------------}

procedure TMainForm.NavigatorViewChanged(Sender: TObject; const Change: TViewChange);
var
  V: TViewport;
begin
  FStatusMessage := '';
  V := FNavigator.Viewport;
  if FIsAutoIter then
  begin
    FFormula.MaxIter := AutoMaxIter(V);
    UpdateMaxIterControls;
  end;
  if Change.Kind = vckPan then
    FEngine.RenderShifted(V, FFormula, Change.DX, Change.DY)
  else
    FEngine.Render(V, FFormula);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.NavigatorSelectionChanged(Sender: TObject);
begin
  FView.SetSelection(FNavigator.SelectionRect, FNavigator.HasSelection);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.NavigatorPrecisionLimit(Sender: TObject);
begin
  FStatusMessage := 'Limite de précision atteinte : zoom bloqué.';
end;

{------------------------------------------------------------------------------}

procedure TMainForm.NavigatorJuliaPoint(Sender: TObject; const P: TComplexPoint);
begin
  FJuliaFormula.SetParam(FJuliaFormula.IndexOfParam('cx'), P.X);
  FJuliaFormula.SetParam(FJuliaFormula.IndexOfParam('cy'), P.Y);
  RenderJuliaPreview;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.RenderJuliaPreview;
begin
  FJuliaEngine.Render(MakeViewport(0, 0, kJuliaPreviewViewWidth, kJuliaPreviewWidth, kJuliaPreviewHeight),
    FJuliaFormula);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.NavigatorHistoryChanged(Sender: TObject);
begin
  UpdateHistoryButtons;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.NavigatorZoomPreview(Sender: TObject; X, Y: Integer; Factor: TFloat);
begin
  FView.SetZoomPreview(X, Y, Factor);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.NavModeChange(Sender: TObject);
begin
  ApplyNavMode;
  FView.SetFocus;
end;

{------------------------------------------------------------------------------}

// Sans SetFocus : aussi appelé au démarrage, avant que la fenêtre soit visible
procedure TMainForm.ApplyNavMode;
begin
  FNavigator.SetMode(kNavigationModes[cbNavMode.ItemIndex]);
  FView.IsJuliaVisible := FNavigator.Mode is TJuliaNavigationMode;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.InitKernelPanel;
begin
  Action_DelphiEngine.Tag := TEngineKernelToByte[ekDelphi];
  Action_RustEngine.Tag := TEngineKernelToByte[ekRust];
  Action_DelphiEngine.Enabled := true;
  Action_RustEngine.Enabled := IsRustKernelAvailable;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateKernelEpsilon;
begin
  // la limite de zoom suit le noyau réellement utilisé (une formule sans équivalent Rust reste en Delphi)
  FNavigator.Epsilon := TRenderEngine.GetEpsilon(FEngine.ResolveKernel(FFormula));
  RefreshPerturbationAllowed;
end;

{------------------------------------------------------------------------------}

// La prise en charge de la perturbation dépend de la formule et de ses paramètres (puissance de Multibrot) :
// à rappeler après tout changement de l'un ou des autres.
procedure TMainForm.RefreshPerturbationAllowed;
begin
  FNavigator.IsPerturbationAllowed := FFormula.IsPerturbationSupported;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.BackClick(Sender: TObject);
begin
  FNavigator.GoBack;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.btnHomeClick(Sender: TObject);
begin
  FNavigator.GoToView(MakeViewport(FFormula.DefaultCenterX, FFormula.DefaultCenterY, FFormula.DefaultWidth, 1, 1));
end;

{------------------------------------------------------------------------------}

procedure TMainForm.btnResetColorsClick(Sender: TObject);
begin
  FMapping := WithDefaultColors(FMapping);  // les effets ont leur propre bouton
  UpdateColorControls;  // repositionne les curseurs sous la garde FIsUpdating
  ColorsChanged;
  {pour le reset eventuel de la palette:
   cbPalette.ItemIndex := 0;
  P aletteComboChange(nil);}
end;

{------------------------------------------------------------------------------}

procedure TMainForm.btnResetEffectsClick(Sender: TObject);
begin
  FMapping := WithDefaultEffects(FMapping);
  UpdateEffectControls;
  ColorsChanged;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.btnResetFormulaClick(Sender: TObject);
begin
  FFormula.ResetParams;
  RefreshPerturbationAllowed;
  BuildParamEditors;  // champs et curseurs reconstruits avec les valeurs par défaut
  RenderCurrent;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ForwardClick(Sender: TObject);
begin
  FNavigator.GoForward;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateHistoryButtons;
begin
  btnBack.Enabled := FNavigator.CanGoBack;
  btnForward.Enabled := FNavigator.CanGoForward;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.RenderCurrent;
begin
  FEngine.Render(FNavigator.Viewport, FFormula);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.RebuildMapper;
begin
  FreeAndNil(FMapper);
  FMapper := TColorMapper.Create(FPalette, FMapping);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ColorsChanged;
begin
  RebuildMapper;
  FAreColorsChanged := True;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ColorizeBuffer(Engine: TRenderEngine; Bitmap: TBitmap);
var
  Y: Integer;
begin
  if (Engine.Buffer.Width = 0) or (Engine.Buffer.Height = 0) then
    Exit;

  if (Bitmap.Width <> Engine.Buffer.Width) or (Bitmap.Height <> Engine.Buffer.Height) then
  begin
    Bitmap.PixelFormat := pf32bit;
    Bitmap.SetSize(Engine.Buffer.Width, Engine.Buffer.Height);
  end;

  for Y := 0 to Engine.Buffer.Height - 1 do
    FMapper.MapBufferRow(Engine.Buffer, Y, Bitmap.ScanLine[Y]);  // sans relief : le chemin rapide de MapRow
end;

{------------------------------------------------------------------------------}

procedure TMainForm.DisplayTimer(Sender: TObject);
var
  IsChanged: Boolean;
  Errors: string;
begin
  IsChanged := False;
  if FEngine.Buffer.TakeDirtyFlag or FAreColorsChanged then
  begin
    ColorizeBuffer(FEngine, FView.Bitmap);
    IsChanged := True;
  end;

  if FView.IsJuliaVisible and (FJuliaEngine.Buffer.TakeDirtyFlag or FAreColorsChanged) then
  begin
    ColorizeBuffer(FJuliaEngine, FView.JuliaBitmap);
    IsChanged := True;
  end;

  FAreColorsChanged := False;
  if IsChanged then
    FView.Invalidate;
  Errors := FEngine.TakeErrors;
  if Errors <> '' then
    FStatusMessage := 'Erreur de calcul : ' + Copy(Errors, 1, Pos(#13, Errors + #13) - 1);
  UpdateStatus;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.SetPanelText(Index: Integer; const Text: string);
begin
  if sbStatus.Panels[Index].Text <> Text then
    sbStatus.Panels[Index].Text := Text;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateStatus;
var
  V: TViewport;
  S: TRenderStatus;
  Msg: string;
begin
  V := FNavigator.Viewport;
  SetPanelText(0, CoordinateText(V, FMouseX, FMouseY));
  SetPanelText(1, 'zoom ' + FormatFloat('0.00e+0', V.Zoom));
  SetPanelText(2, IntToStr(FFormula.MaxIter) + ' it.');
  S := FEngine.Status;
  if S.IsPerturbation then
    SetPanelText(3, PerturbationStatusText(S))
  else if S.IsComplete then
    SetPanelText(3, Format('%s : terminé en %d ms', [fEngine.GetDisplayName(S.Kernel), S.ElapsedMs]))
  else
    SetPanelText(3, Format('%s : passe %d/%d   %d ms', [fEngine.GetDisplayName(S.Kernel), S.CurrentPass, S.PassCount,
      S.ElapsedMs]));
  Msg := FStatusMessage;
  // l'epsilon du navigateur suit le moteur choisi : une vue profonde en Delphi peut dépasser la limite de Rust
  case FNavigator.PrecisionOf(V) of
    psWarning:
      Msg := 'Limite de précision proche. ' + Msg;
    psLimit:
      Msg := Format('Vue au-delà de la précision du moteur %s : revenez en arrière ou changez de moteur. ',
        [FEngine.GetDisplayName(S.Kernel)]) + Msg;
  end;
  SetPanelText(4, Msg);
end;

{------------------------------------------------------------------------------}

function TMainForm.PerturbationStatusText(const S: TRenderStatus): string;
var
  Name: string;
begin
  Name := FEngine.GetDisplayName(S.Kernel);
  if S.IsReferencePending then
    Result := Format(kPerturbationReferenceText, [Name])
  else if S.IsComplete then
    Result := Format(kPerturbationDoneText, [Name, S.ElapsedMs])
  else
    Result := Format(kPerturbationProgressText, [Name, S.CurrentPass, S.PassCount, S.ElapsedMs]);
end;

{------------------------------------------------------------------------------}

function TMainForm.WaitForRender(TimeoutMs: Cardinal): Boolean;
var
  Start: Cardinal;
begin
  Start := GetTickCount;
  repeat
    Application.ProcessMessages;
    if FEngine.WaitUntilComplete(kRenderPollMs) then
    begin
      if FEngine.Status.IsComplete then
        Exit(True);
      Sleep(1);  // rendu annulé et non relancé : ne pas tourner à vide
    end;
  until GetTickCount - Start > TimeoutMs;
  Result := False;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.CheckSmokeStep(const StepName: string);
var
  Errors: string;
begin
  Errors := FEngine.TakeErrors;  // avant DisplayTimer, qui les consommerait aussi
  if Errors <> '' then
    raise Exception.Create(StepName + ' : erreur de calcul : ' + Errors);
  DisplayTimer(nil);
  if CountLitPixels(FView.Bitmap) = 0 then
    raise Exception.Create(StepName + ' : image entièrement noire');
end;

{------------------------------------------------------------------------------}

function BitmapChecksum(Bitmap: TBitmap): Cardinal;
var
  X, Y: Integer;
  P: PCardinal;
begin
  Result := 0;
  for Y := 0 to Bitmap.Height - 1 do
  begin
    P := Bitmap.ScanLine[Y];
    for X := 0 to Bitmap.Width - 1 do
    begin
      Result := (Result shl 5) xor (Result shr 27) xor (P^ and $FFFFFF);
      Inc(P);
    end;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.CheckEffectsSmoke;
const
  kSmokeLightPosition = 30;  // lumière à 150 degrés, autre que celle par défaut
var
  Smooth, Effects: Cardinal;
begin
  if not WaitForRender(kSmokeTimeoutMs) then
    raise Exception.Create('rendu avant les effets non terminé');
  DisplayTimer(nil);
  Smooth := BitmapChecksum(FView.Bitmap);
  cbColoringMode.ItemIndex := kModeBandsIndex;
  EffectChange(cbColoringMode);
  chkContours.Checked := True;
  chkRelief.Checked := True;
  tbLightAngle.Position := kSmokeLightPosition;
  if (FMapping.Mode <> cmBands) or not FMapping.HasContours or not FMapping.HasRelief
    or (Abs(FMapping.LightAngle - (kMaxLightAngle - kSmokeLightPosition)) > 1e-9) then
    raise Exception.Create('effets de couleur non appliqués');
  if not tbBandWidth.Enabled or not tbReliefHeight.Enabled then
    raise Exception.Create('curseurs d''effets grisés alors qu''actifs');
  DisplayTimer(nil);
  Effects := BitmapChecksum(FView.Bitmap);
  if Effects = Smooth then
    raise Exception.Create('bandes et relief sans effet sur l''image');
  cbColoringMode.ItemIndex := kModeSmoothIndex;
  EffectChange(cbColoringMode);
  chkContours.Checked := False;
  chkRelief.Checked := False;
  tbLightAngle.Position := LightAngleToSlider(kDefaultLightAngle);
  DisplayTimer(nil);
  if tbBandWidth.Enabled or tbReliefHeight.Enabled then
    raise Exception.Create('curseurs d''effets non grisés');
  if BitmapChecksum(FView.Bitmap) <> Smooth then
    raise Exception.Create('retour au rendu lisse différent de l''original');
  FSmokeLog.Add('Bandes et relief OK');
end;

{------------------------------------------------------------------------------}

// Réinitialiser tout : après des changements de formule, de couleurs, d'effets et de mode, l'écran revient à celui
// du démarrage.
procedure TMainForm.CheckResetAllSmoke;
var
  Default: TColorMapping;
begin
  SetFormula(TMultibrotFormula.Create, True);
  FMapping.Repeats := FMapping.Repeats + 1;
  FMapping.HasRelief := True;
  ColorsChanged;
  cbNavMode.ItemIndex := High(kNavigationModes);
  ApplyNavMode;
  ResetAll;
  if not WaitForRender(kSmokeTimeoutMs) then
    raise Exception.Create('rendu après réinitialisation non terminé');
  CheckSmokeStep('réinitialisation');
  Default := DefaultColorMapping;
  if not (FFormula is TMandelbrotFormula) or FMapping.HasRelief or (FMapping.Repeats <> Default.Repeats)
    or (cbPalette.ItemIndex <> 0) or (cbNavMode.ItemIndex <> 0) or FView.IsJuliaVisible
    or not Action_DelphiEngine.Checked or FNavigator.CanGoBack then
    raise Exception.Create('réinitialisation incomplète');
  FSmokeLog.Add('Réinitialisation OK');
end;

{------------------------------------------------------------------------------}

// Fenêtre « Mise à jour » : texte et bouton de gauche selon que la version est obligatoire ou non (sans ShowModal,
// sans réseau).
procedure TMainForm.CheckUpdateFormSmoke;
const
  kExpectedMessage = 'La version 0.6.0.0 est disponible (version installée : 0.5.0.0).';
var
  Form: TUpdateForm;
  Manifest: TUpdateManifest;
  Installed: TFileVersion;
begin
  Manifest.Version[0] := 0;
  Manifest.Version[1] := 6;
  Manifest.Version[2] := 0;
  Manifest.Version[3] := 0;
  Manifest.IsMandatory := True;
  Manifest.Notes := '';
  Manifest.ExeSha256 := '';
  Manifest.DllSha256 := '';
  Installed[0] := 0;
  Installed[1] := 5;
  Installed[2] := 0;
  Installed[3] := 0;
  Form := TUpdateForm.Create(nil);
  try
    Form.Prepare(Manifest, Installed, 'http://localhost/manifeste.ini', ExtractFilePath(ParamStr(0)));
    if Form.lblMessage.Caption <> kExpectedMessage then
      raise Exception.Create('texte de la fenêtre de mise à jour : ' + Form.lblMessage.Caption);
    if Form.btnLater.Caption <> 'Quitter' then
      raise Exception.Create('bouton « Quitter » attendu pour une version obligatoire');
    Manifest.IsMandatory := False;
    Form.Prepare(Manifest, Installed, 'http://localhost/manifeste.ini', ExtractFilePath(ParamStr(0)));
    if Form.lblMessage.Caption <> kExpectedMessage then
      raise Exception.Create('texte de la fenêtre de mise à jour (non obligatoire) : ' + Form.lblMessage.Caption);
    if Form.btnLater.Caption <> 'Plus tard' then
      raise Exception.Create('bouton « Plus tard » attendu pour une version facultative');
  finally
    Form.Free;
  end;
  FSmokeLog.Add('Fenêtre de mise à jour OK');
end;

{------------------------------------------------------------------------------}

// Fenêtres de la répartition, lues de leur .dfm (sans ShowModal) : lignes des machines de « Répartir » proposées et
// nommées, choix de la plage de « Reprendre des morceaux » selon repartition.txt
procedure TMainForm.CheckSplitFormsSmoke;
const
  kFrames = 1000;
var
  CostForm: TSplitCostForm;
  Split: TSplitForm;
  Resume: TResumePartsForm;
  Cost: TDoubleDynArray;
  Machines: TSplitMachines;
  I: Integer;
begin
  CostForm := TSplitCostForm.Create(nil);
  try
    if CostForm.tmrCost.Enabled then
      raise Exception.Create('répartition : le minuteur du profil tourne avant le rendu');
  finally
    CostForm.Free;
  end;
  SetLength(Cost, kFrames + 1);
  for I := 0 to kFrames do
    Cost[I] := I;
  Split := TSplitForm.Create(nil);
  try
    Split.Prepare(kFrames, 1, Cost, ExtractFilePath(ParamStr(0)) + 'smoke-repartition.mp4', '');
    if (Length(Split.Machines) <> 3) or (Split.cbCount.Text <> '3') then
      raise Exception.CreateFmt('répartir : %d machines proposées au lieu de 3', [Length(Split.Machines)]);
    if not Split.Rows[2].NameEdit.Visible or Split.Rows[3].NameEdit.Visible then
      raise Exception.Create('répartir : lignes visibles incorrectes');
    if (LocalComputerName <> '') and (Split.Rows[0].NameEdit.Text <> LocalComputerName) then
      raise Exception.Create('répartir : la première ligne ne porte pas le nom de cet ordinateur');
    if (Split.Rows[1].FirstEdit.Text <> IntToStr(Split.Machines[1].FirstSegment * kSegmentFrames)) or
      (Split.Rows[2].LastLabel.Caption <> IntToStr(kFrames - 1)) then
      raise Exception.Create('répartir : plages affichées incorrectes');
  finally
    Split.Free;
  end;
  if FileExists(ExtractFilePath(ParamStr(0)) + 'smoke-repartition.mp4' + kPartsSuffix + PathDelim + kStampName) then
    raise Exception.Create('répartir : dossier des morceaux créé sans OK');
  Resume := TResumePartsForm.Create(nil);
  try
    Resume.Prepare(nil);
    if not Resume.rbWhole.Checked or Resume.rbMachine.Enabled or Resume.cbMachine.Enabled then
      raise Exception.Create('reprendre : sans repartition.txt, toute la vidéo doit être choisie');
    SetLength(Machines, 2);
    Machines[0].Name := 'Autre';
    Machines[0].FirstSegment := 0;
    Machines[0].LastSegment := 9;
    Machines[1].Name := LocalComputerName;
    Machines[1].FirstSegment := 10;
    Machines[1].LastSegment := 19;
    Resume.Prepare(Machines);
    if not Resume.rbMachine.Checked or (Resume.cbMachine.Items.Count <> 2) or not Resume.cbMachine.Enabled or
      Resume.edFirst.Enabled then
      raise Exception.Create('reprendre : avec repartition.txt, une machine doit être choisie');
    if (LocalComputerName <> '') and (Resume.cbMachine.ItemIndex <> 1) then
      raise Exception.Create('reprendre : la ligne de cette machine n''est pas présélectionnée');
  finally
    Resume.Free;
  end;
  FSmokeLog.Add('Fenêtres de répartition OK');
end;

{------------------------------------------------------------------------------}

// Fenêtre « À propos » : version affichée, bouton de recherche, textes des résultats (sans ShowModal, sans réseau).
procedure TMainForm.CheckAboutFormSmoke;
var
  Form: TAboutForm;
  Installed: TFileVersion;
begin
  Installed[0] := 0;
  Installed[1] := 5;
  Installed[2] := 0;
  Installed[3] := 1;
  Form := TAboutForm.Create(nil);
  try
    Form.Prepare(True, Installed, 'http://localhost/manifeste.ini', 'Noyau Rust : ABI 5', 'Moteur Rust : détail');
    if Form.lblVersion.Caption <> 'Version 0.5.0.1' then
      raise Exception.Create('version de la fenêtre « À propos » : ' + Form.lblVersion.Caption);
    if (Form.lblKernel.Caption <> 'Noyau Rust : ABI 5') or (Form.lblKernel.Hint <> 'Moteur Rust : détail') then
      raise Exception.Create('noyau Rust de la fenêtre « À propos » : ' + Form.lblKernel.Caption);
    if not Form.btnCheck.Enabled then
      raise Exception.Create('bouton de recherche grisé alors que la version est connue');
    Form.Prepare(False, Installed, 'http://localhost/manifeste.ini', '', '');
    if (Form.lblVersion.Caption <> 'Version inconnue') or Form.btnCheck.Enabled then
      raise Exception.Create('version inconnue : texte ou bouton de recherche incorrect');
  finally
    Form.Free;
  end;
  if CheckResultText(ucNothing, '') <> 'Version déjà à jour.' then
    raise Exception.Create('texte « à jour » : ' + CheckResultText(ucNothing, ''));
  if CheckResultText(ucFailed, 'InternetOpenUrl : erreur réseau 12007') <>
    'Recherche de mise à jour impossible : InternetOpenUrl : erreur réseau 12007' then
    raise Exception.Create('texte d''échec : ' + CheckResultText(ucFailed, 'InternetOpenUrl : erreur réseau 12007'));
  if CheckResultText(ucInvalid, '') <> kUpdateInvalidText then
    raise Exception.Create('texte « manifeste invalide » : ' + CheckResultText(ucInvalid, ''));
  Installed[1] := 2;
  Installed[3] := 0;
  if KernelVersionText(True, 5, True, Installed) <> 'Noyau Rust : version 0.2.0.0, ABI 5' then
    raise Exception.Create('texte du noyau versionné : ' + KernelVersionText(True, 5, True, Installed));
  if KernelVersionText(True, 5, False, Installed) <> 'Noyau Rust : ABI 5 (DLL sans numéro de version)' then
    raise Exception.Create('texte du noyau sans version : ' + KernelVersionText(True, 5, False, Installed));
  if KernelVersionText(False, 0, False, Installed) <> 'Noyau Rust : non chargé, calcul en Delphi' then
    raise Exception.Create('texte du noyau absent : ' + KernelVersionText(False, 0, False, Installed));
  FSmokeLog.Add('Fenêtre À propos OK');
end;

{------------------------------------------------------------------------------}

// Aperçu d'un petit voyage (vue courante, puis 8 fois plus près) ; encodage réel si FFmpeg est là
procedure TMainForm.CheckVideoFormSmoke;
const
  kVideoTimeoutMs = 120000;
  kVideoDivisor = 8;
  kChainedPrefix = 'Enchaîné';
  kSmokePreviewFolder = 'smoke-apercu';
var
  Form: TVideoForm;
  Location, Deeper: TFractalLocation;
  V: TViewport;
  S: TVideoStep;
  Ffmpeg, VideoFile: string;
  IsDeeper: Boolean;
  LogText: TStringList;
  MainRepeats: Double;
begin
  IsDeeper := False;
  MainRepeats := FMapping.Repeats;
  Ffmpeg := FindFfmpeg(ExtractFilePath(ParamStr(0)), FSettings.VideoFfmpegPath);
  Location := CaptureLocation;
  Deeper := TFractalLocation.Create;
  Form := TVideoForm.Create(nil);
  try
    V := FNavigator.Viewport;
    V.Width := V.Width / 8;
    Deeper.CaptureFrom(FFormula, V, FIsAutoIter, FPalette, FMapping);
    Form.Prepare(FFavorites, Location, FPalette, FMapping, FEngine.Kernel, Ffmpeg, FSettings.IsVideoBla,
      FSettings.IsVideoAdaptive);
    // aperçu à part : celui du dossier temporaire peut appartenir à un Fractales ouvert
    Form.PreviewFolder := ExtractFilePath(ParamStr(0)) + kSmokePreviewFolder;
    if not ForceDirectories(Form.PreviewFolder) then
      raise Exception.Create('dossier de l''aperçu impossible à créer : ' + Form.PreviewFolder);
    if Form.IsModified then
      raise Exception.Create('scénario neuf vu comme modifié');
    Form.AddCurrentView;
    if not Form.IsModified then
      raise Exception.Create('étape ajoutée sans que le scénario soit vu comme modifié');
    Form.Scenario.AddLocation('plus près', Deeper);
    S := Form.Scenario[1];
    S.TravelSeconds := 0.5;
    S.PauseSeconds := 0.2;
    Form.Scenario[1] := S;
    Form.StartRender(True, '');
    if not Form.WaitForRender(kVideoTimeoutMs) then
      raise Exception.Create('aperçu vidéo : ' + Form.LastError);
    if Form.PreviewImage.Picture.Graphic = nil then
      raise Exception.Create('aperçu vidéo sans image');
    if Ffmpeg = '' then
      FSmokeLog.Add('FFmpeg absent : encodage vidéo non vérifié')
    else
    begin
      VideoFile := ExtractFilePath(ParamStr(0)) + 'smoke.mp4';
      SysUtils.DeleteFile(VideoFile);
      Form.StartRender(False, VideoFile, kVideoDivisor);
      if not Form.WaitForRender(kVideoTimeoutMs) then
        raise Exception.Create('encodage vidéo : ' + Form.LastError);
      if not FileExists(VideoFile) then
        raise Exception.Create('vidéo absente');
      SysUtils.DeleteFile(VideoFile);
      FSmokeLog.Add('Vidéo encodée OK');
      LogText := TStringList.Create;
      try
        if not FileExists(GenerationLogFile(VideoFile)) then
          raise Exception.Create('journal de génération absent');
        LogText.LoadFromFile(GenerationLogFile(VideoFile), TEncoding.UTF8);
        if Pos(') : terminée', LogText.Text) = 0 then
          raise Exception.Create('journal de génération sans issue « terminée »');
      finally
        LogText.Free;
        SysUtils.DeleteFile(GenerationLogFile(VideoFile));
      end;
      FSmokeLog.Add('Journal de génération OK');
      // aperçu encodé : il peut être revu tant que le scénario ne change pas
      Form.btnPreviewClick(nil);
      if not Form.WaitForRender(kVideoTimeoutMs) then
        raise Exception.Create('aperçu encodé : ' + Form.LastError);
      if not Form.ReplayButton.Enabled then
        raise Exception.Create('aperçu encodé : « Revoir l''aperçu » grisé');
      FSmokeLog.Add('Aperçu à revoir OK');
    end;
  finally
    Form.Free;
    Deeper.Free;
    Location.Free;
  end;
  // non modale : « Ajouter la vue » suit la navigation, et le menu ramène la même fenêtre
  MenuImageVideoClick(nil);
  Form := TVideoForm(FVideoForm);
  Form.AddCurrentView;
  FNavigator.ZoomCenter(4);
  try
    Form.AddCurrentView;
    if Form.Scenario.Count <> 2 then
      raise Exception.CreateFmt('vue suivie : %d étapes au lieu de 2', [Form.Scenario.Count]);
    // répartition : les deux commandes sont là, et actives quand rien ne tourne (la reprise écrit : FFmpeg requis)
    if not (Form.FindComponent('btnSplit') is TButton) or not (Form.FindComponent('btnResumeParts') is TButton) then
      raise Exception.Create('répartition : commandes « Répartir » ou « Reprendre des morceaux » absentes');
    if not TButton(Form.FindComponent('btnSplit')).Enabled then
      raise Exception.Create('répartition : « Répartir » grisé alors que rien ne tourne');
    if TButton(Form.FindComponent('btnResumeParts')).Enabled <> (Ffmpeg <> '') then
      raise Exception.Create('répartition : « Reprendre des morceaux » mal activé selon FFmpeg');
    if not (Form.Scenario[1].Pose.Width < Form.Scenario[0].Pose.Width) then
      raise Exception.Create('vue suivie : « Ajouter la vue » a repris la vue de l''ouverture');
    MenuImageVideoClick(nil);
    if (FVideoForm <> Form) or (Form.Scenario.Count <> 2) then
      raise Exception.Create('fenêtre Vidéo non conservée');
    // « Voir » : la vue principale prend le cadrage de l'étape, puis revient sur celui de la seconde
    ShowVideoStep(Form, 0);
    if not SameValue(FNavigator.Viewport.Width, Form.Scenario[0].Pose.Width, Form.Scenario[0].Pose.Width * 1e-9) then
      raise Exception.Create('« Voir » : la vue principale n''a pas pris le cadrage de l''étape');
    ShowVideoStep(Form, 1);
    // trois étapes : décocher « Arrêt » sur celle du milieu en fait un passage, enchaîné avec les voisines
    FNavigator.ZoomCenter(4);
    IsDeeper := True;
    Form.AddCurrentView;
    Form.SelectStep(1);
    if not Form.StopCheckBox.Enabled then
      raise Exception.Create('passage : case « Arrêt » grisée sur une étape intermédiaire');
    Form.StopCheckBox.Checked := False;
    if Form.Scenario[1].IsStop then
      raise Exception.Create('passage : la case « Arrêt » n''a pas été prise en compte');
    if Copy(Form.SpeedLabel.Caption, 1, Length(kChainedPrefix)) <> kChainedPrefix then
      raise Exception.Create('passage : enchaînement non annoncé : ' + Form.SpeedLabel.Caption);
    Form.SelectStep(2);
    if Pos('arrivée', Form.SpeedLabel.Caption) = 0 then
      raise Exception.Create('passage : arrivée non annoncée en fin d''enchaînement : ' + Form.SpeedLabel.Caption);
    // couleurs : celles de la fenêtre principale jusqu'à « Remplacer les couleurs », ensuite celles du scénario
    if Form.Scenario.HasColors or (Pos('fenêtre principale', Form.ColorsLabel.Caption) = 0) then
      raise Exception.Create('couleurs : scénario neuf annoncé ' + Form.ColorsLabel.Caption);
    Form.ReplaceColors;
    if not Form.Scenario.HasColors or (Pos('fenêtre principale', Form.ColorsLabel.Caption) > 0) then
      raise Exception.Create('couleurs : « Remplacer les couleurs » sans effet : ' + Form.ColorsLabel.Caption);
    FMapping.Repeats := MainRepeats + 1;
    PrepareVideoForm(nil);
    if not SameValue(Form.Scenario.Mapping.Repeats, MainRepeats) then
      raise Exception.Create('couleurs : le scénario a suivi la fenêtre principale');
  finally
    FMapping.Repeats := MainRepeats;
    FNavigator.ZoomCenter(1 / 4);
    if IsDeeper then
      FNavigator.ZoomCenter(1 / 4);
    Form.Close;
  end;
  FSmokeLog.Add('Fenêtre Vidéo OK');
end;

{------------------------------------------------------------------------------}

procedure TMainForm.SmokeException(Sender: TObject; E: Exception);
begin
  FSmokeLog.Add('ÉCHEC : exception non gérée : ' + E.Message);
  FHasSmokeFailure := True;
end;

{------------------------------------------------------------------------------}

function TMainForm.RunSmokeTest(const OutputFile: string): Integer;
var
  Dlg: TPaletteEditorForm;
  Text: RawByteString;
  Location: TFractalLocation;
  HiRes: THiResForm;
  HiResFile: string;
  Start: Cardinal;
  Width0: TFloat;
  SmokeFormulaClass: TFractalFormulaClass;
  Help: THelpForm;
  Topic: THelpTopic;
begin
  Result := 1;

  FSmokeLog := TStringList.Create;
  try
    Application.OnException := SmokeException;
    try
      Show;
      Application.ProcessMessages;
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu initial non terminé');
      CheckSmokeStep('rendu initial');
      FSmokeLog.Add(Format('Rendu initial OK : %d x %d en %d ms', [FView.Bitmap.Width, FView.Bitmap.Height,
        FEngine.Status.ElapsedMs]));
      FNavigator.ZoomCenter(4);
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après zoom non terminé');
      CheckSmokeStep('zoom');
      FSmokeLog.Add('Zoom OK');
      FNavigator.PanBy(25, -10);
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après déplacement non terminé');
      CheckSmokeStep('déplacement');
      FSmokeLog.Add('Déplacement OK');
      if IsRustKernelAvailable then
      begin
        if not Action_RustEngine.Execute then
          raise Exception.Create('action moteur Rust non exécutée');

        if not WaitForRender(kSmokeTimeoutMs) then
          raise Exception.Create('rendu en mode Rust non terminé');
        CheckSmokeStep('moteur Rust');
        if FEngine.Status.Kernel <> ekRust then
          raise Exception.Create('le moteur Rust n''a pas été utilisé');
        FSmokeLog.Add(Format('Moteur Rust OK : %d ms', [FEngine.Status.ElapsedMs]));
        if not Action_DelphiEngine.Execute then
          raise Exception.Create('action moteur Delphi non exécutée');
      end
      else
        FSmokeLog.Add(RustKernelStatus + ' Étape ignorée.');
      // zoom profond : (0 ; 1) est exactement représentable, taille de pixel 1e-30 hors de portée du palier 1
      if not FFormula.IsPerturbationSupported then
        raise Exception.Create('zoom profond : formule sans perturbation');
      FNavigator.GoToView(MakeViewport(0, 1, kSmokeDeepPixelSize * FNavigator.Viewport.PixelWidth,
        FNavigator.Viewport.PixelWidth, FNavigator.Viewport.PixelHeight));
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu du zoom profond non terminé');
      CheckSmokeStep('zoom profond');
      if not FEngine.Status.IsPerturbation then
        raise Exception.Create('le zoom profond n''a pas utilisé la perturbation');
      FSmokeLog.Add(Format('Zoom profond OK : %d ms', [FEngine.Status.ElapsedMs]));
      // retour à la vue précédente : les étapes suivantes en dépendent
      FNavigator.GoBack;
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après retour du zoom profond non terminé');
      // zoom profond Burning Ship : cx à la pointe de l'axe réel (-2 ; 0), même taille de pixel
      SmokeFormulaClass := TFractalFormulaClass(FFormula.ClassType);
      SetFormula(TBurningShipFormula.Create, False);
      if not FFormula.IsPerturbationSupported then
        raise Exception.Create('zoom profond Burning Ship : formule sans perturbation');
      FNavigator.GoToView(MakeViewport(kSmokeBurningShipCenterX, 0,
        kSmokeDeepPixelSize * FNavigator.Viewport.PixelWidth,
        FNavigator.Viewport.PixelWidth, FNavigator.Viewport.PixelHeight));
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu du zoom profond Burning Ship non terminé');
      CheckSmokeStep('zoom profond Burning Ship');
      if not FEngine.Status.IsPerturbation then
        raise Exception.Create('le zoom profond Burning Ship n''a pas utilisé la perturbation');
      FSmokeLog.Add(Format('Zoom profond Burning Ship OK : %d ms', [FEngine.Status.ElapsedMs]));
      // retour à la formule et à la vue qu'attendent les étapes suivantes
      SetFormula(SmokeFormulaClass.Create, False);
      FNavigator.GoBack;
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après retour du zoom profond Burning Ship non terminé');
      // zoom profond Julia : centre du bord de l'ensemble pour le c par défaut, même taille de pixel
      SetFormula(TJuliaFormula.Create, False);
      if not FFormula.IsPerturbationSupported then
        raise Exception.Create('zoom profond Julia : formule sans perturbation');
      FNavigator.GoToView(MakeViewport(kSmokeJuliaCenterX, kSmokeJuliaCenterY,
        kSmokeDeepPixelSize * FNavigator.Viewport.PixelWidth,
        FNavigator.Viewport.PixelWidth, FNavigator.Viewport.PixelHeight));
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu du zoom profond Julia non terminé');
      CheckSmokeStep('zoom profond Julia');
      if not FEngine.Status.IsPerturbation then
        raise Exception.Create('le zoom profond Julia n''a pas utilisé la perturbation');
      FSmokeLog.Add(Format('Zoom profond Julia OK : %d ms', [FEngine.Status.ElapsedMs]));
      // retour à la formule (paramètres par défaut rétablis par sa recréation) et à la vue des étapes suivantes
      SetFormula(SmokeFormulaClass.Create, False);
      FNavigator.GoBack;
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après retour du zoom profond Julia non terminé');
      // pincement simulé (les messages tactiles de Windows ne peuvent pas être fabriqués) : aperçu puis zoom x2
      Width0 := FNavigator.Viewport.Width;
      FNavigator.PinchGesture(100, 80, 100, True, False);
      FNavigator.PinchGesture(100, 80, 150, False, False);
      FView.Repaint;
      FNavigator.PinchGesture(100, 80, 200, False, True);
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après pincement non terminé');
      CheckSmokeStep('pincement');
      if not SameValue(FNavigator.Viewport.Width, Width0 / 2) then
        raise Exception.Create('pincement sans effet');
      FSmokeLog.Add('Pincement OK');
      SetFormula(TMultibrotFormula.Create, True);
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu Multibrot non terminé');
      CheckSmokeStep('Multibrot');
      if (pnlParams.ControlCount <> 3) or (Length(FParamSliders) <> 1) then
        raise Exception.Create('éditeur de paramètres Multibrot absent');
      FParamSliders[0].Position := kParamSliderSteps;
      if (FFormula.GetParam(0) <> FFormula.ParamInfo(0).MaxValue)
        or (FParamEdits[0].Text <> FloatToStr(FFormula.GetParam(0))) then
        raise Exception.Create('curseur de paramètre sans effet');
      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après curseur de paramètre non terminé');
      CheckSmokeStep('curseur de paramètre');

      SetSidePanelVisible(False);
      SetSidePanelVisible(True);
      if not pnlSide.Visible then
        raise Exception.Create('panneau latéral non restauré');
      FSmokeLog.Add('Formules et panneau OK');
      tbOffset.Position := 500;
      chkInvert.Checked := True;

      if not FMapping.IsInverted or (Abs(FMapping.Offset - 0.5) > 1e-9) then
        raise Exception.Create('réglages de couleur non appliqués');
      cbPalette.ItemIndex := 1;
      PaletteComboChange(nil);
      DisplayTimer(nil);
      FSmokeLog.Add('Couleurs OK');
      CheckEffectsSmoke;

      Dlg := TPaletteEditorForm.Create(Self);
      try
        Dlg.Palette.Assign(FPalette);
        Dlg.Show;
        Application.ProcessMessages;
        Dlg.Close;
      finally
        Dlg.Free;
      end;
      FSmokeLog.Add('Éditeur de palette OK');
      for Topic := Low(THelpTopic) to High(THelpTopic) do
      begin
        Help := THelpForm.Create(Self);
        try
          Help.Topic := Topic;
          Help.Show;
          if Help.lvHelp.Items.Count <> HelpEntryCount(Topic) then
            raise Exception.CreateFmt('aide incomplète (sujet %d)', [Ord(Topic)]);
        finally
          Help.Free;
        end;
      end;
      FSmokeLog.Add('Aide OK');
      ExportViewPng(OutputFile);
      if not ReadPngText(OutputFile, kLocationKeyword, Text) then
        raise Exception.Create('lieu absent du PNG exporté');

      Location := TFractalLocation.Create;
      try
        Location.LoadFromText(UTF8ToString(Text));
        if Location.FormulaName <> FFormula.FormulaName then
          raise Exception.Create('lieu du PNG incohérent');
        ApplyLocation(Location);
      finally
        Location.Free;
      end;
      if cbPalette.ItemIndex <> 1 then
        raise Exception.Create('palette du lieu rouvert non retrouvée dans la liste');

      if not WaitForRender(kSmokeTimeoutMs) then
        raise Exception.Create('rendu après réouverture non terminé');
      CheckSmokeStep('réouverture');
      FSmokeLog.Add('Export PNG et réouverture OK');
      HiResClick(nil);
      HiRes := THiResForm(FHiResForm);
      HiResFile := ChangeFileExt(OutputFile, '') + '_hd.png';
      SysUtils.DeleteFile(HiResFile);
      HiRes.cbPreset.ItemIndex := kPresetCustom;
      HiRes.cbPresetChange(nil);
      HiRes.edWidth.Text := '160';
      HiRes.edHeight.Text := '120';
      HiRes.cbSupersample.ItemIndex := 1;
      HiRes.edFile.Text := ExpandFileName(HiResFile);
      HiRes.StartRender;
      Start := GetTickCount;

      while HiRes.IsRunning and (GetTickCount - Start < kSmokeTimeoutMs) do
      begin
        Application.ProcessMessages;
        Sleep(kRenderPollMs);
      end;

      if HiRes.IsRunning then
        raise Exception.Create('rendu HD non terminé');
      if not FileExists(HiResFile) then
        raise Exception.Create('fichier du rendu HD absent');
      FSmokeLog.Add('Rendu HD OK');
      CheckResetAllSmoke;
      CheckUpdateFormSmoke;
      CheckAboutFormSmoke;
      CheckSplitFormsSmoke;
      CheckVideoFormSmoke;
      if not FHasSmokeFailure then
        Result := 0;
    except
      on E: Exception do
        FSmokeLog.Add('ÉCHEC : ' + E.Message);
    end;
  finally
    Application.OnException := nil;
    FSmokeLog.SaveToFile(OutputFile + '.log', TEncoding.UTF8);
    FreeAndNil(FSmokeLog);
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.InitFormulaPanel;
var
  I: Integer;
begin
  for I := 0 to FormulaClassCount - 1 do
    cbFormula.Items.Add(FormulaClassAt(I).DisplayName);

  cbFormula.OnChange := FormulaComboChange;

  for I := 0 to FormulaClassCount - 1 do
    if FormulaClassAt(I) = FFormula.ClassType then
      cbFormula.ItemIndex := I;

  BuildParamEditors;
  UpdateMaxIterControls;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FormulaComboChange(Sender: TObject);
begin
  SetFormula(FormulaClassAt(cbFormula.ItemIndex).Create, True);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.SetFormula(AFormula: TFractalFormula; IsResetView: Boolean);
var
  I: Integer;
begin
  FFormula.Free;
  FFormula := AFormula;
  UpdateKernelEpsilon;

  for I := 0 to FormulaClassCount - 1 do
    if FormulaClassAt(I) = FFormula.ClassType then
      cbFormula.ItemIndex := I;

  BuildParamEditors;

  UpdateMaxIterControls;

  if IsResetView then
    FNavigator.Reset(MakeViewport(FFormula.DefaultCenterX, FFormula.DefaultCenterY, FFormula.DefaultWidth,
      Max(1, FView.ClientWidth), Max(1, FView.ClientHeight)))
  else
    RenderCurrent;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.BuildParamEditors;
var
  I: Integer;
  L: TLabel;
  E: TEdit;
  T: TTrackBar;
begin
  // détacher OnExit avant de libérer : un champ qui perd le focus en mourant ne doit rien appliquer
  for I := 0 to pnlParams.ControlCount - 1 do
    if pnlParams.Controls[I] is TEdit then
      TEdit(pnlParams.Controls[I]).OnExit := nil;

  while pnlParams.ControlCount > 0 do
    pnlParams.Controls[0].Free;
  SetLength(FParamEdits, FFormula.ParamCount);
  SetLength(FParamSliders, FFormula.ParamCount);

  for I := 0 to FFormula.ParamCount - 1 do
  begin
    L := TLabel.Create(Self);
    L.Parent := pnlParams;
    L.Caption := FFormula.ParamInfo(I).Caption;
    L.SetBounds(0, I * kParamRowHeight + 4, kParamLabelWidth, 20);
    E := TEdit.Create(Self);
    E.Parent := pnlParams;
    E.SetBounds(kParamEditLeft, I * kParamRowHeight, kParamEditWidth, 22);
    E.Text := FloatToStr(FFormula.GetParam(I));
    E.Tag := I;
    E.OnExit := ParamEditExit;
    E.OnKeyPress := ParamEditKeyPress;
    FParamEdits[I] := E;
    // créé dynamiquement : événement branché ici, pas dans le .dfm. OnChange après Position, pour ne pas déclencher suite aux assignations
    T := TTrackBar.Create(Self);
    T.Parent := pnlParams;
    T.SetBounds(0, I * kParamRowHeight + kParamSliderTop, pnlParams.ClientWidth, kParamSliderHeight);
    T.Anchors := [akLeft, akTop, akRight];
    T.TickStyle := tsNone;
    T.Max := kParamSliderSteps;
    T.PageSize := kParamSliderSteps div 20;
    T.Position := ParamToSliderPosition(FFormula.ParamInfo(I), FFormula.GetParam(I));
    T.Tag := I;
    T.OnChange := ParamSliderChange;
    FParamSliders[I] := T;
  end;

   btnResetFormula.Enabled := FFormula.ParamCount > 0;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ParamEditExit(Sender: TObject);
begin
  ApplyParamEdit(TEdit(Sender));
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ParamEditKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    ApplyParamEdit(TEdit(Sender));
    Key := #0;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ApplyParamEdit(Edit: TEdit);
var
  Value: Double;
  Index: Integer;
begin
  Index := Edit.Tag;
  if TryStrToFloat(Edit.Text, Value) then
  begin
    if Value <> FFormula.GetParam(Index) then
    begin
      FFormula.SetParam(Index, Value);
      RefreshPerturbationAllowed;
      RenderCurrent;
    end;
    FStatusMessage := '';
  end
  else
    FStatusMessage := Format('Valeur invalide pour « %s ».', [FFormula.ParamInfo(Index).Caption]);
  Edit.Text := FloatToStr(FFormula.GetParam(Index));
  UpdateParamSlider(Index);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ParamSliderChange(Sender: TObject);
var
  Index: Integer;
begin
  if FIsUpdating then
    Exit;
  // chaque cran relance le rendu : on voit défiler les passes grossières pendant le glissement
  Index := TTrackBar(Sender).Tag;
  FFormula.SetParam(Index, SliderPositionToParam(FFormula.ParamInfo(Index), TTrackBar(Sender).Position));
  FParamEdits[Index].Text := FloatToStr(FFormula.GetParam(Index));
  RefreshPerturbationAllowed;
  FStatusMessage := '';
  RenderCurrent;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateParamSlider(Index: Integer);
begin
  // valeur tapée : le curseur va au cran le plus proche sans modifier la valeur exacte
  FIsUpdating := True;
  try
    FParamSliders[Index].Position := ParamToSliderPosition(FFormula.ParamInfo(Index), FFormula.GetParam(Index));
  finally
    FIsUpdating := False;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MaxIterEditExit(Sender: TObject);
begin
  ApplyMaxIterEdit;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MaxIterEditKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    ApplyMaxIterEdit;
    Key := #0;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ApplyMaxIterEdit;
var
  Value: Integer;
begin
  if edMaxIter.Modified and TryStrToInt(edMaxIter.Text, Value) then
  begin
    FIsAutoIter := False;
    if Value <> FFormula.MaxIter then
    begin
      FFormula.MaxIter := Value;
      RenderCurrent;
    end;
  end;
  UpdateMaxIterControls;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.AutoIterClick(Sender: TObject);
begin
  if FIsUpdating then
    Exit;
  FIsAutoIter := chkAutoIter.Checked;
  if FIsAutoIter then
  begin
    FFormula.MaxIter := AutoMaxIter(FNavigator.Viewport);
    RenderCurrent;
  end;
  UpdateMaxIterControls;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateMaxIterControls;
begin
  FIsUpdating := True;
  try
    edMaxIter.Text := IntToStr(FFormula.MaxIter);
    edMaxIter.Modified := False;
    chkAutoIter.Checked := FIsAutoIter;
  finally
    FIsUpdating := False;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.TogglePanelClick(Sender: TObject);
begin
  if FIsFullScreen then
    Exit;
  SetSidePanelVisible(not pnlSide.Visible);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.SetSidePanelVisible(IsVisible: Boolean);
begin
  btnCollapse.Glyph := nil;
  btnCollapse.NumGlyphs := 1;
  if IsVisible then
  begin
    // ordre des contrôles alignés à droite : bande de repli, séparateur, panneau
    pnlSide.Left := ClientWidth;
    pnlSide.Visible := True;
    splSide.Left := pnlSide.Left - 1;
    splSide.Visible := True;
    ImageList1.GetBitmap(0, btnCollapse.Glyph);
  end
  else
  begin
    splSide.Visible := False;
    pnlSide.Visible := False;
    ImageList1.GetBitmap(1, btnCollapse.Glyph);
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ToggleFullScreen;
begin
  FIsFullScreen := not FIsFullScreen;
  if FIsFullScreen then
  begin
    FSavedWindowState := WindowState;
    WindowState := wsNormal;
    FSavedBounds := BoundsRect;
    FWasSidePanelVisible := pnlSide.Visible;
    sbStatus.Visible := False;
    SetSidePanelVisible(False);
    pnlCollapse.Visible := False;
    BorderStyle := bsNone;
    BoundsRect := Monitor.BoundsRect;
  end
  else
  begin
    BorderStyle := bsSizeable;
    BoundsRect := FSavedBounds;
    WindowState := FSavedWindowState;
    sbStatus.Visible := True;
    pnlCollapse.Visible := True;
    SetSidePanelVisible(FWasSidePanelVisible);
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.InitColorPanel;
begin
  FPalettes := TObjectList.Create(True);
  FillPaletteCombo;
  cbPalette.ItemIndex := 0;
  cbPalette.OnChange := PaletteComboChange;
  UpdateColorControls;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FillPaletteCombo;
var
  I: Integer;
  Folder, Ext: string;
  SR: TSearchRec;
  P: TGradientPalette;
  Lines: TStringList;
begin
  FPalettes.Clear;
  cbPalette.Items.Clear;

  for I := 0 to BuiltInPaletteCount - 1 do
    FPalettes.Add(CreateBuiltInPalette(I));

  Folder := PaletteFolder;

  if FindFirst(Folder + '*.*', faAnyFile, SR) = 0 then
    try
      repeat
        Ext := LowerCase(ExtractFileExt(SR.Name));
        if (Ext <> '.pal') and (Ext <> '.map') then
          Continue;
        P := TGradientPalette.Create;
        Lines := TStringList.Create;
        try
          try
            Lines.LoadFromFile(Folder + SR.Name);
            if Ext = '.map' then
              P.LoadFromMap(Lines)
            else
              P.LoadFromStrings(Lines);
            if (Ext = '.map') or (P.Name = '') then
              P.Name := ChangeFileExt(SR.Name, '');
            FPalettes.Add(P);
            P := nil;
          except
            on E: Exception do
              FStatusMessage := Format('Palette ignorée (%s) : %s', [SR.Name, E.Message]);
          end;
        finally
          Lines.Free;
          P.Free;
        end;
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;

  for I := 0 to FPalettes.Count - 1 do
    cbPalette.Items.Add(TGradientPalette(FPalettes[I]).Name);
end;

procedure TMainForm.Fin1Click(Sender: TObject);
begin
  Close;
end;

{------------------------------------------------------------------------------}

// La palette en cours dans la liste, si elle y est telle quelle ; sinon aucune sélection
procedure TMainForm.SelectMatchingPalette;
var
  I: Integer;
begin
  cbPalette.ItemIndex := -1;
  for I := 0 to FPalettes.Count - 1 do
    if IsSamePalette(FPalette, TGradientPalette(FPalettes[I])) then
    begin
      cbPalette.ItemIndex := I;
      Exit;
    end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.PaletteComboChange(Sender: TObject);
begin
  if cbPalette.ItemIndex < 0 then
    Exit;
  FPalette.Assign(TGradientPalette(FPalettes[cbPalette.ItemIndex]));
  ColorsChanged;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ColorSliderChange(Sender: TObject);
var
  Mapping: TColorMapping;
begin
  if FIsUpdating then
    Exit;
  Mapping := MappingFromSliders(tbOffset.Position, tbRepeats.Position, tbStretch.Position, chkInvert.Checked);
  CopyEffects(FMapping, Mapping);  // les curseurs de couleur ne touchent pas aux effets
  FMapping := Mapping;
  ColorsChanged;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.EffectChange(Sender: TObject);
begin
  if FIsUpdating then
    Exit;
  // seul le réglage touché est relu : les autres gardent leur valeur exacte (un ancien fichier peut avoir une
  // largeur de bande qui n'est pas 1/N)
  if Sender = cbColoringMode then
  begin
    if cbColoringMode.ItemIndex = kModeBandsIndex then
      FMapping.Mode := cmBands
    else
      FMapping.Mode := cmSmooth;
  end
  else if Sender = tbBandWidth then
    FMapping.BandWidth := BandWidthFromSlider(tbBandWidth.Position)
  else if Sender = tbShading then
    FMapping.Shading := ShadingFromSlider(tbShading.Position)
  else if Sender = chkContours then
    FMapping.HasContours := chkContours.Checked
  else if Sender = tbContourWidth then
    FMapping.ContourWidth := ContourWidthFromSlider(tbContourWidth.Position)
  else if Sender = chkRelief then
    FMapping.HasRelief := chkRelief.Checked
  else if Sender = tbLightAngle then
    FMapping.LightAngle := LightAngleFromSlider(tbLightAngle.Position)
  else if Sender = tbReliefIntensity then
    FMapping.ReliefIntensity := ReliefIntensityFromSlider(tbReliefIntensity.Position)
  else if Sender = tbReliefHeight then
    FMapping.ReliefHeight := ReliefHeightFromSlider(tbReliefHeight.Position);
  UpdateEffectEnabling;
  ColorsChanged;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateEffectEnabling;
var
  IsBands: Boolean;
begin
  IsBands := FMapping.Mode = cmBands;
  lblBandWidth.Enabled := IsBands;
  tbBandWidth.Enabled := IsBands;
  lblShading.Enabled := IsBands;
  tbShading.Enabled := IsBands;
  chkContours.Enabled := IsBands;
  lblContourWidth.Enabled := IsBands and FMapping.HasContours;
  tbContourWidth.Enabled := IsBands and FMapping.HasContours;
  lblLightAngle.Enabled := FMapping.HasRelief;
  tbLightAngle.Enabled := FMapping.HasRelief;
  lblReliefIntensity.Enabled := FMapping.HasRelief;
  tbReliefIntensity.Enabled := FMapping.HasRelief;
  lblReliefHeight.Enabled := FMapping.HasRelief;
  tbReliefHeight.Enabled := FMapping.HasRelief;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateEffectControls;
begin
  FIsUpdating := True;
  try
    if FMapping.Mode = cmBands then
      cbColoringMode.ItemIndex := kModeBandsIndex
    else
      cbColoringMode.ItemIndex := kModeSmoothIndex;
    tbBandWidth.Position := BandWidthToSlider(FMapping.BandWidth);
    tbShading.Position := ShadingToSlider(FMapping.Shading);
    chkContours.Checked := FMapping.HasContours;
    tbContourWidth.Position := ContourWidthToSlider(FMapping.ContourWidth);
    chkRelief.Checked := FMapping.HasRelief;
    tbLightAngle.Position := LightAngleToSlider(FMapping.LightAngle);
    tbReliefIntensity.Position := ReliefIntensityToSlider(FMapping.ReliefIntensity);
    tbReliefHeight.Position := ReliefHeightToSlider(FMapping.ReliefHeight);
  finally
    FIsUpdating := False;
  end;
  UpdateEffectEnabling;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateColorControls;
var
  Offset, Repeats, Stretch: Integer;
begin
  FIsUpdating := True;
  try
    MappingToSliders(FMapping, Offset, Repeats, Stretch);
    tbOffset.Position := Offset;
    tbRepeats.Position := Repeats;
    tbStretch.Position := Stretch;
    chkInvert.Checked := FMapping.IsInverted;
  finally
    FIsUpdating := False;
  end;
  UpdateEffectControls;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.EditPaletteClick(Sender: TObject);
var
  Dlg: TPaletteEditorForm;
  Saved: TGradientPalette;
begin
  Saved := TGradientPalette.Create;
  Dlg := TPaletteEditorForm.Create(Self);

  try
    Saved.Assign(FPalette);
    Dlg.Palette.Assign(FPalette);
    Dlg.OnPaletteChange := PaletteEditorChange;
    if Dlg.ShowModal = mrOk then
    begin
      // la palette modifiée n'est pas forcément enregistrée : on recharge la liste sans la sélectionner
      FillPaletteCombo;
      cbPalette.ItemIndex := -1;
    end
    else
      FPalette.Assign(Saved);
    ColorsChanged;
  finally
    Dlg.Free;
    Saved.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.PaletteEditorChange(Sender: TObject);
begin
  FPalette.Assign(TPaletteEditorForm(Sender).Palette);
  ColorsChanged;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.InitFilePanel;
begin
  FFavorites := TFavoriteStore.Create(FavoritesFolder);
  RefreshFavorites;
end;

{------------------------------------------------------------------------------}

function TMainForm.CaptureLocation: TFractalLocation;
begin
  Result := TFractalLocation.Create;
  Result.CaptureFrom(FFormula, FNavigator.Viewport, FIsAutoIter, FPalette, FMapping);
end;

{------------------------------------------------------------------------------}

// Nom proposé dans les dialogues : le clavier virtuel d'une tablette n'apparaît pas toujours.
function TMainForm.CurrentSuggestedName: string;
begin
  Result := SuggestedName(TFractalFormulaClass(FFormula.ClassType), FNavigator.Viewport, Now);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ApplyLocation(Location: TFractalLocation);
var
  V: TViewport;
  Formula: TFractalFormula;
begin
  Formula := Location.CreateFormula;
  FIsAutoIter := Location.IsAutoIter;
  FPalette.Assign(Location.Palette);
  FMapping := Location.Mapping;
  SelectMatchingPalette;
  UpdateColorControls;
  ColorsChanged;
  SetFormula(Formula, False);
  V := FNavigator.Viewport;
  Location.ApplyTo(V);
  FNavigator.Reset(V);
end;

{------------------------------------------------------------------------------}

function TMainForm.LocationAsPngText(Location: TFractalLocation): RawByteString;
begin
  Result := UTF8Encode(Location.SaveToText);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.OpenClick(Sender: TObject);
var
  Dlg: TOpenDialog;
  Location: TFractalLocation;
  Text: RawByteString;
begin
  Dlg := TOpenDialog.Create(nil);
  Location := TFractalLocation.Create;
  try
    Dlg.Filter := 'Lieux et images (*.frac;*.png)|*.frac;*.png|' + kFracFilter + '|' + kPngFilter;
    Dlg.Options := Dlg.Options + [ofFileMustExist];
    Dlg.InitialDir := FolderOrDefault(FSettings.LocationFolder);
    if not Dlg.Execute then
      Exit;
    FSettings.LocationFolder := ExtractFilePath(Dlg.FileName);
    try
      if SameText(ExtractFileExt(Dlg.FileName), '.png') then
      begin
        if not ReadPngText(Dlg.FileName, kLocationKeyword, Text) then
        begin
          MessageDlg('Ce PNG ne contient pas de lieu fractal : il ne peut pas être rouvert dans l''application.',
            mtInformation, [mbOK], 0);
          Exit;
        end;
        Location.LoadFromText(UTF8ToString(Text));
      end
      else
        Location.LoadFromFile(Dlg.FileName);
      ApplyLocation(Location);
    except
      on E: EFractalFileError do
        MessageDlg(E.Message, mtError, [mbOK], 0);
    end;
  finally
    Location.Free;
    Dlg.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.SaveClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Location: TFractalLocation;
begin
  Dlg := TSaveDialog.Create(nil);
  Location := CaptureLocation;
  try
    Dlg.Filter := kFracFilter;
    Dlg.DefaultExt := 'frac';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt];
    Dlg.FileName := CurrentSuggestedName;
    Dlg.InitialDir := FolderOrDefault(FSettings.LocationFolder);
    if not Dlg.Execute then
      Exit;
    FSettings.LocationFolder := ExtractFilePath(Dlg.FileName);
    try
      Location.SaveToFile(Dlg.FileName);
    except
      on E: Exception do
        MessageDlg(E.Message, mtError, [mbOK], 0);
    end;
  finally
    Location.Free;
    Dlg.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ExportPngClick(Sender: TObject);
var
  Dlg: TSaveDialog;
begin
  Dlg := TSaveDialog.Create(nil);
  try
    Dlg.Filter := kPngFilter;
    Dlg.DefaultExt := 'png';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt];
    Dlg.FileName := CurrentSuggestedName;
    Dlg.InitialDir := FolderOrDefault(FSettings.ImageFolder);
    if not Dlg.Execute then
      Exit;
    FSettings.ImageFolder := ExtractFilePath(Dlg.FileName);
    try
      ExportViewPng(Dlg.FileName);
    except
      on E: Exception do
        MessageDlg('Export impossible : ' + E.Message, mtError, [mbOK], 0);
    end;
  finally
    Dlg.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ExportViewPng(const FileName: string);
var
  Stream: TFileStream;
  Writer: TPngWriter;
  Location: TFractalLocation;
  Row: array of Byte;
  X, Y: Integer;
  Src: PCardinal;
  Bmp: TBitmap;
  IsFileCreated: Boolean;
begin
  Screen.Cursor := crHourGlass;
  try
    WaitForRender(kExportWaitMs);
    ColorizeBuffer(FEngine, FView.Bitmap);
  finally
    Screen.Cursor := crDefault;
  end;
  Bmp := FView.Bitmap;
  SetLength(Row, Bmp.Width * 3);
  IsFileCreated := False;
  Location := CaptureLocation;
  try
    try
      Stream := TFileStream.Create(FileName, fmCreate);
      IsFileCreated := True;
      try
        Writer := TPngWriter.Create(Stream, Bmp.Width, Bmp.Height);
        try
          Writer.AddText(kLocationKeyword, LocationAsPngText(Location));
          for Y := 0 to Bmp.Height - 1 do
          begin
            Src := Bmp.ScanLine[Y];
            for X := 0 to Bmp.Width - 1 do
            begin
              Row[X * 3] := (Src^ shr 16) and $FF;
              Row[X * 3 + 1] := (Src^ shr 8) and $FF;
              Row[X * 3 + 2] := Src^ and $FF;
              Inc(Src);
            end;
            Writer.WriteRow(@Row[0]);
          end;
          Writer.Finish;
        finally
          Writer.Free;
        end;
      finally
        Stream.Free;
      end;
    except
      if IsFileCreated then
        SysUtils.DeleteFile(FileName);
      raise;
    end;
  finally
    Location.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.RefreshFavorites;
begin
  FFavorites.List(lbFavorites.Items);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.Action_RustEngineExecute(Sender: TObject);
begin
  if not (Sender is TAction) then
    raise Exception.Create(Sender.ClassName + ' : n''est pas une TAction');

  SelectKernel(TByteToEngineKernel[TAction(Sender).Tag]);
  FView.SetFocus;
end;

{------------------------------------------------------------------------------}

// Sans SetFocus : aussi appelé au démarrage, avant que la fenêtre soit visible. Le menu suit le moteur choisi.
procedure TMainForm.SelectKernel(Kernel: TEngineKernelType);
begin
  if Kernel = ekRust then
    Action_RustEngine.Checked := True
  else
    Action_DelphiEngine.Checked := True;
  FEngine.Kernel := Kernel;

  FJuliaEngine.Kernel := FEngine.Kernel;
  UpdateKernelEpsilon;
  // « zoom bloqué » concernait l'ancien moteur ; la barre d'état réévalue la limite avec le nouveau
  FStatusMessage := '';
  RenderCurrent;
  if FView.IsJuliaVisible then
    RenderJuliaPreview;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.RestoreSession;
var
  Location: TFractalLocation;
begin
  FIsSessionEnabled := True;
  FSettings := LoadAppSettings(SettingsFilePath, Length(kNavigationModes));
  if FSettings.IsRustEngine and IsRustKernelAvailable then
    SelectKernel(ekRust);
  Location := TFractalLocation.Create;
  try
    if TryLoadSession(SessionFilePath, Location) then
      try
        ApplyLocation(Location);
      except
        on E: Exception do
          FStatusMessage := 'Dernière séance non reprise : ' + E.Message;
      end;
  finally
    Location.Free;
  end;
  cbNavMode.ItemIndex := FSettings.NavModeIndex;
  ApplyNavMode;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.SaveSession;
var
  Location: TFractalLocation;
begin
  if not FIsSessionEnabled then
    Exit;
  Location := CaptureLocation;
  try
    TrySaveSession(SessionFilePath, Location);
  finally
    Location.Free;
  end;
  // sans DLL Rust, le choix enregistré est gardé pour une prochaine séance où elle sera présente
  if IsRustKernelAvailable then
    FSettings.IsRustEngine := Action_RustEngine.Checked;
  FSettings.NavModeIndex := cbNavMode.ItemIndex;
  if FHiResForm <> nil then
    THiResForm(FHiResForm).CaptureSettings(FSettings);
  if FVideoForm <> nil then
  begin
    FSettings.VideoScenarioFolder := TVideoForm(FVideoForm).ScenarioFolder;
    FSettings.VideoFolder := TVideoForm(FVideoForm).VideoFolder;
  end;
  SaveAppSettings(SettingsFilePath, FSettings);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.StartUpdateCheck;
begin
  // Appelé par le .dpr après RestoreSession ; le test de fumée n'y passe jamais
  if FUpdateThread <> nil then
    Exit;
  FUpdateConfig := FSettings.Update;     // lu par RestoreSession, avec Fractales.ini
  if FUpdateConfig.Mode = umNone then
    Exit;
  if not TryReadFileVersion(ParamStr(0), FInstalledVersion) then
    Exit;
  FIsUpdateCheckHandled := False;
  try
    FUpdateThread := TUpdateCheckThread.Create(FUpdateConfig.ManifestUrl, FInstalledVersion, UpdateCheckDone);
  except
    on E: Exception do
      FStatusMessage := Format(kUpdateFailedFormat, [E.Message]);  // la vérification n'empêche pas le démarrage
  end;
end;

{------------------------------------------------------------------------------}

// Appelé par le .dpr après RestoreSession ; la question attend que la fenêtre principale soit affichée
procedure TMainForm.OfferInterruptedRenders;
begin
  PostMessage(Handle, WM_OFFER_RESUME, 0, 0);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.WMOfferResume(var Message: TMessage);
var
  R: TInterruptedRender;
begin
  if not ChooseInterruptedRender(SettingsFilePath, R) then
    Exit;
  MenuImageVideoClick(nil);
  if TVideoForm(FVideoForm).ResumeRender(R) then
    Exit;
  if TVideoForm(FVideoForm).LastError <> '' then  // refus motivé : version, noyau ou réglages différents
    MessageDlg(TVideoForm(FVideoForm).LastError, mtWarning, [mbOK], 0)
  else
    MessageDlg('Ce rendu ne peut plus être repris.', mtWarning, [mbOK], 0);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.UpdateCheckDone(Sender: TObject);
begin
  // Fil principal, dans le OnTerminate du fil : ne pas le libérer ici (FormDestroy s'en charge). Une exception
  // ici remonterait dans le fil et tuerait le programme : on copie les résultats, la suite passe par un message
  if FIsUpdateCheckHandled or (FUpdateThread = nil) then
    Exit;
  FIsUpdateCheckHandled := True;
  FUpdateCheckResult := FUpdateThread.CheckResult;
  FUpdateManifest := FUpdateThread.Manifest;
  FUpdateErrorText := FUpdateThread.ErrorText;
  PostMessage(Handle, WM_UPDATE_CHECKED, 0, 0);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.WMUpdateChecked(var Message: TMessage);
begin
  // Boucle de messages normale : une exception y est affichée par Application.HandleException
  case FUpdateCheckResult of
    ucFailed:
      FStatusMessage := Format(kUpdateFailedFormat, [FUpdateErrorText]);
    ucInvalid:
      FStatusMessage := kUpdateInvalidText;
    ucAvailable:
      case DecideUpdate(FUpdateConfig.Mode, FInstalledVersion, FUpdateManifest.Version) of
        udNotify:
          FStatusMessage := Format(kUpdateAvailableFormat, [VersionToString(FUpdateManifest.Version)]);
        udPropose:
          if FIsAboutShowing then
            FStatusMessage := Format(kUpdateAvailableFormat, [VersionToString(FUpdateManifest.Version)])
          else
            ShowUpdateForm(FUpdateManifest);
      end;
  end;
  UpdateStatus;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ShowUpdateForm(const Manifest: TUpdateManifest);
var
  Dlg: TUpdateForm;
  Outcome: TUpdateOutcome;
begin
  Dlg := TUpdateForm.Create(Self);
  try
    Dlg.Prepare(Manifest, FInstalledVersion, FUpdateConfig.ManifestUrl, ExtractFilePath(ParamStr(0)));
    Dlg.ShowModal;
    Outcome := Dlg.Outcome;
  finally
    Dlg.Free;
  end;
  // Fermeture par le chemin normal (FormCloseQuery → SaveSession) ; le .dpr relance le nouvel exe ensuite
  case Outcome of
    uoInstalled:
      begin
        FShouldRestart := True;
        Close;
      end;
    uoQuit:
      Close;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ResetAllClick(Sender: TObject);
begin
  if MessageDlg('Tout remettre comme au démarrage du programme ? Le lieu en cours sera perdu s''il n''est pas '
    + 'dans les favoris.', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  ResetAll;
  FView.SetFocus;
end;

{------------------------------------------------------------------------------}

// L'écran du démarrage : formule, vue, couleurs, effets, mode et moteur par défaut, historique vidé. Favoris,
// palettes, dossiers et réglages HD sont gardés.
procedure TMainForm.ResetAll;
begin
  SelectKernel(ekDelphi);
  cbNavMode.ItemIndex := 0;
  ApplyNavMode;
  cbPalette.ItemIndex := 0;
  FPalette.Assign(TGradientPalette(FPalettes[0]));
  FMapping := DefaultColorMapping;
  UpdateColorControls;
  ColorsChanged;
  FIsAutoIter := True;
  SetFormula(TMandelbrotFormula.Create, True);  // Reset du navigateur : vue de départ, historique vidé
end;

{------------------------------------------------------------------------------}

// Dossier mémorisé s'il existe encore ; sinon vide, et Windows choisit
function TMainForm.FolderOrDefault(const Folder: string): string;
begin
  if (Folder <> '') and DirectoryExists(Folder) then
    Result := Folder
  else
    Result := '';
end;

{------------------------------------------------------------------------------}

procedure TMainForm.AddFavoriteClick(Sender: TObject);
var
  Name, Stored: string;
  Location: TFractalLocation;
begin
  Name := UniqueBaseName(FFavorites.Folder, CurrentSuggestedName, kLocationExtension);
  if not InputQuery('Ajouter aux favoris', 'Nom du favori :', Name) or (Trim(Name) = '') then
    Exit;
  if FileExists(FFavorites.FileNameOf(Name))
    and (MessageDlg(Format('Le favori « %s » existe déjà. Le remplacer ?', [SanitizeFileName(Name)]),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  Location := CaptureLocation;
  try
    try
      Stored := FFavorites.Save(Name, Location);
    except
      on E: Exception do
      begin
        MessageDlg(E.Message, mtError, [mbOK], 0);
        Exit;
      end;
    end;
  finally
    Location.Free;
  end;
  RefreshFavorites;
  lbFavorites.ItemIndex := lbFavorites.Items.IndexOf(Stored);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FavoritesDblClick(Sender: TObject);
var
  Location: TFractalLocation;
begin
  if lbFavorites.ItemIndex < 0 then
    Exit;
  Location := TFractalLocation.Create;
  try
    try
      FFavorites.Load(lbFavorites.Items[lbFavorites.ItemIndex], Location);
      ApplyLocation(Location);
    except
      on E: EFractalFileError do
        MessageDlg(E.Message, mtError, [mbOK], 0);
    end;
  finally
    Location.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.btnEditFavoriteNameClick(Sender: TObject);
var
  Name, Stored, NewStored: string;
  Location: TFractalLocation;
begin
  if lbFavorites.ItemIndex < 0 then
    Exit;

  Stored := lbFavorites.Items[lbFavorites.ItemIndex];

  Name := Stored;
  if not InputQuery('Renommer le favori', 'Nouveau nom :', Name) or (Trim(Name) = '') then
    Exit;
  if SanitizeFileName(Name) = Stored then
    Exit;  // nom inchangé : rien à renommer

  if FileExists(FFavorites.FileNameOf(Name)) then
  begin
    MessageDlg(Format('Le favori « %s » existe déjà. Veuillez choisir un autre nom', [SanitizeFileName(Name)]),
                        mtWarning, [mbOk], 0) ;
    Exit;
  end;

  Location := TFractalLocation.Create;
  try
    try
      FFavorites.Load(Stored, Location);
      NewStored := FFavorites.Save(Name, Location);  // nom assaini, comme dans la liste
      FFavorites.Delete(Stored);
    except
      on E: Exception do
      begin
        MessageDlg(E.Message, mtError, [mbOK], 0);
        Exit;
      end;
    end;
  finally
    Location.Free;
  end;
  RefreshFavorites;
  lbFavorites.ItemIndex := lbFavorites.Items.IndexOf(NewStored);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.btnDeleteFavoriteClick(Sender: TObject);
begin
  DeleteSelectedFavorite;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FavoritesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key <> VK_DELETE) or (lbFavorites.ItemIndex < 0) then
    Exit;
  DeleteSelectedFavorite;
  Key := 0;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.DeleteSelectedFavorite;
var
  Name: string;
begin
  // commun au bouton Retirer et à la touche Suppr de la liste
  if lbFavorites.ItemIndex < 0 then
    Exit;
  Name := lbFavorites.Items[lbFavorites.ItemIndex];
  if MessageDlg(Format('Confirmez-vous le retrait du favori « %s » ?', [Name]), mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then
    Exit;
  FFavorites.Delete(Name);
  RefreshFavorites;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.HiResClick(Sender: TObject);
begin
  if FHiResForm = nil then
  begin
    FHiResForm := THiResForm.Create(Self);
    THiResForm(FHiResForm).OnRequestSnapshot := PrepareHiResForm;
    THiResForm(FHiResForm).ApplySettings(FSettings);
  end;
  PrepareHiResForm(nil);
  THiResForm(FHiResForm).SuggestFileName;
  FHiResForm.Show;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.PrepareHiResForm(Sender: TObject);
var
  Location: TFractalLocation;
begin
  Location := CaptureLocation;
  try
    THiResForm(FHiResForm).Prepare(FNavigator.Viewport, FFormula, FPalette, FMapping, LocationAsPngText(Location),
      FEngine.ResolveKernel(FFormula));
  finally
    Location.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if (FHiResForm <> nil) and THiResForm(FHiResForm).IsRunning then
    THiResForm(FHiResForm).FormCloseQuery(Self, CanClose);
  if CanClose and (FVideoForm <> nil) then
    TVideoForm(FVideoForm).FormCloseQuery(Self, CanClose);
  if CanClose then
    SaveSession;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MenuAideClavierClick(Sender: TObject);
begin
  ShowHelp(htKeyboard);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MenuAideSourisClick(Sender: TObject);
begin
  ShowHelp(htMouse);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MenuAideGestesClick(Sender: TObject);
begin
  ShowHelp(htTouch);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MenuAideEffetsClick(Sender: TObject);
begin
  ShowHelp(htEffects);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MenuAideAProposClick(Sender: TObject);
var
  Dlg: TAboutForm;
  HasVersion: Boolean;
  IsUpdateAvailable: Boolean;
  Manifest: TUpdateManifest;
  Kernel: TRustKernel;
  HasKernelVersion: Boolean;
  KernelVersion: TFileVersion;
begin
  // La recherche demandée ici ne dépend pas du mode : même avec Mode=Aucune, elle propose sans installer
  FUpdateConfig := FSettings.Update;
  HasVersion := TryReadFileVersion(ParamStr(0), FInstalledVersion);
  Kernel := DefaultRustKernel;
  HasKernelVersion := Kernel.IsAvailable and TryReadFileVersion(Kernel.FileName, KernelVersion);
  Dlg := TAboutForm.Create(Self);
  try
    Dlg.Prepare(HasVersion, FInstalledVersion, FUpdateConfig.ManifestUrl,
      KernelVersionText(Kernel.IsAvailable, Kernel.AbiVersion, HasKernelVersion, KernelVersion), Kernel.Status);
    FIsAboutShowing := True;
    try
      Dlg.ShowModal;
    finally
      FIsAboutShowing := False;
    end;
    IsUpdateAvailable := Dlg.IsUpdateAvailable;
    Manifest := Dlg.Manifest;
  finally
    Dlg.Free;
  end;
  if IsUpdateAvailable then
    ShowUpdateForm(Manifest);
end;

{------------------------------------------------------------------------------}

procedure TMainForm.MenuImageVideoClick(Sender: TObject);
begin
  if FVideoForm = nil then
  begin
    FVideoForm := TVideoForm.Create(Self);
    TVideoForm(FVideoForm).OnRequestSnapshot := PrepareVideoForm;
    TVideoForm(FVideoForm).OnShowStep := ShowVideoStep;
    TVideoForm(FVideoForm).ScenarioFolder := FSettings.VideoScenarioFolder;
    TVideoForm(FVideoForm).VideoFolder := FSettings.VideoFolder;
    TVideoForm(FVideoForm).InterruptedFile := SettingsFilePath;
  end;
  PrepareVideoForm(nil);
  FVideoForm.Show;
end;

{------------------------------------------------------------------------------}

procedure TMainForm.PrepareVideoForm(Sender: TObject);
var
  Location: TFractalLocation;
begin
  Location := CaptureLocation;
  try
    TVideoForm(FVideoForm).Prepare(FFavorites, Location, FPalette, FMapping, FEngine.Kernel,
      FindFfmpeg(ExtractFilePath(ParamStr(0)), FSettings.VideoFfmpegPath), FSettings.IsVideoBla,
      FSettings.IsVideoAdaptive);
  finally
    Location.Free;
  end;
end;

{------------------------------------------------------------------------------}

// « Voir » de la fenêtre Vidéo : le cadrage de l'étape, avec la formule du scénario ; palette et coloration gardées
procedure TMainForm.ShowVideoStep(Sender: TObject; Index: Integer);
var
  Scenario: TVideoScenario;
  Current: TFractalLocation;
  IsSameFractal: Boolean;
  V: TViewport;
begin
  Scenario := TVideoForm(Sender).Scenario;
  Current := CaptureLocation;
  try
    IsSameFractal := SameText(Scenario.FormulaName, Current.FormulaName)
      and (Scenario.Params.Text = Current.Params.Text);
  finally
    Current.Free;
  end;
  if not IsSameFractal then
    SetFormula(Scenario.CreateFormula, False);
  V := FNavigator.Viewport;
  V.SetCenter(Scenario[Index].Pose.CenterX, Scenario[Index].Pose.CenterY);
  V.Width := Scenario[Index].Pose.Width;
  if IsSameFractal then
    FNavigator.GoToView(V)  // Précédent ramène la vue d'avant
  else
    FNavigator.Reset(V);    // l'historique d'une autre fractale n'a plus de sens
end;

{------------------------------------------------------------------------------}

procedure TMainForm.ShowHelp(Topic: THelpTopic);
var
  Dlg: THelpForm;
begin
  Dlg := THelpForm.Create(Self);
  try
    Dlg.Topic := Topic;
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

end.
