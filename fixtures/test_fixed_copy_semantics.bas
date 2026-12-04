' Project: fb-linter regression fixtures
' File: test_fixed_copy_semantics.bas
' Purpose: Review accepted character capacities and selected initializer copies.
' Responsibilities: Embedded zeros, macros, aggregates and target wide units.
' This file intentionally does NOT execute the truncated initializer values.
#lang "fb"
Const CapacityFour As Integer = 2 + 2
Dim Shared As String * 4 StaticEmbedded = !"A\0BCDEF" ' EXPECT: FBL510
Dim Shared As String * 4 StaticWideEmbedded = WStr(!"A\0BCDEF")
Dim Shared As String * 4 UnusedStatic = "ABCDE"
Sub ReviewFixedCopies()
    Print StaticEmbedded, StaticWideEmbedded
    Dim As ZString * CapacityFour NarrowSmall = "ABCD" ' EXPECT: FBL500 FBL510 FBL-STR-001
    Dim As ZString * 5 NarrowFit = "ABCD"
    Dim As ZString * 4 NarrowZero = !"A\0BCDEF"
    Dim As String * 4 CountedSmall = "ABCDE" ' EXPECT: FBL510
    Dim As String * 4 CountedFit = "ABCD"
    Dim As String * 4 RuntimeZero = !"A\0BCDEF"
    Dim As String * 4 EscapedFit = !"A\nB"
    Dim As String * 4 FoldedSmall = "AB" + "CDE" ' EXPECT: FBL510
    Dim As WString * 4 WideSmall = WStr("ABCD") ' EXPECT: FBL510
    Dim As WString * 5 WideFit = WStr("ABCD")
    Dim As WString * 4 WideZero = WStr(!"A\0BCDEF")
    Dim As WString * 4 UnicodeSmall = WStr(!"\u03B1\u03B2\u03B3\u03B4") ' EXPECT: FBL510
    Dim As String * 4 WideConvertedSmall = WStr("ABCDE") ' EXPECT: FBL510
    Dim As String * 4 WideConversionUnknown = WStr(!"\u03B1\u03B2\u03B3\u03B4\u03B5")
    Dim As String UnknownContents
    Dim As String * 4 UnknownCopy = UnknownContents
    Dim As Integer NotCharacterStorage = Len("STRING * 1 = ""ABCDE""")
End Sub
Type FixedCopyRecord
    Text As String * 4
End Type
Sub ReviewCopyAggregate()
    Dim As FixedCopyRecord RecordValue = ("ABCDE") ' EXPECT: FBL510
    Dim ArrayValue(0 To 1) As String * 4 = {"ABCDE", "ABCD"} ' EXPECT: FBL510
End Sub
#define COPY_OVERFLOW "ABCDE"
Sub ReviewCopyMacro()
    Dim As String * 4 MacroValue = COPY_OVERFLOW ' EXPECT: FBL510
End Sub
#if 0
Dim As String * 1 InactiveValue = "ABCDE"
#endif
' end of test_fixed_copy_semantics.bas
