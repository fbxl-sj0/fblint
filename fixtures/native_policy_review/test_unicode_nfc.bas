' Project: native NFC literal qualification
' File: test_unicode_nfc.bas
' Purpose: Separate source spelling from cooked values and string domains.
' Responsibilities: Independently annotated NFC and non-NFC parser-owned literals.
' This file intentionally does NOT normalize strings or require runtime libraries.
#lang "fb"
Sub LiteralSpellings()
    Dim composed As String = "é"
    Dim decomposed As String = "é" ' NFC: "é"
    Dim singleton As String = "Å" ' NFC: "Å"
    Dim ordering As String = "q̣̇" ' NFC: "q̣̇"
    Dim hidden_decomposition As String = "Ḍ̇" ' NFC: "Ḍ̇"
    Dim hangul As String = "각" ' NFC: "각"
    Dim hangul_composed As String = "각"
    Dim compatibility As String = "ﬁ①"
    Dim ascii_escapes As String = !"e\u0301\u212B"
    Dim mixed_escapes As String = !"e\u0301 and Å" ' NFC: !"e\u0301 and Å"
    Dim escaped_visible As String = !"é" ' NFC: !"é"
    Dim raw_visible As String = $"é" ' NFC: $"é"
    Dim wide_visible As WString * 16 = "é" ' NFC: "é"
    Dim unicode_visible As UString = "é" ' NFC: "é"
    Dim escaped_wide As WString * 16 = !"e\u0301"
    Dim separated As String = "e" "́"
    Dim already_ordered As String = "q̣̇"
    Dim supplementary As String = "𝅗𝅥" ' NFC: "𝅗𝅥"
    Dim comment_only As String = "okay" ' é is not a literal input here.
    Const stored_name = "é" ' NFC: "é"
    Dim named_value As String = stored_name
    Dim inert As String = "e" + "́"
End Sub
#if 0
    Print "é"
#endif
' end of test_unicode_nfc.bas
