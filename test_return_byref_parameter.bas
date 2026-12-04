' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_return_byref_parameter.bas
'
' Purpose:
'
'     Exercise compiler-resolved ByRef parameter escapes from ByRef results.
'
' Responsibilities:
'
'     - mark direct returns of ByRef As Const parameters as hazardous
'     - keep ByVal results, mutable ByRef parameters, and stable storage quiet
'
' This file intentionally does NOT contain:
'
'     - runtime dereferences of a potentially dangling result
'     - project build configuration

#lang "fb"

Function ReturnConstParameter(ByRef inputValue As Const Integer) _
    ByRef As Const Integer
    Return inputValue ' EXPECT: FBL-RET-009
End Function

Function ReturnMutableParameter(ByRef inputValue As Integer) ByRef As Integer
    Return inputValue
End Function

Function CopyConstParameter(ByRef inputValue As Const Integer) As Integer
    Return inputValue
End Function

Function ReturnStableValue(ByRef inputValue As Const Integer) _
    ByRef As Const Integer
    Static As Integer stableValue
    stableValue = inputValue
    Return stableValue
End Function

' end of test_return_byref_parameter.bas
