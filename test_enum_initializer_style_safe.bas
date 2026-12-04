''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_enum_initializer_style_safe.bas
''
'' Purpose:
''
''     Keep consistent enum-member initialization styles outside the rule.
''
'' Responsibilities:
''
''     - cover no explicit member values
''     - cover only the first member explicitly valued
''     - cover every member explicitly valued
''     - cover comma-separated members
''
'' This file intentionally does NOT contain:
''
''     - enums mixing explicit values after an implicit member
''

#lang "fb"

Enum NoExplicitValues
    FirstMember
    SecondMember
    ThirdMember
End Enum

Enum FirstValueOnly
    FirstMember = 0
    SecondMember
    ThirdMember
End Enum

Enum AllValuesExplicit
    FirstMember = 0, SecondMember = 1
    ThirdMember = 2
End Enum

'' end of test_enum_initializer_style_safe.bas
