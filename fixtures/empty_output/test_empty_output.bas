' Project: fb-linter native empty-output fixtures
' File: test_empty_output.bas
' Purpose: Separate newline-only compiler literals from unrelated output.
' Responsibilities: Native positive sites and independent negative controls.
' This file intentionally does NOT execute I/O or infer string value flow.
#Lang "fb"
#Include Once "test_empty_output.bi"

Sub review_empty_output(ByVal condition As Integer, ByVal stream As Long)
    Print "" ' EXPECT-EMPTY:Print
    ? "" ' EXPECT-EMPTY:?
    Print !"" ' EXPECT-EMPTY:Print
    Print $"" ' EXPECT-EMPTY:Print
    Print (("")) ' EXPECT-EMPTY:Print
    Print "" & "" ' EXPECT-EMPTY:Print
    Const empty_value = ""
    Print empty_value ' EXPECT-EMPTY:Print
    Print WStr("") ' EXPECT-EMPTY:Print
    Print WStr(""); WStr("") ' EXPECT-EMPTY:Print
    Print ""; WStr("") ' EXPECT-EMPTY:Print
    Print ""; "" ' EXPECT-EMPTY:Print
    Print #0, "" ' EXPECT-EMPTY:Print
    Print #1, "" ' EXPECT-EMPTY:Print
    Print #stream, "" ' EXPECT-EMPTY:Print
    Print #FreeFile(), "" ' EXPECT-EMPTY:Print
    If condition Then Print "" ' EXPECT-EMPTY:Print
    Print "" : Print "" ' EXPECT-EMPTY:Print EXPECT-EMPTY:Print
    Print _ ' EXPECT-EMPTY:Print
        ""
    Print "" /' An operand comment does not change the native literal. '/ ' EXPECT-EMPTY:Print

#Define EmptyMacro Print ""
#Define NestedEmptyMacro EmptyMacro
    EmptyMacro ' EXPECT-EMPTY:EmptyMacro
    NestedEmptyMacro ' EXPECT-EMPTY:NestedEmptyMacro
#Define DoubleEmptyMacro Print "": Print ""
    DoubleEmptyMacro ' EXPECT-EMPTY:DoubleEmptyMacro
#Define EmptyArgument ""
    Print EmptyArgument ' EXPECT-EMPTY:Print

    Print "" ' FB-LINTER: DISABLE-LINE FBL-IO-019 EXPECT-EMPTY-SUPPRESSED:Print
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-IO-019
    Print "" ' EXPECT-EMPTY-SUPPRESSED:Print

    Print "";
    Print "",
    Print ""; Spc(1);
    Print Tab(1); ""
    Print ""; 1
    Print ""; "text"
    Print Using "&"; ""
    Write ""
    Print
    Print #1,
    Print "text"
    Print !"\0"
    Dim As String mutable_value = ""
    Print mutable_value
    Dim As ZString * 1 byte_value = ""
    Print byte_value
    Dim As WString * 1 wide_value = ""
    Print wide_value
    Dim As UString unicode_value = ""
    Print unicode_value
    Print String(0, 65)
    Print WStr(mutable_value)
End Sub

Declare Sub output_lookalike Alias "fb_PrintString" (ByVal stream As Long, ByRef text As String, ByVal mask As Long)
Sub review_source_alias()
    output_lookalike(0, "", 1)
End Sub

#If 0
    Print ""
#EndIf

' end of test_empty_output.bas
