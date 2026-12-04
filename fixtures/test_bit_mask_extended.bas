' Project: fb-linter regression fixtures
' File: test_bit_mask_extended.bas
' Purpose: Exercise compiler-valued masks and aligned integer comparisons.
' Responsibilities: Signedness, widths, casts, original folds and quiet controls.
' This file intentionally does NOT execute overflowing or invalid arithmetic.
#Lang "fb"
#Define AlignedMask(value) ((value Or 1) < 24)
Const As Integer lowMask = 1 + 2
Const As Integer alignedBoundary = 3 * 8
Declare Function NextMaskBits() As UInteger
Type MaskRecord
    flags As UInteger
End Type
Sub ReviewMasks(ByVal flags As UInteger, ByVal signedFlags As Integer, ByRef item As MaskRecord)
    Dim As Integer resultValue
    Dim values(0 To 1) As UInteger
    Dim dynamicValues() As UInteger
    ReDim dynamicValues(0 To 1)
    resultValue = (flags And 2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = (flags And 2) <> 1 ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 2) <> 1 ' EXPECT: FBL-NUM-019
    resultValue = (flags And 0) = 0 ' EXPECT: FBL-NUM-019
    resultValue = (flags And 0) <> 0 ' EXPECT: FBL-NUM-019
    resultValue = (flags And 0) < 1 ' EXPECT: FBL-NUM-019
    resultValue = (flags And lowMask) >= alignedBoundary ' EXPECT: FBL-NUM-019
    resultValue = (flags And lowMask) > lowMask ' EXPECT: FBL-NUM-019
    resultValue = (flags And lowMask) <= lowMask ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 8) < 8 ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 8) >= 8 ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 8) > 7 ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 8) <= 7 ' EXPECT: FBL-NUM-019
    resultValue = (flags Xor 0) < 0 ' EXPECT: FBL-NUM-019
    resultValue = (signedFlags Or -8) >= 0 ' EXPECT: FBL-NUM-019
    resultValue = (signedFlags Or -8) > -1 ' EXPECT: FBL-NUM-019
    resultValue = (signedFlags And -8) > -1
    resultValue = (signedFlags And -8) = 1 ' EXPECT: FBL-NUM-019
    resultValue = CByte(signedFlags Or 128) >= 0 ' EXPECT: FBL-NUM-019
    resultValue = CULngInt(flags And 2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = CULngInt(signedFlags And -2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = (2 And 4) = 2 ' EXPECT: FBL-NUM-019
    resultValue = (NextMaskBits() And 2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = (item.flags Or 2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = (values(1) And 2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = (dynamicValues(1) Or 2) = 1 ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 1) < 24 ' EXPECT: FBL-NUM-035
    resultValue = (flags Xor lowMask) >= alignedBoundary ' EXPECT: FBL-NUM-035
    resultValue = (flags Or 7) <= 23 ' EXPECT: FBL-NUM-035
    resultValue = (flags Xor 7) > 23 ' EXPECT: FBL-NUM-035
    resultValue = 24 > (1 Or flags) ' EXPECT: FBL-NUM-035
    resultValue = 23 >= (3 Xor flags) ' EXPECT: FBL-NUM-035
    resultValue = (flags Or 0) > 3 ' EXPECT: FBL-NUM-035
    resultValue = (flags Xor 0) < 24 ' EXPECT: FBL-NUM-035
    resultValue = (signedFlags Or 1) < -24 ' EXPECT: FBL-NUM-035
    resultValue = (signedFlags Xor 3) <= -25 ' EXPECT: FBL-NUM-035
    resultValue = (signedFlags Or 1) < 0 ' EXPECT: FBL-NUM-035
    resultValue = (signedFlags Xor 1) > -1 ' EXPECT: FBL-NUM-035
    resultValue = CByte(signedFlags Xor 1) < 24 ' EXPECT: FBL-NUM-035
    resultValue = CULngInt(flags Xor 1) >= 24 ' EXPECT: FBL-NUM-035
    resultValue = AlignedMask(flags) ' EXPECT: FBL-NUM-035
    resultValue = _
        (flags Or lowMask) < alignedBoundary ' EXPECT: FBL-NUM-035
    resultValue = (flags Or 8) < 24
    resultValue = (flags Xor 8) >= 24
    resultValue = (flags Or 1) <= 24
    resultValue = (flags Xor 1) > 24
    resultValue = (flags Or 1) = 24 ' EXPECT: FBL-NUM-019
    resultValue = (flags Or 1) = 25
    resultValue = (flags Xor 1) <> 24
    resultValue = (flags Xor 1) < 0
    resultValue = (flags And 3) = 2
    resultValue = (flags Or 2) = 3
    resultValue = CByte(signedFlags Xor 128) < 0
    resultValue = CUByte(signedFlags Or -256) = 1
    resultValue = SizeOf((flags Or 1) < 24)
    #If 0
        resultValue = (flags And 0) = 0
    #EndIf
End Sub
Sub ReviewShiftedMasks(ByVal byteFlags As UByte, ByVal signedByteFlags As Byte, _
    ByVal shortFlags As UShort, ByVal signedShortFlags As Short)
    Dim As Integer resultValue
    ' The comparison uses the compiler-folded value after the explicit cast.
    ' These masks can reach that value despite the wider written shift input.
    resultValue = (byteFlags And &HF0) = CUByte(&H11 Shl 4)
    resultValue = (signedByteFlags And &H70) = CByte(&H11 Shl 4)
    resultValue = (shortFlags And &HF000) = CUShort(&H11 Shl 12)
    resultValue = (signedShortFlags And &H7000) = CShort(&H11 Shl 12)
End Sub
' end of test_bit_mask_extended.bas
