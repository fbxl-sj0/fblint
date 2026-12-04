' Project: fb-linter regression fixtures
' File: nested_conditionals.bi
' Purpose: Separate true conditional operands from merely contained expressions.
' Responsibilities: Direct nesting, wrappers, declarations and safe controls.
' This file intentionally does NOT prescribe eager evaluation of either arm.
#Ifndef NESTED_CONDITIONALS_BI
#Define NESTED_CONDITIONALS_BI

Declare Function NestedDefault(ByVal Value As Integer = IIf(1, IIf(1, 2, 3), 4)) As Integer ' EXPECT-NESTED: 2
Const NestedConstant As Integer = IIf(1, IIf(0, 2, 3), 4) ' EXPECT-NESTED: 2

Function NestedDefault(ByVal Value As Integer) As Integer
    Return Value
End Function

Sub NestedOperands(ByVal FirstFlag As Boolean, ByVal SecondFlag As Boolean)
    Dim As Integer Result
    Result = IIf(IIf(FirstFlag, 1, 0), 2, 3) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, IIf(SecondFlag, 2, 3), 4) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, 2, IIf(SecondFlag, 3, 4)) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, (((IIf(SecondFlag, 2, 3)))), 4) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, CInt(IIf(SecondFlag, 2, 3)), 4) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, CInt<32>(IIf(SecondFlag, 2, 3)), 4) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, CSign(CUnsg(IIf(SecondFlag, 2, 3))), 4) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, Cast(Integer, (IIf(SecondFlag, 2, 3))), 4) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, IIf(SecondFlag, IIf(FirstFlag, 2, 3), 4), 5) ' EXPECT-NESTED: 2,3
    Result = IIf(FirstFlag, IIf(SecondFlag, 2, 3), 4): Result = IIf(SecondFlag, 5, IIf(FirstFlag, 6, 7)) ' EXPECT-NESTED: 2,4
    Result = IIf(1, IIf(0, 2, 3), 4) ' EXPECT-NESTED: 2
    Dim As String TextResult = IIf(FirstFlag, IIf(SecondFlag, "yes", "maybe"), "no") ' EXPECT-NESTED: 2
    TextResult = "café😀": Result = IIf(FirstFlag, IIf(SecondFlag, 2, 3), 4) ' EXPECT-NESTED: 2
    Result = IIf(FirstFlag, _
        IIf(SecondFlag, 2, 3), 4) ' EXPECT-NESTED: 1
    Result = IIf(FirstFlag, IIf(SecondFlag, 2, 3), 4) ' EXPECT-NESTED-SUPPRESSED: 2; fblint:disable-line FBL-STYLE-010

    ' Containment alone is not the upstream predicate. These arms are binary
    ' expressions, calls or unrelated siblings, not a conditional after casts.
    Result = IIf(FirstFlag, IIf(SecondFlag, 2, 3) + 1, 4)
    Result = IIf(FirstFlag, Abs(IIf(SecondFlag, -2, 3)), 4)
    Result = IIf(FirstFlag, 2, 3) + IIf(SecondFlag, 4, 5)
    Result = IIf(FirstFlag, 2, 3)
    TextResult = "IIf(FirstFlag, IIf(SecondFlag, 2, 3), 4)"
    ' IIf(FirstFlag, IIf(SecondFlag, 2, 3), 4)
#If 0
    Result = IIf(FirstFlag, IIf(SecondFlag, 2, 3), 4)
#EndIf
    Result += Len(TextResult)
End Sub

#EndIf
' end of nested_conditionals.bi
