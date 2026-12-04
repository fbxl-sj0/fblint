' Project: fb-linter native quote spelling controls
' File: test_quote_escapes.bas
' Purpose: Distinguish redundant apostrophe escapes from literal backslashes.
' Responsibilities: Accepted string forms, joined tokens and macro origins.
' This file intentionally does NOT contain automatic source repairs.
#Lang "fb"

Dim As String QuotedText = !"bar\'s" ' QUOTE@28
Dim As String RepeatedText = !"\'one\'two" ' QUOTE@30
Dim As String EvenSlashes = !"bar\\'s"
Dim As String OddSlashes = !"bar\\\'s" ' QUOTE@28
Dim As String PlainText = "bar\'s"
Dim As String RawText = $"bar\'s"
Dim As String DoubleQuote = !"a\"b"
Dim As String JoinedText = $"a\'" !"b\'" "c\'" !"d\'" ' QUOTE@35 QUOTE@48
Dim As String NumericText = !"\039\&h27\&o47\&b100111"
Dim As WString * 20 WideText = !"\u0027\'" ' QUOTE@32
Dim As String ContinuedText = _
    !"continued\'" ' QUOTE@5
#Define QUOTED_LITERAL !"macro\'"
Dim As String MacroText = QUOTED_LITERAL ' QUOTE@27
#Define QUOTED_ARGUMENT(x) (x)
Dim As String ArgumentText = QUOTED_ARGUMENT(!"arg\'") ' QUOTE@30
#If 0
    Dim As String InactiveText = !"inactive\'"
#EndIf
' !"comment\'" is not an expression.
Print QuotedText; RepeatedText; EvenSlashes; OddSlashes; PlainText; RawText; DoubleQuote
Print JoinedText; NumericText; WideText; ContinuedText; MacroText; ArgumentText
' end of test_quote_escapes.bas
