' Project: fb-linter floating arithmetic tests
' File: test_floating_arithmetic_portable.bas
' Purpose: Describe the restriction across accepted compiler dialects and targets.
' Responsibilities: Original arithmetic, constants, independent sites and controls.
' This file intentionally does NOT run or use target-specific runtime APIs.
#Lang "fb"

Const FoldedConstant = 1.25 + 2.5 ' ARITH:+:1:0
#If __FB_LANG__ <> "qb"
Dim Shared As Double SharedConstant = 1.25 + 2.5 ' ARITH:+:1:0
#Else
Dim Shared As Double SharedConstant
#EndIf
Dim As Double WideValue, OtherValue
Dim As Single SmallValue
Dim As Long FirstInteger, SecondInteger
Print WideValue + OtherValue ' ARITH:+:1:1
Print SmallValue + SmallValue ' ARITH:+:1:1
Print WideValue - OtherValue ' ARITH:-:1:1
Print WideValue * OtherValue ' ARITH:*:1:1
Print WideValue / OtherValue ' ARITH:/:1:1
Print FirstInteger / SecondInteger ' ARITH:/:1:1
Print FirstInteger + SecondInteger ' ARITH:+:1:0
Print FirstInteger \ SecondInteger
Print FirstInteger Mod SecondInteger
Print -WideValue ' ARITH:-:1:1
Print -1.25 ' ARITH:-:1:0
Print -(1.25 + 2.5) ' ARITH:-:1:0 ARITH:+:1:1
Print +WideValue ' ARITH:+:1:0
Print 1.25 + 2.5 ' ARITH:+:1:1
Print WideValue ^ 2 ' ARITH:^:1:1
Print WideValue ^ OtherValue ' ARITH:^:1:1
Print FirstInteger ^ SecondInteger ' ARITH:^:1:1
Print 1.25 ^ 2 ' ARITH:^:1:1
WideValue += OtherValue ' ARITH:+=:1:1
WideValue ^= 2 ' ARITH:^=:1:1
Dim As Double PromotedInteger
PromotedInteger = FirstInteger + SecondInteger ' ARITH:+:1:0
Dim As Long NarrowedFloat
NarrowedFloat = SmallValue + WideValue ' ARITH:+:1:1
Print (WideValue + OtherValue) * (OtherValue - 1.25) ' ARITH:+:1:0 ARITH:*:1:1 ARITH:-:1:0
Print WideValue + OtherValue, OtherValue - 0.25 ' ARITH:+:1:1 ARITH:-:1:1
#If __FB_LANG__ <> "qb"
Print SizeOf(WideValue + 1.25) ' ARITH:+:1:0
#EndIf
#Define ADD_REAL(Value) ((Value) + 0.25)
Print ADD_REAL(WideValue) ' ARITH:ADD_REAL:1:1
Print WideValue + _
    OtherValue ' ARITH-MULTILINE:+:1:1

' end of test_floating_arithmetic_portable.bas
