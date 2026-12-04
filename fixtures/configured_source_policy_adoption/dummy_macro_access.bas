' Project: fb-linter shared macro consumer regression
' File: dummy_macro_access.bas
' Purpose: Distinguish reads, writes and escapes in generated local uses.
' Responsibilities: Independent naming sites and macro role coverage.
' This file intentionally does NOT execute the subjects.
#Lang "fb"
#Define READ_VALUE(Value) Print Value
#Define WRITE_VALUE(Value) Value = 1
#Define CHANGE_VALUE(Value) Value += 1
#Define ESCAPE_VALUE(Value) Touch(Value)
Private Sub Touch(ByRef Value As Long)
    Value = 1
End Sub
Private Sub Subject()
    Dim _read_value As Long ' DUMMY-USE: read
    Dim _write_value As Long
    Dim _changed_value As Long ' DUMMY-USE: read-write
    Dim _escaped_value As Long ' DUMMY-USE: byref
    READ_VALUE(_read_value)
    WRITE_VALUE(_write_value)
    CHANGE_VALUE(_changed_value)
    ESCAPE_VALUE(_escaped_value)
End Sub
' end of dummy_macro_access.bas
