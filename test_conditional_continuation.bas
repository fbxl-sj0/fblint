'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_conditional_continuation.bas
'
' Purpose:
'
'     Verify that a Return continued from a single-line If is not treated as an
'     unconditional terminator.
'
' Responsibilities:
'
'     - split an If condition across physical lines
'     - continue its Then body onto a Return line
'     - retain a normal fallback Return
'
' This file intentionally does NOT contain:
'
'     - unreachable code
'     - an unconditional early Return
'

#Lang "fb"

Function IsInside(ByVal X As Double, ByVal Y As Double) As Boolean
    If X >= 0.0 AndAlso X <= 1.0 _
        AndAlso Y >= 0.0 AndAlso Y <= 1.0 Then _
        Return TRUE

    Return FALSE
End Function

' end of test_conditional_continuation.bas
