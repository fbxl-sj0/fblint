' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_too_many_returns.bas
'
' Purpose:
'
'     Verify the compiler-backed explicit procedure-exit count.
'
' Responsibilities:
'
'     - count Return and procedure-level Exit statements
'     - ignore loop exits and text in comments or string literals
'     - keep procedures at or below a configurable limit quiet
'
' This file intentionally does NOT contain:
'
'     - runtime behavior beyond compiler-valid control flow
'     - compiler-less positive expectations

#lang "fb"

#define DESIGN005_RETURN Return 99

Function EightExplicitExits(ByVal selector As Integer) As Integer ' EXPECT: FBL-DESIGN-005; EXPECT-METRICS: 8 15
    If selector = 1 Then
        Return 1
    End If
    If selector = 2 Then
        Return 2
    End If
    If selector = 3 Then
        Return 3
    End If
    If selector = 4 Then
        Return 4
    End If
    If selector = 1 Then
        Return 5
    End If
    If selector = 2 Then
        Return 6
    End If
    If selector = 3 Then
        Return 7
    End If
    Return 0
End Function

Function SixExplicitExits(ByVal selector As Integer) As Integer ' EXPECT-METRICS: 6 11
    If selector = 1 Then
        Return 1
    End If
    If selector = 2 Then
        Return 2
    End If
    If selector = 3 Then
        Return 3
    End If
    If selector = 4 Then
        Return 4
    End If
    If selector = 1 Then
        Return 5
    End If
    Return 0
End Function

Function FourInlineExits(ByVal selector As Integer) As Integer ' EXPECT-METRICS: 4 6
    If selector = 1 Then Return 1 Else Return 2
    If selector = 2 Then Return 3 Else Return 4
End Function

Function MacroControlledExits(ByVal selector As Integer) As Integer ' EXPECT: FBL-DESIGN-005; EXPECT-METRICS: 7 12
    DESIGN005_RETURN
    If selector = 1 Then
        Return 1
    End If
    If selector = 2 Then
        Return 2
    End If
    If selector = 3 Then
        Return 3
    End If
    If selector = 4 Then
        Return 4
    End If
    If selector = 1 Then
        Return 5
    End If
    Return 6
End Function

Function ConditionalExits(ByVal selector As Integer) As Integer ' EXPECT: FBL-DESIGN-005; EXPECT-METRICS: 8 15
#if 0
    Print "inactive branch"
#endif
    If selector = 1 Then Return 1
    If selector = 2 Then Return 2
    If selector = 3 Then Return 3
    If selector = 4 Then Return 4
    If selector = 1 Then Return 5
    If selector = 2 Then Return 6
    If selector = 3 Then Return 7
    Return 0
End Function

Function OneExitAndLoopExit() As Integer ' EXPECT-METRICS: 1 5
    Print "Return: Exit Function"
    ' Return
    /' Exit Function '/
    REM Return Exit Function
    For loopIndex As Integer = 0 To 1
        If loopIndex = 1 Then Exit For
    Next
    Return 0
End Function

Print "fixture"

' end of test_too_many_returns.bas
