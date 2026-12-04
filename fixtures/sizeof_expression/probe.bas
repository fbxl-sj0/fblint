' Project: fb-linter sizeof expression controls
' File: probe.bas
' Purpose: Distinguish native size expressions from element counts.
' Responsibilities: Original query operands, arithmetic and intent boundaries.
' This file intentionally does NOT execute its pointer arithmetic.
Type Triple
    bytes(0 To 2) As UByte
End Type
Type RecordValue
    value As Integer
End Type
Sub Cases(ByVal p As Integer Ptr, ByVal q As Integer Ptr, ByVal count As Integer)
    Dim result As Double
    Dim offset As Integer
    Dim values(0 To 3) As Integer
    Dim bytes(0 To 3) As UByte
    Dim recordPointer As RecordValue Ptr
    Dim recordArray(0 To 3) As Triple
    Dim recordValue As RecordValue
    Dim text As ZString Ptr = @"sample"
    Const extent = 4
    result = SizeOf(p) ' warn-native-pointer
    result = SizeOf(recordPointer + 1) ' warn-record-pointer-expression
    result = SizeOf(text) ' warn-string-pointer
    result = SizeOf(*p) ' quiet-pointee
    result = SizeOf(Integer Ptr) ' quiet-deliberate-pointer-type
    result = SizeOf(values) ' quiet-whole-array
    result = SizeOf(5) ' warn-constant
    result = SizeOf(-5) ' warn-unary-constant
    result = SizeOf(2 + 3) ' warn-binary-constant
    result = SizeOf(extent) ' quiet-named-constant-original-policy
    result = SizeOf(0) ' quiet-zero-portable-idiom
    result = SizeOf(SizeOf(Integer)) ' warn-nested
    result = SizeOf(SizeOf(0)) ' quiet-size-type-idiom
    result = SizeOf(1 + SizeOf(Integer)) ' warn-nested-arithmetic
    result = SizeOf(Integer) * SizeOf(Long) ' warn-multiply
    result = SizeOf(Integer) * (count * SizeOf(Long)) ' warn-nested-multiply
    result = SizeOf(Triple) / SizeOf(Long) ' warn-nonmultiple-ratio
    result = SizeOf(Long) / SizeOf(Long) ' warn-same-type-ratio
    result = SizeOf(p) / SizeOf(Integer) ' warn-pointer-element-ratio
    result = SizeOf(p) / SizeOf(q) ' warn-pointer-pointer-ratio
    result = SizeOf(recordArray) / SizeOf(Long) ' warn-record-element-size-ratio
    result = SizeOf(values) / SizeOf(values(0)) ' quiet-array-element-count
    result = SizeOf(bytes) / SizeOf(bytes(0)) ' quiet-byte-array-count
    If SizeOf(recordValue) > 0 Then result = 1 ' warn-comparison-zero
    If 524289 < SizeOf(recordValue) Then result = 1 ' warn-comparison-large
    If SizeOf(recordValue) = 0 Then result = 1 ' quiet-equality-policy
    If SizeOf(recordValue) > 1 Then result = 1 ' quiet-normal-bound
    p = p + SizeOf(Integer) ' warn-double-scaling
    p += count * SizeOf(Integer) ' warn-compound-double-scaling
    p = SizeOf(Integer) + p ' warn-commuted-double-scaling
    p = p + count \ SizeOf(Integer) ' warn-divided-offset-policy
    Dim bytePointer As UByte Ptr
    bytePointer += SizeOf(Integer) ' quiet-one-byte-pointee
    offset = (p - q) / SizeOf(Integer) ' warn-pointer-difference-division
    If p - q = count * SizeOf(Integer) Then result = 1 ' warn-pointer-difference-comparison
    While count < SizeOf(values) ' warn-array-loop
        Exit While
    Wend
    Do While SizeOf(bytes) > count ' quiet-byte-array-loop
        Exit Do
    Loop
    For offset = 0 To SizeOf(values) ' warn-array-for-bound
        Exit For
    Next offset
    result = Len(text) ' quiet-len-pointer-native-policy
End Sub
' end of probe.bas
