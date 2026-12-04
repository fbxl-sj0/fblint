' Project: fb-linter regression tests
' File: test_file_user_path_semantics.bas
' Purpose: Verify external input provenance in selected filesystem paths.
' Responsibilities: Descriptor copies, selected input calls and quiet boundaries.
' This file intentionally does NOT execute destructive or interactive operations.
#Lang "fb"

Sub SelectedPaths()
    Dim As Integer unit = FreeFile
    Open Command(1) For Input As unit ' EXPECT: FBL-IO-013
    Kill Environ("OUTPUT_NAME") ' EXPECT: FBL-IO-013
    Name "previous.dat" As Command(2) ' EXPECT: FBL-IO-013
    MkDir "parent/" + Command(3) ' EXPECT: FBL-IO-013
    Dim As String chosenPath = Command(4)
    RmDir chosenPath ' EXPECT: FBL-IO-013
    Dim As String copiedPath = chosenPath
    Kill copiedPath ' EXPECT: FBL-IO-013
    Dim As String joinedPath = "parent/" + chosenPath
    MkDir joinedPath ' EXPECT: FBL-IO-013
    Dim As String appendedPath = "parent/"
    appendedPath += Command(6)
    Kill appendedPath ' EXPECT: FBL-IO-013
    chosenPath = "known.dat"
    Kill chosenPath
    Dim As String userPath = "known.dat"
    Kill userPath
    Dim As String shownText = Command(5)
    Print shownText
    Close unit
End Sub

Sub FileInputPaths()
    Dim As Integer unit = FreeFile
    Dim As String enteredPath
    Open "names.dat" For Input As unit
    Line Input #unit, enteredPath
    Kill enteredPath ' EXPECT: FBL-IO-013
    Input #unit, enteredPath
    MkDir enteredPath ' EXPECT: FBL-IO-013
    enteredPath = Space(32)
    Get #unit, , enteredPath
    RmDir enteredPath ' EXPECT: FBL-IO-013
    Close unit
End Sub

#Define RemoveChosen(argumentIndex) Kill Command(argumentIndex)
Sub ExpandedPath()
    RemoveChosen(1) ' EXPECT: FBL-IO-013
End Sub

Sub InputPaths()
    Dim As String enteredPath
    Input enteredPath
    Kill enteredPath ' EXPECT: FBL-IO-013
    Line Input enteredPath
    Open enteredPath For Output As 7 ' EXPECT: FBL-IO-013
    Close 7
End Sub

Declare Function ValidatedPath(ByRef sourcePath As String) As String
Sub UnknownTransformation()
    Dim As String chosenPath = ValidatedPath(Command(1))
    Kill chosenPath
End Sub

Sub MergedPath(ByVal condition As Integer)
    Dim As String chosenPath = Command(1)
    If condition Then chosenPath = "known.dat"
    Kill chosenPath
End Sub

Sub UnreachablePath()
    Exit Sub
    Kill Command(1)
End Sub

Namespace Other
    Function Command(ByVal index As Integer) As String
        Return "known.dat"
    End Function
    Sub SelectedUserProcedure()
        Kill Command(1)
    End Sub
End Namespace

#If 0
    Kill Command(1)
#EndIf
' end of test_file_user_path_semantics.bas
