' Project: fb-linter shared optional default fixtures
' File: shared_default.bas
' Purpose: Independently mark persistent defaults with actual parameter writes.
' Responsibilities: Values, fields, methods, pointer effects and fresh negatives.
' This file intentionally does NOT execute subject procedures.
#lang "fb"
Dim Shared As Long SharedCounter
Dim Shared As String SharedText
Dim Shared As String OtherText
Dim Shared As Long SharedTable(0 To 3)
Dim Shared As Long Ptr SharedPointer = @SharedCounter

Sub IncrementDefault(ByRef Value As Long = SharedCounter) ' DEFAULT: SharedCounter
    Value += 1
End Sub
Sub StringDefault(ByRef Value As String = SharedText) ' DEFAULT: SharedText
    Value += "changed"
End Sub
Sub ElementDefault(ByRef Value As Long = SharedTable(1)) ' DEFAULT: SharedTable
    Value = 9
End Sub
Sub PointerBinding(ByRef Value As Long Ptr = SharedPointer) ' DEFAULT: SharedPointer
    Value = @SharedCounter
End Sub
Sub PointerPointee(ByRef Value As Long Ptr = SharedPointer) ' DEFAULT: SharedPointer
    If Value Then *Value += 1
End Sub
Sub PointerAddress(ByVal Value As Long Ptr = @SharedCounter) ' DEFAULT: @SharedCounter
    If Value Then *Value += 1
End Sub

Type RecordValue
    Value As Long
    TextValue As String
    Numbers(0 To 3) As Long
    Declare Sub UpdateValue()
    Declare Function ReadValue() As Long
End Type
Sub RecordValue.UpdateValue()
    Value += 1
End Sub
Function RecordValue.ReadValue() As Long
    Return Value
End Function
Dim Shared As RecordValue SharedRecord
Sub RecordDefault(ByRef Value As RecordValue = SharedRecord) ' DEFAULT: SharedRecord
    Value.Value += 1
End Sub
Sub MemberDefault(ByRef Value As Long = SharedRecord.Value) ' DEFAULT: SharedRecord
    Value += 1
End Sub
Sub MethodDefault(ByRef Value As RecordValue = SharedRecord) ' DEFAULT: SharedRecord
    Value.UpdateValue()
End Sub
Sub ArrayMemberDefault(ByRef Value As RecordValue = SharedRecord) ' DEFAULT: SharedRecord
    Value.Numbers(1) = 9
End Sub
Sub ReferenceAliasDefault(ByRef Value As Long = SharedCounter) ' DEFAULT: SharedCounter
    Dim ByRef As Long AliasValue = Value
    AliasValue += 1
End Sub
Sub ReadMethodDefault(ByRef Value As RecordValue = SharedRecord)
    Dim As Long ObservedValue = Value.ReadValue()
End Sub
Sub StringMemberDefault(ByRef Value As RecordValue = SharedRecord) ' DEFAULT: SharedRecord
    Value.TextValue = "changed"
End Sub
Sub MidMemberDefault(ByRef Value As RecordValue = SharedRecord) ' DEFAULT: SharedRecord
    Mid(Value.TextValue, 1, 1) = "x"
End Sub
#Define WRITE_MEMBER_MID(x) Mid(x.TextValue, 1, 1) = "x"
Sub MacroMidMemberDefault(ByRef Value As RecordValue = SharedRecord) ' DEFAULT: SharedRecord
    WRITE_MEMBER_MID(Value)
End Sub
Sub ReadMidSourceDefault(ByRef Value As String = SharedText)
    Mid(OtherText, 1, 1) = Value
End Sub

Type WideRecord
    TextValue As WString * 8
End Type
Dim Shared As WideRecord SharedWide
Sub WideMidDefault(ByRef Value As WideRecord = SharedWide) ' DEFAULT: SharedWide
    Mid(Value.TextValue, 1, 1) = WStr("x")
End Sub
#Define WRITE_WIDE_MID(x) Mid(x.TextValue, 1, 1) = WStr("x")
Sub MacroWideMidDefault(ByRef Value As WideRecord = SharedWide) ' DEFAULT: SharedWide
    WRITE_WIDE_MID(Value)
End Sub

Sub MutateValue(ByRef Value As Long)
    Value += 1
End Sub
Sub ForwardDefault(ByRef Value As Long = SharedCounter) ' DEFAULT: SharedCounter
    MutateValue(Value)
End Sub
Sub ForwardAgain(ByRef Value As Long)
    MutateValue(Value)
End Sub
Sub TransitiveDefault(ByRef Value As Long = SharedCounter) ' DEFAULT: SharedCounter
    ForwardAgain(Value)
End Sub

Sub LocalValueCopy(ByVal Value As Long = SharedCounter)
    Value += 1
End Sub
Sub FreshScalar(ByRef Value As Long = 0)
    Value += 1
End Sub
Sub FreshString(ByRef Value As String = "fresh")
    Value += "changed"
End Sub
Sub ReadOnlyDefault(ByRef Value As Long = SharedCounter)
    Dim As Long ObservedValue = Value
End Sub
Sub UnusedDefault(ByRef Value As Long = SharedCounter)
End Sub
Sub ReboundPointer(ByVal Value As Long Ptr = @SharedCounter)
    Dim As Long LocalValue
    Value = @LocalValue
    *Value = 9
End Sub
Sub PointerValueOnly(ByVal Value As Long Ptr = @SharedCounter)
    Value = 0
End Sub

OtherText = "other"
IncrementDefault()
StringDefault()
ElementDefault()
PointerBinding()
PointerPointee()
PointerAddress()
RecordDefault()
MemberDefault()
MethodDefault()
StringMemberDefault()
ForwardDefault()
TransitiveDefault()
' end of shared_default.bas
