' Project: fb-linter element-count qualification
' File: element_boundaries.bas
' Purpose: Exercise exact types, unit factors and unevaluated pointer operations.
' Responsibilities: Positive boundaries and independently specified quiet cases.
' This file intentionally does NOT execute invalid pointer operations.
#lang "fb"

Type RecordValue
    LeftValue As Long
    RightValue As Long
End Type
Type OtherRecord
    LeftValue As Long
    RightValue As Long
End Type
Type TinyValue
    Value As UByte
End Type
Enum CodeValue
    CodeZero
End Enum
Enum OtherCode
    OtherZero
End Enum

Type CustomLength
    Value As Long
End Type
Operator Len(ByRef Value As CustomLength) As Integer
    Return Value.Value
End Operator

Type HolderValue
    Items As Long Ptr
End Type

Sub TypeBoundaries(ByVal Items As Long Ptr, ByVal CountValue As Integer, _
    ByVal Records As RecordValue Ptr, ByVal Codes As CodeValue Ptr, _
    ByVal CustomItems As CustomLength Ptr, ByVal StateValue As HolderValue)
    Dim As Long Ptr ResultValue
    ResultValue = Items + ((SizeOf(Long))) ' ELEMENT: ((
    ResultValue = Items + -SizeOf(Long) ' ELEMENT: -SizeOf
    ResultValue = Items + CountValue * SizeOf(Long) \ 2 ' ELEMENT: CountValue
    ResultValue = Items + CountValue \ (CountValue \ SizeOf(Long)) ' ELEMENT: CountValue
    ResultValue = Items + CLng(CountValue * SizeOf(Long)) ' ELEMENT: CLng
    ResultValue = Items + CountValue * SizeOf(Short) * SizeOf(Long) ' ELEMENT: CountValue
    ResultValue = Items + (CountValue \ SizeOf(Short)) * SizeOf(Long) ' ELEMENT: (
    Dim As Long StorageValues(0 To 7)
    ResultValue = Items + SizeOf(StorageValues) ' ELEMENT: SizeOf
    ResultValue = Items + Len(StorageValues) ' ELEMENT: Len
    ResultValue = StateValue.Items + SizeOf(Long) ' ELEMENT: SizeOf
    Dim As Long LoadedValue = StateValue.Items[SizeOf(Long)] ' ELEMENT: SizeOf
    Dim As RecordValue Ptr RecordResult = Records + Len(RecordValue) ' ELEMENT: Len
    Dim As CodeValue Ptr CodeResult = Codes + SizeOf(CodeValue) ' ELEMENT: SizeOf
    Dim As Const Long Ptr ConstItems
    ConstItems += SizeOf(Long) ' ELEMENT: SizeOf
    Dim As LongInt Ptr WideNumbers
    WideNumbers += SizeOf(LongInt) ' ELEMENT: SizeOf
    Dim As Short Ptr ShortNumbers
    ShortNumbers += SizeOf(Short) ' ELEMENT: SizeOf
    Dim As Double Ptr DoubleNumbers
    DoubleNumbers += SizeOf(Double) ' ELEMENT: SizeOf
    Dim As WString Ptr WideItems
    WideItems += SizeOf(WString) ' ELEMENT: SizeOf
    Dim As String Ptr StringItems
    StringItems += SizeOf(String) ' ELEMENT: SizeOf
    Dim As Long Ptr Ptr NestedPointers
    NestedPointers += SizeOf(Long Ptr) ' ELEMENT: SizeOf

    ResultValue = Items + CountValue \ (2 * SizeOf(Long))
    ResultValue = Items + CountValue * SizeOf(Long) \ SizeOf(Long)
    ResultValue = Items + (CountValue \ SizeOf(Long)) * SizeOf(Long)
    ' Multiplication binds more tightly than integer division in FreeBASIC.
    ResultValue = Items + CountValue \ SizeOf(Short) * SizeOf(Long)
    ResultValue = Items + SizeOf(Long) \ SizeOf(Long)
    ResultValue = Items + SizeOf(RecordValue)
    ResultValue = Items + SizeOf(CodeValue)
    Const SavedBytes As Integer = SizeOf(Long)
    ResultValue = Items + SavedBytes
    RecordResult = Records + SizeOf(OtherRecord)
    CodeResult = Codes + SizeOf(OtherCode)
    Dim As TinyValue Ptr TinyItems
    TinyItems += SizeOf(TinyValue)
    Dim As CustomLength Ptr CustomResult = CustomItems + Len(*CustomItems)
    StringItems += Len(*StringItems)
    WideItems += Len(*WideItems)
    NestedPointers += SizeOf(Long)
    Dim As Integer UnevaluatedValue = SizeOf(*(Items + SizeOf(Long)))
    UnevaluatedValue += SizeOf(Items[SizeOf(Long)])
#define GENERATED_COUNT SizeOf(Long)
    ResultValue = Items + GENERATED_COUNT
#define GENERATED_POINTER Items
    ResultValue = GENERATED_POINTER + SizeOf(Long) ' ELEMENT: SizeOf
#if 0
    ResultValue = Items + SizeOf(Long)
#endif
    Print ResultValue, RecordResult, CodeResult, LoadedValue, CustomResult, UnevaluatedValue
End Sub

' end of element_boundaries.bas
