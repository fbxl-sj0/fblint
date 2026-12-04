' Project: fb-linter naming regression fixtures
' File: ambiguous-macros.bas
' Purpose: Exercise ambiguous names without physical declaration name ranges.
' Responsibilities: Native binding kinds, original formals and inactive controls.
' This file intentionally does NOT treat fields, enums or aliases as class names.
#lang "fb"

#define EMIT_VARIABLE Dim i As Integer
EMIT_VARIABLE ' EXPECT: FBL-NAME-001@EMIT_VARIABLE

#macro EMIT_TYPE()
Type o
    l As Integer
End Type
#endmacro
EMIT_TYPE() ' EXPECT: FBL-NAME-002@EMIT_TYPE

#macro EMIT_FUNCTION()
Function l() As Integer
    Return 1
End Function
#endmacro
EMIT_FUNCTION() ' EXPECT: FBL-NAME-003@EMIT_FUNCTION

#define EMIT_FORMALS Declare Sub OriginalFormals(ByVal I As Integer, ByVal O As Integer)
EMIT_FORMALS ' EXPECT: FBL-NAME-001@EMIT_FORMALS; EXPECT: FBL-NAME-001@EMIT_FORMALS
Sub OriginalFormals(ByVal firstValue As Integer, ByVal secondValue As Integer)
End Sub

Namespace LongNames
    Type I As Integer
    Enum O Explicit
        L
    End Enum
    Type NormalType
        i As Integer
        Declare Sub O() ' EXPECT: FBL-NAME-003@O
    End Type
    Sub NormalType.O() ' EXPECT: FBL-NAME-003@O
    End Sub
End Namespace

#if 0
Dim L As Integer
Type I
    payload As Integer
End Type
#endif

' end of ambiguous-macros.bas
