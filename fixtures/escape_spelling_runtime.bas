' Project: fb-linter escape behavior controls
' File: escape_spelling_runtime.bas
' Purpose: Prove the values behind decimal and unknown escape advice.
' Responsibilities: Native narrow/wide values, numeric widths and effective modes.
' This file intentionally does NOT rewrite source or emulate compiler escaping.
#Lang "fblite"

Dim As String DecimalText = !"\033"
Dim As String OctalText = !"\&o33"
If Asc(DecimalText) <> 33 OrElse Asc(OctalText) <> 27 Then End 1
If !"\q\.\_\N" <> "q._N" Then End 2
If !"\\033\\q" <> $"\033\q" Then End 3
If !"\\\033\\\q" <> (Chr(92) + Chr(33) + Chr(92) + "q") Then End 4
If !"\12345" <> (Chr(123) + "45") Then End 5
If !"\&h1234" <> (Chr(18) + "34") Then End 9
If !"\&o1234" <> (Chr(83) + "4") Then End 10
If !"\&b000000011" <> (Chr(1) + "1") Then End 11
Dim As WString * 16 WideDecimal = !"\u0041\033"
If WideDecimal[1] <> 33 Then End 6
Option Escape
If "\033\q" <> (Chr(33) + "q") Then End 7
If $"\033\q" <> (Chr(92) + "033" + Chr(92) + "q") Then End 8
Print "NATIVE_ESCAPE_SPELLING_VALUES=PASS"
' end of escape_spelling_runtime.bas
