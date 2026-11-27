object ResumePartsForm: TResumePartsForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Reprendre des morceaux : plage '#224' calculer'
  ClientHeight = 250
  ClientWidth = 480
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
  object rbMachine: TRadioButton
    Left = 12
    Top = 14
    Width = 100
    Height = 20
    Caption = 'Machine'
    TabOrder = 0
    OnClick = ModeChange
  end
  object cbMachine: TComboBox
    Left = 120
    Top = 12
    Width = 348
    Height = 23
    Style = csDropDownList
    ItemHeight = 15
    TabOrder = 1
  end
  object rbRange: TRadioButton
    Left = 12
    Top = 56
    Width = 100
    Height = 20
    Caption = 'Plage'
    TabOrder = 2
    OnClick = ModeChange
  end
  object lblFirst: TLabel
    Left = 120
    Top = 59
    Width = 90
    Height = 18
    AutoSize = False
    Caption = 'premi'#232're image'
  end
  object edFirst: TEdit
    Left = 210
    Top = 56
    Width = 70
    Height = 23
    TabOrder = 3
    Text = '0'
  end
  object lblLast: TLabel
    Left = 290
    Top = 59
    Width = 90
    Height = 18
    AutoSize = False
    Caption = 'derni'#232're image'
  end
  object edLast: TEdit
    Left = 380
    Top = 56
    Width = 70
    Height = 23
    TabOrder = 4
  end
  object lblRangeNote: TLabel
    Left = 120
    Top = 84
    Width = 348
    Height = 18
    AutoSize = False
    Caption = 'Derni'#232're vide : jusqu'''#224' la fin. Arrondi aux morceaux de 50 images.'
  end
  object rbWhole: TRadioButton
    Left = 12
    Top = 118
    Width = 456
    Height = 20
    Caption = 'Toute la vid'#233'o : calculer ce qui manque, puis assembler'
    TabOrder = 5
    OnClick = ModeChange
  end
  object lblNote: TLabel
    Left = 12
    Top = 150
    Width = 456
    Height = 36
    AutoSize = False
    Caption = 'Les morceaux d'#233'j'#224' pr'#233'sents dans le dossier ne sont pas recalcul'#233's. La vid'#233'o n''est assembl'#233'e que si la plage couvre toute la vid'#233'o.'
    WordWrap = True
  end
  object lblThisMachine: TLabel
    Left = 12
    Top = 214
    Width = 280
    Height = 18
    AutoSize = False
    Caption = 'Cette machine : '
  end
  object btnOk: TButton
    Left = 303
    Top = 210
    Width = 80
    Height = 27
    Caption = 'OK'
    TabOrder = 6
    OnClick = btnOkClick
  end
  object btnCancel: TButton
    Left = 389
    Top = 210
    Width = 80
    Height = 27
    Cancel = True
    Caption = 'Annuler'
    ModalResult = 2
    TabOrder = 7
  end
end
