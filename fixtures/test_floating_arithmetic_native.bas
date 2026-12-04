' Project: fb-linter floating arithmetic tests
' File: test_floating_arithmetic_native.bas
' Purpose: Describe independent floating restriction propositions.
' Responsibilities: Native result types, declaration contexts and exact operators.
' This file intentionally does NOT run or manufacture semantic rows.
#Lang "fb"

Type RealAlias As Double
Type NumberBox
    Value As Double
    Declare Operator Cast() As Double
End Type
Operator NumberBox.Cast() As Double
    Return Value
End Operator
Type OverloadedBox
    Value As Double
End Type
Operator +(ByRef LeftBox As OverloadedBox, ByRef RightBox As OverloadedBox) As Double
    Return LeftBox.Value + RightBox.Value ' ARITH:+:1:1
End Operator
Operator -(ByRef Box As OverloadedBox) As Double
    Return -Box.Value ' ARITH:-:1:1
End Operator
Function RealArgument(ByVal Value As Double) As Double
    Return Value
End Function
Sub SeparateArguments(ByVal LeftValue As Double, ByVal RightValue As Double)
End Sub
Enum Choice
    FirstChoice = 1
End Enum

Const As Double ConstantSum = 1.25 + 2.5 ' ARITH:+:1:0
Dim Shared As Double SharedSum = 1.25 + 2.5 ' ARITH:+:1:0
Dim As Double ModuleSum = 1.25 + 2.5 ' ARITH:+:1:1
Dim Shared As Single SmallValue
Dim Shared As Double WideValue
Dim Shared As Long FirstInteger, SecondInteger
Dim Shared As NumberBox ImplicitValue
Dim Shared As OverloadedBox FirstBox, SecondBox
Dim Shared As Choice SelectedChoice
Dim Shared As RealAlias AliasValue
Dim Shared As Double Values(0 To 1)
Dim Shared As Double Ptr ValuePointer
#Define ADD_REAL(Value) ((Value) + 0.25)
#Define NEG_REAL(Value) (-(Value))
#Define CONST_REAL(Value) Const As Double Value = 1.25 + 2.5
CONST_REAL(MacroConstant) ' ARITH:CONST_REAL:1:0

Sub InspectArithmetic()
    Const As Double LocalConstant = 1.25 + 2.5 ' ARITH:+:1:0
    Static As Double StaticSum = 1.25 + 2.5 ' ARITH:+:1:0
    Dim As Double LocalSum = 1.25 + 2.5 ' ARITH:+:1:1
    Print SmallValue + WideValue ' ARITH:+:1:1
    Print SmallValue + SmallValue ' ARITH:+:1:1
    Print WideValue - SmallValue ' ARITH:-:1:1
    Print SmallValue * WideValue ' ARITH:*:1:1
    Print WideValue / SmallValue ' ARITH:/:1:1
    Print FirstInteger / SecondInteger ' ARITH:/:1:1
    Print FirstInteger + SecondInteger ' ARITH:+:1:0
    Print FirstInteger \ SecondInteger
    Print FirstInteger Mod SecondInteger
    Print 1.25 + 2.5 ' ARITH:+:1:1
    Print -WideValue ' ARITH:-:1:1
    Print -SmallValue ' ARITH:-:1:1
    Print -1.25 ' ARITH:-:1:0
    Print -(1.25 + 2.5) ' ARITH:-:1:0 ARITH:+:1:1
    Print +WideValue ' ARITH:+:1:0
    Print -(-WideValue) ' ARITH:-:1:1 ARITH:-:2:0
    Print WideValue ^ 2 ' ARITH:^:1:1
    Print SmallValue ^ WideValue ' ARITH:^:1:1
    Print FirstInteger ^ SecondInteger ' ARITH:^:1:1
    Print 1.25 ^ 2 ' ARITH:^:1:1
    SmallValue += WideValue ' ARITH:+=:1:1
    SmallValue -= WideValue ' ARITH:-=:1:1
    SmallValue *= WideValue ' ARITH:*=:1:1
    SmallValue /= WideValue ' ARITH:/=:1:1
    SmallValue ^= 2 ' ARITH:^=:1:1
    Dim As Double PromotedInteger = FirstInteger + SecondInteger ' ARITH:+:1:0
    Dim As Long NarrowedFloat = SmallValue + WideValue ' ARITH:+:1:1
    Print WideValue + 0.0 ' ARITH:+:1:1
    Print SizeOf(WideValue + 1.25) ' ARITH:+:1:0
    Dim As TypeOf(WideValue + 1.25) TypedValue ' ARITH:+:1:0
    Print TypedValue
    Print (SmallValue + WideValue) * (WideValue - 1.25) ' ARITH:+:1:0 ARITH:*:1:1 ARITH:-:1:0
    Print WideValue + RealArgument(SmallValue - 0.25) ' ARITH:+:1:1 ARITH:-:1:0
    Print RealArgument(SmallValue + WideValue) ' ARITH:+:1:1
    SeparateArguments(SmallValue + WideValue, WideValue - 0.25) ' ARITH:+:1:1 ARITH:-:1:1
    Print SmallValue + WideValue, WideValue - 0.25 ' ARITH:+:1:1 ARITH:-:1:1
    Print IIf(FirstInteger, SmallValue + WideValue, WideValue - 0.25) ' ARITH:+:1:1 ARITH:-:1:1
    Print SizeOf(RealArgument(SmallValue + WideValue)) ' ARITH:+:1:0
    Print AliasValue + WideValue ' ARITH:+:1:1
    Print ImplicitValue + WideValue ' ARITH:+:1:1
    Print SelectedChoice + WideValue ' ARITH:+:1:1
    Print FirstChoice + 1.25 ' ARITH:+:1:1
    Print FirstBox + SecondBox ' ARITH:+:1:0
    Print -FirstBox ' ARITH:-:1:0
    Print Values(0) + WideValue ' ARITH:+:1:1
    Print *ValuePointer + WideValue ' ARITH:+:1:1
    Print "a" + "b" ' ARITH:+:1:0
    Print ADD_REAL(WideValue) ' ARITH:ADD_REAL:1:1
    Print NEG_REAL(WideValue) ' ARITH:NEG_REAL:1:1
    Print WideValue + _
        SmallValue ' ARITH-MULTILINE:+:1:1
    Print WideValue + SmallValue ' fblint: disable-line FBL-NUM-022 ARITH-SUPPRESSED:+:1:1 EXPECT: FBL-NUM-022
#If 0
    Print WideValue + SmallValue
#EndIf
End Sub

' end of test_floating_arithmetic_native.bas
