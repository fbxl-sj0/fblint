' Project: fb-linter regression fixtures
' File: property_api.bi
' Purpose: Define accepted property interfaces with independent expected sites.
' Responsibilities: Public/hidden accessors, index types, overloads and inheritance.
' This file intentionally does NOT infer property lookup from fixture names.

#Ifndef FBLINT_PROPERTY_API_FIXTURE_BI
#Define FBLINT_PROPERTY_API_FIXTURE_BI

Type SetterOnly
    Payload As Integer
    /' café 😀 '/ Declare Property Value(ByVal NewValue As Integer) ' EXPECT-PROPERTY: SETTERONLY.VALUE
End Type
Type PrivateRead
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer) ' EXPECT-PROPERTY: PRIVATEREAD.VALUE
Private:
    Declare Property Value() As Integer
End Type
Type ProtectedRead
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer) ' EXPECT-PROPERTY: PROTECTEDREAD.VALUE
Protected:
    Declare Property Value() As Integer
End Type
Type ScalarSetIndexedRead
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer) ' EXPECT-PROPERTY: SCALARSETINDEXEDREAD.VALUE
    Declare Property Value(ByVal Index As Integer) As Integer
End Type
Type IndexedSetScalarRead
    Payload As Integer
    Declare Property Value(ByVal Index As Integer, ByVal NewValue As Integer) ' EXPECT-PROPERTY: INDEXEDSETSCALARREAD.VALUE
    Declare Property Value() As Integer
End Type
Type DistinctIndex
    Payload As Integer
    Declare Property Value(ByVal Index As Integer, ByVal NewValue As Integer) ' EXPECT-PROPERTY: DISTINCTINDEX.VALUE
    Declare Property Value(ByRef Index As String) As Integer
End Type
Type ConvertedIndex
    Payload As Integer
    Declare Property Value(ByVal Index As Integer, ByVal NewValue As Integer)
    Declare Property Value(ByVal Index As Byte) As Integer
End Type
Type ConvertedValue
    Payload As Integer
    Declare Property Value(ByRef NewValue As String)
    Declare Property Value() As Integer
End Type
Type PassingModes
    Payload As Integer
    Declare Property Value(ByVal Index As Integer, ByVal NewValue As Integer)
    Declare Property Value(ByRef Index As Integer) As Integer
End Type
Type ReferenceRead
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer)
    Declare Property Value() ByRef As Integer
End Type
Type OverloadedSetter
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer) ' EXPECT-PROPERTY: OVERLOADEDSETTER.VALUE
    Declare Property Value(ByRef NewValue As String)
End Type
Type HiddenSetter
    Payload As Integer
Private:
    Declare Property Value(ByVal NewValue As Integer)
End Type
Type GetterOnly
    Payload As Integer
    Declare Property Value() As Integer
End Type
Type WrongName
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer) ' EXPECT-PROPERTY: WRONGNAME.VALUE
    Declare Property Other() As Integer
End Type
Type ReadBase
    Payload As Integer
    Declare Property Value() As Integer
End Type
Type NewSetter Extends ReadBase
    Declare Property Value(ByVal NewValue As Integer) ' EXPECT-PROPERTY: NEWSETTER.VALUE
End Type
Type CompleteBase
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer)
    Declare Property Value() As Integer
End Type
Type InheritedComplete Extends CompleteBase
End Type
Type InheritedWriteOnly Extends SetterOnly
End Type

Type OpaqueIndex
    Value As Integer
End Type
Type ComplexRead
    Payload As Integer
    Declare Property Value(ByRef Index As OpaqueIndex, ByVal NewValue As Integer)
    Declare Property Value(ByVal Index As Integer) As Integer
End Type

Type SuppressedSetter
    Payload As Integer
    ' fblint:disable-next-line FBL-API-019 -- intentional action-style API fixture
    Declare Property Value(ByVal NewValue As Integer) ' SUPPRESSED-PROPERTY: SUPPRESSEDSETTER.VALUE
End Type

Type ExpandedSetter ' EXPECT-PROPERTY: EXPANDEDSETTER.VALUE
    Payload As Integer
    #Define DECLARE_EXPANDED_SET Declare Property Value(ByVal NewValue As Integer)
    DECLARE_EXPANDED_SET
End Type

#If 0
Type InactiveSetter
    Payload As Integer
    Declare Property Value(ByVal NewValue As Integer)
End Type
#EndIf

#EndIf
' end of property_api.bi
