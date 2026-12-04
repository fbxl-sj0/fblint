' Project: fb-linter regression tests
' File: test_copy_included.bi
' Purpose: Check copy-body suppression and identity in included source.
' Responsibilities: A compiler-proved write with an explicit local suppression.
' This file intentionally does NOT define executable module entry code.

#Pragma Once
Type IncludedCopyValue
    Value As Long
    Declare Constructor(ByRef InputValue As IncludedCopyValue)
End Type
' Deliberate diagnostic control, not a recommended implementation.
' fblint: disable-next-line FBL-CTOR-002
Constructor IncludedCopyValue(ByRef InputValue As IncludedCopyValue) ' SUPPRESSED: FBL-CTOR-002
    InputValue.Value += 1
    This.Value = InputValue.Value
End Constructor
' end of test_copy_included.bi
