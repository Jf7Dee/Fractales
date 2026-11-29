unit TestFractalVideo;

interface

uses
  Windows, SysUtils, Classes, Types, Math, TestFramework, Fractal.HighFloat, Fractal.Types, Fractal.Persistence,
  Fractal.Formulas, Fractal.Palette, Fractal.Engine, Fractal.HiRes, Fractal.VideoPath, Fractal.VideoScenario, Fractal.VideoEncoder,
  Fractal.VideoRender, Fractal.VideoSplit, TestUtils;

type
  TDoubles = array of Double;

  TTestVideoPath = class(TTestCase)
  private
    function Pose(const X, Y: string; Width: TFloat): TCameraPose;
    function Shifted(const P: TCameraPose; DX, DY, Width: TFloat): TCameraPose;
    procedure CheckSamePose(const Expected, Actual: TCameraPose; const Msg: string);
    procedure CheckContinuous(const A, B: TCameraPose; Frames: Integer);
    procedure CheckTargetInView(const A, B: TCameraPose; Frames: Integer);
    procedure CheckDeepDiveCorner(WidthB, WidthC: TFloat; const Msg: string);
  published
    procedure TestPoseEndsAreExact;
    procedure TestFlyoverZoomsOutBetweenFarSteps;
    procedure TestFlyoverIsContinuous;
    procedure TestDeepBurningShipDescent;
    procedure TestWideToDeepOffsetDescent;
    procedure TestCloseStepFromWideView;
    procedure TestDeepToFarWideView;
    procedure TestLateralKeepsDepth;
    procedure TestSameStepIsStill;
    procedure TestPureZoom;
    procedure TestEaseInOut;
    procedure TestLateralSpeed;
    procedure TestSuggestedTravelBounds;
    procedure TestPathLength;
    procedure TestPoseAtLength;
    procedure TestLateralSpeedIsSteady;
    procedure TestChainDistance;
    procedure TestCornerPose;
    procedure TestDeepDiveCorner;
  end;

  TTestVideoScenario = class(TTestCase)
  private
    function Location(const Formula, X, Y, Width: string): TFractalLocation;
    procedure Add(Scenario: TVideoScenario; const Name, Formula, X, Y, Width: string);
    function TempFile(const Name: string): string;
    function Chain3(const X, Y, Widths: array of string; ModeIn, ModeOut: TVideoMoveMode): TVideoScenario;
    function SameView(const A, B: TCameraPose): Boolean;
    function FrameSteps(Sc: TVideoScenario): TDoubles;
    procedure CheckNeverOnStep(Sc: TVideoScenario; const Msg: string);
    procedure CheckSteadyTurn(const X, Y, Widths: array of string; ModeIn, ModeOut: TVideoMoveMode;
      const Msg: string);
    function CheckBounce(Sc: TVideoScenario; const Msg: string): TDoubles;
  published
    procedure TestFormatSizes;
    procedure TestTimeline;
    procedure TestRefusesOtherFormula;
    procedure TestSaveLoadRoundTrip;
    procedure TestStopFlagRoundTrip;
    procedure TestStopIsForced;
    procedure TestIterLimit;
    procedure TestReplaceLocation;
    procedure TestLoadGarbage;
    procedure TestColorsRoundTrip;
    procedure TestWithoutColors;
    procedure TestMoveAndDelete;
    procedure TestDurationsAreBounded;
    procedure TestAllStopsUnchanged;
    procedure TestChainKeepsSpeed;
    procedure TestChainReversal;
    procedure TestChainTurnsKeepSpeed;
    procedure TestChainTotalFrames;
    procedure TestChainZeroLength;
    procedure TestChainInfo;
  end;

  TTestVideoEncoder = class(TTestCase)
  private
    function SystemTool(const Name: string): string;
  published
    procedure TestArguments;
    procedure TestFindFfmpeg;
    procedure TestMissingExe;
    procedure TestFailingEncoderReportsError;
    procedure TestAbortRemovesFiles;
    procedure TestKillUnblocksFinish;
  end;

  TTestVideoRender = class(TTestCase)
  private
    FFrames: TList;
    FCancelAfter: Integer;          // > 0 : annule le rendu après ce nombre d'images
    FCancelTarget: TVideoRenderer;
    procedure Collect(Png: TStream);
    function FindTestFfmpeg: string;
    function SmallScenario: TVideoScenario;
    function StartRender(Scenario: TVideoScenario; IsPreview: Boolean; Divisor: Integer): TVideoRenderer;
    function RunRange(Scenario: TVideoScenario; const Ffmpeg, OutFile: string;
      FirstSegment, LastSegment: Integer): TVideoRenderer;
    function FrameBytes(Index: Integer): RawByteString;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestRendersEveryFrame;
    procedure TestPauseFramesAreReused;
    procedure TestCancel;
    procedure TestHiResToStream;
    procedure TestResumeAfterCancel;
    procedure TestStampIncludesBlaAndAdaptive;
    procedure TestReadInterruptedRender;
    procedure TestStampIncludesVersionAndKernel;
    procedure TestStampDifference;
    procedure TestPartsStampDifference;
    procedure TestReadInterruptedRefusesOldStamp;
    procedure TestVideoMaxIter;
    procedure TestGenerationLogText;
    procedure TestGenerationLogAppends;
    procedure TestMachineLogFile;
    procedure TestAppendMachineLog;
    procedure TestReadMachineTimes;
    procedure TestEmptyResumeComputesNothing;
    procedure TestMachineTimesText;
    procedure TestRemainingSeconds;
    procedure TestResumeFillsGap;
    procedure TestRangeRendersOnlyItsSegments;
    procedure TestRangeAlreadyDone;
    procedure TestSegmentStartingInPauseIsRendered;
    procedure TestPauseAfterGapIsRendered;
    procedure TestJoinAfterRanges;
    procedure TestPartsWithoutStampAreRefused;
    procedure TestFingerprintIsStable;
    procedure TestPartCarriesFingerprint;
    procedure TestJoinRefusesForeignPart;
  end;

  TTestVideoSplit = class(TTestCase)
  private
    FFrames: TList;
    procedure Collect(Png: TStream);
    function UniformCost(Frames: Integer): TDoubles;
    function SmallScenario: TVideoScenario;
    function StartProfile(Scenario: TVideoScenario; const OutFile: string; FirstSegment,
      LastSegment: Integer): TVideoRenderer;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestProposeSplitEqualSpeeds;
    procedure TestProposeSplitFollowsCost;
    procedure TestProposeSplitSpeeds;
    procedure TestProposeSplitMoreMachinesThanSegments;
    procedure TestMoveSplitBoundary;
    procedure TestSplitSeconds;
    procedure TestSplitFileRoundTrip;
    procedure TestProfileOnly;
    procedure TestProfileOnlyTouchesNoParts;
    procedure TestShouldConfirmReplaceParts;
    procedure TestCancelledCaption;
    procedure TestMachineIndexByName;
  end;

implementation

const
  kDeepX = '-1.7497219321511873028716437163845234092736412895523871602987456123450123';
  kDeepY = '0.0359184017366402873318741290014429910282311173400051209836671520390411';
  kWords = 10;
  // favoris Burning Ship de JF : bord gauche en gros plan (5e-11) et « oursin » (3e-29)
  kEdgeX = '-1.99712240306470985';
  kEdgeY = '0.000000000010345977442981882';
  kEdgeWidth = 5.02824617434859796E-11;
  kUrchinX = '-1.997122403065318324623916505722918186185975901327638166826268558098248425659525415';
  kUrchinY = '0.000000000002272801529681104851361137388945192918711481697520836942869180331919921';
  kUrchinWidth = '3.07321407518908409E-29';
  kInnerX = '-1.47428203549613083';
  kInnerY = '-1.94990625370902929E-5';
  kChainFrames = 240;   // enchaînement de deux trajets de 4 s
  kCruiseFirst = 62;    // partie à vitesse de croisière : hors des rampes d'un quart de l'enchaînement
  kCruiseLast = 177;

{------------------------------------------------------------------------------}

function TTestVideoPath.Pose(const X, Y: string; Width: TFloat): TCameraPose;
begin
  CheckTrue(THighFloat.TryParse(X, kWords, Result.CenterX), X);
  CheckTrue(THighFloat.TryParse(Y, kWords, Result.CenterY), Y);
  Result.Width := Width;
end;

{------------------------------------------------------------------------------}

function TTestVideoPath.Shifted(const P: TCameraPose; DX, DY, Width: TFloat): TCameraPose;
begin
  Result.CenterX := P.CenterX.AddFloat(DX, kWords);
  Result.CenterY := P.CenterY.AddFloat(DY, kWords);
  Result.Width := Width;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.CheckSamePose(const Expected, Actual: TCameraPose; const Msg: string);
begin
  CheckTrue(Expected.CenterX.IsEqual(Actual.CenterX), Msg + ' : X');
  CheckTrue(Expected.CenterY.IsEqual(Actual.CenterY), Msg + ' : Y');
  CheckEquals(Expected.Width, Actual.Width, 0, Msg + ' : largeur');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestPoseEndsAreExact;
var
  A, B: TCameraPose;
  M: TVideoMoveMode;
begin
  A := Pose(kDeepX, kDeepY, 1e-13);
  B := Shifted(A, 0.3, 0, 1e-12);
  for M := Low(TVideoMoveMode) to High(TVideoMoveMode) do
  begin
    CheckSamePose(A, PoseBetween(A, B, M, 0), 'début');
    CheckSamePose(B, PoseBetween(A, B, M, 1), 'fin');
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestFlyoverZoomsOutBetweenFarSteps;
var
  A, B: TCameraPose;
begin
  A := Pose('0', '0', 1e-6);
  B := Shifted(A, 1, 0, 1e-6);
  CheckTrue(PoseBetween(A, B, vmFlyover, 0.5).Width > 1);
end;

{------------------------------------------------------------------------------}

// Deux images voisines ne s'écartent jamais de plus d'une fraction de leur largeur, y compris au passage de la
// moitié du trajet (où le calcul change de bout)
procedure TTestVideoPath.CheckContinuous(const A, B: TCameraPose; Frames: Integer);
var
  P, Q: TCameraPose;
  I: Integer;
  Step: TFloat;
begin
  P := A;
  for I := 1 to Frames do
  begin
    Q := PoseBetween(A, B, vmFlyover, I / Frames);
    Step := Hypot(Q.CenterX.Sub(P.CenterX).ToFloat, Q.CenterY.Sub(P.CenterY).ToFloat);
    CheckTrue(Step < 0.5 * Max(P.Width, Q.Width), Format('image %d : pas %g, largeur %g', [I, Step, Q.Width]));
    CheckTrue(Abs(Ln(Q.Width / P.Width)) < 0.5, Format('image %d : saut de largeur', [I]));
    P := Q;
  end;
end;

{------------------------------------------------------------------------------}

// Dans la seconde moitié du trajet, l'étape d'arrivée est dans le champ (à moins d'une largeur du centre)
procedure TTestVideoPath.CheckTargetInView(const A, B: TCameraPose; Frames: Integer);
var
  P: TCameraPose;
  I: Integer;
  Distance: TFloat;
begin
  for I := Frames div 2 to Frames do
  begin
    P := PoseBetween(A, B, vmFlyover, I / Frames);
    Distance := Hypot(B.CenterX.Sub(P.CenterX).ToFloat, B.CenterY.Sub(P.CenterY).ToFloat);
    CheckTrue(Distance <= P.Width, Format('image %d : arrivée à %g, largeur %g', [I, Distance, P.Width]));
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestFlyoverIsContinuous;
var
  A: TCameraPose;
begin
  A := Pose(kDeepX, kDeepY, 1e-13);
  CheckContinuous(A, Shifted(A, 0.3, 0.1, 1e-12), 3000);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestDeepBurningShipDescent;
var
  Edge, Urchin: TCameraPose;
begin
  // 18 ordres de grandeur de descente, avec un léger décalage : vraie descente vers l'oursin, et retour
  Edge := Pose(kEdgeX, kEdgeY, kEdgeWidth);
  Urchin := Pose(kUrchinX, kUrchinY, InvariantToFloat(kUrchinWidth, 0));
  CheckContinuous(Edge, Urchin, 3000);
  CheckContinuous(Urchin, Edge, 3000);
  CheckSamePose(Urchin, PoseBetween(Edge, Urchin, vmFlyover, 1), 'arrivée');
end;

{------------------------------------------------------------------------------}

// Relecture : de 1e-5 à 1e-25 avec un décalage de 5e-22, invisible à la largeur de départ mais de cinq écrans à
// l'arrivée ; l'étape d'arrivée doit entrer dans le champ progressivement, sans saut final
procedure TTestVideoPath.TestWideToDeepOffsetDescent;
var
  A: TCameraPose;
begin
  A := Pose(kDeepX, kDeepY, 1e-5);
  CheckContinuous(A, Shifted(A, 5e-22, 0, 1e-25), 3000);
  CheckContinuous(Shifted(A, 5e-22, 0, 1e-25), A, 3000);
  CheckTargetInView(A, Shifted(A, 5e-22, 0, 1e-25), 3000);
end;

{------------------------------------------------------------------------------}

// Vue large vers une étape toute proche : argument très négatif d'ArcSinh, les deux moitiés doivent se rejoindre
procedure TTestVideoPath.TestCloseStepFromWideView;
var
  A: TCameraPose;
begin
  A := Pose(kDeepX, kDeepY, 1e-3);
  CheckContinuous(A, Shifted(A, 2e-12, 0, 1e-12), 3000);
  CheckContinuous(A, Shifted(A, 2e-13, 1e-13, 1e-14), 3000);
end;

{------------------------------------------------------------------------------}

// MultiBroth_1 de JF : de 2,33e-55 vers (0, 0) en largeur 3. À mi-longueur la largeur n'est que de 1e-27 alors que
// l'étape large est encore à 0,72 : le centre doit rester calculé depuis le bout dont il est le plus près
procedure TTestVideoPath.TestDeepToFarWideView;
var
  A, B: TCameraPose;
begin
  A := Pose('0.6436032989752984374817305594833887051524012044957825545579532636106783601909397218300741567511592',
    '0.3192585403317653763008687900976260312288946415772095488687299432276187153103164694680194451662740', 2.33e-55);
  B := Pose('0', '0', 3);
  CheckContinuous(A, B, 3600);
  CheckContinuous(B, A, 3600);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestLateralKeepsDepth;
var
  A, B, P: TCameraPose;
begin
  A := Pose('0', '0', 0.004);
  B := Shifted(A, 0.01, 0, 0.004);
  CheckEquals(0.004, PoseBetween(A, B, vmLateral, 0.25).Width, 1e-12);
  CheckEquals(0.004, PoseBetween(A, B, vmLateral, 0.75).Width, 1e-12);
  P := PoseBetween(A, B, vmLateral, 0.5);
  CheckEquals(0.004, P.Width, 1e-12);
  CheckEquals(0.005, P.CenterX.ToFloat, 1e-12);
  CheckEquals(0, P.CenterY.ToFloat, 1e-12);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestSameStepIsStill;
var
  A: TCameraPose;
  M: TVideoMoveMode;
begin
  A := Pose(kDeepX, kDeepY, 1e-13);
  for M := Low(TVideoMoveMode) to High(TVideoMoveMode) do
  begin
    CheckSamePose(A, PoseBetween(A, A, M, 0), 'début');
    CheckEquals(A.Width, PoseBetween(A, A, M, 0.5).Width, 1e-25);
    CheckEquals(0, PoseBetween(A, A, M, 0.5).CenterX.Sub(A.CenterX).ToFloat, 1e-25);
    CheckSamePose(A, PoseBetween(A, A, M, 1), 'fin');
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestPureZoom;
var
  A, B, P: TCameraPose;
begin
  A := Pose('-0.75', '0.1', 1);
  B := Pose('-0.75', '0.1', 1e-10);
  P := PoseBetween(A, B, vmFlyover, 0.5);
  CheckEquals(1e-5, P.Width, 1e-7);
  CheckEquals(0, P.CenterX.Sub(A.CenterX).ToFloat, 1e-20);
  CheckEquals(0, P.CenterY.Sub(A.CenterY).ToFloat, 1e-20);
end;

procedure TTestVideoPath.TestPathLength;
var
  A, B: TCameraPose;
  M: TVideoMoveMode;
  Expected: TFloat;
begin
  A := Pose('0', '0', 1e-6);
  B := Shifted(A, 1, 0, 1e-6);
  Expected := FlyoverLength(A.Width, B.Width, 1);
  CheckEquals(1, PathLength(A, B, vmFlyover) / Expected, 1e-12, 'survol');
  A := Pose('0', '0', 0.01);
  B := Shifted(A, 0.03, 0, 0.01);
  CheckEquals(3 * Sqrt(2), PathLength(A, B, vmLateral), 1e-3, 'latéral (métrique de van Wijk)');
  A := Pose('-0.75', '0.1', 1e-3);
  B := Pose('-0.75', '0.1', 1e-5);
  for M := Low(TVideoMoveMode) to High(TVideoMoveMode) do
    CheckEquals(Ln(100) / Sqrt(2), PathLength(A, B, M), 1e-9, 'zoom pur');
  for M := Low(TVideoMoveMode) to High(TVideoMoveMode) do
    CheckEquals(0, PathLength(A, A, M), 0, 'identiques');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestPoseAtLength;
var
  A, B, P: TCameraPose;
  M: TVideoMoveMode;
  Len: TFloat;
begin
  A := Pose(kDeepX, kDeepY, 1e-13);
  B := Shifted(A, 0.3, 0, 1e-12);
  for M := Low(TVideoMoveMode) to High(TVideoMoveMode) do
  begin
    Len := PathLength(A, B, M);
    CheckSamePose(A, PoseAtLength(A, B, M, 0), 'début');
    CheckSamePose(A, PoseAtLength(A, B, M, -1), 'avant le début');
    CheckSamePose(B, PoseAtLength(A, B, M, Len), 'fin');
    CheckSamePose(B, PoseAtLength(A, B, M, Len * 2), 'après la fin');
  end;
  A := Pose('0', '0', 0.01);
  B := Shifted(A, 0.03, 0, 0.01);
  P := PoseAtLength(A, B, vmLateral, PathLength(A, B, vmLateral) / 2);
  CheckEquals(0.015, P.CenterX.ToFloat, 1e-6 * 0.01, 'milieu');
  CheckEquals(0.01, P.Width, 1e-9, 'largeur');
  for M := Low(TVideoMoveMode) to High(TVideoMoveMode) do
  begin
    P := PoseAtLength(A, A, M, 0.5);
    CheckSamePose(A, P, 'longueur nulle');
  end;
end;

{------------------------------------------------------------------------------}

// Pas perçus réguliers le long d'un glissement qui change fortement de largeur (pas d'ondulation au rythme de la table)
procedure TTestVideoPath.TestLateralSpeedIsSteady;
const
  kSteps = 200;
var
  A, B, P, Q: TCameraPose;
  I: Integer;
  Total, Step, MinStep, MaxStep: TFloat;
begin
  A := Pose('0', '0', 1);
  B := Shifted(A, 3, 0, 1e-6);
  Total := PathLength(A, B, vmLateral);
  MinStep := 1e300;
  MaxStep := 0;
  P := A;
  for I := 1 to kSteps do
  begin
    Q := PoseAtLength(A, B, vmLateral, Total * I / kSteps);
    CheckTrue(Q.Width < P.Width, Format('image %d : largeur non décroissante', [I]));
    Step := PathLength(P, Q, vmLateral);
    MinStep := Min(MinStep, Step);
    MaxStep := Max(MaxStep, Step);
    P := Q;
  end;
  CheckTrue(MaxStep / MinStep < 1.02, Format('pas perçus de %g à %g', [MinStep, MaxStep]));
end;

{------------------------------------------------------------------------------}

// Profil de vitesse : bornes exactes, monotone, palier uniforme, vitesse nulle aux bouts
procedure TTestVideoPath.TestChainDistance;
const
  kTotal = 7.5;
var
  I: Integer;
  D: array[0..100] of Double;
  Ref: Double;
begin
  CheckEquals(0, ChainDistance(0, kTotal, 0.2, 0.2), 0, 'début');
  CheckEquals(kTotal, ChainDistance(1, kTotal, 0.2, 0.2), 1e-12, 'fin');
  for I := 0 to 100 do
    D[I] := ChainDistance(I / 100, kTotal, 0.2, 0.2);
  for I := 1 to 100 do
    CheckTrue(D[I] > D[I - 1], Format('point %d : non monotone', [I]));
  Ref := D[31] - D[30];
  for I := 31 to 70 do
    CheckEquals(Ref, D[I] - D[I - 1], 1e-9, Format('palier, point %d', [I]));
  CheckTrue(D[1] - D[0] < 1e-4 * kTotal, 'vitesse non nulle au début');
  CheckTrue(D[100] - D[99] < 1e-4 * kTotal, 'vitesse non nulle à la fin');
  CheckEquals(0, ChainDistance(0, kTotal, 0, 0), 0, 'sans rampe, début');
  CheckEquals(kTotal / 2, ChainDistance(0.5, kTotal, 0, 0), 1e-12, 'sans rampe, milieu');
  CheckEquals(kTotal, ChainDistance(1, kTotal, 0, 0), 1e-12, 'sans rampe, fin');
  CheckEquals(kTotal, ChainDistance(2, kTotal, 0.3, 0), 1e-12, 'T borné');
  CheckEquals(0, ChainDistance(-1, kTotal, 0, 0.3), 0, 'T négatif');
  // rampes trop longues : ramenées à une somme de 1
  CheckEquals(kTotal, ChainDistance(1, kTotal, 0.8, 0.8), 1e-12, 'rampes bornées, fin');
  for I := 1 to 100 do
    CheckTrue(ChainDistance(I / 100, kTotal, 0.8, 0.8) > ChainDistance((I - 1) / 100, kTotal, 0.8, 0.8),
      Format('rampes bornées, point %d : non monotone', [I]));
end;

{------------------------------------------------------------------------------}

// Arrondi d'un virage latéral à angle droit en zoom profond : bouts sur les trajets, longueur entre la corde et 2h
procedure TTestVideoPath.TestCornerPose;
var
  A, B, C, P0, P2, M: TCameraPose;
  H, Len, LenIn, D: TFloat;
  I: Integer;
begin
  A := Pose(kDeepX, kDeepY, 1e-13);
  B := Shifted(A, 3e-13, 0, 1e-13);
  C := Shifted(B, 0, 3e-13, 1e-13);
  LenIn := PathLength(A, B, vmLateral);
  H := CornerWindow(LenIn, PathLength(B, C, vmLateral));
  CheckEquals(Min(0.25 * LenIn, 1.0), H, 1e-12, 'fenêtre');
  P0 := PoseAtLength(A, B, vmLateral, LenIn - H);
  P2 := PoseAtLength(B, C, vmLateral, H);
  Len := CornerLength(A, B, C, vmLateral, vmLateral);
  CheckTrue((Len > PathLength(P0, P2, vmLateral)) and (Len < 2 * H), Format('longueur %g, fenêtre %g', [Len, H]));
  CheckSamePose(P0, CornerPose(A, B, C, vmLateral, vmLateral, 0), 'entrée');
  CheckSamePose(P2, CornerPose(A, B, C, vmLateral, vmLateral, Len), 'sortie');
  for I := 1 to 9 do
  begin
    M := CornerPose(A, B, C, vmLateral, vmLateral, Len * I / 10);
    CheckFalse(IsNan(M.Width), 'largeur NaN');
    CheckEquals(1e-13, M.Width, 1e-19, 'profondeur constante');
    D := Hypot(M.CenterX.Sub(B.CenterX).ToFloat, M.CenterY.Sub(B.CenterY).ToFloat);
    CheckTrue((D > 0) and (D < 3e-13), Format('point %d : %g du coin', [I, D]));
  end;
  CheckEquals(0, CornerLength(A, A, C, vmLateral, vmLateral), 0, 'trajet nul : pas d''arrondi');
  CheckSamePose(A, CornerPose(A, A, C, vmLateral, vmLateral, 0.1), 'trajet nul : l''étape');
end;

{------------------------------------------------------------------------------}

// Plongée profonde par une étape de passage, en survol : arrondi de longueur bornée, sans détour latéral
procedure TTestVideoPath.CheckDeepDiveCorner(WidthB, WidthC: TFloat; const Msg: string);
const
  kSamples = 50;
var
  A, B, C, M: TCameraPose;
  H, Len, MaxDetour: TFloat;
  I: Integer;
begin
  A := Pose('-1.0', '0', 1);
  B := Shifted(A, 0.3, 0.1, WidthB);
  C := Shifted(B, WidthB, 0, WidthC);
  H := CornerWindow(PathLength(A, B, vmFlyover), PathLength(B, C, vmFlyover));
  Len := CornerLength(A, B, C, vmFlyover, vmFlyover);
  MaxDetour := 0;
  for I := 0 to kSamples do
  begin
    M := CornerPose(A, B, C, vmFlyover, vmFlyover, Len * I / kSamples);
    CheckFalse(IsNan(M.Width), Format('%s : largeur NaN', [Msg]));
    MaxDetour := Max(MaxDetour, Hypot(M.CenterX.Sub(B.CenterX).ToFloat, M.CenterY.Sub(B.CenterY).ToFloat) / M.Width);
  end;
  Status(Format('%s : arrondi %.3f pour 2h = %.3f, écart au plus %.3f largeurs', [Msg, Len, 2 * H, MaxDetour]));
  CheckTrue(Len <= 1.1 * 2 * H, Format('%s : arrondi %g pour 2h = %g', [Msg, Len, 2 * H]));
  CheckTrue(MaxDetour <= 2, Format('%s : écart à l''étape de %g largeurs', [Msg, MaxDetour]));
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestDeepDiveCorner;
begin
  CheckDeepDiveCorner(1e-20, 1e-40, 'largeurs 1e-20 puis 1e-40');
  CheckDeepDiveCorner(1e-12, 1e-24, 'largeurs 1e-12 puis 1e-24');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestEaseInOut;
var
  I: Integer;
begin
  CheckEquals(0, EaseInOut(0), 0);
  CheckEquals(1, EaseInOut(1), 1e-15);
  CheckEquals(0.5, EaseInOut(0.5), 1e-15);
  for I := 1 to 10 do
    CheckTrue(EaseInOut(I / 10) > EaseInOut((I - 1) / 10));
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestLateralSpeed;
var
  A, B: TCameraPose;
begin
  A := Pose('0', '0', 0.01);
  B := Shifted(A, 0.04, 0, 0.01);
  CheckEquals(2.0, LateralScreensPerSecond(A, B, 2), 1e-12);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoPath.TestSuggestedTravelBounds;
var
  A, B: TCameraPose;
begin
  A := Pose('0', '0', 1e-6);
  B := Shifted(A, 1, 0, 1e-6);
  CheckEquals(kMaxTravelSeconds, SuggestedTravelSeconds(A, B, vmLateral), 0);
  CheckTrue(SuggestedTravelSeconds(A, B, vmFlyover) > kMinTravelSeconds);
  CheckEquals(kMinTravelSeconds, SuggestedTravelSeconds(A, A, vmFlyover), 0);
end;

{------------------------------------------------------------------------------}

function TTestVideoScenario.Location(const Formula, X, Y, Width: string): TFractalLocation;
begin
  Result := TFractalLocation.Create;
  Result.LoadFromText('[Fractal]'#13#10'Formula=' + Formula + #13#10'CenterX=' + X + #13#10'CenterY=' + Y +
    #13#10'Width=' + Width + #13#10);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.Add(Scenario: TVideoScenario; const Name, Formula, X, Y, Width: string);
var
  L: TFractalLocation;
begin
  L := Location(Formula, X, Y, Width);
  try
    Scenario.AddLocation(Name, L);
  finally
    L.Free;
  end;
end;

{------------------------------------------------------------------------------}

function TTestVideoScenario.TempFile(const Name: string): string;
begin
  Result := TestTempFolder + Name;
  SysUtils.DeleteFile(Result);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestFormatSizes;
var
  W, H: Integer;
begin
  VideoFormatSize(vf1x1, W, H);
  CheckEquals(1080, W);
  CheckEquals(1080, H);
  VideoFormatSize(vf4x5, W, H);
  CheckEquals(1080, W);
  CheckEquals(1350, H);
  VideoFormatSize(vf9x16, W, H);
  CheckEquals(1080, W);
  CheckEquals(1920, H);
  VideoFormatSize(vf16x9, W, H);
  CheckEquals(1920, W);
  CheckEquals(1080, H);
  CheckEquals('Reel 9:16', VideoFormatName(vf9x16));
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestTimeline;
var
  Sc: TVideoScenario;
  S: TVideoStep;
  P: TCameraPose;
  IsPause: Boolean;
begin
  Sc := TVideoScenario.Create;
  try
    Add(Sc, 'intérieur', 'BurningShip', kInnerX, kInnerY, '2.8e-6');
    Add(Sc, 'bord', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    Add(Sc, 'oursin', 'BurningShip', kUrchinX, kUrchinY, kUrchinWidth);
    S := Sc[0];
    S.PauseSeconds := 1;
    Sc[0] := S;
    S := Sc[1];
    S.TravelSeconds := 2;
    S.PauseSeconds := 0;
    Sc[1] := S;
    S := Sc[2];
    S.TravelSeconds := 3;
    S.PauseSeconds := 1.5;
    Sc[2] := S;
    CheckEquals(225, Sc.TotalFrames);
    CheckEquals(7.5, Sc.TotalSeconds, 1e-12);
    P := Sc.PoseAtFrame(0, IsPause);
    CheckTrue(IsPause, 'image 0');
    CheckTrue(P.CenterX.IsEqual(Sc[0].Pose.CenterX));
    Sc.PoseAtFrame(30, IsPause);
    CheckFalse(IsPause, 'image 30 : début du trajet');
    P := Sc.PoseAtFrame(89, IsPause);
    CheckFalse(IsPause, 'image 89 : fin du premier trajet');
    CheckTrue(P.CenterX.IsEqual(Sc[1].Pose.CenterX), 'image 89 : sur l''étape 2');
    P := Sc.PoseAtFrame(224, IsPause);
    CheckTrue(IsPause, 'dernière image');
    CheckTrue(P.CenterX.IsEqual(Sc[2].Pose.CenterX));
    CheckEquals(Sc[2].Pose.Width, P.Width, 0);
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestRefusesOtherFormula;
var
  Sc: TVideoScenario;
begin
  Sc := TVideoScenario.Create;
  try
    Add(Sc, 'm', 'Mandelbrot', '-0.75', '0.1', '0.01');
    try
      Add(Sc, 'b', 'BurningShip', kEdgeX, kEdgeY, '1e-10');
      Fail('autre formule acceptée');
    except
      on E: EVideoScenarioError do
        CheckTrue(Pos('« b »', E.Message) > 0, E.Message);
    end;
    CheckEquals(1, Sc.Count);
    CheckEquals('Mandelbrot', Sc.FormulaName);
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestSaveLoadRoundTrip;
var
  A, B: TVideoScenario;
  S: TVideoStep;
  FileName: string;
  I: Integer;
begin
  FileName := TempFile('scenario' + kScenarioExtension);
  A := TVideoScenario.Create;
  B := TVideoScenario.Create;
  try
    Add(A, 'bord gauche', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    Add(A, 'oursin', 'BurningShip', kUrchinX, kUrchinY, kUrchinWidth);
    S := A[1];
    S.Mode := vmLateral;
    S.TravelSeconds := 4.25;
    S.PauseSeconds := 1.5;
    A[1] := S;
    A.Format := vf9x16;
    A.Smoothing := 3;
    A.SaveToFile(FileName);
    // relu par un autre scénario, sans aucun favori : le fichier se suffit à lui-même
    B.LoadFromFile(FileName);
    CheckEquals(2, B.Count);
    CheckEquals('BurningShip', B.FormulaName);
    CheckTrue(B.Format = vf9x16);
    CheckEquals(3, B.Smoothing);
    B.Smoothing := 9;
    CheckEquals(kMaxSmoothing, B.Smoothing, 'lissage borné');
    for I := 0 to 1 do
    begin
      CheckEquals(A[I].Name, B[I].Name);
      CheckTrue(A[I].Pose.CenterX.IsEqual(B[I].Pose.CenterX), Format('étape %d : X', [I]));
      CheckTrue(A[I].Pose.CenterY.IsEqual(B[I].Pose.CenterY), Format('étape %d : Y', [I]));
      CheckEquals(A[I].Pose.Width, B[I].Pose.Width, A[I].Pose.Width * 1e-15);
      CheckTrue(A[I].Mode = B[I].Mode);
      CheckEquals(A[I].TravelSeconds, B[I].TravelSeconds, 1e-12);
      CheckEquals(A[I].PauseSeconds, B[I].PauseSeconds, 1e-12);
      CheckTrue(B[I].IsStop, 'fichier sans Arret : arrêt');
    end;
    CheckEquals(A.TotalFrames, B.TotalFrames);
  finally
    B.Free;
    A.Free;
    SysUtils.DeleteFile(FileName);
  end;
end;

{------------------------------------------------------------------------------}

// Palette et effets enregistrés dans le scénario : relus tels quels, copiés par Assign
procedure TTestVideoScenario.TestColorsRoundTrip;
var
  A, B, C: TVideoScenario;
  P: TGradientPalette;
  M: TColorMapping;
  FileName: string;
  Expected, Actual: TStringList;
begin
  FileName := TempFile('couleurs' + kScenarioExtension);
  A := TVideoScenario.Create;
  B := TVideoScenario.Create;
  C := TVideoScenario.Create;
  P := TGradientPalette.Create;
  Expected := TStringList.Create;
  Actual := TStringList.Create;
  try
    Add(A, 'bord', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    P.SetDefault;
    P.Name := 'Essai';
    P.AddStop(0.5, $123456);
    M := DefaultColorMapping;
    M.Offset := 0.25;
    M.Repeats := 25;
    M.Mode := cmBands;
    M.HasContours := True;
    M.HasRelief := True;
    M.ReliefHeight := 14.5;
    A.SetColors(P, M);
    CheckTrue(A.HasColors, 'couleurs fixées');
    A.SaveToFile(FileName);
    B.LoadFromFile(FileName);
    CheckTrue(B.HasColors, 'couleurs relues');
    P.SaveToStrings(Expected);
    B.Palette.SaveToStrings(Actual);
    CheckEquals(Expected.Text, Actual.Text, 'palette');
    CheckEquals(0.25, B.Mapping.Offset, 1e-12, 'décalage');
    CheckEquals(25, B.Mapping.Repeats, 1e-12, 'répétitions');
    CheckTrue(B.Mapping.Mode = cmBands, 'mode');
    CheckTrue(B.Mapping.HasContours, 'contours');
    CheckTrue(B.Mapping.HasRelief, 'relief');
    CheckEquals(14.5, B.Mapping.ReliefHeight, 1e-12, 'hauteur du relief');
    C.Assign(B);
    CheckTrue(C.HasColors, 'Assign : couleurs');
    CheckEquals(B.SaveToText, C.SaveToText, 'Assign : texte');
  finally
    Actual.Free;
    Expected.Free;
    P.Free;
    C.Free;
    B.Free;
    A.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Sans couleurs fixées (scénario neuf ou ancien fichier) : rien d'écrit, relu sans couleurs ; Clear les oublie
procedure TTestVideoScenario.TestWithoutColors;
var
  A, B: TVideoScenario;
  P: TGradientPalette;
begin
  A := TVideoScenario.Create;
  B := TVideoScenario.Create;
  P := TGradientPalette.Create;
  try
    Add(A, 'bord', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    CheckFalse(A.HasColors, 'scénario neuf');
    CheckEquals(0, Pos('[Colors]', A.SaveToText), 'pas de [Colors]');
    CheckEquals(0, Pos('[Palette]', A.SaveToText), 'pas de [Palette]');
    B.LoadFromText(A.SaveToText);
    CheckFalse(B.HasColors, 'relu sans couleurs');
    P.SetDefault;
    A.SetColors(P, DefaultColorMapping);
    A.Clear;
    CheckFalse(A.HasColors, 'Clear');
  finally
    P.Free;
    B.Free;
    A.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestLoadGarbage;
const
  kTexts: array[0..3] of string = ('', 'n''importe quoi', '[Video]'#13#10'Steps=2'#13#10'Formula=BurningShip',
    '[Video]'#13#10'Steps=1'#13#10'Formula=Inconnue'#13#10'[Step1]'#13#10'Width=1');
var
  Sc: TVideoScenario;
  L: TStringList;
  FileName: string;
  I: Integer;
begin
  FileName := TempFile('mauvais' + kScenarioExtension);
  Sc := TVideoScenario.Create;
  L := TStringList.Create;
  try
    for I := Low(kTexts) to High(kTexts) do
    begin
      L.Text := kTexts[I];
      L.SaveToFile(FileName);
      try
        Sc.LoadFromFile(FileName);
        Fail(Format('texte %d accepté', [I]));
      except
        on E: EVideoScenarioError do
          ;
      end;
      CheckEquals(0, Sc.Count, Format('texte %d : scénario modifié', [I]));
    end;
  finally
    L.Free;
    Sc.Free;
    SysUtils.DeleteFile(FileName);
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestMoveAndDelete;
var
  Sc: TVideoScenario;
begin
  Sc := TVideoScenario.Create;
  try
    Add(Sc, 'a', 'BurningShip', kInnerX, kInnerY, '2.8e-6');
    Add(Sc, 'b', 'BurningShip', kEdgeX, kEdgeY, '5e-11');
    Add(Sc, 'c', 'BurningShip', kUrchinX, kUrchinY, kUrchinWidth);
    Sc.Move(2, 0);
    CheckEquals('c', Sc[0].Name);
    CheckEquals('a', Sc[1].Name);
    CheckEquals('b', Sc[2].Name);
    Sc.Delete(1);
    CheckEquals(2, Sc.Count);
    CheckEquals('b', Sc[1].Name);
    Sc.Delete(0);
    Sc.Delete(0);
    CheckEquals('', Sc.FormulaName, 'scénario vide : plus de formule');
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestStopFlagRoundTrip;
var
  A, B: TVideoScenario;
  S: TVideoStep;
  FileName, Text: string;
  I: Integer;
begin
  FileName := TempFile('scenario' + kScenarioExtension);
  A := TVideoScenario.Create;
  B := TVideoScenario.Create;
  try
    for I := 0 to 3 do
      Add(A, 'étape ' + IntToStr(I), 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    S := A[1];
    S.IsStop := False;
    A[1] := S;
    CheckFalse(A[1].IsStop, 'SetStep conserve IsStop');
    Text := A.SaveToText;
    I := Pos('Arret=0', Text);
    CheckTrue(I > 0, 'Arret=0 écrit');
    CheckEquals(0, Pos('Arret=0', Copy(Text, I + 1, MaxInt)), 'une seule occurrence');
    A.SaveToFile(FileName);
    B.LoadFromFile(FileName);
    CheckFalse(B[1].IsStop);
    CheckTrue(B[2].IsStop);
  finally
    B.Free;
    A.Free;
    SysUtils.DeleteFile(FileName);
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestIterLimit;
var
  A, B: TVideoScenario;
begin
  A := TVideoScenario.Create;
  B := TVideoScenario.Create;
  try
    Add(A, 'bord gauche', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    Add(A, 'oursin', 'BurningShip', kUrchinX, kUrchinY, kUrchinWidth);
    CheckEquals(0, A.IterLimit, 'sans plafond par défaut');
    CheckEquals(0, Pos('MaxIter=', A.SaveToText), 'clé écrite seulement avec un plafond');
    A.IterLimit := 1000;
    CheckTrue(Pos('MaxIter=1000', A.SaveToText) > 0);
    B.LoadFromText(A.SaveToText);
    CheckEquals(1000, B.IterLimit, 'relu');
    B.Clear;
    B.IterLimit := 0;
    B.Assign(A);
    CheckEquals(1000, B.IterLimit, 'copié');
    A.IterLimit := -5;
    CheckEquals(0, A.IterLimit, 'négatif = pas de plafond');
    A.IterLimit := kAutoIterMax + 1;
    CheckEquals(kAutoIterMax, A.IterLimit, 'borné');
  finally
    B.Free;
    A.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestReplaceLocation;
var
  A: TVideoScenario;
  S: TVideoStep;
  L: TFractalLocation;
begin
  A := TVideoScenario.Create;
  try
    Add(A, 'bord gauche', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    Add(A, 'oursin', 'BurningShip', kUrchinX, kUrchinY, kUrchinWidth);
    Add(A, 'fin', 'BurningShip', kEdgeX, kEdgeY, '1e-3');
    S := A[1];
    S.Mode := vmLateral;
    S.TravelSeconds := 4.25;
    S.PauseSeconds := 1.5;
    S.IsStop := False;
    A[1] := S;
    L := Location('BurningShip', kEdgeX, kEdgeY, '2.5E-7');
    try
      A.ReplaceLocation(1, L);
      CheckTrue(A[1].Pose.CenterX.IsEqual(L.CenterX), 'X remplacé');
      CheckTrue(A[1].Pose.CenterY.IsEqual(L.CenterY), 'Y remplacé');
      CheckEquals(2.5E-7, A[1].Pose.Width, 1e-20, 'largeur remplacée');
    finally
      L.Free;
    end;
    CheckEquals('oursin', A[1].Name, 'nom gardé');
    CheckTrue(A[1].Mode = vmLateral, 'mode gardé');
    CheckEquals(4.25, A[1].TravelSeconds, 1e-12, 'trajet gardé');
    CheckEquals(1.5, A[1].PauseSeconds, 1e-12, 'pause gardée');
    CheckFalse(A[1].IsStop, 'arrêt gardé');
    L := Location('Mandelbrot', '0', '0', '3');
    try
      try
        A.ReplaceLocation(1, L);
        Fail('autre fractale acceptée');
      except
        on EVideoScenarioError do
          CheckEquals(2.5E-7, A[1].Pose.Width, 1e-20, 'étape intacte après refus');
      end;
    finally
      L.Free;
    end;
  finally
    A.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestStopIsForced;
var
  A: TVideoScenario;
  S: TVideoStep;
  I: Integer;
begin
  A := TVideoScenario.Create;
  try
    for I := 0 to 3 do
      Add(A, 'étape ' + IntToStr(I), 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    for I in [0, 1, 3] do
    begin
      S := A[I];
      S.IsStop := False;
      if I = 1 then
        S.PauseSeconds := 2;
      A[I] := S;
    end;
    CheckTrue(A.IsStopAt(0), 'première');
    CheckTrue(A.IsStopAt(1), 'pause non nulle');
    CheckTrue(A.IsStopAt(3), 'dernière');
    CheckTrue(A.IsStopAt(2), 'case cochée');
    S := A[2];
    S.IsStop := False;
    A[2] := S;
    CheckFalse(A.IsStopAt(2), 'simple passage');
    CheckFalse(A[1].IsStop, 'la case reste décochée');
  finally
    A.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestDurationsAreBounded;
var
  Sc: TVideoScenario;
  S: TVideoStep;
  L: TStringList;
  FileName: string;
begin
  Sc := TVideoScenario.Create;
  L := TStringList.Create;
  FileName := TempFile('durees' + kScenarioExtension);
  try
    Add(Sc, 'a', 'BurningShip', kInnerX, kInnerY, '2.8e-6');
    Add(Sc, 'b', 'BurningShip', kEdgeX, kEdgeY, '5e-11');
    S := Sc[1];
    S.TravelSeconds := 1e300;
    S.PauseSeconds := -5;
    Sc[1] := S;
    CheckEquals(kMaxStepSeconds, Sc[1].TravelSeconds, 0, 'trajet borné');
    CheckEquals(0, Sc[1].PauseSeconds, 0, 'pause négative');
    CheckEquals(Round(kMaxStepSeconds * kVideoFps), Sc.TotalFrames);
    S.TravelSeconds := 0;
    S.PauseSeconds := NaN;
    Sc[1] := S;
    CheckEquals(kMinTravelFrames / kVideoFps, Sc[1].TravelSeconds, 1e-12, 'trajet nul : durée réelle affichée');
    CheckEquals(0, Sc[1].PauseSeconds, 0, 'pause NaN');
    // fichier abîmé : durées démesurées ramenées dans les bornes
    Sc.SaveToFile(FileName);
    L.LoadFromFile(FileName);
    L.Text := StringReplace(L.Text, 'Travel=0.5', 'Travel=1e300', []);
    L.SaveToFile(FileName);
    Sc.LoadFromFile(FileName);
    CheckEquals(kMaxStepSeconds, Sc[1].TravelSeconds, 0, 'fichier : trajet borné');
  finally
    SysUtils.DeleteFile(FileName);
    L.Free;
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Trois étapes, la deuxième en passage, trajets de 4 s sans pause
function TTestVideoScenario.Chain3(const X, Y, Widths: array of string; ModeIn, ModeOut: TVideoMoveMode):
  TVideoScenario;
var
  I: Integer;
  S: TVideoStep;
begin
  Result := TVideoScenario.Create;
  try
    for I := 0 to 2 do
      Add(Result, 'étape ' + IntToStr(I), 'BurningShip', X[I], Y[I], Widths[I]);
    for I := 1 to 2 do
    begin
      S := Result[I];
      S.TravelSeconds := 4;
      S.PauseSeconds := 0;
      S.IsStop := I = 2;
      if I = 1 then
        S.Mode := ModeIn
      else
        S.Mode := ModeOut;
      Result[I] := S;
    end;
  except
    Result.Free;
    raise;
  end;
end;

{------------------------------------------------------------------------------}

function TTestVideoScenario.SameView(const A, B: TCameraPose): Boolean;
begin
  Result := A.CenterX.IsEqual(B.CenterX) and A.CenterY.IsEqual(B.CenterY) and (A.Width = B.Width);
end;

{------------------------------------------------------------------------------}

// Pas perçu entre chaque image et la précédente (Result[0] = 0)
function TTestVideoScenario.FrameSteps(Sc: TVideoScenario): TDoubles;
var
  I: Integer;
  P, Q: TCameraPose;
  IsPause: Boolean;
begin
  SetLength(Result, Sc.TotalFrames);
  P := Sc.PoseAtFrame(0, IsPause);
  Result[0] := 0;
  for I := 1 to High(Result) do
  begin
    Q := Sc.PoseAtFrame(I, IsPause);
    CheckTrue(Q.Width > 0, Format('image %d : largeur %g', [I, Q.Width]));
    Result[I] := PathLength(P, Q, vmLateral);
    P := Q;
  end;
end;

{------------------------------------------------------------------------------}

// Aucune image du tiers central sur l'étape de passage
procedure TTestVideoScenario.CheckNeverOnStep(Sc: TVideoScenario; const Msg: string);
var
  I: Integer;
  IsPause: Boolean;
begin
  for I := kChainFrames div 3 to 2 * kChainFrames div 3 do
    CheckFalse(SameView(Sc[1].Pose, Sc.PoseAtFrame(I, IsPause)), Format('%s : image %d sur l''étape', [Msg, I]));
end;

{------------------------------------------------------------------------------}

// Virage sans retournement du zoom : pas perçus réguliers sur toute la partie à vitesse de croisière
procedure TTestVideoScenario.CheckSteadyTurn(const X, Y, Widths: array of string; ModeIn, ModeOut: TVideoMoveMode;
  const Msg: string);
var
  Sc: TVideoScenario;
  Steps: TDoubles;
  I: Integer;
  MinStep, MaxStep: Double;
begin
  Sc := Chain3(X, Y, Widths, ModeIn, ModeOut);
  try
    CheckEquals(kChainFrames, Sc.TotalFrames, Msg);
    Steps := FrameSteps(Sc);
    MinStep := MaxDouble;
    MaxStep := 0;
    for I := kCruiseFirst to kCruiseLast do
    begin
      MinStep := Min(MinStep, Steps[I]);
      MaxStep := Max(MaxStep, Steps[I]);
    end;
    Status(Format('%s : pas min/max %.4f', [Msg, MinStep / MaxStep]));
    CheckTrue(MinStep / MaxStep > 0.8, Format('%s : pas perçus de %g à %g', [Msg, MinStep, MaxStep]));
    CheckNeverOnStep(Sc, Msg);
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Retournement du zoom : jamais deux images identiques, creux de vitesse d'un seul tenant dans la partie à vitesse
// de croisière, le reste au moins à 0,8 × la croisière, point le plus profond à 2 fois au plus la largeur de l'étape
// de passage ; renvoie les pas perçus
function TTestVideoScenario.CheckBounce(Sc: TVideoScenario; const Msg: string): TDoubles;
var
  I, LowFirst, LowLast, LowCount: Integer;
  MinStep, MaxStep, MinWidth: Double;
  IsPause: Boolean;
begin
  CheckEquals(kChainFrames, Sc.TotalFrames, Msg);
  Result := FrameSteps(Sc);
  MinStep := MaxDouble;
  MaxStep := 0;
  for I := 1 to High(Result) do
    MinStep := Min(MinStep, Result[I]);
  for I := kCruiseFirst to kCruiseLast do
    MaxStep := Max(MaxStep, Result[I]);
  CheckTrue(MinStep > 0, Format('%s : deux images identiques', [Msg]));
  LowFirst := -1;
  LowLast := -1;
  LowCount := 0;
  for I := kCruiseFirst to kCruiseLast do
    if Result[I] < 0.8 * MaxStep then
    begin
      if LowFirst < 0 then
        LowFirst := I;
      LowLast := I;
      Inc(LowCount);
    end;
  Status(Format('%s : pas min %.4f × croisière, creux de %d images (%d à %d)', [Msg, MinStep / MaxStep, LowCount,
    LowFirst, LowLast]));
  CheckTrue(LowCount > 0, Format('%s : pas de creux', [Msg]));
  CheckEquals(LowLast - LowFirst + 1, LowCount, Format('%s : creux en plusieurs morceaux', [Msg]));
  CheckTrue(LowCount <= kChainFrames div 8, Format('%s : creux de %d images', [Msg, LowCount]));
  CheckNeverOnStep(Sc, Msg);
  MinWidth := MaxDouble;
  for I := kChainFrames div 3 to 2 * kChainFrames div 3 do  // autour du passage, hors des arrêts
    MinWidth := Min(MinWidth, Sc.PoseAtFrame(I, IsPause).Width);
  Status(Format('%s : au plus près, %.3f fois la largeur de l''étape', [Msg, MinWidth / Sc[1].Pose.Width]));
  CheckTrue(MinWidth <= 2.0 * 1.01 * Sc[1].Pose.Width, Format('%s : au plus près, largeur %g pour %g', [Msg,
    MinWidth, Sc[1].Pose.Width]));
end;

{------------------------------------------------------------------------------}

// Tous arrêts : exactement les poses de l'ancien calcul, trajet par trajet (modes mêlés, pauses)
procedure TTestVideoScenario.TestAllStopsUnchanged;
var
  Sc: TVideoScenario;
  S: TVideoStep;
  P, Expected: TCameraPose;
  IsPause: Boolean;
  I, K, N, Frame: Integer;
begin
  Sc := TVideoScenario.Create;
  try
    Add(Sc, 'intérieur', 'BurningShip', kInnerX, kInnerY, '2.8e-6');
    Add(Sc, 'bord', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    Add(Sc, 'oursin', 'BurningShip', kUrchinX, kUrchinY, kUrchinWidth);
    Add(Sc, 'retour', 'BurningShip', kInnerX, kInnerY, '1e-5');
    for I := 0 to 3 do
    begin
      S := Sc[I];
      S.TravelSeconds := 1 + I / 2;
      S.PauseSeconds := 0.5 * (I mod 2);
      if I = 2 then
        S.Mode := vmLateral;
      if I = 1 then
        S.IsStop := False;  // pause non nulle : arrêt forcé
      Sc[I] := S;
    end;
    Frame := 0;
    for I := 0 to Sc.Count - 1 do
    begin
      if I > 0 then
      begin
        N := Max(kMinTravelFrames, Round(Sc[I].TravelSeconds * kVideoFps));
        for K := 0 to N - 1 do
        begin
          Expected := PoseBetween(Sc[I - 1].Pose, Sc[I].Pose, Sc[I].Mode, (K + 1) / N);
          P := Sc.PoseAtFrame(Frame, IsPause);
          CheckFalse(IsPause, Format('image %d', [Frame]));
          CheckTrue(SameView(Expected, P), Format('image %d : pose différente', [Frame]));
          Inc(Frame);
        end;
      end;
      for K := 1 to Round(Sc[I].PauseSeconds * kVideoFps) do
      begin
        P := Sc.PoseAtFrame(Frame, IsPause);
        CheckTrue(IsPause, Format('image %d : pause', [Frame]));
        CheckTrue(SameView(Sc[I].Pose, P), Format('image %d : pause hors étape', [Frame]));
        Inc(Frame);
      end;
    end;
    CheckEquals(Sc.TotalFrames, Frame, 'images');
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Trois étapes alignées en survol (retournement du zoom au passage) : rebond doux et symétrique
procedure TTestVideoScenario.TestChainKeepsSpeed;
var
  Sc: TVideoScenario;
  Steps: TDoubles;
  I: Integer;
begin
  Sc := Chain3(['-1.5', '-1.0', '-0.5'], ['0', '0', '0'], ['1e-4', '1e-4', '1e-4'], vmFlyover, vmFlyover);
  try
    Steps := CheckBounce(Sc, 'alignées');
    for I := 1 to kChainFrames - 2 do
      CheckEquals(Steps[I], Steps[kChainFrames - 1 - I], 1e-6 * Steps[kChainFrames div 2],
        Format('symétrie, image %d', [I]));
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Retournement du zoom entre étapes à profondeurs différentes
procedure TTestVideoScenario.TestChainReversal;
var
  Sc: TVideoScenario;
begin
  Sc := Chain3(['-1.5', '-1.0', '-0.6'], ['0', '0.02', '0.1'], ['0.5', '1e-4', '0.01'], vmFlyover, vmFlyover);
  try
    CheckBounce(Sc, 'profondeurs différentes');
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestChainTurnsKeepSpeed;
begin
  CheckSteadyTurn(['-1.0', '-0.97', '-0.9959807621135332'], ['0', '0', '0.015'], ['0.01', '0.01', '0.01'],
    vmLateral, vmLateral, 'latéral, virage de 150°');
  CheckSteadyTurn(['-1.0', '-0.5', '-0.497'], ['0', '0', '0.001'], ['1', '1e-3', '1e-3'], vmFlyover, vmLateral,
    'survol puis latéral');
  CheckSteadyTurn(['-1.0', '-0.7', '-0.69'], ['0', '0', '0.005'], ['1', '0.1', '1e-4'], vmFlyover, vmFlyover,
    'survols sans retournement');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestChainTotalFrames;
var
  Sc: TVideoScenario;
  S: TVideoStep;
begin
  Sc := Chain3(['-1.5', '-1.0', '-0.5'], ['0', '0', '0'], ['1e-4', '1e-4', '1e-4'], vmFlyover, vmLateral);
  try
    CheckEquals(kChainFrames, Sc.TotalFrames, 'avec passage');
    S := Sc[1];
    S.IsStop := True;
    Sc[1] := S;
    CheckEquals(kChainFrames, Sc.TotalFrames, 'tous arrêts');
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Deux étapes identiques au milieu d'un enchaînement : trajet de longueur nulle
procedure TTestVideoScenario.TestChainZeroLength;
var
  Sc: TVideoScenario;
  S: TVideoStep;
  P: TCameraPose;
  IsPause: Boolean;
  I: Integer;
begin
  Sc := TVideoScenario.Create;
  try
    Add(Sc, 'a', 'BurningShip', kInnerX, kInnerY, '2.8e-6');
    Add(Sc, 'b', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    Add(Sc, 'b bis', 'BurningShip', kEdgeX, kEdgeY, '5.02824617434859796E-11');
    Add(Sc, 'c', 'BurningShip', kUrchinX, kUrchinY, kUrchinWidth);
    for I := 1 to 3 do
    begin
      S := Sc[I];
      S.TravelSeconds := 2;
      S.IsStop := I = 3;
      Sc[I] := S;
    end;
    for I := 0 to Sc.TotalFrames - 1 do
    begin
      P := Sc.PoseAtFrame(I, IsPause);
      CheckFalse(IsNan(P.Width), Format('image %d : largeur NaN', [I]));
      CheckTrue(P.Width > 0, Format('image %d : largeur %g', [I, P.Width]));
    end;
    CheckTrue(SameView(Sc[3].Pose, Sc.PoseAtFrame(Sc.TotalFrames - 1, IsPause)), 'dernière image');
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoScenario.TestChainInfo;
var
  Sc: TVideoScenario;
  S: TVideoStep;
  First, Last: Integer;
  Seconds, PassAt, CruiseSpeed: Double;
begin
  Sc := Chain3(['-1.5', '-1.0', '-0.5'], ['0', '0', '0'], ['1e-4', '1e-4', '1e-4'], vmFlyover, vmFlyover);
  try
    Sc.ChainInfo(1, First, Last, Seconds, PassAt, CruiseSpeed);
    CheckEquals(0, First, 'premier arrêt');
    CheckEquals(2, Last, 'dernier arrêt');
    CheckEquals(8, Seconds, 1e-12, 'durée');
    CheckTrue((PassAt > 3) and (PassAt < 5), Format('passage à %g s', [PassAt]));
    CheckEquals(4, PassAt, 1e-6, 'passage au milieu (géométrie symétrique)');
    CheckTrue(CruiseSpeed > 0, 'vitesse de croisière');
    Sc.ChainInfo(2, First, Last, Seconds, PassAt, CruiseSpeed);
    CheckEquals(0, First, 'étape 2 : premier arrêt');
    CheckEquals(8, PassAt, 1e-9, 'étape 2 : arrivée');
    Sc.ChainInfo(0, First, Last, Seconds, PassAt, CruiseSpeed);
    CheckEquals(0, First, 'étape 0');
    CheckEquals(0, Last, 'étape 0');
    CheckEquals(0, Seconds, 0, 'étape 0');
    CheckEquals(0, PassAt, 0, 'étape 0');
    CheckEquals(0, CruiseSpeed, 0, 'étape 0');
    S := Sc[1];
    S.IsStop := True;
    Sc[1] := S;
    Sc.ChainInfo(1, First, Last, Seconds, PassAt, CruiseSpeed);
    CheckEquals(1, Last, 'arrêt : trajet seul');
    CheckEquals(4, Seconds, 1e-12, 'arrêt : durée');
    CheckEquals(4, PassAt, 1e-9, 'arrêt : arrivée');
  finally
    Sc.Free;
  end;
  // glissement en ligne droite, 3 + 3 largeurs d'écran en 8 s dont deux rampes d'un quart : 1 largeur par seconde
  Sc := Chain3(['-1.0', '-0.97', '-0.94'], ['0', '0', '0'], ['0.01', '0.01', '0.01'], vmLateral, vmLateral);
  try
    Sc.ChainInfo(1, First, Last, Seconds, PassAt, CruiseSpeed);
    CheckEquals(1, CruiseSpeed, 1e-3, 'largeurs d''écran par seconde');
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

function TTestVideoEncoder.SystemTool(const Name: string): string;
begin
  Result := GetEnvironmentVariable('SystemRoot') + '\System32\' + Name;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoEncoder.TestArguments;
const
  kParts: array[0..9] of string = ('-y ', '-f image2pipe', '-framerate 30', '-c:v png -i -', '-c:v libx264',
    '-pix_fmt yuv420p', '-crf 16', '-movflags +faststart', '"C:\Vidéos\voyage.mp4"',
    '-vf "crop=trunc(iw/2)*2:trunc(ih/2)*2"');
var
  Args: string;
  I: Integer;
begin
  Args := FfmpegArguments('C:\Vidéos\voyage.mp4', 30);
  for I := Low(kParts) to High(kParts) do
    CheckTrue(Pos(kParts[I], Args) > 0, kParts[I] + ' absent de : ' + Args);
  CheckEquals(0, Pos('-metadata', Args), 'pas de commentaire sans empreinte');
  Args := FfmpegArguments('C:\Vidéos\voyage.mp4', 30, 'FRACTALES-0123456789ABCDEF');
  CheckTrue(Pos('-metadata comment=FRACTALES-', Args) > 0, 'commentaire absent de : ' + Args);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoEncoder.TestFindFfmpeg;
var
  Folder, Fake, Configured: string;
  L: TStringList;
begin
  Folder := TestTempFolder + 'ffmpeg-test\';
  ForceDirectories(Folder);
  Fake := Folder + kFfmpegExe;
  Configured := TestTempFolder + 'ffmpeg-ailleurs.exe';
  L := TStringList.Create;
  try
    SysUtils.DeleteFile(Fake);
    SysUtils.DeleteFile(Configured);
    CheckEquals('', FindFfmpeg(Folder, ''), 'rien nulle part');
    L.SaveToFile(Fake);
    CheckEquals(Fake, FindFfmpeg(Folder, ''), 'à côté de l''exe');
    CheckEquals(Fake, FindFfmpeg(Folder, Configured), 'chemin configuré absent : repli');
    L.SaveToFile(Configured);
    CheckEquals(Configured, FindFfmpeg(Folder, Configured), 'chemin configuré');
  finally
    L.Free;
    SysUtils.DeleteFile(Fake);
    SysUtils.DeleteFile(Configured);
    RemoveDir(Folder);
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoEncoder.TestMissingExe;
begin
  try
    TFfmpegPipe.Create('X:\absent\ffmpeg.exe', TestTempFolder + 'absent.mp4', 30).Free;
    Fail('exe absent accepté');
  except
    on E: EVideoEncoderError do
      CheckEquals(kFfmpegHelp, E.Message);
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoEncoder.TestFailingEncoderReportsError;
var
  Pipe: TFfmpegPipe;
  OutFile: string;
  Png: TMemoryStream;
begin
  // where.exe refuse les arguments de FFmpeg et s'arrête en erreur : même chemin qu'un FFmpeg qui échoue
  OutFile := TestTempFolder + 'echec.mp4';
  SysUtils.DeleteFile(OutFile);
  Png := TMemoryStream.Create;
  Pipe := TFfmpegPipe.Create(SystemTool('where.exe'), OutFile, 30);
  try
    Png.SetSize(16);
    try
      Pipe.WriteFrame(Png);  // peut déjà échouer si where.exe est parti
      Pipe.Finish;
      Fail('échec non signalé');
    except
      on E: EVideoEncoderError do
        CheckTrue(Pos('FFmpeg', E.Message) > 0, E.Message);
    end;
    CheckFalse(FileExists(OutFile), 'vidéo partielle laissée');
  finally
    Pipe.Free;
    Png.Free;
    SysUtils.DeleteFile(OutFile + '.log');
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.SetUp;
begin
  FFrames := TList.Create;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TearDown;
var
  I: Integer;
begin
  for I := 0 to FFrames.Count - 1 do
    TObject(FFrames[I]).Free;
  FFrames.Free;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.Collect(Png: TStream);
var
  Copy: TMemoryStream;
begin
  Copy := TMemoryStream.Create;
  Png.Position := 0;
  Copy.CopyFrom(Png, Png.Size);
  FFrames.Add(Copy);
  if (FCancelAfter > 0) and (FFrames.Count = FCancelAfter) and (FCancelTarget <> nil) then
    FCancelTarget.Cancel;
end;

{------------------------------------------------------------------------------}

// FFmpeg à la racine du dépôt (les tests tournent depuis tests\) ou à côté de l'exe ; '' si absent
function TTestVideoRender.FindTestFfmpeg: string;
begin
  Result := FindFfmpeg(ExtractFilePath(ParamStr(0)) + '..', '');
  if Result = '' then
    Result := FindFfmpeg(ExtractFilePath(ParamStr(0)), '');
end;

{------------------------------------------------------------------------------}

function TTestVideoRender.FrameBytes(Index: Integer): RawByteString;
var
  M: TMemoryStream;
begin
  M := TMemoryStream(FFrames[Index]);
  SetLength(Result, M.Size);
  if M.Size > 0 then
    Move(M.Memory^, Result[1], M.Size);
end;

{------------------------------------------------------------------------------}

// Mandelbrot, deux étapes : trajet 0,5 s (15 images) puis pause 0,2 s (6 images), carré
function TTestVideoRender.SmallScenario: TVideoScenario;
var
  L: TFractalLocation;
  S: TVideoStep;
begin
  Result := TVideoScenario.Create;
  L := TFractalLocation.Create;
  try
    L.LoadFromText('[Fractal]'#13#10'Formula=Mandelbrot'#13#10'CenterX=-0.75'#13#10'CenterY=0.1'#13#10 +
      'Width=2.5'#13#10);
    Result.AddLocation('ensemble', L);
    L.LoadFromText('[Fractal]'#13#10'Formula=Mandelbrot'#13#10'CenterX=-0.745'#13#10'CenterY=0.113'#13#10 +
      'Width=0.05'#13#10);
    Result.AddLocation('vallée', L);
  finally
    L.Free;
  end;
  S := Result[1];
  S.TravelSeconds := 0.5;
  S.PauseSeconds := 0.2;
  Result[1] := S;
  Result.Format := vf1x1;
end;

{------------------------------------------------------------------------------}

function TTestVideoRender.StartRender(Scenario: TVideoScenario; IsPreview: Boolean; Divisor: Integer): TVideoRenderer;
var
  P: TGradientPalette;
begin
  P := TGradientPalette.Create;
  try
    P.SetDefault;
    Result := TVideoRenderer.Create(Scenario, P, DefaultColorMapping, ekDelphi, '', '', IsPreview, Collect, Divisor);
  finally
    P.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Rend Scenario vers OutFile en morceaux de 5 images, au huitième, de FirstSegment à LastSegment, et attend la fin
function TTestVideoRender.RunRange(Scenario: TVideoScenario; const Ffmpeg, OutFile: string;
  FirstSegment, LastSegment: Integer): TVideoRenderer;
var
  P: TGradientPalette;
begin
  P := TGradientPalette.Create;
  try
    P.SetDefault;
    Result := TVideoRenderer.Create(Scenario, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5,
      False, False, FirstSegment, LastSegment);
  finally
    P.Free;
  end;
  Result.WaitFor;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestVideoMaxIter;
var
  V: TViewport;
begin
  V.Width := 2.33e-55;  // MultiBroth_1 : environ 41 000 itérations automatiques
  CheckEquals(AutoMaxIter(V), VideoMaxIter(V, 0), 'sans plafond');
  CheckEquals(1000, VideoMaxIter(V, 1000), 'plafonné');
  V.Width := kDefaultWidth;
  CheckEquals(AutoMaxIter(V), VideoMaxIter(V, 1000), 'peu profond : sous le plafond, inchangé');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestRendersEveryFrame;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  I: Integer;
begin
  Sc := SmallScenario;
  try
    R := StartRender(Sc, True, 0);
    try
      R.WaitFor;
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(21, R.FramesTotal, 'aperçu : trajet et pause, au vrai minutage');
      CheckEquals(21, R.FramesDone);
      CheckEquals(21, FFrames.Count);
      CheckEquals(15, R.RenderCount, 'la pause de l''aperçu ne recalcule rien');
      CheckEquals(270, R.FrameWidth, 'quart de 1080');
      for I := 0 to FFrames.Count - 1 do
        CheckTrue(Copy(FrameBytes(I), 1, 4) = #137'PNG', Format('image %d : pas un PNG', [I]));
    finally
      R.Free;
    end;
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestPauseFramesAreReused;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  I: Integer;
begin
  Sc := SmallScenario;
  try
    R := StartRender(Sc, False, 8);
    try
      R.WaitFor;
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(21, FFrames.Count, 'trajet + pause');
      CheckEquals(15, R.RenderCount, 'la pause ne recalcule rien');
      CheckTrue(R.ProbesTotal > 0, 'profil de coût calculé');
      CheckEquals(R.ProbesTotal, R.ProbesDone);
      CheckFalse(R.IsProfiling);
      for I := 15 to 20 do
        CheckTrue(FrameBytes(I) = FrameBytes(14), Format('image %d : différente de l''arrivée', [I]));
      CheckFalse(FrameBytes(0) = FrameBytes(14), 'le trajet bouge');
    finally
      R.Free;
    end;
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestCancel;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  Deadline: Cardinal;
begin
  Sc := SmallScenario;
  try
    R := StartRender(Sc, False, 2);
    try
      Deadline := GetTickCount + 30000;
      while (R.FramesDone = 0) and not R.IsDone and (GetTickCount < Deadline) do
        Sleep(10);
      R.Terminate;
      R.WaitFor;
      CheckFalse(R.IsSucceeded, 'annulé');
      CheckEquals('', R.ErrorMessage);
      CheckTrue(R.FramesDone < R.FramesTotal, 'arrêté avant la fin');
    finally
      R.Free;
    end;
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestHiResToStream;
var
  Settings: THiResSettings;
  V: TViewport;
  Formula: TFractalFormula;
  P: TGradientPalette;
  Target: TMemoryStream;
  R: THiResRenderer;
  Bytes: RawByteString;
begin
  Settings.Width := 64;
  Settings.Height := 48;
  Settings.Supersample := 1;
  Settings.FileName := TestTempFolder + 'jamais-cree.png';
  Settings.IsBla := False;
  Settings.IsAdaptive := False;
  Settings.TierPixelSize := 0;
  SysUtils.DeleteFile(Settings.FileName);
  V.Width := 3;
  V.PixelWidth := 64;
  V.PixelHeight := 48;
  V.SetCenter(THighFloat.FromFloat(-0.5, 4), THighFloat.FromFloat(0, 4));
  Formula := FindFormulaClass('Mandelbrot').Create;
  P := TGradientPalette.Create;
  Target := TMemoryStream.Create;
  try
    P.SetDefault;
    R := THiResRenderer.Create(Settings, V, Formula, TColorMapper.Create(P, DefaultColorMapping), '', ekDelphi,
      kHiResBandRows, Target);
    try
      R.WaitFor;
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
    finally
      R.Free;
    end;
    CheckFalse(FileExists(Settings.FileName), 'fichier créé malgré le flux');
    SetLength(Bytes, 4);
    Target.Position := 0;
    Target.ReadBuffer(Bytes[1], 4);
    CheckTrue(Bytes = #137'PNG', 'pas un PNG');
  finally
    Target.Free;
    P.Free;
    Formula.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoEncoder.TestAbortRemovesFiles;
var
  Pipe: TFfmpegPipe;
  OutFile: string;
begin
  OutFile := TestTempFolder + 'abandon.mp4';
  Pipe := TFfmpegPipe.Create(SystemTool('cmd.exe'), OutFile, 30);
  try
    Pipe.Abort;
    CheckFalse(FileExists(OutFile), 'vidéo partielle laissée');
    CheckFalse(FileExists(OutFile + '.log'), 'journal laissé');
  finally
    Pipe.Free;
  end;
end;

{------------------------------------------------------------------------------}

// cmd.exe sans /c attend des commandes sur son entrée : comme un FFmpeg figé, Finish attendrait sans fin
procedure TTestVideoEncoder.TestKillUnblocksFinish;
var
  Pipe: TFfmpegPipe;
  OutFile: string;
begin
  OutFile := TestTempFolder + 'tue.mp4';
  Pipe := TFfmpegPipe.Create(SystemTool('cmd.exe'), OutFile, 30);
  try
    Pipe.Kill;
    try
      Pipe.Finish;
      Fail('processus tué : échec non signalé');
    except
      on E: EVideoEncoderError do
        ;
    end;
  finally
    Pipe.Free;
    SysUtils.DeleteFile(OutFile + '.log');
  end;
end;

{------------------------------------------------------------------------------}

// Morceaux de 5 images : annulé à la 12e, le rendu garde 2 morceaux (10 images) ; la relance reprend à la 10e,
// et la vidéo assemblée laisse le dossier des morceaux supprimé
procedure TTestVideoRender.TestResumeAfterCancel;
var
  Sc: TVideoScenario;
  P: TGradientPalette;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : reprise non vérifiée');
    Exit;
  end;
  OutFile := TestTempFolder + 'reprise.mp4';
  SysUtils.DeleteFile(OutFile);
  Sc := SmallScenario;
  P := TGradientPalette.Create;
  try
    P.SetDefault;
    FCancelAfter := 12;
    R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5);
    try
      FCancelTarget := R;
      R.WaitFor;
      CheckFalse(R.IsSucceeded, 'annulé');
    finally
      FCancelTarget := nil;
      R.Free;
    end;
    CheckFalse(FileExists(OutFile), 'pas de vidéo après l''annulation');
    CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0001.mp4'), 'morceaux gardés');
    FCancelAfter := 0;
    R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5);
    try
      R.WaitFor;
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(10, R.FirstFrame, 'reprise après les deux morceaux complets');
      CheckEquals(21, R.FramesDone);
    finally
      R.Free;
    end;
    CheckTrue(FileExists(OutFile), 'vidéo assemblée');
    CheckFalse(DirectoryExists(OutFile + kPartsSuffix), 'morceaux supprimés');
    // scénario modifié : les morceaux d'avant ne valent plus rien
    FCancelAfter := FFrames.Count + 4;  // les images du tour précédent restent dans FFrames
    R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 3);
    try
      FCancelTarget := R;
      R.WaitFor;
    finally
      FCancelTarget := nil;
      R.Free;
    end;
    FCancelAfter := 0;
    R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 4, 3);
    try
      R.WaitFor;
      CheckFalse(R.IsSucceeded, 'autre taille : refusé');
      CheckTrue(Pos('autre rendu', R.ErrorMessage) > 0, R.ErrorMessage);
    finally
      R.Free;
    end;
    CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0000.mp4'), 'morceaux jamais effacés');
    RemovePartsFolder(OutFile);
    CheckFalse(DirectoryExists(OutFile + kPartsSuffix), 'dossier effacé à la demande');
    R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 4, 3);
    try
      R.WaitFor;
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(0, R.FirstFrame, 'après effacement : tout recommence');
    finally
      R.Free;
    end;
  finally
    P.Free;
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// BLA et lissage adaptatif sont dans le tampon des morceaux : une génération interrompue avec l'un des réglages
// n'est pas reprise avec l'autre
procedure TTestVideoRender.TestStampIncludesBlaAndAdaptive;
var
  Sc: TVideoScenario;
  P: TGradientPalette;
  R: TVideoRenderer;
  Stamp: TStringList;
  Ffmpeg, OutFile: string;
  Changed: Integer;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : tampon non vérifié');
    Exit;
  end;
  OutFile := TestTempFolder + 'tampon.mp4';
  Sc := SmallScenario;
  P := TGradientPalette.Create;
  Stamp := TStringList.Create;
  try
    P.SetDefault;
    // 0 : le BLA change ; 1 : le lissage adaptatif change
    for Changed := 0 to 1 do
    begin
      SysUtils.DeleteFile(OutFile);
      FCancelAfter := FFrames.Count + 12;   // les images des tours précédents restent dans FFrames
      R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5, False,
        False);
      try
        FCancelTarget := R;
        R.WaitFor;
      finally
        FCancelTarget := nil;
        R.Free;
      end;
      CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0001.mp4'), 'morceaux gardés');
      Stamp.LoadFromFile(OutFile + kPartsSuffix + '\scenario.txt');
      CheckEquals('0', Stamp.Values['BLA'], 'BLA dans le tampon');
      CheckEquals('0', Stamp.Values['LissageAdaptatif'], 'lissage adaptatif dans le tampon');
      FCancelAfter := 0;
      R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5,
        Changed = 0, Changed = 1);
      try
        R.WaitFor;
        CheckFalse(R.IsSucceeded, Format('réglage %d changé : refusé', [Changed]));
        CheckTrue(Pos('autre rendu', R.ErrorMessage) > 0, R.ErrorMessage);
      finally
        R.Free;
      end;
      CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0001.mp4'), 'morceaux jamais effacés');
      RemovePartsFolder(OutFile);
      R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5,
        Changed = 0, Changed = 1);
      try
        R.WaitFor;
        CheckTrue(R.IsSucceeded, R.ErrorMessage);
        CheckEquals(0, R.FirstFrame, Format('réglage %d changé : tout recommence', [Changed]));
      finally
        R.Free;
      end;
    end;
  finally
    Stamp.Free;
    P.Free;
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// La version de Fractales et le noyau sont les deux dernières lignes du tampon : ils changent les images
procedure TTestVideoRender.TestStampIncludesVersionAndKernel;
var
  Sc: TVideoScenario;
  P: TGradientPalette;
  S: TStringList;
begin
  Sc := SmallScenario;
  P := TGradientPalette.Create;
  S := TStringList.Create;
  try
    P.SetDefault;
    S.Text := RenderStamp(Sc, P, DefaultColorMapping, 64, 36, 5, False, False, ekDelphi);
    CheckTrue(S.Count > 2, 'tampon complet');
    CheckEquals('Version=', Copy(S[S.Count - 2], 1, 8), 'avant-dernière ligne');
    CheckEquals('Noyau=Delphi', S[S.Count - 1], 'dernière ligne');
    CheckEquals('LissageAdaptatif', S.Names[S.Count - 3], 'le reste est inchangé');
  finally
    S.Free;
    P.Free;
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Sans dossier ni tampon, aucune différence ; avec le même tampon aucune ; avec un autre, un texte
procedure TTestVideoRender.TestPartsStampDifference;
var
  OutFile, Folder: string;
  S: TStringList;
begin
  OutFile := TestTempFolder + 'difference.mp4';
  Folder := OutFile + kPartsSuffix;
  RemovePartsFolder(OutFile);
  CheckEquals('', PartsStampDifference(OutFile, 'A=1'), 'dossier absent');
  ForceDirectories(Folder);
  S := TStringList.Create;
  try
    CheckEquals('', PartsStampDifference(OutFile, 'A=1'), 'dossier sans tampon');
    S.Text := 'A=1';
    S.SaveToFile(Folder + '\scenario.txt', TEncoding.UTF8);
    CheckEquals('', PartsStampDifference(OutFile, 'A=1'), 'même tampon');
    CheckTrue(PartsStampDifference(OutFile, 'A=2') <> '', 'autre tampon');
  finally
    S.Free;
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// La différence nomme sa cause, dans l'ordre : version, noyau, puis scénario ou réglages
procedure TTestVideoRender.TestStampDifference;
var
  Sc: TVideoScenario;
  P: TGradientPalette;
  S: TStringList;
  Base: string;
begin
  Sc := SmallScenario;
  P := TGradientPalette.Create;
  S := TStringList.Create;
  try
    P.SetDefault;
    Base := RenderStamp(Sc, P, DefaultColorMapping, 64, 36, 5, False, False, ekDelphi);
    CheckEquals('', StampDifference(Base, Base), 'identiques');
    S.Text := Base;
    S[S.Count - 2] := 'Version=9.9.9.9 Win32';
    CheckTrue(Pos('version de Fractales', StampDifference(Base, S.Text)) > 0, 'version');
    S.Text := Base;
    S[S.Count - 1] := 'Noyau=Rust 9.9.9.9 ABI 9';
    CheckTrue(Pos('noyau', StampDifference(Base, S.Text)) > 0, 'noyau');
    S.Text := Base;
    S[S.Count - 6] := 'Taille=1x1';
    CheckTrue(Pos('scénario ou réglages', StampDifference(Base, S.Text)) > 0, 'scénario ou réglages');
  finally
    S.Free;
    P.Free;
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

// Un tampon sans ses lignes Version et Noyau (ancien format) n'est jamais proposé à la reprise
procedure TTestVideoRender.TestReadInterruptedRefusesOldStamp;
var
  Sc, Read: TVideoScenario;
  P: TGradientPalette;
  L: TFractalLocation;
  S: TStringList;
  OutFile, Folder: string;
  Done: Integer;
begin
  OutFile := TestTempFolder + 'ancien.mp4';
  Folder := OutFile + kPartsSuffix + PathDelim;
  Sc := SmallScenario;
  Read := TVideoScenario.Create;
  L := TFractalLocation.Create;
  P := TGradientPalette.Create;
  S := TStringList.Create;
  try
    P.SetDefault;
    ForceDirectories(Folder);
    S.Text := RenderStamp(Sc, P, DefaultColorMapping, 64, 36, 5, False, False, ekDelphi);
    S.SaveToFile(Folder + 'scenario.txt', TEncoding.UTF8);
    CheckTrue(ReadInterruptedRender(OutFile, Read, L, Done), 'tampon complet relu');
    S.Delete(S.Count - 1);
    S.Delete(S.Count - 1);
    S.SaveToFile(Folder + 'scenario.txt', TEncoding.UTF8);
    CheckFalse(ReadInterruptedRender(OutFile, Read, L, Done), 'ancien format refusé');
  finally
    S.Free;
    P.Free;
    L.Free;
    Read.Free;
    Sc.Free;
    SysUtils.DeleteFile(Folder + 'scenario.txt');
    RemoveDir(Folder);
  end;
end;

{------------------------------------------------------------------------------}

// Relu depuis les morceaux, le rendu se rebâtit à l'identique : la relance reprend au lieu de tout recommencer
procedure TTestVideoRender.TestReadInterruptedRender;
var
  Sc, Read: TVideoScenario;
  P: TGradientPalette;
  M: TColorMapping;
  L: TFractalLocation;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
  Done: Integer;
  Stamp: TStringList;
  Kept: string;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : relecture non vérifiée');
    Exit;
  end;
  OutFile := TestTempFolder + 'relecture.mp4';
  SysUtils.DeleteFile(OutFile);
  Sc := SmallScenario;
  Read := TVideoScenario.Create;
  L := TFractalLocation.Create;
  P := TGradientPalette.Create;
  try
    CheckFalse(ReadInterruptedRender(OutFile, Read, L, Done), 'pas de morceaux');
    P.SetDefault;
    M := DefaultColorMapping;
    M.Repeats := 3.25;
    M.HasRelief := True;
    Sc.SetColors(P, M);   // couleurs du scénario : dans le tampon, avant [Fractal]
    FCancelAfter := 12;
    R := TVideoRenderer.Create(Sc, P, M, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5);
    try
      FCancelTarget := R;
      R.WaitFor;
    finally
      FCancelTarget := nil;
      R.Free;
    end;
    CheckTrue(ReadInterruptedRender(OutFile, Read, L, Done), 'morceaux relus');
    CheckEquals(10, Done, 'deux morceaux de 5 images');
    CheckEquals(Sc.SaveToText, Read.SaveToText, 'scénario');
    CheckTrue(Read.HasColors, 'couleurs du scénario relues');
    CheckEquals(3.25, L.Mapping.Repeats, 1e-12, 'couleurs du lieu');
    // tampon d'une version sans les lignes Version et Noyau : la reprise effacerait les morceaux, elle n'est
    // pas proposée
    Stamp := TStringList.Create;
    try
      Stamp.LoadFromFile(OutFile + kPartsSuffix + '\scenario.txt', TEncoding.UTF8);
      Kept := Stamp.Text;
      Stamp.Delete(Stamp.IndexOfName('Noyau'));
      Stamp.Delete(Stamp.IndexOfName('Version'));
      Stamp.SaveToFile(OutFile + kPartsSuffix + '\scenario.txt', TEncoding.UTF8);
      CheckFalse(ReadInterruptedRender(OutFile, Read, L, Done), 'tampon d''une version antérieure');
      Stamp.Text := Kept;
      Stamp.SaveToFile(OutFile + kPartsSuffix + '\scenario.txt', TEncoding.UTF8);
    finally
      Stamp.Free;
    end;
    FCancelAfter := 0;
    R := TVideoRenderer.Create(Read, L.Palette, L.Mapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5);
    try
      R.WaitFor;
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(10, R.FirstFrame, 'palette et coloration relues : reprise');
    finally
      R.Free;
    end;
  finally
    P.Free;
    L.Free;
    Read.Free;
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

function SampleLogEntry: TGenerationLogEntry;
begin
  Result.StartTime := EncodeDate(2026, 11, 19) + EncodeTime(22, 14, 5, 0);
  Result.EndTime := EncodeDate(2026, 11, 20) + EncodeTime(0, 3, 41, 0);
  Result.ScenarioFile := 'D:\Videos\testJulia.fscn';
  Result.VideoFormat := vf16x9;
  Result.FramesTotal := 5400;
  Result.FramesDone := 5400;
  Result.FirstFrame := 0;
  Result.RangeFirstFrame := -1;
  Result.RangeLastFrame := -1;
  Result.Outcome := goSucceeded;
  Result.ErrorMessage := '';
  Result.Machine := '';
  Result.Summary := '';
end;

{------------------------------------------------------------------------------}

// Une session de Minutes minutes à partir de Hour heures le 2026-11-26, plage First..Last (-1 : toute la vidéo)
function RangeEntry(Hour, Minutes, First, Last: Integer; const Machine: string): TGenerationLogEntry;
begin
  Result := SampleLogEntry;
  Result.Machine := Machine;
  Result.StartTime := EncodeDate(2026, 11, 26) + EncodeTime(Hour, 0, 0, 0);
  Result.EndTime := Result.StartTime + Minutes / MinsPerDay;
  Result.FirstFrame := Max(0, First);
  Result.RangeFirstFrame := First;
  Result.RangeLastFrame := Last;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestGenerationLogText;
var
  E: TGenerationLogEntry;
begin
  E := SampleLogEntry;
  CheckEquals('2026-11-19 22:14:05 → 2026-11-20 00:03:41 (1 h 49 min 36 s) : terminée'#13#10 +
    '  Scénario : D:\Videos\testJulia.fscn'#13#10 +
    '  Vidéo : Horizontal 16:9, 1920 × 1080, 5400 images'#13#10, GenerationLogText(E), 'terminée');

  E.StartTime := EncodeDate(2026, 11, 19) + EncodeTime(22, 0, 0, 0);
  E.EndTime := E.StartTime + EncodeTime(0, 4, 5, 0);
  E.FirstFrame := 1200;
  E.FramesDone := 150;
  E.Outcome := goCancelled;
  E.ScenarioFile := '';
  CheckEquals('2026-11-19 22:00:00 → 2026-11-19 22:04:05 (4 min 05 s) : interrompue, 150 images faites'#13#10 +
    '  Scénario : (non enregistré)'#13#10 +
    '  Vidéo : Horizontal 16:9, 1920 × 1080, 5400 images (reprise à l''image 1200)'#13#10, GenerationLogText(E),
    'interrompue, reprise');

  E := SampleLogEntry;
  E.RangeFirstFrame := 150;
  E.RangeLastFrame := 299;
  Check(Pos('  Plage : images 150 à 299'#13#10, GenerationLogText(E)) > 0, 'plage notée');
  Check(Pos(') : plage terminée', GenerationLogText(E)) > 0, 'plage terminée');
  CheckEquals(0, Pos('Plage', GenerationLogText(SampleLogEntry)), 'toute la vidéo : pas de ligne Plage');
  E.FirstFrame := 150;
  CheckEquals(0, Pos('reprise', GenerationLogText(E)), 'une plage qui commence à sa première image n''est pas reprise');
  E.FirstFrame := 200;
  Check(Pos('(reprise à l''image 200)', GenerationLogText(E)) > 0, 'plage reprise');

  E := SampleLogEntry;
  E.FirstFrame := 5400;
  Check(Pos('5400 images (tous les morceaux déjà calculés)'#13#10, GenerationLogText(E)) > 0, 'assemblage seul');
  E.FirstFrame := 0;
  E.Machine := 'PC-BUREAU';
  E.Summary := '  Machines :'#13#10;
  CheckEquals('2026-11-19 22:14:05 → 2026-11-20 00:03:41 (1 h 49 min 36 s) : terminée'#13#10 +
    '  Machine : PC-BUREAU'#13#10 +
    '  Scénario : D:\Videos\testJulia.fscn'#13#10 +
    '  Vidéo : Horizontal 16:9, 1920 × 1080, 5400 images'#13#10 +
    '  Machines :'#13#10, GenerationLogText(E), 'machine et récapitulatif');

  E.StartTime := EncodeDate(2026, 11, 19) + EncodeTime(22, 0, 0, 0);
  E.EndTime := E.StartTime + EncodeTime(0, 0, 12, 0);
  E.FirstFrame := 0;
  E.RangeFirstFrame := -1;
  E.RangeLastFrame := -1;
  E.Outcome := goFailed;
  E.ErrorMessage := 'FFmpeg a échoué';
  CheckEquals('2026-11-19 22:00:00 → 2026-11-19 22:00:12 (12 s) : échec, FFmpeg a échoué',
    Copy(GenerationLogText(E), 1, Pos(#13#10, GenerationLogText(E)) - 1), 'échec');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestMachineLogFile;
begin
  CheckEquals('D:\V\a.mp4.morceaux\journal-PC-BUREAU.log', MachineLogFile('D:\V\a.mp4', 'PC-BUREAU'));
  CheckEquals('D:\V\a.mp4.morceaux\journal-inconnue.log', MachineLogFile('D:\V\a.mp4', ''), 'nom illisible');
  CheckTrue(SameText(GetEnvironmentVariable('COMPUTERNAME'), LocalComputerName), 'nom Windows de cet ordinateur');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestAppendMachineLog;
var
  Video: string;
  E: TGenerationLogEntry;
  T: TStringList;
begin
  Video := TestTempFolder + 'journalmachine.mp4';
  RemovePartsFolder(Video);
  E := SampleLogEntry;
  E.Machine := 'PC1';
  AppendMachineLog(Video, E);
  CheckFalse(DirectoryExists(Video + kPartsSuffix), 'sans dossier des morceaux (vidéo assemblée), rien n''est créé');
  ForceDirectories(Video + kPartsSuffix);
  T := TStringList.Create;
  try
    AppendMachineLog(Video, E);
    AppendMachineLog(Video, E);
    T.LoadFromFile(MachineLogFile(Video, 'PC1'), TEncoding.UTF8);
    CheckEquals(GenerationLogText(E) + #13#10 + GenerationLogText(E), T.Text, 'deux entrées séparées d''une ligne vide');
  finally
    T.Free;
    RemovePartsFolder(Video);
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestReadMachineTimes;
var
  Video: string;
  E: TGenerationLogEntry;
  Times: TMachineTimes;
  T: TStringList;
begin
  Video := TestTempFolder + 'tempsmachines.mp4';
  RemovePartsFolder(Video);
  ForceDirectories(Video + kPartsSuffix);
  try
    E := RangeEntry(22, 20, 1000, 2799, 'PC2');
    E.Outcome := goCancelled;
    AppendMachineLog(Video, E);
    E := RangeEntry(23, 40, 1000, 2799, 'PC2');
    E.FirstFrame := 1400;
    AppendMachineLog(Video, E);
    AppendMachineLog(Video, RangeEntry(21, 90, 0, 999, 'PC1'));
    E := RangeEntry(20, 5, -1, -1, 'PC3');
    E.FirstFrame := 3000;
    AppendMachineLog(Video, E);
    T := TStringList.Create;
    try
      T.Text := '2026-11-26 21:00:00 → 2026-11-26 22:00:00 (1 h 0 min 00 s) : terminée';
      T.SaveToFile(Video + kPartsSuffix + '\autre.log', TEncoding.UTF8);
    finally
      T.Free;
    end;
    Times := ReadMachineTimes(Video, 5400);
    CheckEquals(3, Length(Times), 'un autre fichier .log n''est pas un journal de machine');
    CheckEquals('PC1', Times[0].Name, 'dans l''ordre des images');
    CheckEquals(90 * 60, Times[0].Seconds);
    CheckEquals(0, Times[0].FirstFrame);
    CheckEquals(999, Times[0].LastFrame);
    CheckEquals(1, Times[0].Sessions);
    CheckEquals('PC2', Times[1].Name);
    CheckEquals(60 * 60, Times[1].Seconds, 'session interrompue comprise');
    CheckEquals(2, Times[1].Sessions);
    CheckEquals(1000, Times[1].FirstFrame, 'la plage, pas l''image de reprise');
    CheckEquals(2799, Times[1].LastFrame);
    CheckEquals('PC3', Times[2].Name);
    CheckEquals(3000, Times[2].FirstFrame, 'toute la vidéo, reprise à l''image 3000');
    CheckEquals(5399, Times[2].LastFrame);
    CheckEquals(90 * 60, Times[0].FrameSeconds, 'sessions qui calculent des images');
    CheckEquals(0, Times[0].EstimatedSeconds, 1e-9, 'sans repartition.txt : pas d''estimation');
    T := TStringList.Create;
    try
      T.Text := 'Scénario=x.fscn'#13#10'Rapide|2|0|999|3600'#13#10'Lente|1.5|1000|2799|7200'#13#10 +
        'Autre|1|2800|5399|60';
      T.SaveToFile(Video + kPartsSuffix + PathDelim + kSplitFileName, TEncoding.UTF8);
    finally
      T.Free;
    end;
    Times := ReadMachineTimes(Video, 5400);
    CheckEquals(3600, Times[0].EstimatedSeconds, 1e-9, 'estimation de la ligne de même plage, quel que soit son nom');
    CheckEquals(2, Times[0].Speed, 1e-9, 'vitesse donnée');
    CheckEquals(7200, Times[1].EstimatedSeconds, 1e-9);
    CheckEquals(1.5, Times[1].Speed, 1e-9);
    CheckEquals(0, Times[2].EstimatedSeconds, 1e-9, 'PC3 (3000 à 5399) n''a la plage d''aucune ligne');
    CheckEquals(0, Length(ReadMachineTimes(TestTempFolder + 'absente.mp4', 5400)), 'pas de dossier des morceaux');
  finally
    RemovePartsFolder(Video);
  end;
end;

{------------------------------------------------------------------------------}

// « Toute la vidéo » reprise à l'image 2800 avant l'arrivée des morceaux des autres machines, interrompue sans rien
// calculer : son temps compte, mais ni sa plage ni sa durée (cas réel du 2026-11-29)
procedure TTestVideoRender.TestEmptyResumeComputesNothing;
var
  Video: string;
  E: TGenerationLogEntry;
  Times: TMachineTimes;
begin
  Video := TestTempFolder + 'reprisevide.mp4';
  RemovePartsFolder(Video);
  ForceDirectories(Video + kPartsSuffix);
  try
    AppendMachineLog(Video, RangeEntry(10, 140, 0, 999, 'PC1'));
    E := RangeEntry(13, 1, -1, -1, 'PC1');
    E.FirstFrame := 2800;
    E.FramesDone := 2800;
    E.Outcome := goCancelled;
    AppendMachineLog(Video, E);
    E := RangeEntry(14, 1, -1, -1, 'PC1');
    E.FirstFrame := 5400;
    AppendMachineLog(Video, E);
    Times := ReadMachineTimes(Video, 5400);
    CheckEquals(1, Length(Times));
    CheckEquals(0, Times[0].FirstFrame);
    CheckEquals(999, Times[0].LastFrame, 'la reprise interrompue n''a calculé aucune image');
    CheckEquals(3, Times[0].Sessions);
    CheckEquals(142 * 60, Times[0].Seconds, 'son temps compte');
    CheckEquals(140 * 60, Times[0].FrameSeconds, 'mais pas dans la vitesse');
    CheckEquals(EncodeDate(2026, 11, 26) + EncodeTime(12, 20, 0, 0), Times[0].EndTime, 1 / SecsPerDay,
      'ni dans la durée réelle');
  finally
    RemovePartsFolder(Video);
  end;
  // interrompue après avoir calculé des images : elle compte
  E := RangeEntry(13, 30, -1, -1, 'PC1');
  E.FirstFrame := 2800;
  E.FramesDone := 3000;
  E.Outcome := goCancelled;
  Times := nil;
  AddMachineTime(Times, E);
  CheckEquals(2800, Times[0].FirstFrame);
  CheckEquals(30 * 60, Times[0].FrameSeconds);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestMachineTimesText;
var
  Times: TMachineTimes;
  E: TGenerationLogEntry;
begin
  Times := nil;
  AddMachineTime(Times, RangeEntry(21, 143, 0, 999, 'PC1'));
  CheckEquals('', MachineTimesText(Times), 'une seule session : rien à récapituler');
  AddMachineTime(Times, RangeEntry(22, 173, 1000, 2799, 'PC2'));
  AddMachineTime(Times, RangeEntry(23, 10, 1000, 2799, 'pc2'));
  CheckEquals(2, Length(Times), 'même machine, sans tenir compte de la casse');
  // l'assemblage seul, sur PC1 : son temps compte, sa plage ne change pas
  E := RangeEntry(5, 0, -1, -1, 'PC1');
  E.FramesTotal := 2800;
  E.FirstFrame := 2800;
  E.EndTime := E.StartTime + 4 / SecsPerDay;
  AddMachineTime(Times, E);
  CheckEquals('  Machines :'#13#10 +
    '    PC1 : images 0 à 999, 2 h 23 min 04 s (2 sessions)'#13#10 +
    '    PC2 : images 1000 à 2799, 3 h 3 min 00 s (2 sessions)'#13#10 +
    '  Temps de calcul total : 5 h 26 min 04 s'#13#10 +
    '  Durée réelle du calcul : 2026-11-26 21:00:00 → 2026-11-27 00:53:00 (3 h 53 min 00 s)'#13#10,
    MachineTimesText(Times), 'durée réelle : de la première à la dernière session qui calcule des images');
  Times := nil;
  AddMachineTime(Times, E);
  AddMachineTime(Times, E);
  CheckEquals('  Machines :'#13#10 + '    PC1 : 8 s (2 sessions)'#13#10 + '  Temps de calcul total : 8 s'#13#10,
    MachineTimesText(Times), 'aucune image calculée');
  // PC1 fait en 1 h ce qui était estimé à 2 h, PC2 en 2 h : PC1 est deux fois plus puissante. Les vitesses mesurées
  // gardent la somme des vitesses données (1 + 1) : 4/3 et 2/3
  Times := nil;
  AddMachineTime(Times, RangeEntry(21, 60, 0, 999, 'PC1'));
  AddMachineTime(Times, RangeEntry(22, 120, 1000, 2799, 'PC2'));
  AddMachineTime(Times, E);  // l'assemblage seul ne compte pas dans la vitesse
  Times[0].Speed := 1;
  Times[0].EstimatedSeconds := 7200;
  Times[1].Speed := 1;
  Times[1].EstimatedSeconds := 7200;
  CheckEquals(3600, Times[0].FrameSeconds, 'sans l''assemblage');
  CheckEquals('  Machines :'#13#10 +
    '    PC1 : images 0 à 999, 1 h 0 min 04 s (2 sessions) ; estimé 2 h 0 min 00 s, vitesse donnée 1, ' +
    'mesurée 1,33'#13#10 +
    '    PC2 : images 1000 à 2799, 2 h 0 min 00 s ; estimé 2 h 0 min 00 s, vitesse donnée 1, mesurée 0,67'#13#10 +
    '  Temps de calcul total : 3 h 0 min 04 s'#13#10 +
    '  Durée réelle du calcul : 2026-11-26 21:00:00 → 2026-11-27 00:00:00 (3 h 0 min 00 s)'#13#10,
    MachineTimesText(Times), 'estimé et vitesse mesurée');
  // une seule machine estimée : rien à comparer, pas de vitesse mesurée
  Times[0].Speed := 1.5;
  Times[1].EstimatedSeconds := 0;
  CheckEquals('  Machines :'#13#10 +
    '    PC1 : images 0 à 999, 1 h 0 min 04 s (2 sessions) ; estimé 2 h 0 min 00 s, vitesse donnée 1,5'#13#10 +
    '    PC2 : images 1000 à 2799, 2 h 0 min 00 s'#13#10 +
    '  Temps de calcul total : 3 h 0 min 04 s'#13#10 +
    '  Durée réelle du calcul : 2026-11-26 21:00:00 → 2026-11-27 00:00:00 (3 h 0 min 00 s)'#13#10,
    MachineTimesText(Times), 'une seule estimation');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestGenerationLogAppends;
var
  Video, LogFile: string;
  T: TStringList;
begin
  Video := TestTempFolder + 'journal.mp4';
  LogFile := TestTempFolder + 'journal.log';
  CheckEquals(LogFile, GenerationLogFile(Video), 'à côté de la vidéo, du même nom');
  SysUtils.DeleteFile(LogFile);
  T := TStringList.Create;
  try
    AppendGenerationLog(Video, SampleLogEntry);
    AppendGenerationLog(Video, SampleLogEntry);
    T.LoadFromFile(LogFile, TEncoding.UTF8);
    CheckEquals(GenerationLogText(SampleLogEntry) + #13#10 + GenerationLogText(SampleLogEntry), T.Text,
      'deux entrées séparées d''une ligne vide');
  finally
    T.Free;
    SysUtils.DeleteFile(LogFile);
  end;
end;

{------------------------------------------------------------------------------}

// Dix images de coût prévu 1 : le rythme est mesuré sur les Window dernières images faites
procedure TTestVideoRender.TestRemainingSeconds;
const
  kCost: array[0..10] of Double = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10);
  kSteady: array[0..9] of Double = (1, 2, 3, 4, 5, 0, 0, 0, 0, 0);
  kSlower: array[0..9] of Double = (1, 2, 3, 4, 5, 6, 16, 26, 0, 0);
  kResumed: array[0..9] of Double = (0, 0, 0, 0, 2, 4, 0, 0, 0, 0);
begin
  CheckEquals(5, RemainingSeconds(kCost, kSteady, 0, 5, 0, 5, 100), 1e-9, 'rythme régulier');
  CheckEquals(4.5, RemainingSeconds(kCost, kSteady, 0, 5, 0.5, 5.5, 100), 1e-9, 'image en cours à moitié');
  CheckEquals(20, RemainingSeconds(kCost, kSlower, 0, 8, 0, 26, 2), 1e-9,
    'zone plus chère : le rythme des deux dernières images');
  CheckEquals(6.5, RemainingSeconds(kCost, kSlower, 0, 8, 0, 26, 100), 1e-9, 'fenêtre plus large que le rendu');
  CheckEquals(8, RemainingSeconds(kCost, kResumed, 4, 6, 0, 4, 100), 1e-9,
    'reprise : seules les images calculées depuis comptent');
  CheckEquals(0, RemainingSeconds(kCost, kSteady, 0, 0, 0, 0, 100), 1e-9, 'rien de fait');
end;

{------------------------------------------------------------------------------}

// Morceaux de 5 images : annulé à la 17e, le rendu garde 3 morceaux ; sans le deuxième, la relance calcule les
// morceaux 1, 3 et 4 (5 + 5 + 1 images), puis assemble la vidéo
procedure TTestVideoRender.TestResumeFillsGap;
var
  Sc, Read: TVideoScenario;
  P: TGradientPalette;
  L: TFractalLocation;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
  Before, Done: Integer;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : morceau manquant non vérifié');
    Exit;
  end;
  OutFile := TestTempFolder + 'trou.mp4';
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  Read := TVideoScenario.Create;
  L := TFractalLocation.Create;
  P := TGradientPalette.Create;
  try
    P.SetDefault;
    FCancelAfter := 17;  // les morceaux 0 à 2 sont fermés, le 3 est perdu
    R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutFile, False, Collect, 8, 5);
    try
      FCancelTarget := R;
      R.WaitFor;
      CheckFalse(R.IsSucceeded, 'annulé');
    finally
      FCancelTarget := nil;
      R.Free;
    end;
    FCancelAfter := 0;
    CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0002.mp4'), 'trois morceaux gardés');
    CheckFalse(FileExists(OutFile + kPartsSuffix + '\morceau0003.mp4'), 'morceau en cours perdu');
    CheckTrue(SysUtils.DeleteFile(OutFile + kPartsSuffix + '\morceau0001.mp4'), 'morceau 1 retiré');
    CheckTrue(ReadInterruptedRender(OutFile, Read, L, Done), 'morceaux relus');
    CheckEquals(10, Done, 'morceaux 0 et 2, où qu''ils soient');
    Before := FFrames.Count;
    AppendMachineLog(OutFile, RangeEntry(21, 30, 0, 4, 'AUTRE'));
    R := RunRange(Sc, Ffmpeg, OutFile, 0, -1);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(1, Length(R.MachineTimes), 'journaux des machines lus avant l''effacement des morceaux');
      CheckEquals('AUTRE', R.MachineTimes[0].Name);
      CheckEquals(11, FFrames.Count - Before, 'morceaux 1, 3 et 4');
      CheckEquals(5, R.FirstFrame, 'première image calculée');
      CheckEquals(21, R.FramesDone);
      CheckEquals(21, R.FramesInRange);
      CheckTrue(R.IsWholeVideo);
    finally
      R.Free;
    end;
    CheckTrue(FileExists(OutFile), 'vidéo assemblée');
  finally
    P.Free;
    L.Free;
    Read.Free;
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// Morceaux 1 et 2 seulement : 10 images calculées, pas d'assemblage
procedure TTestVideoRender.TestRangeRendersOnlyItsSegments;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
  Before: Integer;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : plage non vérifiée');
    Exit;
  end;
  OutFile := TestTempFolder + 'plage.mp4';
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  try
    Before := FFrames.Count;
    R := RunRange(Sc, Ffmpeg, OutFile, 1, 2);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(10, FFrames.Count - Before, 'morceaux 1 et 2');
      CheckEquals(10, R.FramesInRange);
      CheckEquals(10, R.FramesDone);
      CheckEquals(5, R.FirstFrame, 'première image du morceau 1');
      CheckFalse(R.IsWholeVideo);
    finally
      R.Free;
    end;
    CheckFalse(FileExists(OutFile + kPartsSuffix + '\morceau0000.mp4'), 'morceau 0 hors plage');
    CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0001.mp4'), 'morceau 1');
    CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0002.mp4'), 'morceau 2');
    CheckFalse(FileExists(OutFile + kPartsSuffix + '\morceau0003.mp4'), 'morceau 3 hors plage');
    CheckFalse(FileExists(OutFile), 'pas d''assemblage');
  finally
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// Une plage déjà faite ne calcule rien ; des bornes hors de la vidéo sont ramenées à ses morceaux
procedure TTestVideoRender.TestRangeAlreadyDone;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
  Before: Integer;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : plage faite non vérifiée');
    Exit;
  end;
  OutFile := TestTempFolder + 'plage-faite.mp4';
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  try
    R := RunRange(Sc, Ffmpeg, OutFile, 1, 2);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
    finally
      R.Free;
    end;
    Before := FFrames.Count;
    R := RunRange(Sc, Ffmpeg, OutFile, 1, 2);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(0, FFrames.Count - Before, 'rien à calculer');
      CheckEquals(10, R.FramesDone, 'morceaux présents');
      CheckEquals(0, R.SecondsLeft, 0, 'plus rien à attendre');
    finally
      R.Free;
    end;
    Before := FFrames.Count;
    R := RunRange(Sc, Ffmpeg, OutFile, -3, 2);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(5, FFrames.Count - Before, 'ramenée aux morceaux 0 à 2 : seul le 0 manque');
      CheckEquals(15, R.FramesInRange);
      CheckEquals(0, R.FirstFrame);
    finally
      R.Free;
    end;
    Before := FFrames.Count;
    R := RunRange(Sc, Ffmpeg, OutFile, 3, 99);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(6, FFrames.Count - Before, 'ramenée aux morceaux 3 et 4');
      CheckEquals(6, R.FramesInRange);
      CheckFalse(R.IsWholeVideo);
    finally
      R.Free;
    end;
    CheckFalse(FileExists(OutFile), 'pas d''assemblage hors d''un rendu complet');
  finally
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// Pause de départ sur les images 0 à 7 : le morceau 1 commence dans la pause, sa première image est calculée
procedure TTestVideoRender.TestSegmentStartingInPauseIsRendered;
var
  Sc: TVideoScenario;
  S: TVideoStep;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
  Before: Integer;
  IsPause: Boolean;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : morceau en pause non vérifié');
    Exit;
  end;
  OutFile := TestTempFolder + 'plage-pause.mp4';
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  try
    S := Sc[0];
    S.PauseSeconds := 8 / kVideoFps;
    Sc[0] := S;
    Sc.PoseAtFrame(4, IsPause);
    CheckTrue(IsPause, 'image 4 : pause');
    Sc.PoseAtFrame(7, IsPause);
    CheckTrue(IsPause, 'image 7 : pause');
    Sc.PoseAtFrame(8, IsPause);
    CheckFalse(IsPause, 'image 8 : départ');
    Before := FFrames.Count;
    R := RunRange(Sc, Ffmpeg, OutFile, 1, 1);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(5, FFrames.Count - Before, 'images 5 à 9');
    finally
      R.Free;
    end;
    CheckTrue(Copy(FrameBytes(Before), 1, 4) = #137'PNG', 'image 5 : calculée');
    CheckTrue(FrameBytes(Before + 1) = FrameBytes(Before), 'image 6 : la pause reprend l''image 5');
    CheckTrue(FileExists(OutFile + kPartsSuffix + '\morceau0001.mp4'), 'morceau 1');
  finally
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// Pause sur les images 15 à 20 : avec le morceau 2 présent, la plage 1..3 calcule les morceaux 1 et 3. L'image 15,
// en tête du morceau 3, est calculée : elle ne reprend pas l'image 9, la dernière du morceau 1
procedure TTestVideoRender.TestPauseAfterGapIsRendered;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
  Before: Integer;
  IsPause: Boolean;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : pause après un morceau présent non vérifiée');
    Exit;
  end;
  OutFile := TestTempFolder + 'plage-trou-pause.mp4';
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  try
    Sc.PoseAtFrame(14, IsPause);
    CheckFalse(IsPause, 'image 14 : fin du trajet');
    Sc.PoseAtFrame(15, IsPause);
    CheckTrue(IsPause, 'image 15 : pause');
    R := RunRange(Sc, Ffmpeg, OutFile, 2, 2);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
    finally
      R.Free;
    end;
    Before := FFrames.Count;
    R := RunRange(Sc, Ffmpeg, OutFile, 1, 3);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(10, FFrames.Count - Before, 'morceaux 1 et 3');
    finally
      R.Free;
    end;
    CheckTrue(Copy(FrameBytes(Before + 5), 1, 4) = #137'PNG', 'image 15 : calculée');
    CheckFalse(FrameBytes(Before + 5) = FrameBytes(Before + 4), 'image 15 : pas l''image 9 du morceau 1');
    CheckTrue(FrameBytes(Before + 6) = FrameBytes(Before + 5), 'image 16 : la pause reprend l''image 15');
  finally
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
    RemovePartsFolder(OutFile);
  end;
end;

// Deux plages qui couvrent la vidéo, puis un rendu complet : rien à calculer, la vidéo est assemblée
procedure TTestVideoRender.TestJoinAfterRanges;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  Ffmpeg, OutFile: string;
  Before: Integer;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : assemblage des plages non vérifié');
    Exit;
  end;
  OutFile := TestTempFolder + 'plages.mp4';
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  try
    R := RunRange(Sc, Ffmpeg, OutFile, 0, 1);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
    finally
      R.Free;
    end;
    R := RunRange(Sc, Ffmpeg, OutFile, 2, 4);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
    finally
      R.Free;
    end;
    CheckFalse(FileExists(OutFile), 'pas d''assemblage après une plage');
    Before := FFrames.Count;
    R := RunRange(Sc, Ffmpeg, OutFile, 0, -1);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      CheckEquals(0, FFrames.Count - Before, 'tous les morceaux sont là');
      CheckEquals(21, R.FramesDone);
    finally
      R.Free;
    end;
    CheckTrue(FileExists(OutFile), 'vidéo assemblée');
    CheckFalse(DirectoryExists(OutFile + kPartsSuffix), 'morceaux supprimés après l''assemblage');
  finally
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// Des morceaux sans tampon peuvent venir de n'importe quel rendu : refusés, et jamais effacés
procedure TTestVideoRender.TestPartsWithoutStampAreRefused;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  S: TStringList;
  OutFile, Folder: string;
  Before: Integer;
begin
  OutFile := TestTempFolder + 'sans-tampon.mp4';
  Folder := OutFile + kPartsSuffix + PathDelim;
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  ForceDirectories(Folder);
  Sc := SmallScenario;
  S := TStringList.Create;
  try
    S.Text := 'pas une vidéo';
    S.SaveToFile(Folder + 'morceau0003.mp4');
    Before := FFrames.Count;
    R := RunRange(Sc, FindTestFfmpeg, OutFile, 0, -1);
    try
      CheckFalse(R.IsSucceeded, 'refusé');
      CheckTrue(Pos('autre rendu', R.ErrorMessage) > 0, R.ErrorMessage);
      CheckTrue(Pos('tampon', R.ErrorMessage) > 0, R.ErrorMessage);
      CheckEquals(0, FFrames.Count - Before, 'rien calculé');
    finally
      R.Free;
    end;
    CheckTrue(FileExists(Folder + 'morceau0003.mp4'), 'morceau jamais effacé');
    CheckFalse(FileExists(Folder + 'scenario.txt'), 'pas de tampon inventé');
  finally
    S.Free;
    Sc.Free;
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoRender.TestFingerprintIsStable;
var
  A, B: string;
begin
  A := StampFingerprint('Largeur=640'#13#10'Hauteur=360');
  CheckEquals(26, Length(A), 'FRACTALES- et 16 chiffres');
  CheckEquals('FRACTALES-', Copy(A, 1, 10));
  CheckEquals(A, StampFingerprint('Largeur=640'#13#10'Hauteur=360'), 'même tampon');
  B := StampFingerprint('Largeur=640'#13#10'Hauteur=361');
  CheckTrue(A <> B, 'tampons différents');
  CheckEquals('FRACTALES-AF63DC4C8601EC8C', StampFingerprint('a'), 'FNV-1a 64 bits de "a"');
end;

{------------------------------------------------------------------------------}

// Le marqueur doit survivre dans le .mp4 : vérifié sur un vrai morceau
procedure TTestVideoRender.TestPartCarriesFingerprint;
var
  Sc: TVideoScenario;
  P: TGradientPalette;
  R: TVideoRenderer;
  Ffmpeg, OutFile, Stamp: string;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : empreinte non vérifiée');
    Exit;
  end;
  OutFile := TestTempFolder + 'empreinte.mp4';
  SysUtils.DeleteFile(OutFile);
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  P := TGradientPalette.Create;
  try
    P.SetDefault;
    R := RunRange(Sc, Ffmpeg, OutFile, 0, 0);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
      Stamp := RenderStamp(Sc, P, DefaultColorMapping, R.FrameWidth, R.FrameHeight, 5, False, False, ekDelphi);
    finally
      R.Free;
    end;
    CheckTrue(PartHasFingerprint(OutFile + kPartsSuffix + '\morceau0000.mp4', StampFingerprint(Stamp)),
      'empreinte du tampon');
    CheckFalse(PartHasFingerprint(OutFile + kPartsSuffix + '\morceau0000.mp4', StampFingerprint(Stamp + 'x')),
      'autre empreinte');
    CheckFalse(PartHasFingerprint(OutFile + kPartsSuffix + '\absent.mp4', StampFingerprint(Stamp)), 'fichier absent');
  finally
    P.Free;
    Sc.Free;
    SysUtils.DeleteFile(OutFile);
    RemovePartsFolder(OutFile);
  end;
end;

{------------------------------------------------------------------------------}

// Les morceaux 2 à 4 d'un autre rendu (autre palette, même taille), glissés dans le dossier du rendu A sous son
// tampon : l'assemblage les refuse, sans vidéo ni suppression
procedure TTestVideoRender.TestJoinRefusesForeignPart;
var
  Sc: TVideoScenario;
  P: TGradientPalette;
  R: TVideoRenderer;
  Ffmpeg, OutA, OutB, FolderA, FolderB: string;
  I: Integer;
begin
  Ffmpeg := FindTestFfmpeg;
  if Ffmpeg = '' then
  begin
    Status('FFmpeg absent : morceau étranger non vérifié');
    Exit;
  end;
  OutA := TestTempFolder + 'rendu-a.mp4';
  OutB := TestTempFolder + 'rendu-b.mp4';
  FolderA := OutA + kPartsSuffix + '\';
  FolderB := OutB + kPartsSuffix + '\';
  SysUtils.DeleteFile(OutA);
  SysUtils.DeleteFile(OutB);
  RemovePartsFolder(OutA);
  RemovePartsFolder(OutB);
  Sc := SmallScenario;
  P := TGradientPalette.Create;
  try
    R := RunRange(Sc, Ffmpeg, OutA, 0, 1);
    try
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
    finally
      R.Free;
    end;
    P.SetDefault;
    P.SetStopColor(0, $0000FF);
    R := TVideoRenderer.Create(Sc, P, DefaultColorMapping, ekDelphi, Ffmpeg, OutB, False, Collect, 8, 5, False, False,
      2, 4);
    try
      R.WaitFor;
      CheckTrue(R.IsSucceeded, R.ErrorMessage);
    finally
      R.Free;
    end;
    for I := 2 to 4 do
      CheckTrue(CopyFile(PChar(FolderB + Format('morceau%.4d.mp4', [I])),
        PChar(FolderA + Format('morceau%.4d.mp4', [I])), False), 'copie du morceau ' + IntToStr(I));
    R := RunRange(Sc, Ffmpeg, OutA, 0, -1);
    try
      CheckFalse(R.IsSucceeded, 'assemblage refusé');
      CheckTrue(Pos('morceau0002', R.ErrorMessage) > 0, R.ErrorMessage);
    finally
      R.Free;
    end;
    CheckFalse(FileExists(OutA), 'pas de vidéo');
    for I := 0 to 4 do
      CheckTrue(FileExists(FolderA + Format('morceau%.4d.mp4', [I])), 'morceau conservé ' + IntToStr(I));
  finally
    P.Free;
    Sc.Free;
    SysUtils.DeleteFile(OutA);
    SysUtils.DeleteFile(OutB);
    RemovePartsFolder(OutA);
    RemovePartsFolder(OutB);
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.SetUp;
begin
  FFrames := TList.Create;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TearDown;
begin
  FFrames.Free;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.Collect(Png: TStream);
begin
  FFrames.Add(nil);
end;

{------------------------------------------------------------------------------}

// Une image coûte 1 : Cost[I] = I
function TTestVideoSplit.UniformCost(Frames: Integer): TDoubles;
var
  I: Integer;
begin
  SetLength(Result, Frames + 1);
  for I := 0 to Frames do
    Result[I] := I;
end;

{------------------------------------------------------------------------------}

// Mandelbrot, deux étapes : trajet 0,5 s (15 images) puis pause 0,2 s (6 images), carré
function TTestVideoSplit.SmallScenario: TVideoScenario;
var
  L: TFractalLocation;
  S: TVideoStep;
begin
  Result := TVideoScenario.Create;
  L := TFractalLocation.Create;
  try
    L.LoadFromText('[Fractal]'#13#10'Formula=Mandelbrot'#13#10'CenterX=-0.75'#13#10'CenterY=0.1'#13#10 +
      'Width=2.5'#13#10);
    Result.AddLocation('ensemble', L);
    L.LoadFromText('[Fractal]'#13#10'Formula=Mandelbrot'#13#10'CenterX=-0.745'#13#10'CenterY=0.113'#13#10 +
      'Width=0.05'#13#10);
    Result.AddLocation('vallée', L);
  finally
    L.Free;
  end;
  S := Result[1];
  S.TravelSeconds := 0.5;
  S.PauseSeconds := 0.2;
  Result[1] := S;
  Result.Format := vf1x1;
end;

{------------------------------------------------------------------------------}

// Profil seul au huitième, morceaux de 5 images, sans FFmpeg ; attend la fin
function TTestVideoSplit.StartProfile(Scenario: TVideoScenario; const OutFile: string; FirstSegment,
  LastSegment: Integer): TVideoRenderer;
var
  P: TGradientPalette;
begin
  P := TGradientPalette.Create;
  try
    P.SetDefault;
    Result := TVideoRenderer.Create(Scenario, P, DefaultColorMapping, ekDelphi, '', OutFile, False, Collect, 8, 5,
      False, False, FirstSegment, LastSegment, True);
  finally
    P.Free;
  end;
  Result.WaitFor;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestProposeSplitEqualSpeeds;
var
  M: TSplitMachines;
begin
  M := ProposeSplit(UniformCost(100), 10, [1, 1]);
  CheckEquals(2, Length(M));
  CheckEquals(0, M[0].FirstSegment);
  CheckEquals(4, M[0].LastSegment);
  CheckEquals(5, M[1].FirstSegment);
  CheckEquals(9, M[1].LastSegment);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestProposeSplitFollowsCost;
var
  Cost: TDoubles;
  M: TSplitMachines;
  I: Integer;
begin
  SetLength(Cost, 101);  // les 2 derniers morceaux (20 images) coûtent 8 fois plus
  Cost[0] := 0;
  for I := 1 to 100 do
    Cost[I] := Cost[I - 1] + IfThen(I > 80, 8, 1);
  M := ProposeSplit(Cost, 10, [1, 1]);
  Check(M[0].LastSegment - M[0].FirstSegment > M[1].LastSegment - M[1].FirstSegment,
    'la première machine a plus de morceaux');
  CheckEquals(M[0].LastSegment + 1, M[1].FirstSegment, 'sans trou ni chevauchement');
  CheckEquals(9, M[1].LastSegment);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestProposeSplitSpeeds;
var
  M: TSplitMachines;
begin
  M := ProposeSplit(UniformCost(80), 10, [1, 3]);
  CheckEquals(0, M[0].FirstSegment);
  CheckEquals(1, M[0].LastSegment);
  CheckEquals(2, M[1].FirstSegment);
  CheckEquals(7, M[1].LastSegment);
end;

{------------------------------------------------------------------------------}

// Un aperçu n'est jamais réparti : ses morceaux s'effacent sans demander ; ceux d'un rendu complet, après confirmation
procedure TTestVideoSplit.TestShouldConfirmReplaceParts;
begin
  CheckFalse(ShouldConfirmReplaceParts(True), 'aperçu');
  CheckTrue(ShouldConfirmReplaceParts(False), 'rendu complet');
end;

{------------------------------------------------------------------------------}

// Une plage interrompue ne se reprend pas en relançant la vidéo : le texte renvoie à « Reprendre des morceaux… »
procedure TTestVideoSplit.TestCancelledCaption;
begin
  CheckTrue(Pos('relancer la même vidéo', CancelledCaption(False)) > 0, 'vidéo entière');
  CheckEquals(0, Pos('relancer', CancelledCaption(True)), 'plage');
  CheckTrue(Pos('Reprendre des morceaux', CancelledCaption(True)) > 0, 'plage');
end;

{------------------------------------------------------------------------------}

// La machine de repartition.txt qui porte le nom Windows de l'ordinateur, sans tenir compte de la casse ni des espaces
procedure TTestVideoSplit.TestMachineIndexByName;
var
  Machines: TSplitMachines;
begin
  SetLength(Machines, 3);
  Machines[0].Name := 'Machine 1';
  Machines[1].Name := 'BUREAU-PC';
  Machines[2].Name := ' Salon ';
  CheckEquals(1, MachineIndexByName(Machines, 'bureau-pc'), 'casse');
  CheckEquals(2, MachineIndexByName(Machines, 'SALON'), 'espaces');
  CheckEquals(-1, MachineIndexByName(Machines, 'PORTABLE'), 'absente');
  CheckEquals(-1, MachineIndexByName(Machines, ''), 'nom vide');
  SetLength(Machines, 0);
  CheckEquals(-1, MachineIndexByName(Machines, 'BUREAU-PC'), 'aucune machine');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestProposeSplitMoreMachinesThanSegments;
var
  IsRaised: Boolean;
begin
  IsRaised := False;
  try
    ProposeSplit(UniformCost(20), 10, [1, 1, 1]);
  except
    on EArgumentException do
      IsRaised := True;
  end;
  Check(IsRaised, 'EArgumentException attendue');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestMoveSplitBoundary;
var
  M: TSplitMachines;
begin
  M := ProposeSplit(UniformCost(100), 10, [1, 1]);  // 0..4 et 5..9
  MoveSplitBoundary(M, 1, 7);
  CheckEquals(6, M[0].LastSegment, 'fin de la précédente');
  CheckEquals(7, M[1].FirstSegment, 'début déplacé');
  CheckEquals(9, M[1].LastSegment);
  MoveSplitBoundary(M, 1, 10);  // viderait la seconde
  CheckEquals(7, M[1].FirstSegment, 'inchangé : seconde vide');
  CheckEquals(6, M[0].LastSegment);
  MoveSplitBoundary(M, 1, 0);  // viderait la première
  CheckEquals(7, M[1].FirstSegment, 'inchangé : première vide');
  CheckEquals(6, M[0].LastSegment);
  MoveSplitBoundary(M, 0, 3);  // la première machine n'a pas de borne de début à déplacer
  CheckEquals(0, M[0].FirstSegment);
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestSplitSeconds;
var
  Cost: TDoubles;
begin
  Cost := UniformCost(100);  // une image coûte 1 s
  CheckEquals(10 * 64.0, SplitSeconds(Cost, 10, 2, 2, 1, 1), 1e-9, 'un morceau, lissage 1');
  CheckEquals(20 * 64.0 * 4 / 2, SplitSeconds(Cost, 10, 0, 1, 2, 2), 1e-9, 'deux morceaux, lissage 2, vitesse 2');
  CheckEquals(10 * 64.0, SplitSeconds(Cost, 10, 9, 9, 1, 1), 1e-9, 'dernier morceau');
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestSplitFileRoundTrip;
var
  M, R: TSplitMachines;
  FileName: string;
  I: Integer;
begin
  SetLength(M, 3);
  M[0].Name := 'Portable de Zoé';
  M[0].Speed := 0.5;
  M[0].FirstSegment := 0;
  M[0].LastSegment := 1;
  M[1].Name := 'Bureau Étienne';
  M[1].Speed := 2.25;
  M[1].FirstSegment := 2;
  M[1].LastSegment := 5;
  M[2].Name := 'Machine à côté';
  M[2].Speed := 1;
  M[2].FirstSegment := 6;
  M[2].LastSegment := 9;
  M[0].EstimatedSeconds := 3600.4;
  M[1].EstimatedSeconds := 0;
  M[2].EstimatedSeconds := 125;
  FileName := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP')) + 'TestSplit_' + kSplitFileName;
  SaveSplitFile(FileName, M, 10, 95, 'D:\Scénarios\Plongée.fscn');  // le dernier morceau n'a que 5 images
  try
    R := LoadSplitFile(FileName, 10);
    CheckEquals('D:\Scénarios\Plongée.fscn', SplitFileScenario(FileName), 'le scénario d''où vient la répartition');
    SaveSplitFile(FileName, M, 10, 95, '');
    CheckEquals('', SplitFileScenario(FileName), 'scénario non enregistré');
    CheckEquals(3, Length(LoadSplitFile(FileName, 10)), 'sans ligne de scénario');
  finally
    SysUtils.DeleteFile(FileName);
  end;
  CheckEquals('', SplitFileScenario(FileName), 'pas de fichier');
  CheckEquals(3, Length(R));
  CheckEquals(3600, R[0].EstimatedSeconds, 1e-9, 'temps estimé, à la seconde');
  CheckEquals(0, R[1].EstimatedSeconds, 1e-9, 'pas d''estimation');
  CheckEquals(125, R[2].EstimatedSeconds, 1e-9);
  for I := 0 to 2 do
  begin
    CheckEquals(M[I].Name, R[I].Name, 'nom ' + IntToStr(I));
    CheckEquals(M[I].Speed, R[I].Speed, 1e-12, 'vitesse ' + IntToStr(I));
    CheckEquals(M[I].FirstSegment, R[I].FirstSegment, 'début ' + IntToStr(I));
    CheckEquals(M[I].LastSegment, R[I].LastSegment, 'fin ' + IntToStr(I));
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestProfileOnly;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  Cost: TDoubleDynArray;
  I: Integer;
begin
  Sc := SmallScenario;
  try
    R := StartProfile(Sc, '', 1, 1);  // la plage demandée est ignorée : tout le profil
    try
      Check(R.IsSucceeded, 'réussi : ' + R.ErrorMessage);
      Cost := R.Cost;
      CheckEquals(Integer(Sc.TotalFrames) + 1, Length(Cost), 'une valeur par image, plus le zéro');
      CheckEquals(0, Cost[0], 1e-12);
      for I := 1 to High(Cost) do
        Check(Cost[I] >= Cost[I - 1], 'cumulé croissant à ' + IntToStr(I));
      Check(Cost[High(Cost)] > 0, 'coût total positif');
      CheckEquals(0, FFrames.Count, 'aucune image envoyée au récepteur');
      CheckEquals(0, R.RenderCount, 'rien de rendu');
    finally
      R.Free;
    end;
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

procedure TTestVideoSplit.TestProfileOnlyTouchesNoParts;
var
  Sc: TVideoScenario;
  R: TVideoRenderer;
  OutFile: string;
begin
  OutFile := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP')) + 'TestProfileOnly.mp4';
  RemovePartsFolder(OutFile);
  Sc := SmallScenario;
  try
    R := StartProfile(Sc, OutFile, 0, -1);
    try
      Check(R.IsSucceeded, 'réussi : ' + R.ErrorMessage);
      Check(not DirectoryExists(OutFile + kPartsSuffix), 'aucun dossier de morceaux créé');
      Check(not FileExists(OutFile), 'aucune vidéo');
    finally
      R.Free;
    end;
  finally
    Sc.Free;
  end;
end;

{------------------------------------------------------------------------------}

{------------------------------------------------------------------------------}

initialization
  RegisterTest(TTestVideoPath.Suite);
  RegisterTest(TTestVideoScenario.Suite);
  RegisterTest(TTestVideoEncoder.Suite);
  RegisterTest(TTestVideoRender.Suite);
  RegisterTest(TTestVideoSplit.Suite);

end.
