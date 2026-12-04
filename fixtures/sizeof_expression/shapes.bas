' Project: fb-linter sizeof expression controls
' File: shapes.bas
' Purpose: Exercise pointer intent, qualifiers and wide literal boundaries.
' Responsibilities: Exact syntax and type cases independent of runtime state.
' This file intentionally does NOT evaluate its pointer inputs.
Type RecordItem
    value As Long
End Type
Type OtherItem
    value As Long
End Type
Declare Function IntegerFunction() As Integer
Sub Cases(ByVal pairPointer As RecordItem Ptr Ptr, ByVal pointerValue As RecordItem Ptr, ByVal count As Integer)
    Dim result As Double
    Dim pointerArray(0 To 1) As RecordItem Ptr
    Dim constantPointer As Const RecordItem Ptr
    Dim otherPointer As OtherItem Ptr
    result = SizeOf(pairPointer[0]) ' quiet-zero-pointer-index
    result = SizeOf(pairPointer[1]) ' warn-nonzero-pointer-index
    result = SizeOf(*pairPointer) ' quiet-explicit-dereference
    result = SizeOf(pointerArray(0)) ' quiet-zero-array-index
    result = SizeOf(pointerArray(1)) ' warn-nonzero-array-index
    result = SizeOf(constantPointer) / SizeOf(RecordItem) ' warn-qualified-pointer-ratio-plus-native
    result = SizeOf(pointerValue) / SizeOf(OtherItem) ' warn-native-pointer-only
    result = SizeOf(CPtr(RecordItem Ptr, pointerValue)) ' warn-explicit-record-pointer-expression
    result = SizeOf(IntegerFunction()) ' quiet-default-integer-call-option
    result = SizeOf(&H8000000000000000ULL) ' warn-large-integer-literal
    If SizeOf(RecordItem) <= 0 Then result = 1 ' warn-less-or-equal
    If 0 >= SizeOf(RecordItem) Then result = 1 ' warn-greater-or-equal
    If SizeOf(RecordItem) < &H80000 Then result = 1 ' quiet-threshold-boundary
    If SizeOf(RecordItem) < &H8000000000000000ULL Then result = 1 ' warn-large-comparison
    result = SizeOf(CInt(5)) ' quiet-explicit-cast-constant
    result = SizeOf(-(0)) ' warn-unary-zero-policy
    result = SizeOf(0 + 0) ' warn-binary-zero-policy
    result = SizeOf(Integer<128>) * SizeOf(Long) ' warn-wide-type-product
End Sub
' end of shapes.bas
