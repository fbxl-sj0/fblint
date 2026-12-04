' Project: fb-linter regression fixtures
' File: test_underscore_signatures.bas
' Purpose: Check underscore peers within each original compiler-owned signature.
' Responsibilities: Prototypes, special members, callbacks and generated headers.
' This file intentionally does NOT compare unrelated or nested callback slots.
#lang "fb"
Declare Sub ForwardOnly(ByVal item As Integer, ByVal _item As Integer) ' EXPECT: FBL-NAME-005@_item
Type AbstractHolder Extends Object
    Declare Abstract Sub Review(ByVal state As Integer, ByVal _state As Integer) ' EXPECT: FBL-NAME-005@_state
End Type
Type PlainHolder
    StoredValue As Integer
    Declare Constructor(ByVal value As Integer, ByVal _value As Integer) ' EXPECT: FBL-NAME-005@_value
End Type
Constructor PlainHolder(ByVal value As Integer, ByVal _value As Integer) ' EXPECT: FBL-NAME-005@_value
End Constructor
Sub OuterSignature(ByVal callback As Sub(ByVal inner As Integer, ByVal _inner As Integer), _
    ByVal value As Integer, ByVal _value As Integer) ' EXPECT: FBL-NAME-005@_value
End Sub
Sub ArraySignature(values() As Integer, _values() As Integer) ' EXPECT: FBL-NAME-005@_values
End Sub
Declare Sub DifferentNames(ByVal plain As Integer, ByVal _plain As Integer) ' EXPECT: FBL-NAME-005@_plain
Sub DifferentNames(ByVal firstValue As Integer, ByVal secondValue As Integer)
End Sub
Declare Sub GeneratedActual(ByVal firstValue As Integer, ByVal secondValue As Integer)
#macro EMIT_BODY()
Sub GeneratedActual(ByVal value As Integer, ByVal _value As Integer)
#endmacro
EMIT_BODY() ' EXPECT: FBL-NAME-005@EMIT_BODY
End Sub
Extern "c"
    Declare Sub ForeignNames Alias "foreign_names" (ByVal value As Integer, ByVal _value As Integer)
End Extern
Sub NoPeers(ByVal _first As Integer, ByVal secondValue As Integer)
End Sub
' end of test_underscore_signatures.bas
