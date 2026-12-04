' Project: fb-linter result type regression fixtures
' File: modern_methods.bas
' Purpose: Verify valid modern signatures and intentionally result-free methods.
' Responsibilities: Static/instance functions, special methods and properties.
' This file intentionally does NOT omit a required modern result declaration.
#Lang "fb"
Type ResultMethods
    member_value As Long
    Declare Constructor()
    Declare Destructor()
    Declare Static Function StaticValue() As Long
    Declare Function InstanceValue() As Long
    Declare Property Value() As Long
    Declare Property Value(ByVal new_value As Long)
    Declare Operator Cast() As Long
End Type
Constructor ResultMethods()
End Constructor
Destructor ResultMethods()
End Destructor
Static Function ResultMethods.StaticValue() As Long
    Return 1
End Function
Function ResultMethods.InstanceValue() As Long
    Return 2
End Function
Property ResultMethods.Value() As Long
    Return 3
End Property
Property ResultMethods.Value(ByVal new_value As Long)
End Property
Operator ResultMethods.Cast() As Long
    Return member_value
End Operator
Type ResultCallback As Function(ByVal value As Long) As Long
' end of modern_methods.bas
