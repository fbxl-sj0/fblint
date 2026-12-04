/'
    Project: fb-linter tests
    -----------------------

    File: test_deref_addrof.bas

    Purpose:

        Exercise the compiler-confirmed redundant address/dereference
        inspection and its pointer, array, field, and text boundaries.

    Responsibilities:

        - provide a direct scalar-variable positive case
        - cover the same storage through pointer, array, field and ByRef forms
        - keep unrelated pointer reads, string text and comments quiet

    This file intentionally does NOT contain linter implementation code.
'/

#lang "fb"

Type DerefAddrofRecord
    Value As Long
End Type

Sub DerefAddrofCheck()
    Dim As Long ScalarValue = 10
    Dim As Long RedundantRead = *(@ScalarValue) ' EXPECT: FBL-PTR-031
    Dim As Long SpacedRedundantRead = * ( @ ScalarValue ) ' EXPECT: FBL-PTR-031

    Dim As Long Ptr ValuePointer = @ScalarValue
    Dim As Long PointerRead = *ValuePointer
    Dim As Long Ptr PointerAddressRead = *(@ValuePointer) ' EXPECT: FBL-PTR-031

    Dim As Long Values(0 To 1)
    Dim As Long ArrayRead = *(@Values(0)) ' EXPECT: FBL-PTR-031

    Dim As DerefAddrofRecord RecordValue
    Dim As Long FieldRead = *(@RecordValue.Value) ' EXPECT: FBL-PTR-031

    Print RedundantRead, SpacedRedundantRead
    Print PointerRead, PointerAddressRead
    Print ArrayRead, FieldRead

    Dim As String TextValue = "*(@ScalarValue)"
    Print TextValue
    Print *(@ScalarValue) ' EXPECT: FBL-PTR-031
    ' *(@ScalarValue) is only a comment here.
End Sub

Sub DerefAddrofParameterCheck(ByRef ParameterValue As Long)
    Dim As Long RedundantParameterRead = *(@ParameterValue) ' EXPECT: FBL-PTR-031
    Print RedundantParameterRead
End Sub

DerefAddrofCheck
DerefAddrofParameterCheck(10)

' end of test_deref_addrof.bas
