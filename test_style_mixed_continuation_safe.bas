'
' Project: fb-linter style regression fixtures
' --------------------------------------------
'
' File: test_style_mixed_continuation_safe.bas
'
' Purpose:
'
'     Verify that visual alignment on an explicit continuation line does not
'     count as mixed statement indentation.
'
' Responsibilities:
'
'     - retain a deliberately mixed space-and-tab continuation prefix
'     - remain free of the FBL009 statement-indentation diagnostic
'
' This file intentionally does NOT contain:
'
'     - mixed indentation at a logical statement start
'     - runtime application behavior
'

#lang "fb"

Function StyleContinuationPair( _
  	ByVal LeftValue As Integer, _
  	ByVal RightValue As Integer) As Integer

    Return LeftValue + RightValue
End Function

Print StyleContinuationPair(1, 2)

' end of test_style_mixed_continuation_safe.bas
