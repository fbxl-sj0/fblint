' Project: fb-linter native string emptiness tests
' File: test_string_emptiness_native.bas
' Purpose: Mark independent content-length comparisons and storage-size controls.
' Responsibilities: Value expressions, thresholds, casts and source origins.
' This file intentionally does NOT run its pointer or allocation controls.
#Lang "fb"
Type TextAlias As String
Type TextBox
    Content As TextAlias
    Declare Property ContentValue() As String
End Type
Property TextBox.ContentValue() As String
    Return This.Content
End Property
Function TextResult(ByRef Content As String) As String
    Return Content
End Function
Const EmptyThreshold As Integer = 2 - 2
Const NonemptyThreshold As Integer = 2 - 1
#Define EMPTY_TEST(value) (Len(value) = 0)
#Define BOTH_TESTS(value) ((Len(value) = 0) Or (Len(value) > 0))
Sub InspectLength(ByRef Content As TextAlias, ByRef BoxValue As TextBox, ByVal TextPointer As String Ptr)
    Dim As String Elements(0 To 1)
    Dim As String * 20 FixedText
    Dim As ZString * 20 NarrowText
    Dim As WString * 20 WideText
    Dim As ZString Ptr NarrowPointer = @NarrowText
    Dim As WString Ptr WidePointer = @WideText
    Dim As Integer ThresholdValue
    Print Len(Content) = 0 ' EXPECT-LEN:=:1
    Print Len(TextResult(Content)) = 0 ' EXPECT-LEN:=:1
    Print Len(BoxValue.Content) = 0 ' EXPECT-LEN:=:1
    Print Len(BoxValue.ContentValue) = 0 ' EXPECT-LEN:=:1
    Print Len(Elements(0)) = 0 ' EXPECT-LEN:=:1
    Print Len(*TextPointer) = 0 ' EXPECT-LEN:=:1
    Print Len(Content + "suffix") <> (1 - 1) ' EXPECT-LEN:<>:1
    Print 0 = Len(Content) ' EXPECT-LEN:=:1
    Print Len(Content) > EmptyThreshold, 0 < Len(Content) ' EXPECT-LEN:>:1 EXPECT-LEN:<:1
    Print Len(Content) < 1, 1 > Len(Content) ' EXPECT-LEN:<:1 EXPECT-LEN:>:1
    Print Len(Content) <= 0, 0 >= Len(Content) ' EXPECT-LEN:<=:1 EXPECT-LEN:>=:1
    Print Len(Content) >= NonemptyThreshold, 1 <= Len(Content) ' EXPECT-LEN:>=:1 EXPECT-LEN:<=:1
    Print (Len((Content))) <> (&h0) ' EXPECT-LEN:<>:1
    Print Len(Content) _
        = 0 ' EXPECT-LEN:=:1
    Print Len(Content) = 0: Print Len(Content) <> 0 ' EXPECT-LEN:=:1 EXPECT-LEN:<>:1
    Print "café", Len(Content) = 0 /' complete comment '/ ' EXPECT-LEN:=:1
    Print Len(NarrowText) = 0 ' EXPECT-LEN:=:1
    Print Len(WideText) = 0 ' EXPECT-LEN:=:1
    Print Len(*NarrowPointer) = 0 ' EXPECT-LEN:=:1
    Print Len(*WidePointer) = 0 ' EXPECT-LEN:=:1
    Print Len("") = 0 ' EXPECT-LEN:=:1
    Print Len("abc") = 0 ' EXPECT-LEN:=:1
    Print Len(!"\000abc") = 0 ' EXPECT-LEN:=:1
    Print Len(WStr("abc")) = 0 ' EXPECT-LEN:=:1
    Print Len(Str(0)) = 0 ' EXPECT-LEN:=:1
    Print Len(Cast(String, Content)) = 0 ' EXPECT-LEN:=:1
    Print CUInt(Len(Content)) = 0 ' EXPECT-LEN:=:1
    Print CLngInt(Len(Content)) <> 0 ' EXPECT-LEN:<>:1
    Print EMPTY_TEST(Content) ' EXPECT-LEN:EMPTY_TEST:1
    Print BOTH_TESTS(Content) ' EXPECT-LEN:BOTH_TESTS:1
    Print Len(Content) = 0 ' fblint: disable-line FBL-STR-017 EXPECT-LEN-SUPPRESSED:=:1
    ' fblint: disable-next-line FBL-STR-017
    Print Len(Content) > 0 ' EXPECT-LEN-SUPPRESSED:>:1
    ' Quiet: storage-size LEN, unrelated arithmetic, narrowing and non-emptiness.
    Print Len(FixedText) = 0, Len(NarrowPointer) = 0, Len(WidePointer) = 0
    Print Len(Elements) = 0, Len(String) = 0, SizeOf(Content) = 0
    Print CByte(Len(Content)) = 0, CShort(Len(Content)) > 0
    Print Len(Content) = 1, Len(Content) <> 1, Len(Content) > 1
    Print Len(Content) >= 0, Len(Content) < 0, Len(Content) <= 1
    Print Len(Content) = ThresholdValue, Len(Content) = 0.0
    Print Len(Content) + 1 = 0
    Print Len(Elements) / SizeOf(String) = 0
End Sub
' end of test_string_emptiness_native.bas
