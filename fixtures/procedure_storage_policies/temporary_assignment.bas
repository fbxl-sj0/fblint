' Project: fb-linter temporary aggregate assignment
' File: temporary_assignment.bas
' Purpose: Define independent expected temporary-aggregate assignment sites.
' Responsibilities: Literals, constructors, fields, arrays and real-storage controls.
' This file intentionally does NOT execute its subject procedures.
#lang "fb"

Type PairValue
    FirstValue As Long
    SecondValue As Long
End Type

Type NestedValue
    PairField As PairValue
End Type

Type ArrayValue
    Items(0 To 1) As Long
End Type

Type PointerValue
    ReferenceValue As PairValue Ptr
End Type

Type TextValue
    TextField As String
    Declare Constructor(ByRef InitialValue As Const String)
End Type

Type OwnedPair
    FirstValue As Long
    Declare Constructor(ByVal InitialValue As Long)
    Declare Destructor()
End Type

Constructor OwnedPair(ByVal InitialValue As Long)
    FirstValue = InitialValue
End Constructor

Destructor OwnedPair()
    Print FirstValue
End Destructor

Constructor TextValue(ByRef InitialValue As Const String)
    TextField = InitialValue
End Constructor

Dim Shared As PairValue SharedPair

Private Function MakeValue() As PairValue
    Return Type<PairValue>(1, 2)
End Function

Private Function MakeReference() ByRef As PairValue
    Return SharedPair
End Function

Private Function NextValue(ByRef Visits As Long) As Long
    Visits += 1
    Return Visits
End Function

Sub LiteralAssignments(ByVal ItemIndex As Long, ByRef Visits As Long)
    Type<PairValue>(1, 2).FirstValue = 9 ' TEMP: Type<
    (Type<PairValue>(1, 2)).SecondValue = 9 ' TEMP: (
    Type<NestedValue>(Type<PairValue>(1, 2)).PairField.FirstValue = 9 ' TEMP: Type<
    Type<ArrayValue>({1, 2}).Items(0) = 9 ' TEMP: Type<
    Type<ArrayValue>({1, 2}).Items(ItemIndex) = 9 ' TEMP: Type<
    Type<OwnedPair>(1).FirstValue = 9 ' TEMP: Type<
    OwnedPair(1).FirstValue = 9 ' TEMP: OwnedPair(
    Type<TextValue>("first").TextField = "second" ' TEMP: Type<
    Type<PairValue>(NextValue(Visits), 2).FirstValue = NextValue(Visits) ' TEMP: Type<
End Sub

Type PairAlias As PairValue

Sub AliasAssignments()
    Type<PairAlias>(1, 2).SecondValue = 9 ' TEMP: Type<
End Sub

#Macro WriteTemporary(Value)
    Type<PairValue>(1, 2).FirstValue = Value
#EndMacro

Sub MacroAssignments()
    WriteTemporary(9) ' TEMP: WriteTemporary(
End Sub

Sub ExistingStorage(ByRef ActualPair As PairValue, ByVal AddressValue As PairValue Ptr)
    Dim As PairValue LocalPair = Type<PairValue>(1, 2)
    LocalPair.FirstValue = 9
    ActualPair.FirstValue = 9
    SharedPair.FirstValue = 9
    AddressValue->FirstValue = 9
    MakeValue().FirstValue = 9
    MakeReference().FirstValue = 9
    Type<PointerValue>(@SharedPair).ReferenceValue->FirstValue = 9
    Type<PairValue>(1, 2).FirstValue += 9
End Sub

' end of temporary_assignment.bas
