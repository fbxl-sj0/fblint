' Project: fb-linter assignment regressions
' File: test_assignment_places.bas
' Purpose: Exercise built-in self-copies across compiler-resolved storage forms.
' Responsibilities: Positive places and distinct or effectful counterexamples.
' This file intentionally does NOT execute unsafe pointers or overload bodies.

#Lang "fb"

Type PlainRecord
    Value As Integer
    Items(0 To 9) As Integer
End Type

Type CustomRecord
    Value As Integer
    Declare Operator Let(ByRef Other As CustomRecord)
End Type

Operator CustomRecord.Let(ByRef Other As CustomRecord)
    This.Value = Other.Value
End Operator

Dim Shared GlobalValue As Integer
Dim Shared GlobalRecord As PlainRecord
GlobalValue = GlobalValue
GlobalRecord.Value = GlobalRecord.Value

Namespace AssignmentNames
    Dim Shared Value As Integer
End Namespace
AssignmentNames.Value = AssignmentNames.Value

Function NextIndex(ByRef Counter As Integer) As Integer
    Counter += 1
    Return Counter
End Function

Sub CheckPlaces(ByRef ReferenceValue As Integer)
    Dim LocalValue As Integer
    Dim IndexValue As Integer
    Dim OtherIndex As Integer
    Dim RecordValue As PlainRecord
    Dim OtherRecord As PlainRecord
    Dim CustomValue As CustomRecord
    Dim Values(0 To 9) As Integer
    Dim Matrix(0 To 3, 0 To 3) As Integer
    Dim TextValue As String
    Dim FixedText As String * 32
    Dim ZeroText As ZString * 32
    Dim WideText As WString * 32
    Dim ValuePointer As Integer Ptr = @LocalValue
    Dim RecordPointer As PlainRecord Ptr = @RecordValue

    LocalValue = LocalValue
    LocalValue = (LocalValue)
    ReferenceValue = ReferenceValue
    TextValue = TextValue
    FixedText = FixedText
    ZeroText = ZeroText
    WideText = WideText
    ValuePointer = ValuePointer
    *ValuePointer = *ValuePointer
    RecordValue = RecordValue
    RecordValue.Value = RecordValue.Value
    RecordPointer->Value = RecordPointer->Value
    Values(3) = Values(1 + 2)
    Values(IndexValue) = Values(IndexValue)
    Values(IndexValue + 2) = Values(2 + IndexValue)
    Matrix(1, 2) = Matrix(1, 2)
    RecordValue.Items(3) = RecordValue.Items(3)
    With RecordValue
        .Value = .Value
    End With
    If LocalValue > 0 Then LocalValue = LocalValue
    LocalValue = _
        LocalValue
    CopyLabel: LocalValue = LocalValue
    LocalValue = LocalValue: ReferenceValue = ReferenceValue

    LocalValue = ReferenceValue
    RecordValue.Value = OtherRecord.Value
    Values(1) = Values(2)
    Values(IndexValue) = Values(OtherIndex)
    Matrix(1, 2) = Matrix(2, 1)
    Values(NextIndex(IndexValue)) = Values(NextIndex(IndexValue))
    CustomValue = CustomValue
    LocalValue += LocalValue
End Sub

' end of test_assignment_places.bas
