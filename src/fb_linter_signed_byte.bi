' Project: fb-linter encoded byte policies
' File: fb_linter_signed_byte.bi
' Purpose: Review signed Byte values widened in selected integer contexts.
' Responsibilities: Original assignment/comparison/index inputs and atomic sites.
' This file intentionally does NOT identify character data from variable names.
#Ifndef FB_LINTER_SIGNED_BYTE_BI
#Define FB_LINTER_SIGNED_BYTE_BI
#Include Once "fb_linter_semantic_assignment_inputs.bi"
#Include Once "fb_linter_string_subscript_inputs.bi"
#Include Once "fb_linter_selected_type_alias_inputs.bi"

Const SIGNED_BYTE_WORK_LIMIT As LongInt = 64000000
Const SIGNED_BYTE_SITE_LIMIT As LongInt = 100000
Const SIGNED_BYTE_ASSIGNMENT As UByte = 1
Const SIGNED_BYTE_COMPARISON As UByte = 2
Const SIGNED_BYTE_SUBSCRIPT As UByte = 4

' -------------------------------------------------------------------------
' Direct source conversions and exact compiler values
' -------------------------------------------------------------------------

Private Function SignedByteGroup(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function SignedByteInteger(ByVal ExpressionRow As LongInt) As Integer
    Dim As ConversionNumericType ValueType
    If NumericSemanticExpressionType(ExpressionRow, ValueType) Then _
        Return ValueType.IsFloating = 0 AndAlso ValueType.BitWidth > 8
    If ExpressionRow = 0 Then Return 0
    If Schema27Number(ExpressionRow, 14) <> 0 Then Return 0
    Return Schema27WideIntegerType(Schema27Number(ExpressionRow, 12), Schema27Rows(ExpressionRow).ModuleOrdinal)
End Function

Private Function SignedByteInput(ByVal ExpressionRow As LongInt, ByVal SignedValue As Integer, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    ' The compiler can lower a source cast to a different E identity than its
    ' typed parser fact. Follow only the validated same-type predecessor before
    ' inspecting the original cast operands.
    ExpressionRow = ExpressionProvenanceOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    ExpressionRow = SignedByteGroup(ExpressionRow, WorkLeft)
    Dim As ConversionNumericType ValueType
    If NumericSemanticExpressionType(ExpressionRow, ValueType) Then
        If ValueType.IsFloating = 0 AndAlso ValueType.BitWidth = 8 Then
            If (ValueType.IsSigned <> 0) = (SignedValue <> 0) Then Return ExpressionRow
            Return 0
        End If
    End If
    If SignedByteInteger(ExpressionRow) = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "cast" OrElse Schema27Value(ExpressionRow, 11) <> "builtin" Then Return 0
    ' Exactly one written widening cast is eligible. An intervening UBYTE,
    ' arithmetic operation, floating cast or UDT conversion changes the input.
    ExpressionRow = SignedByteGroup(Schema27Find("E", Schema27Value(OperandRow, 4)), WorkLeft)
    If NumericSemanticExpressionType(ExpressionRow, ValueType) = 0 OrElse ValueType.IsFloating Then Return 0
    If ValueType.BitWidth = 8 AndAlso (ValueType.IsSigned <> 0) = (SignedValue <> 0) Then Return ExpressionRow
    Return 0
End Function

Private Function SignedBytePossibleNegative(ByVal ExpressionRow As LongInt) As Integer
    If ExpressionRow = 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then Return NegativeValue
    Return -1
End Function

Private Function SignedBytePossibleHighUnsigned(ByVal ExpressionRow As LongInt) As Integer
    If ExpressionRow = 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then Return Magnitude > 127
    Return -1
End Function

Private Function SignedByteMessage(ByVal Reasons As UByte) As String
    Dim As String Text
    If Reasons And SIGNED_BYTE_ASSIGNMENT Then Text += "Signed Byte is widened to an integer value. "
    If Reasons And SIGNED_BYTE_COMPARISON Then Text += "Equality compares signed Byte and unsigned UByte values. "
    If Reasons And SIGNED_BYTE_SUBSCRIPT Then Text += "Signed Byte is widened for a subscript. "
    Return Text + "Byte has range -128..127; if this value represents an encoded byte, review an explicit UByte conversion before widening. Numeric signed-byte values may be intentional. No automatic rewrite."
End Function

' -------------------------------------------------------------------------
' Complete original contexts and statement-owned publication
' -------------------------------------------------------------------------

Sub RunSignedByteChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-NUM-053"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: signed Byte checks require authoritative compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Capabilities(0 To 8) = {"source-assignment-inputs", "assignment-initializers", _
            "array-subscript-inputs", "pointer-access-origins", "selected-numeric-operands", _
            "parsed-expression-origins", "parsed-expression-input-coverage", "string-subscript-inputs", "selected-type-alias-inputs"}
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: signed Byte original context is unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As AssignmentInput Inputs()
    Dim As LongInt InputCount, WorkLeft = SIGNED_BYTE_WORK_LIMIT
    Dim As String FailureText
    If SignedByteStringInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Excluded()
    If SignedByteAliasIndex(Excluded(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If IndexAssignmentInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: signed Byte assignment coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Reasons()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Reasons(0 To Schema27RowCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As String Payload = Schema27Value(Inputs(Slot).PropertyRow, 4)
        If FblintTsvField(Payload, 4) <> "builtin" OrElse _
           Schema20Choice(FblintTsvField(Payload, 2), "|copy|initializer|let|") = 0 Then Continue For
        If Unevaluated(Schema27Number(Inputs(Slot).RightRow, 1)) OrElse SignedByteInteger(Inputs(Slot).LeftRow) = 0 Then Continue For
        Dim As LongInt ByteRow = SignedByteInput(Inputs(Slot).RightRow, -1, OriginHeads(), NextOrigins(), WorkLeft)
        If SignedBytePossibleNegative(ByteRow) AndAlso SignedByteExcluded(ByteRow, Excluded()) = 0 Then _
            Reasons(Inputs(Slot).StatementRow) Or= SIGNED_BYTE_ASSIGNMENT
    Next Slot
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Options.SignedByteComparisons
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 3), "|equal|not-equal|") Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            If Unevaluated(Schema27Number(ExpressionRow, 1)) = 0 AndAlso Schema27Value(ExpressionRow, 11) = "builtin" Then
                Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                Dim As LongInt RightRow = Schema27Find("E", Schema27Value(RowIndex, 5))
                Dim As LongInt SignedRow = SignedByteInput(LeftRow, -1, OriginHeads(), NextOrigins(), WorkLeft)
                Dim As LongInt UnsignedRow = SignedByteInput(RightRow, 0, OriginHeads(), NextOrigins(), WorkLeft)
                If SignedRow = 0 OrElse UnsignedRow = 0 Then
                    SignedRow = SignedByteInput(RightRow, -1, OriginHeads(), NextOrigins(), WorkLeft)
                    UnsignedRow = SignedByteInput(LeftRow, 0, OriginHeads(), NextOrigins(), WorkLeft)
                End If
                If SignedBytePossibleNegative(SignedRow) AndAlso SignedBytePossibleHighUnsigned(UnsignedRow) AndAlso _
                   SignedByteExcluded(SignedRow, Excluded()) = 0 AndAlso SignedByteExcluded(UnsignedRow, Excluded()) = 0 Then
                    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3))
                    Reasons(StatementRow) Or= SIGNED_BYTE_COMPARISON
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           (Left(PropertyText, 22) = "array-subscript-index:" OrElse PropertyText = "pointer-index-index" OrElse _
            PropertyText = "string-index-index") Then
            Dim As String ResultText = Schema27Value(RowIndex, 2)
            Dim As LongInt ResultRow = Schema27Find("E", ResultText)
            Dim As LongInt IndexRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As LongInt ByteRow = SignedByteInput(IndexRow, -1, OriginHeads(), NextOrigins(), WorkLeft)
            If Unevaluated(Schema27Number(ResultRow, 1)) = 0 AndAlso _
               SignedBytePossibleNegative(ByteRow) AndAlso SignedByteExcluded(ByteRow, Excluded()) = 0 Then
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", ResultText), 3))
                Reasons(StatementRow) Or= SIGNED_BYTE_SUBSCRIPT
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "signed Byte context budget exceeded"
    If Reasons(0) Then FailureText = "signed Byte context lacks a statement owner"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As UByte PendingReasons()
    ReDim Pending(0 To 31): ReDim PendingReasons(0 To 31)
    Dim As LongInt PendingCount
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "signed Byte site budget exceeded": Exit Do
        If Reasons(RowIndex) Then
            If PendingCount >= SIGNED_BYTE_SITE_LIMIT Then FailureText = "signed Byte finding limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingReasons(0 To UBound(Pending))
            End If
            Dim As AssignmentStorage Origin
            Dim As String StatementText = Schema27Value(RowIndex, 1)
            Origin.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
            Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementText, "start")
            If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
            PendingReasons(PendingCount) = Reasons(RowIndex): PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = SignedByteMessage(PendingReasons(Slot))
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: signed Byte publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = SignedByteMessage(PendingReasons(Slot))
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "num"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_signed_byte.bi
