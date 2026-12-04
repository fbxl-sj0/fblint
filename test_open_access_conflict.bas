' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_open_access_conflict.bas
'
' Purpose:
'
'     Verify that explicit Open access clauses agree with text file modes.
'
' Responsibilities:
'
'     - mark conflicting Input, Output, and Append access requests
'     - keep compatible and binary/random access requests quiet
'     - retain selected modes in continued and compound statements
'
' This file intentionally does NOT contain:
'
'     - file I/O that is executed by the regression suite
'     - target-specific device opens
'
#Lang "fb"

Sub ExerciseOpenAccessConflicts()
    Dim As String FileName = "open-access-fixture.dat"
    Dim As Integer FileNumber = FreeFile

    Open FileName For Input Access Write As #FileNumber ' EXPECT: FBL-IO-020
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Input Access Read Write As #FileNumber ' EXPECT: FBL-IO-020
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Output Access Read As #FileNumber ' EXPECT: FBL-IO-020
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Output Access Read Write As #FileNumber ' EXPECT: FBL-IO-020
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Append Access Read As #FileNumber ' EXPECT: FBL-IO-020
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Append Access Write As #FileNumber
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Binary Access Read Write As #FileNumber
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Random Access Write As #FileNumber
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Input _ ' EXPECT: FBL-IO-020
        Access Write As #FileNumber
    If Err <> 0 Then Exit Sub
    Close #FileNumber

    Open FileName For Input Access Write As #FileNumber : Print "compound" ' EXPECT: FBL-IO-020
    If Err <> 0 Then Exit Sub
    Close #FileNumber
End Sub

' end of test_open_access_conflict.bas
