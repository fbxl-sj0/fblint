' Project: fb-linter upstream audit
' File: test_upstream_precedence.bas
' Purpose: Exercise accepted source relationships, not optimized integer shapes.
' Responsibilities: Native values, overloads, boundaries and physical sites.
' This file intentionally does NOT execute or reorder these expressions.
#lang "fb"

Type PrecedenceValue
    Value As Integer
End Type

Operator +(ByRef Lhs As PrecedenceValue, ByVal Rhs As Integer) As Integer
    Return Lhs.Value + Rhs
End Operator

Operator And(ByRef Lhs As PrecedenceValue, ByVal Rhs As Integer) As Integer
    Return Lhs.Value And Rhs
End Operator

Type PrecedenceBoolean
    Value As Boolean
End Type

Operator +(ByRef Lhs As PrecedenceBoolean, ByVal Rhs As Integer) As Boolean
    Return Lhs.Value
End Operator

Function PrecedenceIdentity(ByVal Value As Integer) As Integer
    Return Value
End Function

Enum PrecedenceEnum
    PrecedenceFirst = 3
    PrecedenceSecond = 4
End Enum

#define PRECEDENCE_MIX(Value) Value + 1 Shl 1
#define PRECEDENCE_GROUP(Value) (Value + 1)
#define PRECEDENCE_LITERAL 3

Sub PrecedenceContexts(ByVal Value As Integer, ByVal Other As Integer, _
    ByVal Count As Integer, ByVal Fraction As Double, ByRef Item As PrecedenceValue)
    Dim As Integer Result
    Dim As Integer Values(0 To 1)
    Dim As UByte ByteValue = 3
    Dim As Short ShortValue = 3
    Dim As ULongInt WideValue = 3
    Dim As Boolean Flag = True
    Dim As Boolean BooleanResult
    Dim As PrecedenceBoolean BooleanItem
    Dim As PrecedenceEnum EnumValue = PrecedenceFirst
    Result = Value + Other Shl Count ' EXPECT: +
    Result = Value Shl Count + Other ' EXPECT: +
    Result = Value * Other Shl Count ' EXPECT: Shl
    Result = Value And Other + Count ' EXPECT: And
    Result = Value Shl Count Xor Other ' EXPECT: Xor
    Result = 1 + 2 Shl 1 ' EXPECT: +
    Result = Fraction + 2 And Value ' EXPECT: And
    Result = ByteValue + ShortValue Shl Count ' EXPECT: +
    Result = WideValue + 2 And Value ' EXPECT: And
    BooleanResult = Flag And BooleanItem + Other ' EXPECT: And
    Result = EnumValue + 2 And Value ' EXPECT: And
    Result = Item + 2 Shl Count ' EXPECT: +
    Result = Item And Value + Other ' EXPECT: And
    Result = Item.Value + Other Shl Count ' EXPECT: +
    Result = Values(0) + Other Shl Count ' EXPECT: +
    Result = PrecedenceIdentity(Value + Other Shl Count) ' EXPECT: +
    Result = Value + _
        Other Shl Count
    ' EXPECT-PREVIOUS-PREVIOUS: +
    Result = Value _
        And Other + Count ' EXPECT: And
    Result = SizeOf(Value + Other Shl Count) ' EXPECT: +
    Result = CInt(Value + Other Shl Count) ' EXPECT: +
    Result = (Value + Other Shl Count) ' EXPECT: +
    Result = (Value + Other) Shl Count
    Result = Value + (Other Shl Count)
    Result = Value Shl (Count + Other)
    Result = Value And (Other + Count)
    Result = Value Shl Count And Other Or Result ' EXPECT: And
    Result = Value And Other Or Result Xor Count Eqv Result Imp Value
    Result = Value Shl Count Shr Other
    Result = CInt(Value + Other) Shl Count
    Result = PrecedenceIdentity(Value + Other) Shl Count
    Result = -(Value + Other) Shl Count
    Result = PRECEDENCE_MIX(Value)
    Result = PRECEDENCE_GROUP(Value) Shl Count
    Result = PRECEDENCE_LITERAL + Other Shl Count ' EXPECT: +
    Result And= Value + Other
    Print "operators in text: Value + Other Shl Count"
    /' Value + Other Shl Count '/
#if 0
    Result = Value + Other Shl Count
#endif
End Sub

' end of test_upstream_precedence.bas
