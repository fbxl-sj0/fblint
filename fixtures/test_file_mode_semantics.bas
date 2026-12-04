' Project: fb-linter regression tests
' File: test_file_mode_semantics.bas
' Purpose: Verify selected transfer direction and typed file-unit identity.
' Responsibilities: Disk modes, access values, native writes and barriers.
' This file intentionally does NOT execute file operations.
#Lang "fb"

#Define WrongWrite(unit) Print #(unit), "x"
Declare Sub UnknownEffect()
Declare Sub EscapeUnit(ByRef unit As Integer)

Sub InputMode()
    Dim As Integer unit = FreeFile
    Dim As Integer value
    Open "input.dat" For Input As unit
    Print #unit, "x", "y" ' EXPECT: FBL-IO-015
    Write #unit, "x", "y" ' EXPECT: FBL-IO-015
    WrongWrite(unit) ' EXPECT: FBL-IO-015
    Put #unit, , value ' EXPECT: FBL-IO-015
    Get #unit, , value
    Close unit
    Print #unit, "x"
End Sub

Sub OutputMode()
    Dim As Integer unit = FreeFile
    Dim As Integer value
    Dim As String lineText
    Open "output.dat" For Output As unit
    Input #unit, value ' EXPECT: FBL-IO-015
    Line Input #unit, lineText ' EXPECT: FBL-IO-015
    Get #unit, , value ' EXPECT: FBL-IO-015
    lineText = Input(4, unit) ' EXPECT: FBL-IO-015
    Print #unit, "x"
End Sub

Sub BinaryAccess()
    Dim As Integer unit = FreeFile
    Dim As Integer value, status
    status = Open("binary.dat" For Binary Access Read As unit)
    status = Put(unit, , value) ' EXPECT: FBL-IO-015
    Close unit
    Open "binary.dat" For Random Access Write As unit
    Get #unit, , value ' EXPECT: FBL-IO-015
End Sub

Sub ShortMode()
    Dim As Integer unit = FreeFile
    Const modeLetter = "i"
    Open modeLetter, unit, "input.dat"
    Print #unit, "x" ' EXPECT: FBL-IO-015
End Sub

Sub GuardedMode()
    Dim As Integer unit = FreeFile
    If Open("input.dat" For Input As unit) <> 0 Then Exit Sub
    Print #unit, "x" ' EXPECT: FBL-IO-015
End Sub

Sub UnknownUnits()
    Dim As Integer unit = FreeFile
    Dim As Integer value
    Open "input.dat" For Input As unit
    Print #CByte(unit), "x"
    unit = FreeFile
    Print #unit, "x"
    Open "input.dat" For Input As unit
    UnknownEffect()
    Print #unit, "x"
    Open "input.dat" For Input As unit
    Close
    Print #unit, "x"
End Sub

Sub WrittenByteCount()
    Dim As UInteger unit = FreeFile
    Dim As Integer value
    Open "input.dat" For Input As unit
    Get #unit, , value, , unit
    Print #unit, "x"
End Sub

Sub WrittenUnit()
    Dim As Integer unit = FreeFile
    Open "input.dat" For Input As unit
    Get #unit, , unit
    Print #unit, "x"
End Sub

Sub EscapedUnit()
    Dim As Integer unit = FreeFile
    EscapeUnit(unit)
    Open "input.dat" For Input As unit
    Print #unit, "x"
End Sub

Sub ConstantUnit()
    Open "input.dat" For Input As 7
    Print #7, "x" ' EXPECT: FBL-IO-015
    Dim As Integer query = SizeOf(Put(7, , query))
    #If 0
        Print #7, "x"
    #EndIf
End Sub
' end of test_file_mode_semantics.bas
