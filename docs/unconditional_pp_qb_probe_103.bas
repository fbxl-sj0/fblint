' Project: fb-linter native preprocessor audit
' File: unconditional_pp_qb_probe_103.bas
' Purpose: Observe accepted literal and configured preprocessing conditions.
' Responsibilities: Literal operators, original names, macros and skipped parents.
' This file intentionally does NOT execute code or define linter expectations.

Const FixedSetting = 1
#Define MacroSetting 1
#Define PassValue(x) (x)
#If 0
    #If 1
    #EndIf
#EndIf
#If 1
#EndIf
#If (2 + 3) * 4 = 20
#EndIf
#If Not 0 AndAlso (8 __Shr 2) = 2
#EndIf
#If __True
#EndIf
#If __False
#EndIf
#If "literal"
#EndIf
#If $"text" = $"text"
#EndIf
#If FixedSetting
#EndIf
#If MacroSetting
#EndIf
#If BuildSetting
#EndIf
#If Defined(MacroSetting)
#EndIf
#If Defined(__FB_LINUX__)
#EndIf
#If PassValue(1)
#EndIf
#If 1 OrElse MacroSetting
#EndIf
#If 0 AndAlso FixedSetting
#EndIf
#If 1 /' original block comment '/ + _ ' discarded MacroSetting
    0
#EndIf
#If /' opening comment '/ 1
#EndIf
#If 0
#ElseIf 1
#EndIf
#Line 400 "virtual_pp_input.bas"
#If (3 > 2)
#EndIf

' end of unconditional_pp_qb_probe_103.bas
