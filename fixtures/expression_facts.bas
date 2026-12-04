' Project: fb-linter semantic infrastructure fixtures
' File: expression_facts.bas
' Purpose: Retain original operands even when parsing folds or lowers them.
' Responsibilities: Numeric promotions, macro literals, queries and string inputs.
' This file intentionally does NOT execute its probe routines.

Const OneValue As Long = 1
#Define WholeFloat 1.0
#Define FloorValue(value) Int(value)
#Define AddOne(value) ((value) + OneValue)
#Define NestedAdd(value) AddOne(value)

Declare Function ObtainValue(ByVal inputValue As Long) As Long
Function ObtainValue(ByVal inputValue As Long) As Long
    ObtainValue = inputValue
End Function

Sub Review(ByVal inputValue As Long)
    Dim resultValue As Long
    Dim floatingValue As Double
    Dim stringValue As String
    Dim pointerValue As Long Ptr
    resultValue = inputValue + OneValue
    resultValue = AddOne(inputValue)
    resultValue = NestedAdd(inputValue)
    resultValue = (1 + 0)
    resultValue = (OneValue)
    resultValue = (123)
    floatingValue = Int(1.0)
    floatingValue = Int(WholeFloat)
    floatingValue = FloorValue(1.0)
    floatingValue = Fix((2.0))
    floatingValue = Int(1.00000001F)
    floatingValue = Int(1.0 + 0.0)
    resultValue = SizeOf(pointerValue)
    resultValue = SizeOf(ObtainValue(inputValue))
    resultValue = SizeOf(Long)
    stringValue = Chr(256, 65)
    stringValue = Trim(" value ", Any " ")
    resultValue = ObtainValue(inputValue + OneValue)
End Sub

' end of expression_facts.bas
