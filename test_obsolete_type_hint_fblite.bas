' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_obsolete_type_hint_fblite.bas
'
' Purpose:
'
'     Exercise compiler-supported BASIC type suffixes in an explicit
'     FreeBASIC legacy dialect.
'
' Responsibilities:
'
'     - cover declaration suffixes for each supported scalar hint
'     - keep initializer and comment text from looking like declarations
'
' This file intentionally does NOT contain:
'
'     - command-line-only dialect selection
'     - modern fb suffix syntax
'     - runtime test harness logic

#lang "fblite"
Option Explicit

Dim LegacyText$ ' EXPECT: FBL-DECL-002
Dim LegacyCount% ' EXPECT: FBL-DECL-002
Dim LegacyLong& ' EXPECT: FBL-DECL-002
Dim LegacySingle! ' EXPECT: FBL-DECL-002
Dim LegacyDouble# ' EXPECT: FBL-DECL-002
Const ArrayBound% = 4 ' EXPECT: FBL-DECL-002
Dim Values(0 To ArrayBound%) As Integer ' EXPECT: FBL-DECL-002
Dim HexValue As ULong = &h7FF0000ull
Dim PlainText As String ' A comment with a fake name$ is not a declaration.

LegacyText$ = "string" ' EXPECT: FBL-DECL-002
LegacyCount% = 1 ' EXPECT: FBL-DECL-002
LegacyLong& = 2 ' EXPECT: FBL-DECL-002
LegacySingle! = 3 ' EXPECT: FBL-DECL-002
LegacyDouble# = 4 ' EXPECT: FBL-DECL-002
PlainText = "suffix$"
Values(0) = 5

Print LegacyText$; LegacyCount%; LegacyLong&; LegacySingle!; _ ' EXPECT: FBL-DECL-002 x4
    LegacyDouble#; HexValue; PlainText; Values(0) ' EXPECT: FBL-DECL-002

' end of test_obsolete_type_hint_fblite.bas
