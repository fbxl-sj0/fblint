''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_lowercase_long_suffix_unsafe.bas
''
'' Purpose:
''
''     Verify that lowercase long integer literal suffixes are reported.
''
'' Responsibilities:
''
''     - cover decimal and hexadecimal long suffixes
''     - keep uppercase and unsigned suffixes out of the finding set
''     - keep literals in strings and comments out of the finding set
''
'' This file intentionally does NOT contain:
''
''     - floating-point literal suffixes
''     - compiler semantic-model requirements
''

#lang "fb"

Dim As Long ShortLong = 1l ' EXPECT: FBL-STYLE-002
Dim As LongInt WideLong = &H2ll ' EXPECT: FBL-STYLE-002
Dim As ULongInt UnsignedWide = &HFFull
Dim As Long UpperLong = 3L
Dim As LongInt UpperWide = &H4LL
Print "literal 5l"
' Comment 6l

'' end of test_lowercase_long_suffix_unsafe.bas
