' Project: fb-linter regression fixtures
' File: test_generated_items.bas
' Purpose: Check canonical names when macro expansion has no declaration span.
' Responsibilities: Namespaces, constants, enums, fields, aliases and procedures.
' This file intentionally does NOT invent source positions for expanded names.
#lang "fb"
#macro EMIT_ITEMS()
Namespace q ' EXPECT-ROOT: FBL-NAME-006@q
    Const a = 1 ' EXPECT-ROOT: FBL-NAME-006@a
    Enum b ' EXPECT-ROOT: FBL-NAME-006@b
        c ' EXPECT-ROOT: FBL-NAME-006@c
    End Enum
    Type d ' EXPECT-ROOT: FBL-NAME-006@d
        e As Integer ' EXPECT-ROOT: FBL-NAME-006@e
    End Type
    Type f As d ' EXPECT-ROOT: FBL-NAME-006@f
    Type r As Integer ' EXPECT-ROOT: FBL-NAME-006@r
    Declare Sub g(ByVal h As Integer)
    Sub g(ByVal h As Integer)
    End Sub
End Namespace
#endmacro
EMIT_ITEMS() ' EXPECT: FBL-NAME-006@EMIT_ITEMS; EXPECT: FBL-NAME-006@EMIT_ITEMS
' end of test_generated_items.bas
