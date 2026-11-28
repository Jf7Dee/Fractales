object SplitCostForm: TSplitCostForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'R'#233'partir : estimation du co'#251't'
  ClientHeight = 110
  ClientWidth = 420
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = False
  Position = poMainFormCenter
  PixelsPerInch = 96
  TextHeight = 15
  object lblStatus: TLabel
    Left = 12
    Top = 12
    Width = 396
    Height = 18
    AutoSize = False
    Caption = 'Estimation de la dur'#233'e : 0 %'
  end
  object pbCost: TProgressBar
    Left = 12
    Top = 36
    Width = 396
    Height = 18
    TabOrder = 0
  end
  object btnCancel: TButton
    Left = 323
    Top = 70
    Width = 85
    Height = 27
    Cancel = True
    Caption = 'Annuler'
    TabOrder = 1
    OnClick = btnCancelClick
  end
  object tmrCost: TTimer
    Enabled = False
    Interval = 200
    OnTimer = tmrCostTimer
    Left = 16
    Top = 64
  end
end
