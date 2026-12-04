' Project: fb-linter numeric coverage qualification
' File: numeric_contexts.bas
' Purpose: Exercise conversions in native storage, return and argument contexts.
' Responsibilities: Independent expected sites and explicit quiet controls.
' This file intentionally does NOT execute narrowing or overflowing arithmetic.
#lang "fb"

Type WideStorage
    Value As LongInt
End Type

Declare Sub AcceptWide(ByVal value As LongInt)
Declare Sub AcceptNarrow(ByVal value As Short)

Function WideReturn(ByVal left_value As Long, ByVal right_value As Long) As LongInt
    Return left_value * right_value ' WIDE: *
End Function

Function NarrowReturn(ByVal value As Long) As Short
    Return value ' NARROW: value
End Function

Function LateReturn(ByVal value As Long) As LongInt
    Return CLngInt(value * value) ' LATE: CLngInt
End Function

Sub CheckContexts(ByVal left_value As Long, ByVal right_value As Long, ByVal fraction As Double)
    Dim wide_value As LongInt = left_value * right_value ' WIDE: *
    Dim narrow_value As Short = left_value ' NARROW: left_value
    Dim holder As WideStorage
    Dim wide_array(0 To 1) As LongInt
    Dim wide_pointer As LongInt Ptr = @wide_value
    wide_value = left_value * right_value ' WIDE: *
    holder.Value = left_value * right_value ' WIDE: *
    wide_array(0) = left_value * right_value ' WIDE: *
    *wide_pointer = left_value * right_value ' WIDE: *@2
    AcceptWide(left_value * right_value) ' WIDE: *
    AcceptNarrow(left_value) ' NARROW: left_value
    narrow_value += fraction ' NARROW: fraction
    wide_value = CLngInt(left_value * right_value) ' LATE: CLngInt
    wide_value = CLngInt(left_value + right_value) ' LATE: CLngInt
    wide_value = CLngInt(left_value - right_value) ' LATE: CLngInt
    wide_value = CLngInt(left_value \ right_value) ' LATE: CLngInt
    wide_value = CLngInt(left_value Shl right_value) ' LATE: CLngInt
    wide_value = CLngInt(left_value And right_value) ' LATE: CLngInt
    narrow_value = CShort(fraction + 0.5) ' ROUND: CShort
    wide_value = CLngInt(fraction + 0.5) ' ROUND: CLngInt
    AcceptWide(CLngInt( _ ' ROUND: CLngInt
        fraction + 0.5))
    wide_value = CLngInt(left_value) * right_value
    wide_value = CLngInt(left_value) + right_value
    narrow_value = CShort(left_value)
    narrow_value = CShort(fraction)
    wide_value = CLngInt(0.5 + fraction) ' ROUND: CLngInt
End Sub

' end of numeric_contexts.bas
