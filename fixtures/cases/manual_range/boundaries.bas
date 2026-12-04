' Project: fb-linter manual range qualification
' File: boundaries.bas
' Purpose: Cover typed integer intervals and changed or effectful alternatives.
' Responsibilities: Full-width limits, overlaps, gaps and noninteger exclusions.
' This file intentionally does NOT implement an analysis rule.
#Lang "fb"

Const minimumSigned As LongInt = CLngInt(&H8000000000000000ULL)
Const maximumSigned As LongInt = &H7FFFFFFFFFFFFFFFLL
#Define I128Minimum Cast(Integer<128>, Cast(UInteger<128>, -1) Shl 127)
#Define I128Maximum Cast(Integer<128>, Cast(UInteger<128>, -1) Shr 1)
#Define U128Maximum Cast(UInteger<128>, -1)

Function UnknownBound() As Integer
    Print "effect"
    Return 1
End Function

Sub Boundaries(ByVal signedValue As LongInt, ByVal unsignedValue As ULongInt, _
    ByVal smallValue As Byte, ByVal unknownValue As Integer)
    Select Case signedValue
    Case minimumSigned + 2, minimumSigned, minimumSigned + 1 ' expected range
        Print 1
    Case maximumSigned - 2, maximumSigned - 1, maximumSigned ' expected range
        Print 2
    Case -2, -1, 0, 1, 2 ' expected range
        Print 3
    Case -2000000000 To 0, 1 To 2000000000 ' expected range
        Print 4
    End Select
    Select Case signedValue
    Case 1 To 5, 3 To 7, 6 To 10 ' expected range
        Print 5
    Case 12, 12, 13, 14 ' expected range
        Print 6
    End Select
    Select Case signedValue
    Case 1, 2
        Print 7
    Case 4 To 7
        Print 8
    Case 9 To 12, 14 To 17
        Print 9
    Case UnknownBound(), 20, 21
        Print 10
    Case unknownValue, 23, 24
        Print 11
    Case Is > 30, 31, 32
        Print 12
    End Select
    Select Case unsignedValue
    Case &HFFFFFFFFFFFFFFFDULL, &HFFFFFFFFFFFFFFFEULL, &HFFFFFFFFFFFFFFFFULL ' expected range
        Print 13
    Case -1, 0, 1
        Print 14
    End Select
    Select Case smallValue
    Case -128, -127, -126 ' expected range
        Print 15
    Case 125, 126, 127 ' expected range
        Print 16
    End Select
End Sub

Sub NonIntegerSelectors(ByVal textValue As String, ByVal realValue As Double, ByVal flagValue As Boolean)
    Select Case textValue
    Case "a", "b", "c"
        Print 17
    End Select
    Select Case realValue
    Case 1, 2, 3
        Print 18
    End Select
    Select Case flagValue
    Case False, True, False
        Print 19
    End Select
End Sub

Sub WideBoundaries(ByVal signedValue As Integer<128>, ByVal unsignedValue As UInteger<128>)
    Select Case signedValue
    Case I128Minimum, I128Minimum + 1, I128Minimum + 2 ' expected range
        Print 20
    Case I128Maximum - 2, I128Maximum - 1, I128Maximum ' expected range
        Print 21
    Case -1, 0, 1 ' expected range
        Print 22
    Case I128Minimum To -1, 0 To I128Maximum ' expected range
        Print 23
    End Select
    Select Case unsignedValue
    Case U128Maximum - 2, U128Maximum - 1, U128Maximum ' expected range
        Print 24
    Case Cast(UInteger<128>, -1), Cast(UInteger<128>, 0), Cast(UInteger<128>, 1)
        Print 25
    End Select
End Sub

Boundaries 0, 0, 0, 0
NonIntegerSelectors "ab", 1.5, False
WideBoundaries 0, 0
' end of boundaries.bas
