''
'' Project: FBLint regression fixtures
'' -----------------------------------
''
'' File: test_mixed_case_hex_literals.bas
''
'' Purpose:
''
''     Verify consistent letter casing in FreeBASIC hexadecimal literals.
''
'' Responsibilities:
''
''     - report only hexadecimal digits that mix uppercase and lowercase
''     - ignore literal-looking text in strings, comments, and REM statements
''     - preserve adjacent identifier and type-suffix token boundaries
''
'' This file intentionally does NOT contain:
''
''     - compiler semantic-model requirements
''     - hexadecimal digit-grouping syntax, which FreeBASIC does not support
''

#lang "fb"

Dim As UInteger UpperDigits = &HDEADBEEF
Dim As UInteger LowerDigits = &hdeadbeef
Dim As UInteger PrefixCaseOnly = &Hdeadbeef
Dim As UInteger DecimalDigits = 123456
Dim As UInteger MixedOne = &hDEad ' EXPECT: FBL-STYLE-003
Dim As UInteger MixedTwo = &HbeEF ' EXPECT: FBL-STYLE-003
Dim As UInteger MixedSuffix = &hAaUL ' EXPECT: FBL-STYLE-003
Dim As UInteger Adjacent = 1 + &H00abCd ' EXPECT: FBL-STYLE-003
Dim As UInteger NumericSuffix = &H1a&
Print "&hDEad"
Print !"&HbeEF"
Print "safe" ' &hDEad
/' &HbeEF '/
REM Print &hDEad

'' end of test_mixed_case_hex_literals.bas
