' Project: fb-linter numeric widening queries
' File: fb_linter_late_widening.bi
' Purpose: Bound original integer calculations before a later conversion.
' Responsibilities: Target-selected widths, bounded query reuse and field destinations.
' This file intentionally does NOT parse source, evaluate wide values or publish findings.
#Ifndef FB_LINTER_LATE_WIDENING_BI
#Define FB_LINTER_LATE_WIDENING_BI

' One bit beyond the largest supported integer domain represents an unknown
' or larger calculation. Bit counts saturate here; no value carrier
' is shifted by a 128-bit count. The memo belongs to one synchronous pass.
Const NUMERIC_WIDENING_UNKNOWN_BITS As Integer = 129
Const NUMERIC_WIDENING_MEMO_BYTES As LongInt = 8 * 1024 * 1024
Const NUMERIC_POLICY_PORTABLE_WIDENING As Integer = 8192
Const NUMERIC_POLICY_IMPLICIT_WIDENING As Integer = 16384

Type NumericWideningWidth
    RequiredBits As UShort
    MinimumBits As UShort
    State As UByte
End Type

Function NumericWideningType(ByVal ExpressionRow As LongInt, ByRef NumericType As ConversionNumericType) As Integer
    If NumericSemanticExpressionType(ExpressionRow, NumericType, -1, -1) Then _
        Return (NumericType.IsFloating = 0)
    ' Enum leaves supply storage width, not an assumed ordinal range. Their
    ' enclosing built-in operation must still have a plain integer result.
    If ExpressionRow = 0 OrElse (Schema27Number(ExpressionRow, 12) And &H1FF) <> 10 OrElse _
       Schema27Number(ExpressionRow, 14) <= 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), "10")
    Dim As LongInt Bytes = Schema27Number(TypeRow, 4)
    If Bytes <> 1 AndAlso Bytes <> 2 AndAlso Bytes <> 4 AndAlso Bytes <> 8 Then Return 0
    NumericType.IsFloating = 0: NumericType.IsBoolean = 0
    NumericType.IsSigned = (Schema27Number(TypeRow, 6) <> 0): NumericType.BitWidth = CInt(Bytes * 8)
    Return -1
End Function

Function NumericWideningMinimumBits(ByVal ExpressionRow As LongInt, ByRef NumericType As ConversionNumericType) As Integer
    Dim As Integer Minimum = NumericType.BitWidth
    Dim As LongInt BaseType = Schema27Number(ExpressionRow, 12) And 31
    ' INTEGER/UINTEGER can select 32 or 64 bits. Fixed-width operands keep
    ' their own minimum: a normalized INTEGER result does not make a written
    ' LONGINT operand narrower on another target.
    If (BaseType = 8 OrElse BaseType = 9) AndAlso Minimum = 64 Then
        Minimum = 32
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then
            Dim As ConversionNumericType NarrowType = NumericType
            NarrowType.BitWidth = 32
            If ConversionIntegerFits(Magnitude, NegativeValue, NarrowType) = 0 Then Minimum = 64
        End If
    End If
    Return Minimum
End Function

Declare Function NumericWideningWidthFor(ByVal ExpressionRow As LongInt, _
    ByRef ResultWidth As NumericWideningWidth, Memo() As NumericWideningWidth, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer

Function NumericWideningOperand(ByVal OriginalRow As LongInt, ByVal SelectedRow As LongInt, _
    ByRef ResultWidth As NumericWideningWidth, Memo() As NumericWideningWidth, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer) As Integer
    Dim As ConversionNumericType OriginalType, SelectedType
    If NumericWideningType(OriginalRow, OriginalType) AndAlso NumericWideningType(SelectedRow, SelectedType) Then
        ' A sign-changing or narrowing coercion can occupy more of its selected
        ' domain than the old operand did. Use the actual selected snapshot in
        ' that case; small original BYTE ranges only survive lossless promotion.
        If ConversionTypeLoss(OriginalType, SelectedType) <> 0 Then _
            Return NumericWideningWidthFor(SelectedRow, ResultWidth, Memo(), OriginHeads(), NextOrigins(), WorkLeft, Depth)
    End If
    If NumericWideningWidthFor(OriginalRow, ResultWidth, Memo(), OriginHeads(), NextOrigins(), WorkLeft, Depth) Then Return -1
    Return NumericWideningWidthFor(SelectedRow, ResultWidth, Memo(), OriginHeads(), NextOrigins(), WorkLeft, Depth)
End Function

Function NumericWideningWidthFor(ByVal ExpressionRow As LongInt, _
    ByRef ResultWidth As NumericWideningWidth, Memo() As NumericWideningWidth, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer) As Integer
    ResultWidth.RequiredBits = 0: ResultWidth.MinimumBits = 0: ResultWidth.State = 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
    If Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionProvenanceOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 OrElse WorkLeft < 0 Then Return 0
    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1)
    Dim As Integer Cached = (Identity > 0 AndAlso Identity <= UBound(Memo))
    If Cached Then
        If Memo(Identity).State = 1 Then WorkLeft = -1: Return 0
        If Memo(Identity).State = 2 Then ResultWidth = Memo(Identity): Return (ResultWidth.MinimumBits <> 0)
        Memo(Identity).State = 1
    End If
    Dim As ConversionNumericType NumericType
    If NumericWideningType(ExpressionRow, NumericType) = 0 Then
        If Cached Then Memo(Identity).State = 2
        Return 0
    End If
    ResultWidth.RequiredBits = CUShort(NumericType.BitWidth)
    ResultWidth.MinimumBits = CUShort(NumericWideningMinimumBits(ExpressionRow, NumericType))
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2), OperationText = Schema27Value(OperandRow, 3)
    If KindText = "binary" Then
        Dim As NumericWideningWidth LeftWidth, RightWidth
        Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
        If NumericWideningOperand(LeftRow, NumericSelectedOperand(Identity, 0), LeftWidth, _
            Memo(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) AndAlso _
           NumericWideningOperand(RightRow, NumericSelectedOperand(Identity, -1), RightWidth, _
            Memo(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) Then
            If LeftWidth.MinimumBits > ResultWidth.MinimumBits Then ResultWidth.MinimumBits = LeftWidth.MinimumBits
            If RightWidth.MinimumBits > ResultWidth.MinimumBits Then ResultWidth.MinimumBits = RightWidth.MinimumBits
            Dim As Integer Needed = NumericType.BitWidth
            Select Case OperationText
            Case "multiply": Needed = LeftWidth.RequiredBits + RightWidth.RequiredBits
            Case "add", "subtract"
                Needed = LeftWidth.RequiredBits
                If RightWidth.RequiredBits > Needed Then Needed = RightWidth.RequiredBits
                Needed += 1
            Case "shift-left"
                Dim As ULongInt Count
                Dim As Integer NegativeCount
                Needed = NUMERIC_WIDENING_UNKNOWN_BITS
                Dim As LongInt CountRow = NumericSelectedOperand(Identity, -1)
                If CountRow = 0 Then CountRow = RightRow
                If NumericSemanticInteger(CountRow, Count, NegativeCount) Then
                    ' FreeBASIC diagnoses and masks constant shift counts to
                    ' the selected result width. Preserve that language rule,
                    ' including negative counts, rather than assume C shifts.
                    Dim As Integer CountMask = NumericType.BitWidth - 1
                    Dim As Integer SelectedCount = CInt(Count And CULngInt(CountMask))
                    If NegativeCount Then SelectedCount = (NumericType.BitWidth - SelectedCount) And CountMask
                    Needed = LeftWidth.RequiredBits + SelectedCount
                End If
            Case "modulo"
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If NumericSemanticInteger(RightRow, Magnitude, NegativeValue) AndAlso NegativeValue = 0 AndAlso Magnitude > 0 Then
                    Needed = 0
                    Do While Magnitude > 0
                        Needed += 1: Magnitude Shr= 1
                    Loop
                End If
            End Select
            If Needed > NUMERIC_WIDENING_UNKNOWN_BITS Then Needed = NUMERIC_WIDENING_UNKNOWN_BITS
            ResultWidth.RequiredBits = CUShort(Needed)
        Else
            ResultWidth.RequiredBits = NUMERIC_WIDENING_UNKNOWN_BITS
            ResultWidth.MinimumBits = NUMERIC_WIDENING_UNKNOWN_BITS
        End If
    ElseIf KindText = "unary" Then
        If OperationText = "not" Then ResultWidth.RequiredBits = NUMERIC_WIDENING_UNKNOWN_BITS
        Dim As NumericWideningWidth InputWidth
        If NumericWideningWidthFor(Schema27Find("E", Schema27Value(OperandRow, 4)), InputWidth, _
            Memo(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) Then
            If InputWidth.MinimumBits > ResultWidth.MinimumBits Then ResultWidth.MinimumBits = InputWidth.MinimumBits
        End If
    ElseIf KindText <> "cast" AndAlso KindText <> "unary" Then
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then
            If ConversionIntegerFits(Magnitude, NegativeValue, NumericType) = 0 Then
                ResultWidth.RequiredBits = NUMERIC_WIDENING_UNKNOWN_BITS
            ElseIf NegativeValue = 0 Then
                ResultWidth.RequiredBits = 0
                Do While Magnitude > 0
                    ResultWidth.RequiredBits += 1: Magnitude Shr= 1
                Loop
            End If
        End If
    End If
    ResultWidth.State = 2
    If Cached Then Memo(Identity) = ResultWidth
    Return (WorkLeft >= 0)
End Function

Function NumericWideningMacro(ByVal ExpressionRow As LongInt) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Return Schema27Find("MR", "expression", IdentityText, "start") > 0 OrElse _
        Schema27Find("MR", "expression", IdentityText, "operator") > 0
End Function

Function NumericWideningFieldTargets(Targets() As UByte, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 3) = "source-assignment-symbol" Then
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 4))
            If Schema27Number(SymbolRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                Dim As LongInt WidthRow = Schema27Find("K", "symbol", Schema27Value(SymbolRow, 1), "bit-width")
                Dim As LongInt Bits
                If WidthRow = 0 OrElse FblintParseSemanticInteger(Schema27Value(WidthRow, 4), Bits) = 0 OrElse _
                   Bits < 0 OrElse Bits > 128 Then Return 0
                If Bits > 0 Then
                    ' A bit field cannot be wider than its declared storage.
                    ' A contradictory producer fact must not turn a truncating
                    ' store into a spurious widening warning.
                    Dim As Integer StorageBits = NumericSemanticIntegerWidth(Schema27Number(SymbolRow, 4), _
                        Schema27Number(SymbolRow, 5), Schema27Rows(SymbolRow).ModuleOrdinal)
                    If StorageBits = 0 OrElse Bits > StorageBits Then Return 0
                    Dim As LongInt ExpressionRow = ExpressionProvenanceOriginal( _
                        Schema27Find("E", Schema27Value(RowIndex, 2)), OriginHeads(), NextOrigins(), WorkLeft)
                    Dim As LongInt Identity = Schema27Number(ExpressionRow, 1)
                    If Identity < 1 OrElse Identity > UBound(Targets) Then Return 0
                    If Targets(Identity) <> 0 AndAlso Targets(Identity) <> Bits Then Return 0
                    Targets(Identity) = CUByte(Bits)
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (WorkLeft >= 0)
End Function

' Explicit intermediate casts are barriers. Only transparent parser groups
' are removed before selecting the immediate built-in calculation. A separate
' storage override handles bit fields before either widening or portability.
Function NumericWideningCalculation(ByVal InputRow As LongInt, _
    ByVal TargetDataType As LongInt, ByVal FieldBits As Integer, Memo() As NumericWideningWidth, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    InputRow = ExpressionProvenanceOriginal(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
    If InputRow = 0 OrElse WorkLeft < 0 OrElse NumericWideningMacro(InputRow) Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(InputRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2), OperationText = Schema27Value(OperandRow, 3)
    If Not ((KindText = "binary" AndAlso (OperationText = "add" OrElse OperationText = "subtract" OrElse _
        OperationText = "multiply" OrElse OperationText = "shift-left")) OrElse _
        (KindText = "unary" AndAlso OperationText = "not")) Then Return 0
    Dim As Integer InputBits = NumericSemanticIntegerWidth(Schema27Number(InputRow, 12), _
        Schema27Number(InputRow, 14), Schema27Rows(InputRow).ModuleOrdinal)
    Dim As Integer TargetBits = NumericSemanticIntegerWidth(TargetDataType, 0, Schema27Rows(InputRow).ModuleOrdinal)
    If InputBits = 0 OrElse TargetBits = 0 Then Return 0
    If FieldBits > 0 Then TargetBits = FieldBits
    If TargetBits < InputBits Then Return 0
    Dim As NumericWideningWidth ResultWidth
    If NumericWideningWidthFor(InputRow, ResultWidth, Memo(), OriginHeads(), NextOrigins(), WorkLeft) = 0 Then Return 0
    If ResultWidth.RequiredBits <= InputBits AndAlso NumericSemanticConstantOverflow(InputRow) = 0 Then Return 0
    If TargetBits > InputBits Then Return 1
    If FieldBits > 0 Then Return 0
    Dim As ConversionNumericType TargetType
    If NumericSemanticType(TargetDataType, 0, TargetType, Schema27Rows(InputRow).ModuleOrdinal, -1) = 0 Then Return 0
    Dim As Integer TargetMinimum = TargetType.BitWidth
    If ((TargetDataType And 31) = 8 OrElse (TargetDataType And 31) = 9) AndAlso TargetMinimum = 64 Then TargetMinimum = 32
    If TargetMinimum > ResultWidth.MinimumBits Then Return 2
    Return 0
End Function

#EndIf
' end of fb_linter_late_widening.bi
