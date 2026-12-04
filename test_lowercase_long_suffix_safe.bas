''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_lowercase_long_suffix_safe.bas
''
'' Purpose:
''
''     Protect the source boundaries for lowercase long suffix diagnostics.
''
'' Responsibilities:
''
''     - keep uppercase L and LL integer suffixes quiet
''     - keep ULL suffixes quiet because the upstream check excludes U-first forms
''     - ignore lowercase-looking text in strings and comments
''
'' This file intentionally does NOT contain:
''
''     - lowercase L or LL integer suffixes
''

#lang "fb"

Dim As Long UpperLong = 3L
Dim As LongInt UpperWide = &H4LL
Dim As ULongInt UnsignedWide = &HFFFFFFFFFFFFFFFFull
Print "literal 5l"
' Comment 6l

'' end of test_lowercase_long_suffix_safe.bas
