' Project: fb-linter option-default controls
' File: option_base_controls.bas
' Purpose: Keep zero defaults and other accepted OPTION routes quiet.
' Responsibilities: Every non-BASE route and inactive non-zero text.
' This file intentionally does NOT claim that an explicit bound proves a policy.
#Lang "fblite"
Option ByVal
Option Dynamic
Option Static
Option Gosub
Option NoGosub
Option Explicit
Option Private
Option Escape
Option NoKeyword Sleep
Option Base 0
Option Base 0.5
#If 0
Option Base 1
#EndIf
Dim Values(0 To 4) As Long
If LBound(Values) <> 0 Then End 1
End 0
' end of option_base_controls.bas
