' Project: fb-linter upstream audit
' File: test_math_grouping.bas
' Purpose: Exercise complete native arithmetic-grouping review contexts.
' Responsibilities: Typed operands, explicit boundaries and macro origins.
' This file intentionally does NOT execute unsafe pointer or overflow controls.
#lang "fb"

Type GroupingNumber
    Value As Integer
End Type
Operator +(ByRef Lhs As GroupingNumber, ByRef Rhs As GroupingNumber) As GroupingNumber
    Dim As GroupingNumber Result
    Result.Value = Lhs.Value + Rhs.Value
    Return Result
End Operator
Operator *(ByRef Lhs As GroupingNumber, ByRef Rhs As GroupingNumber) As GroupingNumber
    Dim As GroupingNumber Result
    Result.Value = Lhs.Value * Rhs.Value
    Return Result
End Operator

Enum GroupingEnum
    GroupingFirst = 1
    GroupingOther = 2
End Enum
Function GroupingCall(ByVal Value As Integer) As Integer
    Return Value
End Function
Function GroupingSink(ByVal Value As Integer) As Integer
    Return Value
End Function
Function GroupingResult(ByVal Value As Integer, ByVal Other As Integer) As Integer
    GroupingResult = Value + Other * 2 ' MATH: *
End Function

#define GROUPING_ADD +
#define GROUPING_MULTIPLY *
#define GROUPING_AND And
#define GROUPING_OR Or
#define GROUPING_XOR Xor
#define GROUPING_SUBTRACT -
#define GROUPING_DIVIDE /
#define GROUPING_FUN(Value) (GroupingSink(Value))
#define GROUPING_FUN2(Value) GroupingSink((Value))
#define GROUPING_FUN3(Value) GroupingSink(Value)
#define GROUPING_FUN4(Value) GroupingSink(4 + Value)
#define GROUPING_FUN5(Value) GroupingSink(4 * Value)
#define GROUPING_IDENTITY(Value) Value
#define GROUPING_BODY(Value, Other) Value + Other * 3
#macro GROUPING_MULTILINE(Value, Other)
    Value + Other * 3
#endmacro

Const GroupingFolded As Integer = 1 + 2 * 3 ' MATH: *

#if 1 + 2 * 3 ' MATH: *
#endif
#if GROUPING_BODY(1, 2) ' MATH: GROUPING_BODY
#endif

Sub GroupingContexts(ByVal Value As Integer, ByVal Other As Integer, _
    ByVal LastValue As Integer, ByVal PointerValue As Integer Ptr)
    Dim As Integer Result, Values(0 To 2)
    Dim As Double Number, Amount
    Dim As Boolean Flag, OtherFlag, LastFlag
    Dim As GroupingEnum EnumValue
    Dim As GroupingNumber Item, OtherItem, LastItem
    Result = 1 + 2 * 3 ' MATH: *
    Result = 1 + (2 * 3)
    Result = 1 + 2 + 3
    Result = 1 * 2 * 3
    Result = 1 + 2 * 3 - 4 / 5 ' MATH: *,/
    Result = 1 + (2 * 3) - (4 / 5)
    Result = 1 And 2 + 3 Or 4 * 5 ' MATH: And,+,*
    Result = (1 And (2 + 3)) Or (4 * 5)
    Result = 1 * -2 + 4 ' MATH: *
    Result = (1 * -2) + 4
    Result = 1 * 2 * 3 + 4 + 5 ' MATH: * 3
    Result = (1 * 2 * 3) + 4 + 5
    Result = 1 + 2 Xor 3 ' MATH: +
    Result = (1 + 2) Xor 3
    Result = 2 * GroupingCall(Value) + GroupingCall(Other) ' MATH: *
    Result = 1 + Item.Value * 3 + OtherItem.Value ' MATH: *
    Result = 1U + 2 * 3 ' MATH: *
    Number = 1.05 * GroupingCall(Value) + CDbl(GroupingCall(Other)) ' MATH: *
    Result = (2 - 4 * 3 / 2) / (3 - 1) ' MATH: /
    Result = (2 - 4 * 3 / 2) ' MATH: /
    Result = ((1 + 2 * 3)) ' MATH: *
    Result = CInt(1 + 2 * 3) ' MATH: *
    Result = Value + CInt(Other * LastValue)
    If Value = 1 * 2 - 3 Then Result = 1 ' MATH: *
    Result = IIf(Value, Other + LastValue * 2, 0) ' MATH: *
    Result = GroupingSink(Value + Other * LastValue) ' MATH: *
    Values(Value) = Other + LastValue * 2 ' MATH: *
    Result = Values(0) + Values(1) * Values(2) ' MATH: *
    PointerValue[0] = Value + Other * LastValue ' MATH: *
    Result = *PointerValue + Other * LastValue ' MATH: * LastValue
    Result = SizeOf(Value + Other * LastValue) ' MATH: *
    Item = Item + OtherItem * LastItem ' MATH: *
    Item = (Item + OtherItem) * LastItem
    Flag = Flag Or OtherFlag And LastFlag ' MATH: And
    EnumValue = GroupingFirst + GroupingOther * 3 ' MATH: *
    Result = Value + Other Shl LastValue ' MATH: Shl
    Result = Value \ Other Mod LastValue ' MATH: \ 
    Result = Value Mod Other / LastValue ' MATH: /
    Result = Value / Other ^ LastValue ' MATH: ^
    Result = Value Xor Other Eqv LastValue Imp Value
    Result += Value + Other * LastValue ' MATH: *
    Result *= Value + Other
    Result += (Value + Other * LastValue) ' MATH: *
    Result = Value + _
        Other * LastValue ' MATH: *
    Result = Value + /' outer /' nested '/ comment '/ Other * LastValue ' MATH: *
    Result = Value + Other * LastValue: Result = Value * Other + LastValue ' MATH: *,*
    Result = 1 GROUPING_ADD 2 GROUPING_MULTIPLY 3 ' MATH: GROUPING_MULTIPLY
    Result = 1 GROUPING_ADD 2 GROUPING_MULTIPLY 3 GROUPING_OR 4 GROUPING_AND 5 GROUPING_XOR 6 GROUPING_SUBTRACT 7 GROUPING_DIVIDE 8 ' MATH: GROUPING_ADD,GROUPING_MULTIPLY,GROUPING_AND,GROUPING_SUBTRACT,GROUPING_DIVIDE,GROUPING_OR
    Result = GROUPING_FUN(0 + 1 * 2) ' MATH: GROUPING_FUN
    Result = GROUPING_FUN2(0 + 1 * 2) ' MATH: GROUPING_FUN2
    Result = GROUPING_FUN3(0 + 1 * 2) ' MATH: GROUPING_FUN3
    Result = GROUPING_FUN4(1 * 2) ' MATH: GROUPING_FUN4
    Result = GROUPING_FUN5(0 + 1) ' MATH: GROUPING_FUN5
    Result = GROUPING_BODY(Value, Other) ' MATH: GROUPING_BODY
    Result = GROUPING_IDENTITY(GROUPING_BODY(Value, Other)) ' MATH: GROUPING_IDENTITY
    Result = GROUPING_MULTILINE(Value, Other) ' MATH: GROUPING_MULTILINE
    Result = Value + GROUPING_IDENTITY(Other * LastValue) ' MATH: GROUPING_IDENTITY
#if 0
    Result = Value + Other * LastValue
#endif
    Print "Value + Other * LastValue"
End Sub

' end of test_math_grouping.bas
