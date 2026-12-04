' Project: fb-linter semantic reader fixtures
' File: test_string_mid_receipts.bas
' Purpose: Retain narrow and wide MID parser receipts and runtime selections.
' Responsibilities: Dynamic inputs, explicit/omitted lengths and typed results.
' This file intentionally does NOT call its private probe or execute unsafe input.
#Lang "fb"

Private Sub Probe(ByRef NarrowText As String, ByVal WideText As WString Ptr)
    Dim NarrowSlice As String = Mid(NarrowText, 2, 4)
    Dim WideSlice As WString * 16
    WideSlice = Mid(*WideText, 2, 4)
    WideSlice = Mid(*WideText, 2)
End Sub

' end of test_string_mid_receipts.bas
