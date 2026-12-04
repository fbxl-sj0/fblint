' Project: fb-linter current native type coverage
' File: late_current_scalar_types.bas
' Purpose: Check late-initialization advice across current scalar string types.
' Responsibilities: Independent wide integer and managed-string boundaries.
' This file intentionally does NOT execute its sampled assignments.
Sub Review(ByVal SignedInput As Integer<128>, ByVal UnsignedInput As UInteger<128>, _
    ByVal NarrowInput As Long, ByRef TextInput As String, ByRef UnicodeInput As UString)
    Dim SignedResult As Integer<128> ' LATE_CURRENT: SignedResult
    SignedResult = SignedInput
    Print CInt(SignedResult)
    Dim UnsignedResult As UInteger<128> ' LATE_CURRENT: UnsignedResult
    UnsignedResult = UnsignedInput
    Print CUInt(UnsignedResult)
    Dim NarrowResult As Long ' LATE_CURRENT: NarrowResult
    NarrowResult = NarrowInput
    Print NarrowResult
    Dim TextResult As String ' LATE_CURRENT: TextResult
    TextResult = TextInput
    Print TextResult
    Dim UnicodeResult As UString ' LATE_CURRENT: UnicodeResult
    UnicodeResult = UnicodeInput
    Print UnicodeResult
End Sub
' end of late_current_scalar_types.bas
