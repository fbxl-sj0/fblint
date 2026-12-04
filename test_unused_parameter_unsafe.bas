' Project: FBLint regression fixtures
' ----------------------------------
'
' File: test_unused_parameter_unsafe.bas
'
' Purpose:
'
'     Exercise opt-in reporting for unread parameters in private
'     module-level routines.
'
' Responsibilities:
'
'     - include unused parameters in Sub and Function definitions
'     - keep parameters that are read out of the findings
'
' This file intentionally does NOT contain:
'
'     - public API or callback declarations
'     - automatic fixes for procedure signatures

#lang "fb"

Private Sub CheckSubParameters(ByVal unusedSubArgument As Integer, _
    ByVal usedSubArgument As Integer)
    Print usedSubArgument
End Sub

Private Function CheckFunctionParameters( _
    ByVal usedFunctionArgument As Integer, _
    ByVal unusedFunctionArgument As Integer) As Integer
    Return usedFunctionArgument
End Function

' end of test_unused_parameter_unsafe.bas
