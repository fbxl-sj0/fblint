''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_enum_initializer_style_unsafe.bas
''
'' Purpose:
''
''     Verify that inconsistent explicit enum-member initialization is reported.
''
'' Responsibilities:
''
''     - cover implicit values followed by an explicit value
''     - cover explicit values mixed with later implicit members
''
'' This file intentionally does NOT contain:
''
''     - enums with no explicit values
''     - enums with only the first or every value explicitly initialized
''

#lang "fb"

Enum ExplicitAfterImplicit ' EXPECT: FBL-ENUM-001
    FirstMember
    SecondMember = 1
End Enum

Enum MixedExplicitAndImplicit ' EXPECT: FBL-ENUM-001
    FirstMember = 0
    SecondMember
    ThirdMember = 2
End Enum

'' end of test_enum_initializer_style_unsafe.bas
