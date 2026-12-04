'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_recurring_problems.bas
'
' Purpose:
'
'     Exercise recurring file, loop, and array mistakes without running them.
'
' Responsibilities:
'
'     - mark exact expected diagnostics with EXPECT comments
'     - protect valid FreeBASIC forms, comments, and scope boundaries
'
' This file intentionally does NOT contain:
'
'     - executable disk operations at module scope
'     - the Visual Basic runtime model for IIF
'
#lang "fb"

Sub BadInputMode()
    Dim As Integer h = FreeFile
    Open "fixture.txt" For Input As #h
    Write #h, "data" ' EXPECT: FBL-IO-015
    Print #h, "data" ' EXPECT: FBL-IO-015
    Put #h, , h ' EXPECT: FBL-IO-015
    Close #h
End Sub

Sub BadOutputMode()
    Dim As Integer h = FreeFile, value
    Dim As String textValue
    Open "fixture.txt" For Output As h
    Input #h, value ' EXPECT: FBL-IO-015
    Line Input #h, textValue ' EXPECT: FBL-IO-015
    Get #h, , value ' EXPECT: FBL-IO-015
    Close #h
End Sub

Sub BadDirectionAfterGuardedOpen()
    Dim As Integer h = FreeFile
    If Open("fixture.txt" For Input As #h) <> 0 Then Exit Sub
    Write #h, "data" ' EXPECT: FBL-IO-015
    Close #h
End Sub

Sub BadAccessMode()
    Dim As Integer h = FreeFile, value, result
    result = Open("fixture.dat" For Binary Access Read As #h)
    result = Put(#h, , value) ' EXPECT: FBL-IO-015
    result = Put(h, , value) ' EXPECT: FBL-IO-015
    Close #h
    Open "fixture.dat" For Random Access Write As #h
    result = Get(#h, , value) ' EXPECT: FBL-IO-015
    result = Get(h, , value) ' EXPECT: FBL-IO-015
    Close #h
End Sub

Sub BadEofLoops()
    Dim As Integer h = FreeFile, value
    Dim As String textValue
    Open "fixture.txt" For Input As #h
    Do While Eof(h)
        Input #h, value ' EXPECT: FBL-IO-016
    Loop
    Close #h
    Open "fixture.txt" For Input As #h
    While Eof(h) <> 0
        Line Input #h, textValue ' EXPECT: FBL-IO-016
    Wend
    Close #h
    Open "fixture.txt" For Input As #h
    Do Until Not Eof(h)
        Get #h, , value ' EXPECT: FBL-IO-016
    Loop
    Close #h
End Sub

Sub BadRandomIndex()
    Dim deck(1 To 52) As Integer
    Print deck(Int(Rnd * 52)) ' EXPECT: FBL-ARR-012
    Print deck(Fix(Rnd() * 53) + 1) ' EXPECT: FBL-ARR-012
    Print deck(Int(Rnd * 52) - 1) ' EXPECT: FBL-ARR-012
    Print deck(Int(Rnd * 52) + 1)
    Print deck(Int(Rnd() * 51) + 2)
    Dim zeroDeck(0 To 51) As Integer
    Print zeroDeck(Int(Rnd * 52))
End Sub

Sub SafeFileDirections()
    Dim As Integer h = FreeFile, value, result
    Dim As String textValue
    If Open("fixture.txt" For Input As #h) <> 0 Then Exit Sub
    Get #h, , value
    Do While Not Eof(h)
        Line Input #h, textValue
    Loop
    Close #h
    Open "fixture.txt" For Output As #h
    Put #h, , value
    Close #h
    Open "fixture.dat" For Binary Access Read Write As #h
    Print #h, "text"
    Input #h, value
    result = Get(#h, , value)
    result = Put(#h, , value)
    Close #h
    Open "fixture.txt" For Input As #h
    Do Until Eof(h)
        Input #h, value
    Loop
    Close #h
End Sub

Sub SafeEofReposition()
    Dim As Integer h = FreeFile, value
    Open "fixture.txt" For Input As #h
    Do While Eof(h)
        Seek #h, 1
        Input #h, value
    Loop
    Close #h
    Open "fixture.txt" For Input As #h
    Do While Eof(h)
        Get #h, 1, value
    Loop
    Close #h
End Sub

Sub SafeReopenAndAssignment()
    Dim As Integer h = FreeFile, value
    Open "fixture.txt" For Input As #h
    Close
    Open "fixture.txt" For Output As #h
    Write #h, value
    Close #h
    Open "fixture.txt" For Input As #h
    h = FreeFile
    Write #h, value
End Sub

Sub SafeBranchUncertainty(ByVal condition As Integer)
    Dim As Integer h = FreeFile, value
    If condition Then
        Open "fixture.txt" For Input As #h
    Else
        Open "fixture.txt" For Output As #h
    End If
    Write #h, value
    Close #h
End Sub

Sub SafeArrayUncertainty(ByVal extent As Integer)
    ReDim deck(1 To 52) As Integer
    ReDim deck(0 To extent) As Integer
    Print deck(Int(Rnd * 52))
End Sub

Sub SafeIif(ByVal condition As Integer)
    Dim As Integer Ptr p = 0
    Dim deck(1 To 52) As Integer
    Print Iif(p <> 0, *p, 0)
    Print Iif(condition <> 0, 1 / condition, 0)
    Print Iif(condition >= 1 AndAlso condition <= 52, deck(condition), 0)
End Sub

Sub StatementBoundaries()
    Dim As Integer h = FreeFile
    Open "fixture.txt" For Input As #h : Write #h, "data" ' EXPECT: FBL-IO-015
    Close #h
    Open "fixture.txt" _
        For Input As #h
    Write _
        #h, "data" ' EXPECT-PREVIOUS: FBL-IO-015
    Close #h
    Print "OPEN a FOR INPUT AS #h : WRITE #h, 1"
    Print !"a\" : WRITE #h, 1"
    Rem OPEN a FOR INPUT AS #h : WRITE #h, 1
    /' Outer comment /' nested comment '/
       OPEN a FOR INPUT AS #h : WRITE #h, 1
    '/
End Sub

#macro UnexpandedExample()
    Open "fixture.txt" For Input As #1
    Write #1, 1
#endmacro

#if 0
    Open "fixture.txt" For Input As #1
    Write #1, 1
#endif

' end of test_recurring_problems.bas
