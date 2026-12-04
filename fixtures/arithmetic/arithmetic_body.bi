' Project: fb-linter regression fixtures
' File: arithmetic_body.bi
' Purpose: Give arithmetic and For consumers actual included source origins.
' Responsibilities: Header coordinates and independent local suppressions.
' This file intentionally does NOT define a standalone program.

Function HeaderArithmetic(ByVal InputValue As Integer) As Integer
    Dim As Integer ResultValue = InputValue _
        Mod _
        (2 - 1)
    ResultValue = InputValue \ 2
    ResultValue = InputValue Mod 1 ' fblint: disable-line FBL-NUM-033 -- intentional fixture control
    For HeaderCounter As Integer = 1 To 2 Step (2 - 2)
        Exit For
    Next
    For HeaderOmission As Integer = 1 To 2
        Exit For
    Next
    Return ResultValue
End Function

' end of arithmetic_body.bi
