object SplitForm: TSplitForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'R'#233'partir la vid'#233'o entre des machines'
  ClientHeight = 432
  ClientWidth = 560
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = False
  Position = poMainFormCenter
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 15
  object lblCount: TLabel
    Left = 12
    Top = 15
    Width = 150
    Height = 18
    AutoSize = False
    Caption = 'Nombre de machines'
  end
  object cbCount: TComboBox
    Left = 160
    Top = 12
    Width = 60
    Height = 23
    Style = csDropDownList
    ItemHeight = 15
    TabOrder = 0
    OnChange = cbCountChange
  end
  object lblName: TLabel
    Left = 12
    Top = 50
    Width = 150
    Height = 18
    AutoSize = False
    Caption = 'Nom'
  end
  object lblSpeed: TLabel
    Left = 172
    Top = 50
    Width = 60
    Height = 18
    AutoSize = False
    Caption = 'Vitesse'
  end
  object lblFirst: TLabel
    Left = 242
    Top = 50
    Width = 90
    Height = 18
    AutoSize = False
    Caption = 'Premi'#232're image'
  end
  object lblLast: TLabel
    Left = 342
    Top = 50
    Width = 90
    Height = 18
    AutoSize = False
    Caption = 'Derni'#232're image'
  end
  object lblTime: TLabel
    Left = 442
    Top = 50
    Width = 100
    Height = 18
    AutoSize = False
    Caption = 'Temps estim'#233
  end
  object lblSummary: TLabel
    Left = 12
    Top = 318
    Width = 536
    Height = 36
    AutoSize = False
    Caption = 'Vid'#233'o : images, morceaux et temps estim'#233' le plus long'
    WordWrap = True
  end
  object lblNote: TLabel
    Left = 12
    Top = 358
    Width = 536
    Height = 36
    AutoSize = False
    Caption = 'Les plages sont en morceaux entiers de 50 images. OK cr'#233'e le dossier des morceaux et son repartition.txt ; aucune image n''est calcul'#233'e ici.'
    WordWrap = True
  end
  object btnOk: TButton
    Left = 383
    Top = 398
    Width = 80
    Height = 27
    Caption = 'OK'
    TabOrder = 1
    OnClick = btnOkClick
  end
  object btnCancel: TButton
    Left = 469
    Top = 398
    Width = 80
    Height = 27
    Cancel = True
    Caption = 'Annuler'
    ModalResult = 2
    TabOrder = 2
  end
end
