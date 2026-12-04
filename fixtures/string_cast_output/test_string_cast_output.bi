' Project: fb-linter string-cast output fixtures
' File: test_string_cast_output.bi
' Purpose: Supply included owners and source runtime-alias lookalikes.
' Responsibilities: Included Cast bodies, exclusions and real suppressions.
' This file intentionally does NOT execute conversions or output.
Namespace Lookalike
    Declare Sub fb_PrintString CDecl Alias "fb_PrintString"(ByVal stream As Long, ByVal text As Any Ptr, ByVal mask As Long)
End Namespace

Type IncludedText
    value As Integer
    Declare Operator Cast() As String
End Type
Operator IncludedText.Cast() As String
    Print "included" ' EXPECT-CAST:Print EXPECT-CONSOLE:Print
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-007
    Print "intentional included output" ' EXPECT-CAST-SUPPRESSED:Print EXPECT-CONSOLE:Print
    Lookalike.fb_PrintString(0, 0, 1)
    Return Str(value)
End Operator

Sub outputHelper()
    Print "outside the conversion" ' EXPECT-CONSOLE:Print
End Sub

' end of test_string_cast_output.bi
