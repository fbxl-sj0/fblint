' Project: fb-linter regression tests
' File: test_file_eof_semantics.bas
' Purpose: Verify compiler-owned predicates that read when EOF is true.
' Responsibilities: Typed file units, Boolean polarity and actual read operations.
' This file intentionally does NOT execute file loops.
#Lang "fb"

Sub ReversedReads()
    Dim As Integer unit = FreeFile
    Dim As Integer value
    Dim As String lineText
    Open "input.dat" For Input As unit
    While Eof(unit)
        Get #unit, , value ' EXPECT: FBL-IO-016
    Wend
    Do While Eof(unit) <> 0
        Line Input #unit, lineText ' EXPECT: FBL-IO-016
    Loop
    Do Until Not Eof(unit)
        Input #unit, value ' EXPECT: FBL-IO-016
    Loop
    Do While Eof(unit) = -1
        Get #unit, , value ' EXPECT: FBL-IO-016
    Loop
    While Eof(unit) < 0
        Get #unit, , value ' EXPECT: FBL-IO-016
    Wend
    While CULng(Eof(unit)) > 0
        Get #unit, , value ' EXPECT: FBL-IO-016
    Wend
    While CBool(Eof(unit)) = True
        Get #unit, , value ' EXPECT: FBL-IO-016
    Wend
    While Not Not Eof(unit)
        Get #unit, , value ' EXPECT: FBL-IO-016
    Wend
    While Eof(unit) > 0
        Get #unit, , value
    Wend
    While CByte(Eof(unit)) = 255
        Get #unit, , value
    Wend
    While Not CULng(Eof(unit))
        Get #unit, , value
    Wend
    While Not Eof(unit)
        Get #unit, , value
    Wend
    Do Until Eof(unit)
        Get #unit, , value
    Loop
    While Eof(unit)
        Seek #unit, 1
        Get #unit, , value
    Wend
    While Eof(unit)
        Get #unit, 1, value
    Wend
    While Eof(unit)
        Get #CByte(unit), , value
    Wend
    While Eof(unit)
        Get #unit, , value ' EXPECT: FBL-IO-016
        Get #unit, , value
    Wend
    While Eof(unit)
        If Not Eof(unit) Then Get #unit, , value
    Wend
    While Eof(unit)
        Open "other.dat" For Input As unit
        Get #unit, , value
    Wend
    Do
        Get #unit, , value
    Loop While Eof(unit)
    Close unit
End Sub

Sub ConstantUnit()
    Dim As Integer value
    Open "input.dat" For Binary As 7
    While Eof(7)
        Get #7, , value ' EXPECT: FBL-IO-016
    Wend
    Close 7
End Sub

#Define ReadAtEnd(stream, destination) Get #(stream), , destination
Sub ExpandedRead()
    Dim As Integer unit = FreeFile
    Dim As Integer value
    Open "input.dat" For Binary As unit
    While Eof(unit)
        ReadAtEnd(unit, value) ' EXPECT: FBL-IO-016
    Wend
    Close unit
End Sub

Declare Sub ChangeStream(ByVal unit As Integer)
Sub UnknownStreamEffects()
    Dim As Integer unit = FreeFile
    Dim As Integer value
    Open "input.dat" For Binary As unit
    While Eof(unit)
        ChangeStream unit
        Get #unit, , value
    Wend
    Close unit
End Sub

Sub OverwrittenUnit()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Binary As unit
    While Eof(unit)
        Get #unit, , unit
    Wend
    Close unit
End Sub

#If 0
Sub DisabledRead()
    While Eof(7)
        Get #7, , missingValue
    Wend
End Sub
#EndIf
' end of test_file_eof_semantics.bas
