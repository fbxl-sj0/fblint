' Project: fb-linter assignment regressions
' File: test_assignment_edges.bas
' Purpose: Check indexing, scope, property calls and exact warning exclusions.
' Responsibilities: Positive built-in places and effectful or distinct paths.
' This file intentionally does NOT execute the fixtures or infer aliasing.

#Lang "fb"

Type PropertyRecord
    Stored As Integer
    Declare Property Value() As Integer
    Declare Property Value(ByVal NewValue As Integer)
End Type
Property PropertyRecord.Value() As Integer
    Return Stored
End Property
Property PropertyRecord.Value(ByVal NewValue As Integer)
    Stored = NewValue
End Property

Namespace OuterNames
    Dim Shared Counter As Integer
End Namespace

Sub CheckEdges()
    Dim Counter As Integer
    Dim Values(0 To 3) As Integer
    Dim DynamicValues() As Integer
    ReDim DynamicValues(0 To 3)
    Dim ValuePointer As Integer Ptr = @Counter
    Dim TextValue As String
    Dim RecordValue As PropertyRecord

    ValuePointer[1] = ValuePointer[1]
    TextValue[0] = TextValue[0]
    DynamicValues(1) = DynamicValues(1)
    Values(-1 + 2) = Values(1)
    Values(CInt(1)) = Values(1)
    Counter => Counter
    If Counter > 0 Then Counter = Counter Else Counter = Counter
    Scope
        Dim Counter As Integer
        Counter = Counter
        OuterNames.Counter = Counter
    End Scope
    Counter = Counter ' fblint: disable-line FBL-ASSIGN-005 intentional regression
    ' fblint: disable-next-line FBL-ASSIGN-005 intentional regression
    Counter = Counter

    RecordValue.Value = RecordValue.Value
    ValuePointer[0] = ValuePointer[1]
    TextValue[0] = TextValue[1]
    DynamicValues(0) = DynamicValues(1)
    Values(Counter + 1) = Values(Counter + 2)
    Values(Counter - 1) = Values(1 - Counter)
End Sub

#Define CopyCounter(x) x = x
Dim MacroCounter As Integer
CopyCounter(MacroCounter)
#If 0
    MissingVariable = MissingVariable
#EndIf

' end of test_assignment_edges.bas
