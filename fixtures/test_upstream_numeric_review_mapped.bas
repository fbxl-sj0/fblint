' Project: fb-linter upstream numeric review
' File: test_upstream_numeric_review_mapped.bas
' Purpose: Preserve physical diagnostic positions behind logical #line names.
' Responsibilities: Mapped literal and operator positions, including continuations.
' This file intentionally does NOT execute arithmetic.
#lang "fb"
#line 800 "logical-review.bas"
Sub ReviewMapped(ByVal Value As Long)
    Dim As Long Result
    Result = Value And 99 ' EXPECT: 029@99
    Result = Value Mod 3 ' EXPECT: 015@Mod
    Result = Value And _
        100 ' EXPECT: 029@100
    Result = Value _
        Mod 3 ' EXPECT: 015@Mod
End Sub
' end of test_upstream_numeric_review_mapped.bas
