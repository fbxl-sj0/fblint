' Project: fb-linter regression tests
' File: test_file_policy_semantics.bas
' Purpose: Verify selected filesystem policy inputs without source-name guesses.
' Responsibilities: Immutable temporary paths, text/binary use and file offsets.
' This file intentionally does NOT execute filesystem operations.
#Lang "fb"

Sub FixedTemporaryPath()
    Open "shared.tmp" For Output As 7 ' EXPECT: FBL760
    Close 7
End Sub

Sub NonAsciiTemporaryPath()
    Open "café.tmp" For Output As 7 ' EXPECT: FBL760
    Close 7
End Sub

Sub EmbeddedZeroPath()
    Open "data.dat" + Chr(0) + "shared.tmp" For Output As 7
    Close 7
End Sub

#Macro FixedPath(unit)
    Open "shared.tmp" For Output As unit
#EndMacro
Sub MacroTemporaryPath()
    FixedPath(7) ' EXPECT: FBL760
    Close 7
End Sub

Sub ConstantTemporaryPath()
    Const temporaryPath = "shared.tmp"
    Open temporaryPath For Output As 7 ' EXPECT: FBL760
    Close 7
End Sub

Declare Function GeneratedPath() As String
Sub UnknownGeneratedPath()
    Open GeneratedPath() For Output As 7
    Close 7
    Print "shared.tmp"
End Sub

Sub MutablePath(ByRef temporaryPath As String)
    Open temporaryPath For Output As 7
    Close 7
End Sub

Sub PlainFile()
    Open "data.dat" For Input As 7
    Close 7
End Sub

Sub TextOverBinary()
    Dim As Integer unit = FreeFile
    Dim As Long value
    Open "data.bin" For Binary As unit
    Input #unit, value ' EXPECT: FBL762
    Close unit
End Sub

Sub LineOverBinary()
    Dim As Integer unit = FreeFile
    Dim As String value
    Open "data.bin" For Binary As unit
    Line Input #unit, value ' EXPECT: FBL762
    Close unit
End Sub

Sub InputFunctionOverBinary()
    Dim As Integer unit = FreeFile
    Open "data.bin" For Binary As unit
    Dim As String value = Input(2, unit) ' EXPECT: FBL762
    Close unit
End Sub

Sub TextOverInput()
    Dim As String value
    Open "data.txt" For Input As 7
    Line Input #7, value
    Close 7
End Sub

Sub UnknownOtherUnit(ByVal otherUnit As Integer)
    Dim As String value
    Open "data.bin" For Binary As 7
    Line Input #otherUnit, value
    Close 7
End Sub

Sub OffsetTypes()
    Dim As Integer nativeSize = Lof(7) ' EXPECT: FBL763
    Dim As UInteger nativePosition = Seek(7) ' EXPECT: FBL763
    Dim As Longint fixedSize = Lof(7)
    Dim As Longint fixedPosition = Seek(7)
    Dim As Longint nativeCast = CInt(Loc(7)) ' EXPECT: FBL763
    Print nativeSize, nativePosition, fixedSize, fixedPosition, nativeCast
End Sub

Namespace QueryNames
    Function Lof(ByVal unit As Integer) As Longint
        Return unit
    End Function
End Namespace
Sub SourceQueryLookalike()
    Dim As Integer nativeSize = QueryNames.Lof(7)
    Print nativeSize
End Sub

Sub CheckedRemoval(ByRef path As String)
    If RmDir(path) <> 0 Then Exit Sub
End Sub

Sub DiscardedRemoval(ByRef safePath As String)
    RmDir safePath ' EXPECT: FBL761
End Sub

Sub ExistenceIsNotStatus(ByRef path As String)
    If Dir(path) <> "" Then RmDir path ' EXPECT: FBL761
End Sub

Sub ImmediateError(ByRef path As String)
    RmDir path
    If Err <> 0 Then Exit Sub
End Sub

#Macro RemoveDirectory(path)
    RmDir path
#EndMacro
Sub MacroRemoval(ByRef path As String)
    RemoveDirectory(path) ' EXPECT: FBL761
End Sub

Sub DeadOperations(ByRef path As String)
    Exit Sub
    Open "shared.tmp" For Output As 7
    RmDir path
    Dim As Integer offsetValue = Lof(7)
End Sub

#If 0
Sub InactiveOperations()
    Open "shared.tmp" For Output As 7
End Sub
#EndIf
' end of test_file_policy_semantics.bas
