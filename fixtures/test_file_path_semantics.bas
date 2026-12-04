' Project: fb-linter regression tests
' File: test_file_path_semantics.bas
' Purpose: Verify actual filesystem consumers of typed String concatenation.
' Responsibilities: Decoded separators, macros, continuations and non-path text.
' This file intentionally does NOT execute destructive or filesystem operations.
#Lang "fb"

#Define JoinedOpen(parent, leaf, unit) Open parent + "/" + leaf For Input As unit
Declare Sub DisplayText(ByRef value As String)

Sub PathArguments(ByRef folder As String, ByRef item As String)
    Dim As Integer unit = FreeFile
    Open folder + "/" + item For Input As unit ' EXPECT: FBL-IO-012
    Open folder + Chr(92) + item For Binary As unit ' EXPECT: FBL-IO-012
    Open "i", unit, folder + "/" + item ' EXPECT: FBL-IO-012
    JoinedOpen(folder, item, unit) ' EXPECT: FBL-IO-012
    Open (folder + "/" + _ ' EXPECT: FBL-IO-012
        item) For Input As unit
    Const separator = "/"
    Open folder + separator + item For Input As unit ' EXPECT: FBL-IO-012
    Kill folder + "/" + item ' EXPECT: FBL-IO-012
    Name folder + "/" + item As "renamed.dat" ' EXPECT: FBL-IO-012
    Name "original.dat" As folder + "/" + item ' EXPECT: FBL-IO-012
    Dim As String entryText = Dir(folder + "/" + "*.bas") ' EXPECT: FBL-IO-012
    Open folder + item For Input As unit
    Open "folder/file.dat" For Input As unit
    Dim As String displayPath = folder + "/" + item
    DisplayText(displayPath)
    DisplayText(folder + "/" + item)
    Print folder + "/" + item
    Dim As String pathName = "/"
    Open folder + pathName + item For Input As unit
    Dim As Integer query = SizeOf(Open(folder + "/" + item For Input As unit))
    #If 0
        Kill folder + "/" + item
    #EndIf
End Sub
' end of test_file_path_semantics.bas
