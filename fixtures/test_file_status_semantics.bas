' Project: fb-linter regression tests
' File: test_file_status_semantics.bas
' Purpose: Verify discarded filesystem status through selected native result edges.
' Responsibilities: Consumers, immediate ERR, macros and unrelated path names.
' This file intentionally does NOT execute destructive file operations.
#Lang "fb"

#Define UncheckedOpen(path, unit) Open path For Input As unit
Declare Sub AcceptStatus(ByVal status As Integer)
Declare Function OtherKill Alias "fb_FileKill" (ByRef path As String) As Integer

Sub StatusUse(ByRef path As String, ByRef replacement As String)
    Dim As Integer unit = FreeFile
    Open path For Input As unit ' EXPECT: FBL-IO-001
    Print "next operation"
    UncheckedOpen(path, unit) ' EXPECT: FBL-IO-001
    Close unit
    Open path For _ ' EXPECT: FBL-IO-001
        Binary As unit
    Close unit
    Open "i", unit, path ' EXPECT: FBL-IO-001
    Close unit
    Kill path ' EXPECT: FBL-IO-014
    Name path As replacement ' EXPECT: FBL-IO-014
    Kill "safe.dat" ' EXPECT: FBL-IO-014
    If Dir(path) <> "" Then
        Kill path ' EXPECT: FBL-IO-014
    End If
    If Open(path For Input As unit) <> 0 Then Exit Sub
    Dim As Integer status = Open(path For Binary As unit)
    AcceptStatus(Kill(path))
    If Kill(path) <> 0 Then Exit Sub
    status = Name(path, replacement)
    Open path For Input As unit
    If Err <> 0 Then Exit Sub
    Kill path
    status = Err
    Name path As replacement
    If Err <> 0 Then Exit Sub
    status = OtherKill(path)
    Dim As Integer query = SizeOf(Open(path For Input As unit))
    query = SizeOf(Kill(path))
    #If 0
        Open path For Input As unit
        Kill path
    #EndIf
End Sub

Sub UnreachableStatus(ByRef path As String)
    Exit Sub
    Open path For Input As 1
    Kill path
End Sub
' end of test_file_status_semantics.bas
