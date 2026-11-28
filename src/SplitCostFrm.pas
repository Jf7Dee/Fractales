unit SplitCostFrm;

// « Répartir », première étape : le profil de coût de la vidéo, calculé en petit, avec sa progression et Annuler

interface

uses
  Windows, Messages, SysUtils, Classes, Math, Graphics, Controls, Forms, Dialogs, StdCtrls, ComCtrls, ExtCtrls,
  Fractal.VideoRender;

type
  TSplitCostForm = class(TForm)
    lblStatus: TLabel;
    pbCost: TProgressBar;
    btnCancel: TButton;
    tmrCost: TTimer;
    procedure tmrCostTimer(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
  private
    FRenderer: TVideoRenderer;
  public
    // Attend la fin du profil de Renderer, fenêtre ouverte ; faux si annulé ou en échec (ErrorText vide = annulé)
    function Run(Renderer: TVideoRenderer; out ErrorText: string): Boolean;
  end;

implementation

{$R *.dfm}

{------------------------------------------------------------------------------}

procedure TSplitCostForm.tmrCostTimer(Sender: TObject);
begin
  pbCost.Max := Max(1, FRenderer.ProbesTotal);
  pbCost.Position := FRenderer.ProbesDone;
  lblStatus.Caption := Format('Estimation de la durée : %d %%', [FRenderer.ProbesDone * 100 div Max(1,
    FRenderer.ProbesTotal)]);
  if FRenderer.IsDone then
    ModalResult := mrOk;
end;

{------------------------------------------------------------------------------}

procedure TSplitCostForm.btnCancelClick(Sender: TObject);
begin
  FRenderer.Cancel;  // le fil s'arrête, et le minuteur ferme la fenêtre
end;

{------------------------------------------------------------------------------}

function TSplitCostForm.Run(Renderer: TVideoRenderer; out ErrorText: string): Boolean;
begin
  if Renderer = nil then
    raise EArgumentException.Create('TSplitCostForm.Run : rendu nil');
  ErrorText := '';
  FRenderer := Renderer;
  tmrCost.Enabled := True;
  try
    ShowModal;
  finally
    tmrCost.Enabled := False;
  end;
  // fenêtre fermée par la croix avant la fin du fil : on l'arrête
  if not Renderer.IsDone then
    Renderer.Cancel;
  Renderer.WaitFor;
  Result := Renderer.IsSucceeded;
  if not Result then
    ErrorText := Renderer.ErrorMessage;
end;

{------------------------------------------------------------------------------}

end.
