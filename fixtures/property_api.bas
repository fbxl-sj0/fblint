' Project: fb-linter regression fixtures
' File: property_api.bas
' Purpose: Define property bodies and execute real read/write contracts.
' Responsibilities: Compiler acceptance, conversions, inherited use and output.
' This file intentionally does NOT call private or unavailable read interfaces.

#Lang "fb"
#Include Once "property_api.bi"

Property SetterOnly.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property PrivateRead.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property PrivateRead.Value() As Integer
    Return Payload
End Property
Property ProtectedRead.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property ProtectedRead.Value() As Integer
    Return Payload
End Property
Property ScalarSetIndexedRead.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property ScalarSetIndexedRead.Value(ByVal Index As Integer) As Integer
    Return Payload + Index
End Property
Property IndexedSetScalarRead.Value(ByVal Index As Integer, ByVal NewValue As Integer)
    Payload = NewValue + Index
End Property
Property IndexedSetScalarRead.Value() As Integer
    Return Payload
End Property
Property DistinctIndex.Value(ByVal Index As Integer, ByVal NewValue As Integer)
    Payload = NewValue + Index
End Property
Property DistinctIndex.Value(ByRef Index As String) As Integer
    Return Payload + Len(Index)
End Property
Property ConvertedIndex.Value(ByVal Index As Integer, ByVal NewValue As Integer)
    Payload = NewValue + Index
End Property
Property ConvertedIndex.Value(ByVal Index As Byte) As Integer
    Return Payload + Index
End Property
Property ConvertedValue.Value(ByRef NewValue As String)
    Payload = ValInt(NewValue)
End Property
Property ConvertedValue.Value() As Integer
    Return Payload
End Property
Property PassingModes.Value(ByVal Index As Integer, ByVal NewValue As Integer)
    Payload = NewValue + Index
End Property
Property PassingModes.Value(ByRef Index As Integer) As Integer
    Return Payload + Index
End Property
Property ReferenceRead.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property ReferenceRead.Value() ByRef As Integer
    Return Payload
End Property
Property OverloadedSetter.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property OverloadedSetter.Value(ByRef NewValue As String)
    Payload = ValInt(NewValue)
End Property
Property HiddenSetter.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property GetterOnly.Value() As Integer
    Return Payload
End Property
Property WrongName.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property WrongName.Other() As Integer
    Return Payload
End Property
Property ReadBase.Value() As Integer
    Return Payload
End Property
Property NewSetter.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property CompleteBase.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
Property CompleteBase.Value() As Integer
    Return Payload
End Property
Property ComplexRead.Value(ByRef Index As OpaqueIndex, ByVal NewValue As Integer)
    Payload = Index.Value + NewValue
End Property
Property ComplexRead.Value(ByVal Index As Integer) As Integer
    Return Payload + Index
End Property
Property SuppressedSetter.Value(ByVal NewValue As Integer)
    Payload = NewValue
End Property
#Define DEFINE_EXPANDED_SET Property ExpandedSetter.Value(ByVal NewValue As Integer)
DEFINE_EXPANDED_SET
    Payload = NewValue
End Property

Dim As ConvertedIndex NumericItem
Dim As ConvertedValue TextItem
Dim As PassingModes ModeItem
Dim As ReferenceRead ReferenceItem
Dim As InheritedComplete InheritedItem
Dim As NewSetter ShadowItem
Dim As ReadBase Ptr BaseView = @ShadowItem
Dim As String TextValue = "29"
Dim As Integer Index = 2
NumericItem.Value(Index) = 20
TextItem.Value = TextValue
ModeItem.Value(Index) = 30
ReferenceItem.Value = 40
InheritedItem.Value = 50
ShadowItem.Value = 60
Print "numeric="; NumericItem.Value(Index)
Print "text="; TextItem.Value
Print "mode="; ModeItem.Value(Index)
Print "reference="; ReferenceItem.Value
Print "inherited="; InheritedItem.Value
Print "base-view="; BaseView->Value

' end of property_api.bas
