' Project: fb-linter regression fixtures
' File: test_string_file_policy_semantics.bas
' Purpose: Review selected slice counts, ANY trim and file formatting.
' Responsibilities: Runtime binding, converted values, macros and quiet controls.
' This file intentionally does NOT execute file input or output operations.
#lang "fb"
Const NegativeCount As Integer = -(2 - 1)
Sub ReviewSlices(ByVal text As String)
    Print Left(text, -1) ' EXPECT: FBL513
    Print Right(text, NegativeCount) ' EXPECT: FBL513
    Print Mid(text, -1) ' EXPECT: FBL513
    Print Left(text, -(2 - 1)) ' EXPECT: FBL513
    Print Right(text, CByte(255)) ' EXPECT: FBL513
    Print Left(text, CUByte(-1))
    Print Left(text, CUInt(-1)) ' EXPECT: FBL513
    Print Mid(text, 1, -1)
    Print Mid(text, 1, -9)
    Print Mid(text, 1)
    Print Left(text, 1), Right(text, 0)
    Dim As Integer count
    Print Left(text, count)
    Print Trim(text, Any "x") ' EXPECT: FBL516
    Print Trim(text, Any "xx") ' EXPECT: FBL516
    Print Trim(text), Trim(text, "x")
    Print LTrim(text, Any "x"), RTrim(text, Any "x")
End Sub
Sub ReviewWideSlices(ByRef text As WString)
    Print Left(text, -1) ' EXPECT: FBL513
    Print Right(text, -1) ' EXPECT: FBL513
    Print Mid(text, -1) ' EXPECT: FBL513
    Print Mid(text, 1, -1)
    Print Trim(text, Any WStr("x")) ' EXPECT: FBL516
End Sub
Sub ReviewUnicodeSlices(ByVal text As UString)
    Print Left(text, -1) ' EXPECT: FBL513
    Print Right(text, -1) ' EXPECT: FBL513
    Print Mid(text, -1) ' EXPECT: FBL513
    Print Mid(text, 1, -1)
    Print Trim(text, Any UChr(120)) ' EXPECT: FBL516
End Sub
Sub ReviewFileFormatting(ByVal unit As Integer)
    Dim As Integer number
    Dim As String text
    Input #(unit), number, text ' EXPECT: FBL517
    Write #(unit), number, text ' EXPECT: FBL517
    Write #0, number ' EXPECT: FBL517
    Write #7, number ' EXPECT: FBL517
    Write number, text
    Line Input #(unit), text
    Input number
    Print #(unit), number, text
End Sub
#define SLICE_NEGATIVE(value) Left((value), -1)
#define TRIM_SET(value) Trim((value), Any "x")
#define FORMAT_FILE(unit, value) Write #(unit), (value)
Sub ReviewPolicyMacros(ByVal unit As Integer, ByVal text As String)
    Print SLICE_NEGATIVE(text) ' EXPECT: FBL513
    Print TRIM_SET(text) ' EXPECT: FBL516
    FORMAT_FILE(unit, text) ' EXPECT: FBL517
End Sub
Namespace OtherSlices
    Function Left(ByVal text As String, ByVal count As Integer) As String
        Return text
    End Function
End Namespace
Declare Function UserLeftAlias Alias "fb_LEFT"(ByRef text As String, ByVal count As Integer) As String
Sub ReviewSourceLookalikes(ByVal text As String)
    Print OtherSlices.Left(text, -1)
    Print UserLeftAlias(text, -1)
End Sub
Sub ReviewUnreachablePolicy(ByVal unit As Integer, ByVal text As String)
    Exit Sub
    Print Left(text, -1)
    Print Trim(text, Any "x")
    Write #(unit), text
End Sub
#if 0
Print Left("text", -1)
Write #7, "text"
#endif
' end of test_string_file_policy_semantics.bas
