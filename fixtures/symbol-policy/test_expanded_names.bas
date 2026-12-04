' Project: fb-linter regression fixtures
' File: test_expanded_names.bas
' Purpose: Check active macro names and compiler-owned expanded bindings.
' Responsibilities: Undefinition, inactive text, unused locals and formal slots.
' This file intentionally does NOT use spelling as evidence of a declaration.
#lang "fb"
#define A 1 ' EXPECT: FBL-NAME-006@A
#define q(v) ((v) + 1) ' EXPECT: FBL-NAME-006@q
#macro b(x) ' EXPECT: FBL-NAME-006@b
    Print x
#endmacro
#define DECLARE_SHORT Dim c As Integer
Sub ExpandedBindings()
    DECLARE_SHORT
    Dim As Integer d, e, f, g ' EXPECT: FBL-NAME-006@d; EXPECT: FBL-NAME-006@e; EXPECT: FBL-NAME-006@f; EXPECT: FBL-NAME-006@g; EXPECT: FBL-NAME-007@d
    Print c, d, e, f, g ' EXPECT: FBL-NAME-006@c
End Sub
Print q(A)
b(2)
#undef A
#undef q
#undef b
#macro EMIT_HEADER()
Sub GeneratedFormals(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer, _
    ByVal d As Integer, ByVal e As Integer, ByVal _1 As Integer)
#endmacro
EMIT_HEADER() ' EXPECT: FBL-NAME-007@EMIT_HEADER; EXPECT: FBL-NAME-004@EMIT_HEADER; EXPECT: FBL-NAME-006@EMIT_HEADER; EXPECT: FBL-NAME-006@EMIT_HEADER; EXPECT: FBL-NAME-006@EMIT_HEADER; EXPECT: FBL-NAME-006@EMIT_HEADER; EXPECT: FBL-NAME-006@EMIT_HEADER
End Sub
#if 0
#define h 3
#endif
' end of test_expanded_names.bas
