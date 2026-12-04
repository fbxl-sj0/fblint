' Project: fb-linter upstream audit
' File: test_upstream_operator_spacing.bas
' Purpose: Exercise actual assignment and binary/unary token relationships.
' Responsibilities: Folded operands, complex destinations, boundaries and macros.
' This file intentionally does NOT execute pointers or rewrite operators.
#lang "fb"
Type SpacingValue
    Value As Integer
    Declare Operator Let(ByRef Other As SpacingValue)
    Declare Property Stored() As Integer
    Declare Property Stored(ByVal Other As Integer)
    Declare Property Indexed(ByVal Index As Integer) As Integer
    Declare Property Indexed(ByVal Index As Integer, ByVal Other As Integer)
End Type
Type SpacingText
    Value As String
End Type
Type SpacingVirtual Extends Object
    Value As Integer
    Declare Virtual Property Stored() As Integer
    Declare Virtual Property Stored(ByVal Other As Integer)
End Type
Property SpacingVirtual.Stored() As Integer
    Return Value
End Property
Property SpacingVirtual.Stored(ByVal Other As Integer)
    Value = Other
End Property
Enum SpacingEnum
    SpacingOne = 1
End Enum
Const SpacingSize = SizeOf(1+- 2) ' UNARY: +
Operator -(ByRef Item As SpacingText) As String
    Return Item.Value
End Operator

Operator SpacingValue.Let(ByRef Other As SpacingValue)
    Value = Other.Value
End Operator
Property SpacingValue.Stored() As Integer
    Return Value
End Property
Property SpacingValue.Stored(ByVal Other As Integer)
    Value = Other
End Property
Property SpacingValue.Indexed(ByVal Index As Integer) As Integer
    Return Value + Index
End Property
Property SpacingValue.Indexed(ByVal Index As Integer, ByVal Other As Integer)
    Value = Other + Index
End Property
Operator -(ByRef Item As SpacingValue) As SpacingValue
    Dim As SpacingValue Result
    Result.Value = -Item.Value
    Return Result
End Operator
Operator +(ByRef Item As SpacingValue) As SpacingValue
    Return Item
End Operator
Operator Not(ByRef Item As SpacingValue) As SpacingValue
    Return Item
End Operator
Operator *(ByRef Item As SpacingValue) ByRef As Integer
    Return Item.Value
End Operator
Operator >(ByRef Lhs As SpacingValue, ByRef Rhs As SpacingValue) As Integer
    Return Lhs.Value > Rhs.Value
End Operator

Function SpacingPlace(ByRef Value As Integer) ByRef As Integer
    Return Value
End Function

Function SpacingResult(ByVal Value As Integer) As Integer
    SpacingResult=-Value ' ASSIGN: =
End Function
Function SpacingObjectResult(ByRef Item As SpacingValue) As SpacingValue
    SpacingObjectResult=-Item ' ASSIGN: =
End Function

#define SPACING_NEGATE(Value) -Value
#define SPACING_ASSIGN(Target, Value) Target=-Value
#define SPACING_UNARY(Value, Other) Value>- Other
#define SPACING_NUMBER 1
#define SPACING_DESTINATION Result

Sub SpacingContexts(ByVal Value As Integer, ByVal Other As Integer, _
    ByVal PointerValue As Integer Ptr, ByRef Item As SpacingValue)
    Dim As Integer Result, Values(0 To 2)
    Dim As SpacingValue OtherItem
    Dim As Integer Ptr Ptr ChainPointer
    Dim As Double Number, Amount
    Dim As Boolean Flag, OtherFlag
    Dim As SpacingEnum EnumValue
    Dim As String Text
    Dim As SpacingText TextItem
    Dim As SpacingVirtual VirtualItem
    Result=-1 ' ASSIGN: =
    Result=-Value ' ASSIGN: =
    Result=*PointerValue ' ASSIGN: =
    Result=+Value ' ASSIGN: =
    Result=Not Value ' ASSIGN: =
    Values(1)=-Value ' ASSIGN: =
    Item.Value=-Value ' ASSIGN: =
    *PointerValue=-Value ' ASSIGN: =
    (SpacingPlace(Result))=-Value ' ASSIGN: =
    Item.Stored=-Value ' ASSIGN: =
    Item.Indexed(1)=-Value ' ASSIGN: =
    Item=-OtherItem ' ASSIGN: =
    Item=+OtherItem ' ASSIGN: =
    Item=Not OtherItem ' ASSIGN: =
    VirtualItem.Stored=-Value ' ASSIGN: =
    PointerValue[1]=-Value ' ASSIGN: =
    Result=*Item ' ASSIGN: =
    Result=** ChainPointer ' ASSIGN: =
    Result=*@Result ' ASSIGN: =
    Amount=-Number ' ASSIGN: =
    Flag=Not OtherFlag ' ASSIGN: =
    Result=-EnumValue ' ASSIGN: =
    Text=-TextItem ' ASSIGN: =
    Let(Result)=-OtherItem ' ASSIGN: =
    Result=- _
        Value
    ' ASSIGN-PREVIOUS-PREVIOUS: =
    Result = Value>- Other ' UNARY: >
    Result = Value>=- 30 ' UNARY: >=
    Result = Value+- Other ' UNARY: +
    Result = Value** PointerValue ' UNARY: *
    Result = Value=Not Other ' UNARY: =
    Result = Value++ Other ' UNARY: +
    Result = Item>- OtherItem ' UNARY: >
    Result = Item>+ OtherItem ' UNARY: >
    Result = Item>Not OtherItem ' UNARY: >
    Result = Value** Item ' UNARY: *
    Result = Value** *ChainPointer ' UNARY: *
    Result = Value*** ChainPointer
    Result = Value** @Result ' UNARY: *
    Result = Value**@Result
    Result = SizeOf(Value** PointerValue) ' UNARY: *
    Amount = Number+- Number ' UNARY: +
    Result = Value+- EnumValue ' UNARY: +
    Result = 2+- 1 ' UNARY: +
    Text = "prefix"&- TextItem ' UNARY: &
    Result = Value+-/' outer /' inner '/ '/ Other ' UNARY: +
    Result = Value+-/' no trailing gap '/Other
    Result = Value+-	 Other ' UNARY: +
    Result = Value+-	Other
    Result=-Value: Result = Value+- Other ' ASSIGN: =; UNARY: +
    Result = Value>- _
        Other
    ' UNARY-PREVIOUS-PREVIOUS: >
    Result = Value > - Other
    Result = Value>-Other
    Result = Value >-Other
    Result = Value > (- Other)
    Result = Value > CInt(- Other)
    Result = Value > SPACING_NEGATE(Other)
    Result = SPACING_UNARY(Value, Other)
    Result=SPACING_NEGATE(Value)
    Result=-SPACING_NUMBER
    Result = SPACING_NUMBER+- Other
    Result = Value>- SPACING_NUMBER
    SPACING_DESTINATION=-Value
    SPACING_ASSIGN(Result, Value)
    Result = -Value
    Result = *PointerValue
    Result = +Value
    Result = Not Value
    Result=(-Value)
    Result=CInt(-Value)
    Result =>-Value
    Result+=-Value
    Let(Result)=(-OtherItem)
    Let(Result) = -OtherItem
    VirtualItem.Stored = -Value
    Item.Stored = -Value
    Item.Indexed(1) = -Value
    Item.Stored=(-Value)
    SpacingPlace(Result)=-Value
    Dim As Integer Initialized=-Value
    If Value=-Other Then Result = Other
    Print "Result=-Value; Value>- Other"
    /' Result=-Value; Value>- Other '/
#if 0
    Result=-Value
    Result = Value>- Other
#endif
End Sub

' end of test_upstream_operator_spacing.bas
