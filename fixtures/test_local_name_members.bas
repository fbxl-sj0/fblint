' Project: fb-linter naming regression fixtures
' File: test_local_name_members.bas
' Purpose: Exercise local names in the native special member procedure kinds.
' Responsibilities: Constructors, destructors, property getters and LET operators.
' This file intentionally does NOT implement a useful runtime object.
#Lang "fb"

Type Counter
    value As Integer
    Declare Constructor()
    Declare Destructor()
    Declare Property Item() As Integer
    Declare Operator Let(ByRef other As Counter)
End Type

Constructor Counter()
    Dim ConstructorCase As Integer
End Constructor
Destructor Counter()
    Dim DestructorCase As Integer
End Destructor
Property Counter.Item() As Integer
    Dim GetterCase As Integer
    Return 0
End Property
Operator Counter.Let(ByRef other As Counter)
    Dim OperatorCase As Integer
End Operator

' end of test_local_name_members.bas
