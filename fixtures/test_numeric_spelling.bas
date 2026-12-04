' Project: fb-linter numeric presentation tests
' File: test_numeric_spelling.bas
' Purpose: Exercise literal spelling separately from folded values and macros.
' Responsibilities: Independent positive sites and accepted negative controls.
' This file intentionally does NOT run fixture statements or rewrite numbers.

Const NamedNumber = &HaBcD ' EXPECT-NUM-HEX@21
Print &HaBcD, &HABCD, &Habcd, &HaBcDl, &HaBcul ' EXPECT-NUM-HEX@7 EXPECT-NUM-HEX@31 EXPECT-NUM-HEX@40
Print 0012, 0000, 0012u, 0012.0, 0012E0, &O0012, &B0010 ' EXPECT-NUM-ZERO@7 EXPECT-NUM-ZERO@19
Print NamedNumber
Print _
    &HaBcD, _ ' EXPECT-NUM-HEX@5
    0012 ' EXPECT-NUM-ZERO@5
#If &HaBcD <> 0 ' EXPECT-NUM-HEX@5
Print 1
#EndIf
#Assert 0012 = 12 ' EXPECT-NUM-ZERO@9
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
Data &HaBcD, 0012 ' EXPECT-NUM-DATA-HEX@6 EXPECT-NUM-DATA-ZERO@14
Asm
    .byte 0012
End Asm
#Line 400 "virtual_numeric_input.bas"
Print &HaBcD, 0012 ' EXPECT-NUM-HEX@7 EXPECT-NUM-ZERO@15
Print 0012, 0008 ' EXPECT-NUM-ZERO@7 EXPECT-NUM-ZERO@13
Print 0000u, 0000l, &O0000, &H0000, &B0000
Print &HabcdUL, &HABCDul, &habcd, &HABCD

' end of test_numeric_spelling.bas
