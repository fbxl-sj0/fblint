' Project: fb-linter native numeric spelling audit
' File: numeric_spelling_qb_probe_104.bas
' Purpose: Observe original literal and expansion evidence before changing readers.
' Responsibilities: Direct tokens, preprocessing, local macros and raw modes.
' This file intentionally does NOT execute code or define expected linter sites.

Const NamedNumber = &HaBcD
Print &HaBcD, &HABCD, &Habcd, &HaBcDl, &HaBcul
Print 0012, 0000, 0012u, 0012.0, 0012E0, &O0012, &B0010
Print NamedNumber
Print _
    &HaBcD, _
    0012
#If &HaBcD <> 0
Print 1
#EndIf
#Assert 0012 = 12
#Define MixedHex &HaBcD
#Define PaddedInteger 0012
#Define WrapNumber(x) (x)
#Define PasteNumber(x,y) x##y
Print MixedHex, PaddedInteger
Print WrapNumber(&HaBcD), WrapNumber(0012)
Print PasteNumber(&HaB,cD), PasteNumber(00,12)
#Macro EmitNumbers()
    Print &HaBcD, 0012
#EndMacro
EmitNumbers()
Print "&HaBcD 0012"
/' &HaBcD 0012 '/
#If 0
Print &HaBcD, 0012
#EndIf
Data &HaBcD, 0012
__Asm
    .byte 0012
End __Asm
#Line 400 "virtual_numeric_input.bas"
Print &HaBcD, 0012

' end of numeric_spelling_qb_probe_104.bas
