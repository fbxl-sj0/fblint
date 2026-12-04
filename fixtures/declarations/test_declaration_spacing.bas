' Project: fb-linter declaration-policy tests
' File: test_declaration_spacing.bas
' Purpose: Keep aggregate ownership independent of whitespace spelling.
' Responsibilities: Nested END statements and parent visibility controls.
' This file intentionally does NOT replace compiler declaration ownership.
#Lang "fb"

Type SpacedHolder
    Public:
    FirstValue As Long
    Type Nested
        Private:
        InnerValue As Long
    End     Type
    Public: ' EXPECT: FBL-DECL-029@Public
    Type AnotherNested
        Public:
        InnerValue As Long
    End     Type
    Private:
    PrivateValue As Long
    Union
        Type
            NestedValue As Long
        End     Type
        AlternativeValue As Long
    End     Union
    Private: ' EXPECT: FBL-DECL-029@Private
    Public:
    Union
        OneValue As Long
        TwoValue As Long
    End     Union
    Public: ' EXPECT: FBL-DECL-029@Public
End Type
' end of test_declaration_spacing.bas
