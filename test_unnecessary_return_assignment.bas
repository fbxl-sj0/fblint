' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unnecessary_return_assignment.bas
'
' Purpose:
'
'     Check compiler-backed detection of a local scalar assigned and then
'     returned without any intervening use.
'
' Responsibilities:
'
'     - exercise literal, arithmetic, call, and parameter right-hand sides
'     - cover same-typed compiler-resolved local scalar variables
'
' This file intentionally does NOT contain:
'
'     - automatic-fix expectations
'     - UDT, pointer, or string return cases

#lang "fb"

Function NextValue() As Integer
    Static As Integer callCount
    callCount += 1
    Return callCount
End Function

Function ReturnLiteral() As Integer
    Dim As Integer resultValue
    resultValue = 42
    Return resultValue
End Function

Function ReturnCalculated(ByVal inputValue As Double) As Double
    Dim As Double resultValue
    resultValue = inputValue * 2.0
    Return resultValue
End Function

Function ReturnCallResult() As Integer
    Dim As Integer resultValue
    resultValue = NextValue()
    Return resultValue
End Function

Function ReturnParameter(ByVal inputValue As Integer) As Integer
    Dim As Integer resultValue
    resultValue = inputValue
    Return resultValue
End Function

End

' end of test_unnecessary_return_assignment.bas
