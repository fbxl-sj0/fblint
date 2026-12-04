' Project: fb-linter regression tests
' File: test_construct_nesting_legacy.bas
' Purpose: Exercise compiler-selected nesting in a compatibility dialect.
' Responsibilities: QB-compatible procedure and control-block boundaries.
' This file intentionally does NOT use modern-only Scope or object syntax.
#Lang "qb"

Sub LegacyNesting(ByVal Value As Integer)
    Dim Counter As Integer
    If Value > 0 Then
        For Counter = 1 To Value
            If Counter = 1 Then Print Value ' EXPECT-NESTING-2: 3
        Next Counter
    End If
End Sub

Print "legacy nesting fixture compiled"
' end of test_construct_nesting_legacy.bas
