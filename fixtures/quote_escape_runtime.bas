' Project: fb-linter native literal behavior controls
' File: quote_escape_runtime.bas
' Purpose: Prove redundant apostrophe removal preserves accepted string values.
' Responsibilities: Narrow and wide values, slash parity and legacy escape mode.
' This file intentionally does NOT apply the linter's advice to user source.
#Lang "fblite"

Dim As String OriginalText = !"bar\'s"
Dim As String RevisedText = !"bar's"
If OriginalText <> RevisedText Then End 1
Dim As String BackslashText = !"bar\\'s"
If BackslashText <> $"bar\'s" Then End 2
If BackslashText = OriginalText Then End 3
Dim As String OddText = !"bar\\\'s"
If OddText <> BackslashText Then End 4
Dim As String NumericText = !"\039\&h27\&o47\&b100111"
If NumericText <> "''''" Then End 5
Dim As WString * 16 OriginalWide = !"\u0041\'"
Dim As WString * 16 RevisedWide = !"\u0041'"
If OriginalWide <> RevisedWide Then End 6
Option Escape
Dim As String OptionText = "bar\'s"
If OptionText <> RevisedText Then End 7
Dim As String RawText = $"bar\'s"
If RawText <> BackslashText Then End 8
Print "NATIVE_QUOTE_ESCAPE_VALUES=PASS"
' end of quote_escape_runtime.bas
