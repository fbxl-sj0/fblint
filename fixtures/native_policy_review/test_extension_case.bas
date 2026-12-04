' Project: fb-linter extension comparison policy
' File: test_extension_case.bas
' Purpose: Probe native suffix calls, literal provenance and normalization.
' Responsibilities: String, WString, UString and exact runtime selections.
' This file intentionally does NOT infer filenames from identifiers or execute.
#lang "fb"

Sub ExtensionComparisons(ByRef input_text As String, ByRef wide_text As WString, ByRef unicode_text As UString)
    Dim result_flag As Long
    result_flag = (Right(input_text, 3) = ".fb") ' EXT: = ".fb"
    result_flag = (".BAS" <> Right(input_text, 4)) ' EXT: <>
    result_flag = (Right(wide_text, 3) = WStr(".fb"))
    result_flag = (Right(wide_text, 3) = ".fb") ' EXT: = ".fb"
    result_flag = (Right(unicode_text, 3) = ".fb") ' EXT: = ".fb"
    result_flag = (Right(LCase(input_text), 3) = ".fb")
    result_flag = (Right(UCase(input_text, 1), 3) = ".FB")
    result_flag = (UCase(Right(input_text, 3), 1) = ".FB")
    result_flag = (Right(input_text, 4) = ".fb")
    result_flag = (Right(input_text, 3) = ".Fb")
    result_flag = (Right(input_text, 3) = ".12")
    result_flag = (Right(input_text, 7) = ".abcdef")
    Const NamedExtension = ".fb"
    result_flag = (Right(input_text, 3) = NamedExtension)
    result_flag = (Right(input_text, 3) = "." + "fb")
End Sub

' end of test_extension_case.bas
