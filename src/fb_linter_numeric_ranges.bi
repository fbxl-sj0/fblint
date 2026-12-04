' Project: fb-linter
' File: fb_linter_numeric_ranges.bi
' Purpose: Bound integer operands using compiler-selected storage and values.
' Responsibilities: Exact signed magnitudes and conservative coercion ranges.
' This file intentionally does NOT choose common types or evaluate expressions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_RANGES_BI
#Define FB_LINTER_NUMERIC_RANGES_BI

Type NumericRangeValue
    Magnitude As ULongInt
    NegativeValue As Integer
End Type

Type NumericOperandRange
    Minimum As NumericRangeValue
    Maximum As NumericRangeValue
End Type

Function NumericRangeCompare(ByRef LeftValue As NumericRangeValue, ByRef RightValue As NumericRangeValue) As Integer
    Dim As Integer LeftNegative = (LeftValue.NegativeValue AndAlso LeftValue.Magnitude <> 0)
    Dim As Integer RightNegative = (RightValue.NegativeValue AndAlso RightValue.Magnitude <> 0)
    If LeftNegative <> RightNegative Then
        If LeftNegative Then Return -1
        Return 1
    End If
    If LeftValue.Magnitude = RightValue.Magnitude Then Return 0
    If LeftValue.Magnitude < RightValue.Magnitude Then
        If LeftNegative Then Return 1
        Return -1
    End If
    If LeftNegative Then Return -1
    Return 1
End Function

Function NumericRangeMask(ByVal BitWidth As Integer) As ULongInt
    If BitWidth = 64 Then Return &HFFFFFFFFFFFFFFFFull
    If BitWidth < 1 OrElse BitWidth > 64 Then Return 0
    Return (1ull Shl BitWidth) - 1
End Function

Sub NumericRangeForType(ByRef NumericType As ConversionNumericType, ByRef OperandRange As NumericOperandRange)
    OperandRange.Minimum.Magnitude = 0: OperandRange.Minimum.NegativeValue = 0
    OperandRange.Maximum.NegativeValue = 0
    If NumericType.IsBoolean Then
        ' FreeBASIC Boolean is normalized to zero or minus one, regardless
        ' of its physical byte width or the surrounding promoted integer.
        OperandRange.Minimum.Magnitude = 1: OperandRange.Minimum.NegativeValue = -1
        OperandRange.Maximum.Magnitude = 0
    ElseIf NumericType.IsSigned Then
        OperandRange.Minimum.Magnitude = 1ull Shl (NumericType.BitWidth - 1)
        OperandRange.Minimum.NegativeValue = -1
        OperandRange.Maximum.Magnitude = OperandRange.Minimum.Magnitude - 1
    Else
        OperandRange.Maximum.Magnitude = NumericRangeMask(NumericType.BitWidth)
    End If
End Sub

Function NumericComparisonType(ByVal ExpressionRow As LongInt, ByRef NumericType As ConversionNumericType) As Integer
    If NumericSemanticExpressionType(ExpressionRow, NumericType) Then Return -1
    If ExpressionRow = 0 OrElse Schema27Number(ExpressionRow, 14) <> 0 OrElse _
       (Schema27Number(ExpressionRow, 12) And &H1FF) <> 1 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), "1")
    If Schema27Value(TypeRow, 2) <> "boolean" OrElse Schema27Value(TypeRow, 3) <> "integer" OrElse _
       Schema27Number(TypeRow, 4) <> 1 Then Return 0
    NumericType.IsFloating = 0: NumericType.IsSigned = -1
    NumericType.IsBoolean = -1: NumericType.BitWidth = 8
    Return -1
End Function

Function NumericSelectedOperand(ByVal ExpressionId As LongInt, ByVal RightOperand As Integer) As LongInt
    Dim As String KeyText = "numeric-selected-left-expression"
    If RightOperand Then KeyText = "numeric-selected-right-expression"
    Dim As LongInt ReceiptRow = Schema27Find("K", "expression", LTrim(Str(ExpressionId)), KeyText)
    Return Schema27Find("E", Schema27Value(ReceiptRow, 4))
End Function

' A selected constant already contains the compiler's conversion result.
' Unknown inputs retain their original range only when conversion preserves
' every value. Signed-to-unsigned conversion is discontinuous, so its safe
' approximation is the entire selected range rather than a guessed interval.
Function NumericRangeForOperand(ByVal OriginalRow As LongInt, ByVal SelectedRow As LongInt, _
    ByRef OperandRange As NumericOperandRange) As Integer
    Dim As ConversionNumericType OriginalType, SelectedType
    If NumericComparisonType(OriginalRow, OriginalType) = 0 OrElse _
       NumericComparisonType(SelectedRow, SelectedType) = 0 OrElse _
       OriginalType.IsFloating OrElse SelectedType.IsFloating Then Return 0
    If NumericSemanticInteger(SelectedRow, OperandRange.Minimum.Magnitude, OperandRange.Minimum.NegativeValue) Then
        OperandRange.Maximum = OperandRange.Minimum
        Return -1
    End If
    NumericRangeForType OriginalType, OperandRange
    If ConversionIntegerFits(OperandRange.Minimum.Magnitude, OperandRange.Minimum.NegativeValue, SelectedType) = 0 OrElse _
       ConversionIntegerFits(OperandRange.Maximum.Magnitude, OperandRange.Maximum.NegativeValue, SelectedType) = 0 Then _
        NumericRangeForType SelectedType, OperandRange
    Return -1
End Function

' Return zero when the ranges overlap in a way that prevents a proof.
' The other results describe truth, not an instruction to remove evaluation.
Function NumericRangeTruth(ByRef OperationText As String, ByRef LeftRange As NumericOperandRange, _
    ByRef RightRange As NumericOperandRange) As Integer
    Dim As Integer MaxLeftMinRight = NumericRangeCompare(LeftRange.Maximum, RightRange.Minimum)
    Dim As Integer MinLeftMaxRight = NumericRangeCompare(LeftRange.Minimum, RightRange.Maximum)
    Select Case OperationText
    Case "equal", "not-equal"
        If MaxLeftMinRight < 0 OrElse MinLeftMaxRight > 0 Then
            If OperationText = "equal" Then Return -1
            Return 1
        End If
        If NumericRangeCompare(LeftRange.Minimum, LeftRange.Maximum) = 0 AndAlso _
           NumericRangeCompare(RightRange.Minimum, RightRange.Maximum) = 0 AndAlso MaxLeftMinRight = 0 Then
            If OperationText = "equal" Then Return 1
            Return -1
        End If
    Case "less-than"
        If MaxLeftMinRight < 0 Then Return 1
        If MinLeftMaxRight >= 0 Then Return -1
    Case "less-or-equal"
        If MaxLeftMinRight <= 0 Then Return 1
        If MinLeftMaxRight > 0 Then Return -1
    Case "greater-than"
        If MinLeftMaxRight > 0 Then Return 1
        If MaxLeftMinRight <= 0 Then Return -1
    Case "greater-or-equal"
        If MinLeftMaxRight >= 0 Then Return 1
        If MaxLeftMinRight < 0 Then Return -1
    End Select
    Return 0
End Function

Function NumericComparisonOperator(ByRef OperationText As String) As Integer
    Select Case OperationText
    Case "equal", "not-equal", "less-than", "less-or-equal", "greater-than", "greater-or-equal": Return -1
    End Select
    Return 0
End Function

Function NumericReverseComparison(ByRef OperationText As String) As String
    Select Case OperationText
    Case "less-than": Return "greater-than"
    Case "less-or-equal": Return "greater-or-equal"
    Case "greater-than": Return "less-than"
    Case "greater-or-equal": Return "less-or-equal"
    End Select
    Return OperationText
End Function

Function NumericUngroup(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    Return 0
End Function

Function NumericIntegerBits(ByVal ExpressionRow As LongInt, ByRef NumericType As ConversionNumericType, _
    ByRef Bits As ULongInt) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) = 0 OrElse _
       ConversionIntegerFits(Magnitude, NegativeValue, NumericType) = 0 Then Return 0
    Bits = Magnitude
    If NegativeValue AndAlso Magnitude <> 0 Then Bits = Not(Magnitude - 1)
    Bits And= NumericRangeMask(NumericType.BitWidth)
    Return -1
End Function

#EndIf
' end of fb_linter_numeric_ranges.bi
