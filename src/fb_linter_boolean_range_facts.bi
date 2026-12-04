' Project: fb-linter
' File: fb_linter_boolean_range_facts.bi
' Purpose: Read stable typed comparison subjects and their exact bounds.
' Responsibilities: Original forests, IEEE order keys and literal string order.
' This file intentionally does NOT parse source expressions or infer conversions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_RANGE_FACTS_BI
#Define FB_LINTER_BOOLEAN_RANGE_FACTS_BI

Type BooleanRangeFrame
    SubjectKey As String
    Domain As String
    OperationText As String
    ValueKind As String
    ValueText As String
    Value As NumericRangeValue
    SelectedType As ConversionNumericType
End Type

Type BooleanRangeOperand
    SubjectKey As String
    ValueKind As String
    ValueText As String
    Value As NumericRangeValue
    ValueKnown As Integer
End Type

Type BooleanRangeRelation
    LeftOperand As BooleanRangeOperand
    RightOperand As BooleanRangeOperand
    OriginalLeftKey As String
    OriginalRightKey As String
    Domain As String
    OperationText As String
    SelectedType As ConversionNumericType
End Type

Union BooleanRangeFloat64
    RawBits As ULongInt
    FloatingValue As Double
End Union
Union BooleanRangeFloat32
    RawBits As ULong
    FloatingValue As Single
End Union

' -------------------------------------------------------------------------
' IEEE order keys preserve representable adjacency and unordered values
' -------------------------------------------------------------------------

Private Function BooleanRangeFloatValue(ByVal ExpressionRow As LongInt, ByRef NumericType As ConversionNumericType, _
    ByRef Result As NumericRangeValue) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As String Payload = Schema27Value(ValueRow, 4)
    If Schema27Value(ValueRow, 3) <> "float64-bits" OrElse Len(Payload) <> 18 OrElse Left(Payload, 2) <> "0x" Then Return 0
    Dim As BooleanRangeFloat64 WideValue
    WideValue.RawBits = ValULng("&H" + Mid(Payload, 3))
    ' The wire stores IEEE binary64: an all-one eleven-bit exponent and a
    ' nonzero 52-bit fraction identify NaN, which has no ordered bound key.
    If (WideValue.RawBits And &H7FF0000000000000ull) = &H7FF0000000000000ull AndAlso _
       (WideValue.RawBits And &HFFFFFFFFFFFFFull) <> 0 Then Return 0
    Dim As ULongInt Bits = WideValue.RawBits
    If NumericType.BitWidth = 32 Then
        Dim As BooleanRangeFloat32 NarrowValue
        NarrowValue.FloatingValue = CSng(WideValue.FloatingValue)
        Bits = NarrowValue.RawBits
    ElseIf NumericType.BitWidth <> 64 Then
        Return 0
    End If
    Dim As ULongInt SignBit = 1ull Shl (NumericType.BitWidth - 1)
    ' Both IEEE zeros compare equal. All other non-NaN encodings are ordered
    ' by complementing negative bits and setting the positive sign-order bit.
    If (Bits And Not SignBit) = 0 Then Bits = 0
    If Bits And SignBit Then
        Result.Magnitude = Not Bits And NumericRangeMask(NumericType.BitWidth)
    Else
        Result.Magnitude = Bits Or SignBit
    End If
    Result.NegativeValue = 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Actual constant side and original stable storage
' -------------------------------------------------------------------------

Private Function BooleanRangeManagedStringKey(ByRef Storage As AssignmentStorage, NodeRows() As Long, _
    ByVal RootId As LongInt, ManagedStrings() As UByte) As String
    Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + RootId), 4)
    If ValLng(FblintTsvField(Payload, 0)) <> 20 OrElse ValLng(FblintTsvField(Payload, 1)) <> 17 OrElse _
       FblintTsvField(Payload, 6) <> "0" OrElse FblintTsvField(Payload, 14) <> "0" Then Return ""
    Dim As LongInt ChildId = ValLng(FblintTsvField(Payload, 13))
    If ChildId < 1 OrElse ChildId > Storage.NodeCount Then Return ""
    Payload = Schema27Value(NodeRows(Storage.NodeBase + ChildId), 4)
    If ValLng(FblintTsvField(Payload, 0)) <> 17 OrElse ValLng(FblintTsvField(Payload, 1)) <> 49 OrElse _
       FblintTsvField(Payload, 6) <> "0" OrElse FblintTsvField(Payload, 13) <> "0" OrElse _
       FblintTsvField(Payload, 14) <> "0" Then Return ""
    Dim As LongInt SymbolId = ValLng(FblintTsvField(Payload, 3))
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse ManagedStrings(SymbolId) = 0 Then Return ""
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    ' FBC passes a BYVAL managed String through a descriptor pointer. The
    ' source symbol retains STRING (17), while its native load uses STRING
    ' PTR (49) followed by DEREF (20). An explicit user pointer has dtype 49
    ' on the symbol as well and cannot acquire this owned parameter proof.
    ' The body variable carries the native BYREF flag; the exact G link
    ' supplies the source formal's actual BYVAL mode without matching names.
    If Schema27Number(SymbolRow, 4) <> 17 OrElse Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       (Schema27Number(SymbolRow, 7) And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
       (Schema27Number(SymbolRow, 7) And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) <> 0 OrElse _
       ContractSymbols(SymbolId).CanonicalId < 1 Then Return ""
    Return "managed-string:" + LTrim(Str(ContractSymbols(SymbolId).CanonicalId))
End Function

Private Function BooleanRangeStringOperand(ByVal ExpressionRow As LongInt, ByRef Domain As String, _
    ByRef Operand As BooleanRangeOperand) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Operand.ValueKind = Schema27Value(ValueRow, 3)
    If Schema20Choice(Operand.ValueKind, "|bytes|wide-units|") = 0 Then Return -1
    Operand.ValueText = UCase(Schema27Value(ValueRow, 4))
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    If TypeRow = 0 Then Return 0
    Dim As String SourceKind = Schema27Value(TypeRow, 4)
    ' fb_StrCompare retains descriptor/fixed-string lengths, but ZSTRING
    ' bounds use strlen. fb_WstrCompare always stops at the first zero unit.
    ' Normalize before ASCII promotion so bytes after the terminator cannot
    ' incorrectly make an otherwise exact wide bound locale-dependent.
    If Domain = "string:wide-units" OrElse SourceKind = "zstring" Then
        Dim As Integer UnitWidth = IIf(Operand.ValueKind = "bytes", 2, 8)
        For Position As Integer = 1 To Len(Operand.ValueText) Step UnitWidth
            If Mid(Operand.ValueText, Position, UnitWidth) = String(UnitWidth, "0") Then
                Operand.ValueText = Left(Operand.ValueText, Position - 1)
                Exit For
            End If
        Next Position
    End If
    If Operand.ValueKind = "bytes" AndAlso Domain = "string:wide-units" Then
        ' Narrow bounds use the runtime locale when promoted to WSTRING.
        ' ASCII is invariant; other bytes need an actual converted value.
        Dim As String WideText
        For Position As Integer = 1 To Len(Operand.ValueText) Step 2
            Dim As String ByteText = Mid(Operand.ValueText, Position, 2)
            If ByteText > "7F" Then Return 0
            WideText += "000000" + ByteText
        Next Position
        Operand.ValueText = WideText: Operand.ValueKind = "wide-units"
    End If
    If Domain <> "string:" + Operand.ValueKind Then Return 0
    Operand.ValueKnown = -1
    Operand.SubjectKey = "constant:" + Operand.ValueText
    Return -1
End Function

' Decode each original comparison once. Both the paired range proof and the
' conjunction graph then share the same selected domain and constant values.
Private Function BooleanRangeGetRelation(ByVal ExpressionRow As LongInt, ByRef Storage As AssignmentStorage, _
    NodeRows() As Long, ManagedStrings() As UByte, ByRef Relation As BooleanRangeRelation, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If BooleanPredicateComparison(ExpressionRow) = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Relation.OperationText = Schema27Value(OperandRow, 3)
    If NumericComparisonOperator(Relation.OperationText) = 0 Then Return 0
    Dim As String LeftKey, RightKey
    If ComparisonPairKeys(Storage, NodeRows(), LeftKey, RightKey, WorkLeft, FailureText) = 0 Then Return 0
    Relation.OriginalLeftKey = LeftKey: Relation.OriginalRightKey = RightKey
    If Len(LeftKey) = 0 Then LeftKey = BooleanRangeManagedStringKey(Storage, NodeRows(), Storage.LeftRoot, ManagedStrings())
    If Len(RightKey) = 0 Then RightKey = BooleanRangeManagedStringKey(Storage, NodeRows(), Storage.RightRoot, ManagedStrings())
    If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return 0
    Relation.LeftOperand.SubjectKey = LeftKey: Relation.RightOperand.SubjectKey = RightKey
    Dim As LongInt LeftRow = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), 0)
    Dim As LongInt RightRow = NumericSelectedOperand(Schema27Number(ExpressionRow, 1), -1)
    Dim As ConversionNumericType LeftType, RightType
    If NumericComparisonType(LeftRow, LeftType) AndAlso NumericComparisonType(RightRow, RightType) Then
        If LeftType.BitWidth <> RightType.BitWidth OrElse LeftType.IsSigned <> RightType.IsSigned OrElse _
           LeftType.IsFloating <> RightType.IsFloating OrElse _
           LeftType.IsBoolean <> RightType.IsBoolean Then Return 0
        Relation.SelectedType = LeftType
        If LeftType.IsFloating Then
            Relation.LeftOperand.ValueKnown = BooleanRangeFloatValue(LeftRow, LeftType, Relation.LeftOperand.Value)
            Relation.RightOperand.ValueKnown = BooleanRangeFloatValue(RightRow, RightType, Relation.RightOperand.Value)
            If (NumericSemanticValue(LeftRow) > 0 AndAlso Relation.LeftOperand.ValueKnown = 0) OrElse _
               (NumericSemanticValue(RightRow) > 0 AndAlso Relation.RightOperand.ValueKnown = 0) Then Return 0
        Else
            Relation.LeftOperand.ValueKnown = NumericSemanticInteger(LeftRow, Relation.LeftOperand.Value.Magnitude, Relation.LeftOperand.Value.NegativeValue)
            Relation.RightOperand.ValueKnown = NumericSemanticInteger(RightRow, Relation.RightOperand.Value.Magnitude, Relation.RightOperand.Value.NegativeValue)
        End If
        Relation.Domain = "numeric:" + LTrim(Str(LeftType.BitWidth)) + ":" + LTrim(Str(LeftType.IsSigned)) + ":" + _
            LTrim(Str(LeftType.IsFloating)) + ":" + LTrim(Str(LeftType.IsBoolean))
    Else
        LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
        Dim As LongInt LeftTypeRow = Schema27Find("NT", "expression", Schema27Value(LeftRow, 1), "value")
        Dim As LongInt RightTypeRow = Schema27Find("NT", "expression", Schema27Value(RightRow, 1), "value")
        If LeftTypeRow = 0 OrElse RightTypeRow = 0 OrElse Schema27Number(LeftTypeRow, 6) <> 0 OrElse _
           Schema27Number(RightTypeRow, 6) <> 0 Then Return 0
        Dim As String LeftKind = Schema27Value(LeftTypeRow, 4), RightKind = Schema27Value(RightTypeRow, 4)
        If LeftKind = "enum" AndAlso RightKind = "enum" Then
            Dim As Integer Floating
            Relation.Domain = ComparisonPairDomain(ExpressionRow, Floating)
            If Left(Relation.Domain, 5) <> "enum:" Then Return 0
            Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), "10")
            Relation.SelectedType.BitWidth = CInt(Schema27Number(TypeRow, 4)) * 8
            Relation.SelectedType.IsSigned = -1
            Relation.LeftOperand.ValueKnown = NumericSemanticInteger(LeftRow, Relation.LeftOperand.Value.Magnitude, Relation.LeftOperand.Value.NegativeValue)
            Relation.RightOperand.ValueKnown = NumericSemanticInteger(RightRow, Relation.RightOperand.Value.Magnitude, Relation.RightOperand.Value.NegativeValue)
        ElseIf LeftKind = "boolean" AndAlso RightKind = "boolean" Then
            Relation.Domain = "boolean"
            Relation.SelectedType.BitWidth = 8: Relation.SelectedType.IsSigned = -1: Relation.SelectedType.IsBoolean = -1
        Else
            If Schema20Choice(LeftKind, "|string|fixed-string|zstring|wstring|") = 0 OrElse _
               Schema20Choice(RightKind, "|string|fixed-string|zstring|wstring|") = 0 Then Return 0
            ' astNewBOP selects rtlWstrCompare if either original operand is wide.
            ' A wide bound already has its final units, even for a narrow subject.
            Relation.Domain = "string:bytes"
            If LeftKind = "wstring" OrElse RightKind = "wstring" Then Relation.Domain = "string:wide-units"
            If BooleanRangeStringOperand(LeftRow, Relation.Domain, Relation.LeftOperand) = 0 OrElse _
               BooleanRangeStringOperand(RightRow, Relation.Domain, Relation.RightOperand) = 0 Then Return 0
            Relation.SelectedType.BitWidth = 8
        End If
    End If
    If Left(Relation.Domain, 8) = "numeric:" OrElse Left(Relation.Domain, 5) = "enum:" Then
        If Relation.LeftOperand.ValueKnown Then Relation.LeftOperand.SubjectKey = "constant:" + _
            LTrim(Str(Relation.LeftOperand.Value.NegativeValue)) + ":" + LTrim(Str(Relation.LeftOperand.Value.Magnitude))
        If Relation.RightOperand.ValueKnown Then Relation.RightOperand.SubjectKey = "constant:" + _
            LTrim(Str(Relation.RightOperand.Value.NegativeValue)) + ":" + LTrim(Str(Relation.RightOperand.Value.Magnitude))
    End If
    Return -1
End Function

Private Function BooleanRangeGetFrame(ByVal ExpressionRow As LongInt, Slots() As Long, _
    Relations() As BooleanRangeRelation, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef Frame As BooleanRangeFrame, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = ExpressionProvenanceOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt Slot = Slots(ExpressionRow)
    If Slot = 0 OrElse Len(Relations(Slot).Domain) = 0 OrElse Relations(Slot).SelectedType.IsBoolean Then Return 0
    If (Relations(Slot).LeftOperand.ValueKnown <> 0) = (Relations(Slot).RightOperand.ValueKnown <> 0) Then Return 0
    Frame.Domain = Relations(Slot).Domain: Frame.SelectedType = Relations(Slot).SelectedType
    Frame.OperationText = Relations(Slot).OperationText
    Dim As BooleanRangeOperand BoundValue
    If Relations(Slot).RightOperand.ValueKnown Then
        Frame.SubjectKey = Relations(Slot).LeftOperand.SubjectKey: BoundValue = Relations(Slot).RightOperand
    Else
        Frame.SubjectKey = Relations(Slot).RightOperand.SubjectKey: BoundValue = Relations(Slot).LeftOperand
        Frame.OperationText = NumericReverseComparison(Frame.OperationText)
    End If
    Frame.Value = BoundValue.Value: Frame.ValueKind = BoundValue.ValueKind: Frame.ValueText = BoundValue.ValueText
    Return -1
End Function

Private Sub BooleanRangeStringRanks(ByRef LeftFrame As BooleanRangeFrame, ByRef RightFrame As BooleanRangeFrame)
    ' A lexical constant pair partitions ordered strings into at most five
    ' regions. Keep an abstract between-region even when no actual string can
    ' occupy it; that can miss a proof but cannot claim a false contradiction.
    LeftFrame.Value.Magnitude = 1: RightFrame.Value.Magnitude = 1
    If LeftFrame.ValueText < RightFrame.ValueText Then
        RightFrame.Value.Magnitude = 3
    ElseIf LeftFrame.ValueText > RightFrame.ValueText Then
        LeftFrame.Value.Magnitude = 3
    End If
End Sub

#EndIf
' end of fb_linter_boolean_range_facts.bi
