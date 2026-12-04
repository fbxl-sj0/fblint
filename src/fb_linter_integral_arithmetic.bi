' Project: fb-linter native integral value queries
' File: fb_linter_integral_arithmetic.bi
' Purpose: Fold concrete selected integer operations without host signed overflow.
' Responsibilities: Width-limited words, signed bounds, shifts and integer division.
' This file intentionally does NOT parse BASIC, evaluate effects or infer operands.
#Ifndef FB_LINTER_INTEGRAL_ARITHMETIC_BI
#Define FB_LINTER_INTEGRAL_ARITHMETIC_BI

' Inputs are already-converted native integer words, not source literals.
' Unsigned arithmetic is modulo the selected width. Signed arithmetic that
' exceeds that width remains unknown rather than depending on host overflow.
' Shift counts must already be within the selected width; compiler-inserted
' count masks can be evaluated separately by the existing bitwise provider.
Private Function IntegralArithmeticMask(ByVal Bits As Integer) As ULongInt
    Select Case Bits
    Case 8, 16, 32: Return (1ull Shl Bits) - 1ull
    Case 64: Return &hffffffffffffffffull
    End Select
    Return 0
End Function

Function IntegralArithmeticApply(ByVal OperatorText As String, ByVal Bits As Integer, _
    ByVal SignedValue As Integer, ByVal LeftWord As ULongInt, ByVal RightWord As ULongInt, _
    ByRef ResultWord As ULongInt) As Integer
    ResultWord = 0
    Dim As ULongInt WordMask = IntegralArithmeticMask(Bits)
    If WordMask = 0 OrElse (LeftWord And Not WordMask) <> 0 Then Return 0
    Dim As Integer ShiftOperation = (OperatorText = "shift-left" OrElse OperatorText = "shift-right")
    If ShiftOperation Then
        If RightWord >= CULngInt(Bits) Then Return 0
    Else
        If (RightWord And Not WordMask) <> 0 Then Return 0
    End If
    Dim As ULongInt SignMask = 1ull Shl (Bits - 1)
    Dim As Integer LeftNegative = (SignedValue <> 0 AndAlso (LeftWord And SignMask) <> 0)
    Dim As Integer RightNegative = (SignedValue <> 0 AndAlso (RightWord And SignMask) <> 0)
    Dim As ULongInt ValueWord
    Select Case OperatorText
    Case "add", "subtract"
        If OperatorText = "add" Then
            ValueWord = (LeftWord + RightWord) And WordMask
        Else
            ValueWord = (LeftWord - RightWord) And WordMask
        End If
        If SignedValue Then
            Dim As Integer ResultNegative = ((ValueWord And SignMask) <> 0)
            If OperatorText = "add" Then
                If LeftNegative = RightNegative AndAlso ResultNegative <> LeftNegative Then Return 0
            Else
                If LeftNegative <> RightNegative AndAlso ResultNegative <> LeftNegative Then Return 0
            End If
        End If
    Case "multiply", "integer-divide", "modulo"
        Dim As ULongInt LeftMagnitude = LeftWord, RightMagnitude = RightWord
        If LeftNegative Then LeftMagnitude = ((Not LeftWord) + 1ull) And WordMask
        If RightNegative Then RightMagnitude = ((Not RightWord) + 1ull) And WordMask
        Dim As Integer ResultNegative = (LeftNegative Xor RightNegative)
        If OperatorText = "multiply" Then
            If SignedValue Then
                Dim As ULongInt MagnitudeLimit = SignMask - 1ull
                If ResultNegative Then MagnitudeLimit = SignMask
                If RightMagnitude <> 0 AndAlso LeftMagnitude > MagnitudeLimit \ RightMagnitude Then Return 0
            End If
            ValueWord = LeftMagnitude * RightMagnitude
        Else
            If RightMagnitude = 0 Then Return 0
            ' Even Mod can trap for the signed-minimum/-1 pair at runtime.
            ' Do not reproduce that host operation or assume its result.
            If SignedValue AndAlso LeftWord = SignMask AndAlso RightWord = WordMask Then Return 0
            If OperatorText = "integer-divide" Then
                ValueWord = LeftMagnitude \ RightMagnitude
            Else
                ValueWord = LeftMagnitude Mod RightMagnitude
                ResultNegative = LeftNegative
            End If
        End If
        If ResultNegative AndAlso ValueWord <> 0 Then ValueWord = (Not ValueWord) + 1ull
        ValueWord And= WordMask
    Case "shift-left"
        ValueWord = (LeftWord Shl CInt(RightWord)) And WordMask
    Case "shift-right"
        ValueWord = LeftWord Shr CInt(RightWord)
        If LeftNegative AndAlso RightWord <> 0 Then
            ValueWord Or= WordMask Xor (WordMask Shr CInt(RightWord))
        End If
    Case Else
        Return 0
    End Select
    ResultWord = ValueWord
    Return -1
End Function

#EndIf
' end of fb_linter_integral_arithmetic.bi
