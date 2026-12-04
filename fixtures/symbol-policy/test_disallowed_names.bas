' Project: fb-linter regression fixtures
' File: test_disallowed_names.bas
' Purpose: Test exact configured policies on compiler-owned named declarations.
' Responsibilities: Variables, fields, constants, actual formals and expansion.
' This file intentionally does NOT treat prototype-only formals as body names.
#lang "fb"
Namespace PolicyBindings
Dim Shared foo As Integer ' EXPECT: FBL-NAME-008@foo
Dim Shared foobar As Integer
Dim Shared baz(0 To 1) As Integer ' EXPECT: FBL-NAME-008@baz
Namespace ConstantBindings
    Const quux = 1 ' EXPECT: FBL-NAME-008@quux
End Namespace
Type RecordFields
    foo As Integer ' EXPECT: FBL-NAME-008@foo
End Type
Declare Sub PrototypeOnly(ByVal foo As Integer)
Declare Sub RenamedBody(ByVal foo As Integer)
Sub RenamedBody(ByVal readableValue As Integer)
End Sub
Sub ReadBinding(ByVal foo As Integer) ' EXPECT: FBL-NAME-008@foo
    Dim baz As Integer ' EXPECT: FBL-NAME-008@baz
    Scope
        Dim quux As Integer ' EXPECT: FBL-NAME-008@quux
    End Scope
End Sub
#macro EMIT_FORMALS()
Sub ExpandedFormals(ByVal foo As Integer)
#endmacro
EMIT_FORMALS() ' EXPECT: FBL-NAME-008@EMIT_FORMALS
End Sub
#define EMIT_LOCAL Dim foo As Integer
Sub ExpandedLocal()
    EMIT_LOCAL
    Print foo ' EXPECT: FBL-NAME-008@foo
End Sub
Namespace ForeignBindings
    Extern foo Alias "external_foo" As Integer
    Declare Sub ForeignCall Cdecl Alias "foreign_call"(ByVal baz As Integer)
End Namespace
#if 0
Dim Shared foo As Integer
#endif
End Namespace
' end of test_disallowed_names.bas
