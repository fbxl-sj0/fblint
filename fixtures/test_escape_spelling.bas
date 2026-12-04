' Project: fb-linter escape spelling controls
' File: test_escape_spelling.bas
' Purpose: Contrast suspicious spellings with actual accepted literal forms.
' Responsibilities: Independent octal and unknown sites, folding and macro origins.
' This file intentionally does NOT infer programmer intent or contain safe fixes.
#Lang "fb"

Dim As String OctalText = !"\033[1m" ' OCTAL@27
Dim As String ZeroText = !"\00\000" ' OCTAL@26
Dim As String DecimalText = !"\27\09\8\0"
Dim As String BasesText = !"\&o33\&O33\&h1B\&H1B\x1B\X1B\&b11011\&B11011"
Dim As String UnknownText = !"\q\.\_" ' UNKNOWN@29
Dim As String CapitalText = !"\N\R\T\L" ' UNKNOWN@29
Dim As String InvalidBase = !"\&q" ' UNKNOWN@29
Dim As String NamedText = !"\r\l\n\t\b\a\f\v\'\""
Dim As String EvenSlashes = !"\\033\\q"
Dim As String OddSlashes = !"\\\033\\\q" ' OCTAL@28 UNKNOWN@28
Dim As String RawText = $"\033\q"
Dim As String PlainText = "\033\q"
Dim As String JoinedText = $"\033" !"\033" "\q" !"\q" ' OCTAL@36 UNKNOWN@49
Dim As WString * 20 UnicodeText = !"\u0030\U00000030\q" ' UNKNOWN@35
Dim As String ContinuedText = _
    !"\033\q" ' OCTAL@5 UNKNOWN@5
#Define SPELLING_TOKEN !"\033\q"
Dim As String MacroText = SPELLING_TOKEN ' OCTAL@27 UNKNOWN@27
#Define SPELLING_ARGUMENT(x) (x)
Dim As String ArgumentText = SPELLING_ARGUMENT(!"\033\q") ' OCTAL@30 UNKNOWN@30
#If 0
    Print !"\033\q"
#EndIf
' !"\033\q" is only comment prose.
Print OctalText; ZeroText; DecimalText; BasesText; UnknownText; CapitalText; InvalidBase
Print NamedText; EvenSlashes; OddSlashes; RawText; PlainText; JoinedText; UnicodeText
Print ContinuedText; MacroText; ArgumentText
' end of test_escape_spelling.bas
