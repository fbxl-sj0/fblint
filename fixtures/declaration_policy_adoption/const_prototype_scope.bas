' Project: fb-linter source signature qualification
' File: const_prototype_scope.bas
' Purpose: Keep source-only result qualifiers visible without requiring bodies.
' Responsibilities: Prototypes, aliases, pointer levels, callbacks and deduplication.
' This file intentionally does NOT call or link unresolved inspection routines.
#lang "fb"

Type ConstNumber As Const Long
Declare Function StandaloneValue() As Const Long ' EXPECT-CONST: StandaloneValue
Declare Function AliasValue() As ConstNumber ' EXPECT-CONST: AliasValue
Declare Function ConstPointer() As Long Const Ptr ' EXPECT-CONST: ConstPointer
Declare Function ConstPointee() As Const Long Ptr
Declare Function ReferenceValue() ByRef As Const Long
Type Callback As Function() As Const Long
Type Receiver
 payload As Long
 Declare Function MemberValue() As Const Long ' EXPECT-CONST: MemberValue
 Declare Function MemberReference() ByRef As Const Long
End Type
Declare Function DefinedValue() As Const Long
Function DefinedValue() As Const Long ' EXPECT-CONST: DefinedValue
 Return 1
End Function
' end of const_prototype_scope.bas
