' Project: fb-linter regression tests
' File: test_file_call_semantics.bas
' Purpose: Verify selected OPEN contracts and compiler-valued console newlines.
' Responsibilities: Macros, expressions, modes, literals and unevaluated inputs.
' This file intentionally does NOT execute file operations or unsafe statements.
#Lang "fb"

#Define ConflictingOpen(path, unit) Open path For Input Access Write As unit
#Define EmptyConsole Print ""

Sub FileCalls(ByRef filename As String, ByVal modeText As String, ByVal condition As Integer)
    Dim As Integer unit = FreeFile
    Const fixedUnit = 12
    Open filename For Binary As #3 ' EXPECT: FBL-IO-002
    Open filename For Binary As #&HFE ' EXPECT: FBL-IO-002
    Open filename For Binary As #fixedUnit
    Open filename For Output As #unit ' EXPECT: FBL-IO-005
    Open "temporary-output.tmp" For Output As #unit ' EXPECT: FBL-IO-005
    Open filename For Input Access Write As #unit ' EXPECT: FBL-IO-020
    Open filename For Output Access Read Write As #unit ' EXPECT: FBL-IO-005,FBL-IO-020
    Open filename For Append Access Read As #unit ' EXPECT: FBL-IO-020
    Open filename For Input _ ' EXPECT: FBL-IO-020
        Access Read Write As #unit
    Dim As Integer status = Open(filename For Input Access Write As #unit) ' EXPECT: FBL-IO-020
    ConflictingOpen(filename, unit) ' EXPECT: FBL-IO-020
    Open "i", #unit, filename, , "w" ' EXPECT: FBL-IO-020
    Open "o", #unit, filename, , "r" ' EXPECT: FBL-IO-005,FBL-IO-020
    Open modeText, #unit, filename, , "w"
    Open "invalid", #unit, filename, , "w"
    Open "I", #unit, filename, , "invalid"
    Open filename For Input Access Read As #unit
    Open filename For Binary Access Read Write As #unit
    Open filename For Random Access Write As #unit
    Open Cons For Output Access Read As #unit
    Print "" ' EXPECT: FBL-IO-019
    ? "" ' EXPECT: FBL-IO-019
    Print WStr("") ' EXPECT: FBL-IO-019
    Const emptyText = ""
    Print emptyText ' EXPECT: FBL-IO-019
    EmptyConsole ' EXPECT: FBL-IO-019
    If condition Then Print "" ' EXPECT: FBL-IO-019
    Print "" : Print "" ' EXPECT: FBL-IO-019,FBL-IO-019
    Print "";
    Print "",
    Print #unit, ""
    Print "text"; ""
    Print ""; "text"
    Print "" & "text"
    Print
    Dim As String mutableText = ""
    Print mutableText
    Dim As Integer query = SizeOf(Open(filename For Output As #3))
    #If 0
        Open filename For Output Access Read As #3
        Print ""
    #EndIf
End Sub

' end of test_file_call_semantics.bas
