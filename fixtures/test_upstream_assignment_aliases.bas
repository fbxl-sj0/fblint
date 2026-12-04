' Project: fb-linter upstream assignment qualification
' File: test_upstream_assignment_aliases.bas
' Purpose: Cover direct upstream examples and FreeBASIC-specific quiet boundaries.
' Responsibilities: Original string operations, numeric order and temporary lifetime.
' This file intentionally does NOT execute unchecked pointer or alias examples.
#Lang "fb"

Sub OriginalStringSwap()
    Dim As String first_value, second_value
    Dim saved_value As String = first_value
    first_value = second_value
    second_value = saved_value ' EXPECT-SWAP
End Sub

Sub RequiredTemporaryValue()
    Dim As String first_value, second_value, saved_value
    saved_value = first_value
    first_value = second_value
    second_value = saved_value
    Print saved_value
End Sub

Sub BuiltinReassignment()
    Dim As String text_value, suffix_value
    text_value = text_value + suffix_value ' EXPECT-COPY
    text_value = (text_value) & (suffix_value + "!") ' EXPECT-COPY
    text_value = "before-" + text_value
    Dim fixed_value As String * 16
    fixed_value = fixed_value + suffix_value ' EXPECT-COPY
    Dim As WString * 16 wide_value, wide_suffix
    wide_value = wide_value + wide_suffix ' EXPECT-COPY
    Dim As Long count_value
    count_value = 1 + count_value ' EXPECT-COPY
    count_value = 32 - count_value
    count_value = count_value + count_value
    Dim As Double real_value
    real_value = 1.0 + real_value ' EXPECT-COPY
    Dim As Double real_other
    real_value = real_other + real_value
End Sub

Type AssignmentRecord
    value As Long
End Type

Sub ReceiverIdentity()
    Dim As AssignmentRecord first_record, second_record
    first_record.value = first_record.value + second_record.value ' EXPECT-COPY
    first_record.value = second_record.value + 1
End Sub

Sub EarlierTemporaryReference()
    Dim As Long first_value, second_value, saved_value
    Print saved_value
    saved_value = first_value
    first_value = second_value
    second_value = saved_value
End Sub

' end of test_upstream_assignment_aliases.bas
