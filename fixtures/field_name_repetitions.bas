' Project: fb-linter field-name fixtures
' File: field_name_repetitions.bas
' Purpose: Prove actual groups and independent field/type naming claims.
' Responsibilities: Scalar types, complex declarations, owners and API controls.
' This file intentionally does NOT rename fields, change layout or call prototypes.
#Lang "fb"
#Include Once "field_name_repetitions.bi"

Type CycleData ' EXPECT-COMMON:CycleData; EXPECT-AFFIX:prefix=cycle_data
Private:
    As Long CycleDataCold, CycleDataWarm, CycleDataHot ' EXPECT-MEMBER:CycleDataCold; EXPECT-MEMBER:CycleDataWarm; EXPECT-MEMBER:CycleDataHot
End Type

Type EventData ' EXPECT-COMMON:EventData; EXPECT-AFFIX:suffix=event
Private:
    mouse_event As Long
    key_event As Long
    timer_event As Long
End Type
Type RequestData ' EXPECT-COMMON:RequestData; EXPECT-AFFIX:prefix=fetch
Private:
    fetch_start As Long
    fetch_finish As Long
    fetch_cancel As Long
End Type
Type DirectionData
Private:
    DirectionDataForward As Long ' EXPECT-MEMBER:DirectionDataForward; EXPECT-KIND:prefix:DirectionDataForward
    backward As Long
    sideways As Long
End Type

Type BoolState
Private:
    BoolStateOpen As Boolean ' EXPECT-MEMBER:BoolStateOpen
    BoolStateBusy As Boolean ' EXPECT-MEMBER:BoolStateBusy
    BoolStateClosed As Boolean ' EXPECT-MEMBER:BoolStateClosed
End Type
Type BoolControls
Private:
    is_open As Boolean
    is_busy As Boolean
    is_closed As Boolean
End Type
Type BoolArrays ' EXPECT-COMMON:BoolArrays; EXPECT-AFFIX:prefix=is
Private:
    is_open(0 To 1) As Boolean
    is_busy(0 To 1) As Boolean
    is_closed(0 To 1) As Boolean
End Type
Type BoolPointers ' EXPECT-COMMON:BoolPointers; EXPECT-AFFIX:prefix=is
Private:
    is_open As Boolean Ptr
    is_busy As Boolean Ptr
    is_closed As Boolean Ptr
End Type
Type CallbackGroup ' EXPECT-COMMON:CallbackGroup; EXPECT-AFFIX:prefix=hook
Private:
    hook_read As Function(ByVal Value As Long) As Long
    hook_write As Sub(ByVal Value As Long)
    hook_close As Long
End Type

Type TinyPair ' EXPECT-2-COMMON:TinyPair
Private:
    TinyPairOpen As Long ' EXPECT-2-MEMBER:TinyPairOpen
    TinyPairClosed As Long ' EXPECT-2-MEMBER:TinyPairClosed
End Type
Type SingleData
Private:
    SingleDataValue As Long ' EXPECT-1-MEMBER:SingleDataValue
End Type

Type PublicData ' EXPECT-PUBLIC-COMMON:PublicData
    PublicDataValue As Long ' EXPECT-PUBLIC-MEMBER:PublicDataValue
    PublicDataCount As Long ' EXPECT-PUBLIC-MEMBER:PublicDataCount
    PublicDataFlags As Long ' EXPECT-PUBLIC-MEMBER:PublicDataFlags
End Type
Type MixedData ' EXPECT-PUBLIC-COMMON:MixedData
Private:
    MixedDataValue As Long ' EXPECT-MEMBER:MixedDataValue
    MixedDataCount As Long ' EXPECT-MEMBER:MixedDataCount
Public:
    MixedDataFlags As Long ' EXPECT-PUBLIC-MEMBER:MixedDataFlags
End Type
Type ProtectedData ' EXPECT-PUBLIC-COMMON:ProtectedData
Protected:
    ProtectedDataValue As Long ' EXPECT-PUBLIC-MEMBER:ProtectedDataValue
    ProtectedDataCount As Long ' EXPECT-PUBLIC-MEMBER:ProtectedDataCount
    ProtectedDataFlags As Long ' EXPECT-PUBLIC-MEMBER:ProtectedDataFlags
End Type

Type TypeContainer
Private:
    Type NestedData ' EXPECT-COMMON:NestedData
        NestedDataValue As Long ' EXPECT-MEMBER:NestedDataValue
        NestedDataCount As Long ' EXPECT-MEMBER:NestedDataCount
        NestedDataFlags As Long ' EXPECT-MEMBER:NestedDataFlags
    End Type
    payload As Long
End Type
Private Sub LocalTypeControl()
    Type LocalData ' EXPECT-COMMON:LocalData
        LocalDataValue As Long ' EXPECT-MEMBER:LocalDataValue
        LocalDataCount As Long ' EXPECT-MEMBER:LocalDataCount
        LocalDataFlags As Long ' EXPECT-MEMBER:LocalDataFlags
    End Type
    Dim Value As LocalData
End Sub

Type DynamicData ' EXPECT-COMMON:DynamicData
Private:
    DynamicDataValues(Any) As Long ' EXPECT-MEMBER:DynamicDataValues
    DynamicDataCounts(Any) As Long ' EXPECT-MEMBER:DynamicDataCounts
    DynamicDataFlags(Any) As Long ' EXPECT-MEMBER:DynamicDataFlags
End Type
Type MatrixData ' EXPECT-COMMON:MatrixData
Private:
    MatrixDataValues(0 To 1, 0 To 2) As Long ' EXPECT-MEMBER:MatrixDataValues
    MatrixDataCounts(0 To 1, 0 To 2) As Long ' EXPECT-MEMBER:MatrixDataCounts
    MatrixDataFlags(0 To 1, 0 To 2) As Long ' EXPECT-MEMBER:MatrixDataFlags
End Type
Type FixedTextData ' EXPECT-COMMON:FixedTextData
Private:
    FixedTextDataLeft As String * 8 ' EXPECT-MEMBER:FixedTextDataLeft
    FixedTextDataMiddle As ZString * 8 ' EXPECT-MEMBER:FixedTextDataMiddle
    FixedTextDataRight As WString * 8 ' EXPECT-MEMBER:FixedTextDataRight
End Type
Type BitData ' EXPECT-COMMON:BitData
Private:
    BitDataLeft : 3 As UInteger ' EXPECT-MEMBER:BitDataLeft
    BitDataMiddle : 3 As UInteger ' EXPECT-MEMBER:BitDataMiddle
    BitDataRight : 3 As UInteger ' EXPECT-MEMBER:BitDataRight
End Type
Type BaseData Extends Object
    payload As Long
End Type
Type DerivedData Extends BaseData ' EXPECT-COMMON:DerivedData
Private:
    DerivedDataValue As Long ' EXPECT-MEMBER:DerivedDataValue
    DerivedDataCount As Long ' EXPECT-MEMBER:DerivedDataCount
    DerivedDataFlags As Long ' EXPECT-MEMBER:DerivedDataFlags
End Type
Type MethodOnly Extends Object
    Declare Sub MethodOnlyCall()
End Type
Type AnonymousData ' EXPECT-4-COMMON:AnonymousData
Private:
    AnonymousDataValue As Long ' EXPECT-4-MEMBER:AnonymousDataValue
    Union
        AnonymousDataSmall As Byte ' EXPECT-4-MEMBER:AnonymousDataSmall
        AnonymousDataLarge As Long ' EXPECT-4-MEMBER:AnonymousDataLarge
        Type
            AnonymousDataInner As Long ' EXPECT-4-MEMBER:AnonymousDataInner
        End Type
    End Union
End Type
Type ContinuedData ' EXPECT-COMMON:ContinuedData
Private:
    ContinuedDataValue As _ ' EXPECT-MEMBER:ContinuedDataValue
        Long
    As Long ContinuedDataCount, _ ' EXPECT-MEMBER:ContinuedDataCount
        ContinuedDataFlags ' EXPECT-MEMBER:ContinuedDataFlags
    Static ContinuedDataCounter As Long
    Declare Sub ContinuedDataMethod()
End Type

Type NumericData
Private:
    value1 As Long
    value2 As Long
    value3 As Long
End Type
Type PlainData
Private:
    alpha As Long
    beta As Long
    gamma As Long
End Type
Type CapitalData ' EXPECT-COMMON:CapitalData; EXPECT-AFFIX:prefix=raw
Private:
    RAW_FIRST As Long
    RAW_SECOND As Long
    RAW_THIRD As Long
End Type
Type MirrorData
Private:
    MirrorDataValueMirrorData As Long ' EXPECT-MEMBER:MirrorDataValueMirrorData; EXPECT-KIND:prefix-and-suffix:MirrorDataValueMirrorData
    plain_left As Long
    plain_right As Long
End Type
Type snake_data ' EXPECT-COMMON:snake_data
Private:
    snake_data_value As Long ' EXPECT-MEMBER:snake_data_value
    snake_data_count As Long ' EXPECT-MEMBER:snake_data_count
    snake_data_flags As Long ' EXPECT-MEMBER:snake_data_flags
End Type

Const OffsetControl = "𝄞": Type OffsetData ' EXPECT-COMMON:OffsetData
Private:
    OffsetDataValue As Long ' EXPECT-MEMBER:OffsetDataValue
    OffsetDataCount As Long ' EXPECT-MEMBER:OffsetDataCount
    OffsetDataFlags As Long ' EXPECT-MEMBER:OffsetDataFlags
End Type
#Line 900 "not-a-field-source.bas"
Type LogicalData ' EXPECT-COMMON:LogicalData
Private:
    LogicalDataValue As Long ' EXPECT-MEMBER:LogicalDataValue
    LogicalDataCount As Long ' EXPECT-MEMBER:LogicalDataCount
    LogicalDataFlags As Long ' EXPECT-MEMBER:LogicalDataFlags
End Type

Union UnionControl
    UnionControlValue As Long
    UnionControlCount As Long
    UnionControlFlags As Long
End Union
Type ForeignData Alias "foreign_data"
Private:
    ForeignDataValue As Long
    ForeignDataCount As Long
    ForeignDataFlags As Long
End Type
#Macro GeneratedType()
    Type GeneratedData
    Private:
        GeneratedDataValue As Long
        GeneratedDataCount As Long
        GeneratedDataFlags As Long
    End Type
#EndMacro
GeneratedType()
#Define GeneratedMember() PartialDataGenerated As Long
Type PartialData
Private:
    PartialDataValue As Long ' EXPECT-MEMBER:PartialDataValue
    PartialDataCount As Long ' EXPECT-MEMBER:PartialDataCount
    GeneratedMember()
End Type
#If 0
Type InactiveData
Private:
    InactiveDataValue As Long
    InactiveDataCount As Long
    InactiveDataFlags As Long
End Type
#EndIf
Const TextControl = "Type TextData: TextDataValue As Long"

' end of field_name_repetitions.bas
