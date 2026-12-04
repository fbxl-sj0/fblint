' Project: fb-linter member-state regression fixtures
' File: getter-existence.bas
' Purpose: Check getter existence independently of public read callability.
' Responsibilities: Visibility, index differences, overload groups and exact owners.
' This file intentionally does NOT implement conversion or property lookup approximations.
#Lang "fb"

Type SetterOnly
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value(ByVal NewValue As Long) ' EXPECT: FBL-API-024@Value
End Type
Type HiddenRead
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value(ByVal NewValue As Long)
Private:
    Declare Property Value() As Long
End Type
Type ProtectedRead
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value(ByVal NewValue As Long)
Protected:
    Declare Property Value() As Long
End Type
Type DifferentlyIndexed
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value(ByVal NewValue As Long)
    Declare Property Value(ByRef Index As String) As Long
End Type
Type OpaqueIndex
    IndexValue As Long ' EXPECT: FBL-DECL-032@IndexValue
End Type
Type ComplexRead
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value(ByRef Index As OpaqueIndex, ByVal NewValue As Long)
    Declare Property Value(ByVal Index As Long) As Long
End Type
Type OverloadedSetter
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value(ByVal NewValue As Long) ' EXPECT: FBL-API-024@Value
    Declare Property Value(ByRef NewValue As String)
End Type
Type HiddenSetter
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
Private:
    Declare Property Value(ByVal NewValue As Long)
End Type
Type WrongName
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value(ByVal NewValue As Long) ' EXPECT: FBL-API-024@Value
    Declare Property Other() As Long
End Type
Type ReadBase
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value() As Long
End Type
Type HiddenBaseRead Extends ReadBase
    Declare Property Value(ByVal NewValue As Long) ' EXPECT: FBL-API-024@Value
End Type
Type InheritedRead Extends ReadBase
End Type
Type GetterOnly
    PrivateValue As Long ' EXPECT: FBL-DECL-028@PrivateValue; EXPECT: FBL-DECL-032@PrivateValue
    Declare Property Value() ByRef As Long
End Type

' end of getter-existence.bas
