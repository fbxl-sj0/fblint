' Project: fb-linter naming regression fixtures
' File: prototype-macros.bas
' Purpose: Preserve generated names independently of accepted body spellings.
' Responsibilities: Prototype, body and same-expansion signature controls.
' This file intentionally does NOT require these undefined prototypes to link.
#lang "fb"

#define EMIT_PAIR Declare Sub Consuming(ByVal _item As Integer, ByVal item As Integer)
EMIT_PAIR ' EXPECT: FBL-NAME-005@EMIT_PAIR
Sub Consuming(ByVal firstValue As Integer, ByVal secondValue As Integer)
End Sub

#define EMIT_TWO Declare Sub FirstPair(ByVal _value As Integer, ByVal value As Integer) : Declare Sub SecondPair(ByVal other As Integer, ByVal _other As Integer)
EMIT_TWO ' EXPECT: FBL-NAME-005@EMIT_TWO; EXPECT: FBL-NAME-005@EMIT_TWO

' A shared expansion is not a shared signature.
#define EMIT_SEPARATE Declare Sub LeftPair(ByVal _cross As Integer, ByVal farValue As Integer) : Declare Sub RightPair(ByVal closeValue As Integer, ByVal cross As Integer)
EMIT_SEPARATE

Declare Sub RenamePair(ByVal _entry As Integer, ByVal entry As Integer) ' EXPECT: FBL-NAME-005@_entry
Sub RenamePair(ByVal _slot As Integer, ByVal slot As Integer) ' EXPECT: FBL-NAME-005@_slot
End Sub

Declare Sub SeparateHeaders(ByVal _split As Integer, ByVal farValue As Integer)
Sub SeparateHeaders(ByVal closeValue As Integer, ByVal split As Integer)
End Sub

Sub ExtraUnderscores(ByVal __value As Integer, ByVal _value As Integer, ByVal value As Integer) ' EXPECT: FBL-NAME-005@_value
End Sub

Sub NestedCallback(ByVal callback As Sub(ByVal item As Integer, ByVal _item As Integer), _
    ByVal item As Integer, ByVal different As Integer)
End Sub

Extern "c"
    Declare Sub ForeignPair Alias "foreign_pair" (ByVal item As Integer, ByVal _item As Integer)
End Extern

' end of prototype-macros.bas
