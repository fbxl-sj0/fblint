' Project: fb-linter field initialization qualification
' File: field_cases.bas
' Purpose: Exercise native initialization equivalence and deliberate refusals.
' Responsibilities: Aggregate, scalar, ownership and expression-order cases.
' This file intentionally does NOT implement the lint rule.
#Lang "fb"
Declare Function Effect(ByVal n As Long) As Long
Type Plain
    first As Long
    second As Long
    third As Double
End Type
Type Scalars
    truth As Boolean
    number As Double
    address As Long Ptr
End Type
Type WithMethod
    value As Long
    Declare Function ReadValue() As Long
End Type
Function WithMethod.ReadValue() As Long
    Return value
End Function
Type WithDefault
    first As Long = 7
    second As Long
End Type
Type WithArray
    first(0 To 1) As Long
    second As Long
End Type
Type Inner
    value As Long
End Type
Type Outer
    first As Inner
    second As Long
End Type
Type WithText
    first As String
    second As Long
End Type
Type WithCtor
    first As Long
    Declare Constructor(ByVal n As Long)
End Type
Constructor WithCtor(ByVal n As Long)
    first = n
End Constructor
Type WithDtor
    first As Long
    Declare Destructor()
End Type
Destructor WithDtor()
End Destructor
Union Overlap
    first As Long
    second As Long
End Union

Sub Case1()
    Dim item As Plain ' FIELD: item
    item.second = Effect(2)
    item.third = 3.5
End Sub

Sub Case2()
    Dim item As Plain ' FIELD: item
    item.third = Effect(3)
End Sub

Sub Case3()
    Dim item As Plain ' FIELD: item
    item.first = Effect(1)
    item.second = Effect(2)
End Sub

Sub Case4()
    Dim item As Plain ' FIELD: item
    item.third = 3.5
    item.first = 7
End Sub

Sub Case5()
    Dim item As Plain
    item.second = Effect(2)
    item.first = Effect(1)
End Sub

Sub Case6()
    Dim item As Plain
    item.first = item.second + 1
End Sub

Sub Case7()
    Dim item As Plain
    item.first = 1
    item.second = item.first + 1
End Sub

Sub Case8()
    Dim item As Plain
    item.first = Effect(1)
    item.first = Effect(2)
End Sub

Sub Case9()
    Dim item As Plain = Any
    item.first = 1
End Sub

Sub Case10()
    Dim item As Plain = Type<Plain>(0)
    item.first = 1
End Sub

Sub Case11()
    Static item As Plain
    item.first = 1
End Sub

Sub Case12()
    Dim item(0 To 1) As Plain
    item(0).first = 1
End Sub

Sub Case13()
    Dim item As Plain
    Effect(1)
    item.first = 1
End Sub

Sub Case14()
    Dim item As Scalars ' FIELD: item
    item.truth = True
    item.number = 2.5
    item.address = 0
End Sub

Sub Case15()
    Dim item As WithMethod ' FIELD: item
    item.value = Effect(2)
End Sub

Sub Case16()
    Dim item As WithDefault
    item.second = 8
End Sub

Sub Case17()
    Dim item As WithArray ' FIELD: item
    item.second = 2
End Sub

Sub Case18()
    Dim item As Outer ' FIELD: item
    item.first = Type<Inner>(Effect(1))
    item.second = Effect(2)
End Sub

Sub Case19()
    Dim item As Outer ' FIELD: item
    item.second = Effect(2)
End Sub

Sub Case20()
    Dim item As WithText
    item.second = 2
End Sub

Sub Case21()
    Dim item As WithCtor = WithCtor(1)
    item.first = 2
End Sub

Sub Case22()
    Dim item As WithDtor
    item.first = 1
End Sub

Sub Case23()
    Dim item As Overlap
    item.first = 1
End Sub

Sub Case24()
    Dim prior As Long = Effect(9), item As Plain ' FIELD: item
    item.first = Effect(1)
End Sub

Sub Case25()
    Dim item As Plain, later As Long = Effect(9)
    item.first = Effect(1)
End Sub

Sub Case26()
    Scope
    Dim item As Plain ' FIELD: item
    item.first = Effect(1)
    End Scope
End Sub

Function Effect(ByVal n As Long) As Long
    Return n
End Function
' end of field_cases.bas
