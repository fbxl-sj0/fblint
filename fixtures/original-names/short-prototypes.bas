' Project: fb-linter naming regression fixtures
' File: short-prototypes.bas
' Purpose: Preserve short generated prototype names after body merging.
' Responsibilities: Original declarations, independent bodies and allowlists.
' This file intentionally does NOT test clang-tidy per-kind length settings.
#lang "fb"

#define EMIT_SHORT Declare Sub OriginalShort(ByVal a As Integer, ByVal b As Integer)
EMIT_SHORT ' EXPECT: FBL-NAME-006@EMIT_SHORT; EXPECT: FBL-NAME-006@EMIT_SHORT
Sub OriginalShort(ByVal firstValue As Integer, ByVal secondValue As Integer)
End Sub

Declare Sub PhysicalShort(ByVal c As Integer) ' EXPECT: FBL-NAME-006@c
#macro EMIT_BODY()
Sub PhysicalShort(ByVal d As Integer)
#endmacro
EMIT_BODY() ' EXPECT: FBL-NAME-006@EMIT_BODY
End Sub

Declare Sub LongOnly(ByVal namedValue As Integer)
#define EMIT_UNNAMED Declare Sub UnnamedFormals(ByVal As Integer, ByVal As String)
EMIT_UNNAMED

Sub CallbackType(ByVal callback As Sub(ByVal a As Integer, ByVal b As Integer))
End Sub

' end of short-prototypes.bas
