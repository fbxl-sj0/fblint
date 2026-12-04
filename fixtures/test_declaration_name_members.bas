' Project: fb-linter declaration naming regression
' File: test_declaration_name_members.bas
' Purpose: Separate grammar-controlled member names from named arguments.
' Responsibilities: Constructor, destructor, getter, setter and LET signatures.
' This file intentionally does NOT implement a useful runtime object.
#Lang "fb"

Type GoodRecord
    value As Integer
    Declare Constructor(ByVal ConstructorCase As Integer = 0)
    Declare Destructor()
    Declare Property Item(ByVal IndexCase As Integer) As Integer
    Declare Property Item(ByVal IndexCase As Integer, ByVal ValueCase As Integer)
    Declare Operator Let(ByRef OtherCase As GoodRecord)
End Type

Constructor GoodRecord(ByVal constructor_case As Integer)
End Constructor
Destructor GoodRecord()
End Destructor
Property GoodRecord.Item(ByVal index_case As Integer) As Integer
    Return 0
End Property
Property GoodRecord.Item(ByVal index_case As Integer, ByVal value_case As Integer)
End Property
Operator GoodRecord.Let(ByRef other_case As GoodRecord)
End Operator

' end of test_declaration_name_members.bas
