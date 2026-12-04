' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unnecessary_return_assignment_safe.bas
'
' Purpose:
'
'     Preserve assignments that are not a direct, same-typed local value
'     immediately returned from a compiler-confirmed function.
'
' Responsibilities:
'
'     - cover intervening uses, conversions, storage classes, and parameters
'     - keep ByRef signatures outside value-return simplifications
'     - retain comment and source-layout boundaries
'
' This file intentionally does NOT contain:
'
'     - automatic-fix expectations
'     - compiler-less findings

#lang "fb"

Function ReturnWithUse() As Integer
    Dim As Integer resultValue
    resultValue = 42
    Print resultValue
    Return resultValue
End Function

Function ReturnAfterBlankLine() As Integer
    Dim As Integer resultValue
    resultValue = 42

    Return resultValue
End Function

Function ReturnConvertedValue() As Integer
    Dim As Short resultValue
    resultValue = 42
    Return resultValue
End Function

Function ReturnStaticValue() As Integer
    Static As Integer resultValue
    resultValue = 42
    Return resultValue
End Function

Function ReturnWithByRefParameter(ByRef inputValue As Integer) As Integer
    Dim As Integer resultValue
    resultValue = inputValue
    Return resultValue
End Function

Function ReturnParameterValue(ByVal resultValue As Integer) As Integer
    resultValue = 42
    Return resultValue
End Function

Function ReturnWithComment() As Integer
    Dim As Integer resultValue
    resultValue = 42
    Return resultValue ' the raw source span is not comment-free
End Function

End

' end of test_unnecessary_return_assignment_safe.bas
