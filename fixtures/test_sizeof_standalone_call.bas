' Project: fb-linter size-query qualification
' File: test_sizeof_standalone_call.bas
' Purpose: Check pointer-size diagnostics in a standalone call argument.
' Responsibilities: One pointer query and one explicit type-size control.
' This file intentionally does not dereference the pointer.
Sub AcceptSize(ByVal value As UInteger)
End Sub
Dim pointerValue As Integer Ptr
AcceptSize(SizeOf(pointerValue))
AcceptSize(SizeOf(Integer))
' end of test_sizeof_standalone_call.bas
