' Project: fb-linter member-state regression fixtures
' File: exposed-state.bas
' Purpose: Distinguish behavioral instance fields from all public storage.
' Responsibilities: Actual visibility, const fields, promoted fields and storage classes.
' This file intentionally does NOT execute methods or change an external layout.
#Lang "fb"

Public Dim Shared PublishedCounter As Long ' EXPECT: FBL-DECL-032@PublishedCounter
Public Dim Shared FrozenCounter As Const Long = 19 ' EXPECT: FBL-DECL-032@FrozenCounter
Dim Shared InternalCounter As Long
Const PublicConstant As Long = 31

Type StatefulRecord
Public:
    FrozenField As Const Long = 11 ' EXPECT: FBL-DECL-028@FrozenField; EXPECT: FBL-DECL-032@FrozenField
    MutableField As Long ' EXPECT: FBL-DECL-028@MutableField; EXPECT: FBL-DECL-032@MutableField
    PointeeConst As Const Long Ptr ' EXPECT: FBL-DECL-028@PointeeConst; EXPECT: FBL-DECL-032@PointeeConst
    FixedAddress As Long Const Ptr = 0 ' EXPECT: FBL-DECL-028@FixedAddress; EXPECT: FBL-DECL-032@FixedAddress
    Values(0 To 2) As Long ' EXPECT: FBL-DECL-028@Values; EXPECT: FBL-DECL-032@Values
    Flags : 3 As UInteger ' EXPECT: FBL-DECL-028@Flags; EXPECT: FBL-DECL-032@Flags
    Static SharedValue As Long ' EXPECT: FBL-DECL-032@SharedValue
    Union
        PromotedInteger As Long ' EXPECT: FBL-DECL-028@PromotedInteger; EXPECT: FBL-DECL-032@PromotedInteger
        PromotedFloat As Single ' EXPECT: FBL-DECL-028@PromotedFloat; EXPECT: FBL-DECL-032@PromotedFloat
    End Union
    Declare Sub Touch()
Protected:
    ExtensionValue As Long ' EXPECT: FBL-DECL-028@ExtensionValue; ACCESS:protected
    Static ProtectedCache As Long
Private:
    HiddenValue As Long
    Static HiddenCache As Long
End Type
Dim StatefulRecord.SharedValue As Long
Dim StatefulRecord.ProtectedCache As Long
Dim StatefulRecord.HiddenCache As Long

Sub StatefulRecord.Touch()
    Dim LocalValue As Long
    Static LocalCache As Long
    MutableField += LocalValue + LocalCache
End Sub

Type PlainRecord
    PublicValue As Long ' EXPECT: FBL-DECL-032@PublicValue
    ReadOnlyValue As Const Long = 13 ' EXPECT: FBL-DECL-032@ReadOnlyValue
End Type

Type StaticUtility
    PublicValue As Long ' EXPECT: FBL-DECL-032@PublicValue
    Declare Static Sub Touch()
End Type

Type PublicRecord
    FirstValue As Long ' EXPECT: FBL-DECL-028@FirstValue; EXPECT: FBL-DECL-032@FirstValue; OWNER:all-public
    SecondValue As Const Long = 17 ' EXPECT: FBL-DECL-028@SecondValue; EXPECT: FBL-DECL-032@SecondValue; OWNER:all-public
    Declare Sub Touch()
End Type

Type ConstructedRecord
    ConstructedValue As Long ' EXPECT: FBL-DECL-028@ConstructedValue; EXPECT: FBL-DECL-032@ConstructedValue; OWNER:all-public
    Declare Constructor()
End Type

Type HiddenRecord
Private:
    HiddenValue As Long
    Declare Sub Touch()
End Type

Union PlainUnion
    IntegralValue As Long ' EXPECT: FBL-DECL-032@IntegralValue
    FloatingValue As Single ' EXPECT: FBL-DECL-032@FloatingValue
End Union

Namespace NestedStorage
    Public Dim Shared ExportedValue As Long ' EXPECT: FBL-DECL-032@ExportedValue
    Dim Shared InternalValue As Long
End Namespace

' end of exposed-state.bas
