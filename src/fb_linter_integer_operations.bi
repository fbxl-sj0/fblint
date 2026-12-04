' Project: fb-linter numeric operation checks
' File: fb_linter_integer_operations.bi
' Purpose: Report compiler-confirmed integral identities, erasing and unit Mod.
' Responsibilities: Separate value policies, fresh decoded sites and atomic findings.
' This file intentionally does NOT guess operand types or offer source rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGER_OPERATIONS_BI
#Define FB_LINTER_INTEGER_OPERATIONS_BI
#Include Once "fb_linter_integer_identity_facts.bi"
#Include Once "fb_linter_integer_erasing_facts.bi"
#Include Once "fb_linter_modulo_one_facts.bi"

Function NativeIntegerOperatorToken(ByVal OperatorText As String) As String
    Select Case OperatorText
    Case "add": Return "+"
    Case "subtract": Return "-"
    Case "multiply": Return "*"
    Case "integer-divide": Return "\"
    Case "and": Return "AND"
    Case "or": Return "OR"
    Case "xor": Return "XOR"
    Case "shift-left": Return "SHL"
    Case "shift-right": Return "SHR"
    Case "modulo": Return "MOD"
    End Select
    Return ""
End Function

' All scratch belongs to this synchronous root pass and accepted epoch.
' Native LOC operators are checked against decoded tokens, not reparsed
' expressions. Macro-generated operators report a verified invocation anchor.
Sub RunNativeIntegerOperationChecks(ByRef RootPath As String, ByVal RuleId As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    If RuleId <> "FBL-NUM-028" AndAlso RuleId <> "FBL-NUM-031" AndAlso RuleId <> "FBL-NUM-033" Then
        RecordAnalysisFailure "fb-linter: invalid native integer operation policy": Exit Sub
    End If
    Dim As Integer Erasing = (RuleId = "FBL-NUM-031")
    Dim As Integer UnitModulo = (RuleId = "FBL-NUM-033")
    Dim As Integer Identity = (RuleId = "FBL-NUM-028")
    If (Erasing AndAlso SemanticIntegerErasingEnabled() = 0) OrElse _
       (UnitModulo AndAlso SemanticModuloOneEnabled() = 0) OrElse _
       (Identity AndAlso SemanticIntegerIdentityEnabled() = 0) Then Exit Sub
    ' Erasing and unit Mod remain enabled in their existing profiles. Optional analysis
    ' with an older producer skips this native policy; explicit selection
    ' or required semantics must explain why it cannot supply the evidence.
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If Identity OrElse SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: native integer operation requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ByteCount, RowIndex
    Dim As String FailureText
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "native integer capability budget exceeded", FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
        If ExpressionReceiptCapability(Schema27Rows(ModuleRow).ModuleOrdinal, "selected-numeric-operands") = 0 OrElse _
           ExpressionReceiptCapability(Schema27Rows(ModuleRow).ModuleOrdinal, "parsed-expression-origins") = 0 Then
            If Identity OrElse SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: native integer operation requires selected numeric operands and original ownership for " + RootPath
            Exit Sub
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Dim As ULongInt ReferenceEpoch, ConstantEpoch
    Dim As UByte References(), ConstantStates()
    Dim As UByte Unevaluated()
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    ' Original parser receipts include operands consumed only by TYPEOF or
    ' SIZEOF. Reuse the main tree's accepted interval index so these policies
    ' do not describe those operands as executable value computations.
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: native integer provenance budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingKinds()
    ReDim Pending(0 To 31)
    ReDim PendingKinds(0 To 31)
    If Identity Then
        If SemanticValueReferenceUses(References(), ReferenceEpoch, WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
        If SemanticConstantContextInit(ConstantStates(), ConstantEpoch, WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId Then
            FailureText = "native integer expression identity is unavailable": Exit Do
        End If
        If Unevaluated(ExpressionId) Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As SemanticExpressionFact ParentFact
        Dim As Integer Eligible, MessageKind
        If Erasing Then
            If IntegerErasingEligible(RowIndex, Schema27Epoch, Eligible, ParentFact, WorkLeft, FailureText) = 0 Then Exit Do
        ElseIf UnitModulo Then
            If ModuloOneEligible(RowIndex, Schema27Epoch, MessageKind, ParentFact, WorkLeft, FailureText) = 0 Then Exit Do
            Eligible = (MessageKind > 0)
        Else
            If IntegerIdentityEligible(RowIndex, References(), ReferenceEpoch, ConstantStates(), ConstantEpoch, _
                Eligible, ParentFact, WorkLeft, FailureText) = 0 Then Exit Do
        End If
        If Eligible Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(ParentFact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "native integer operation reporting origin is unavailable": Exit Do
            End If
            If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
                FailureText = "native integer operation reporting token exceeds its limit": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If Origin.Generated = 0 Then
                Dim As String ExpectedToken = NativeIntegerOperatorToken(Schema27Value(RowIndex, 3))
                Dim As String PhysicalToken = UCase(AnchorText)
                ' QB registers extended keywords with a double-underscore
                ' prefix. The parser's selected shift, not a guessed name,
                ' establishes that __Shl/__Shr are these built-in operators.
                If PhysicalToken <> ExpectedToken AndAlso _
                   ((ExpectedToken <> "SHL" AndAlso ExpectedToken <> "SHR") OrElse PhysicalToken <> "__" + ExpectedToken) Then
                    FailureText = "native integer operation does not match its physical token": Exit Do
                End If
            End If
            If UnitModulo Then
                ' Several generated operators can share one invocation anchor.
                ' Keep one warning there and retain the strongest boundary
                ' qualification. This bounded scan does not hide a Mod -1
                ' behind an earlier positive-unit operation in the same macro.
                Dim As Integer ExistingSlot = -1
                For Slot As Integer = 0 To PendingCount - 1
                    If SemanticValueSpendWork(WorkLeft, "native integer staging budget exceeded", FailureText) = 0 Then Exit For
                    If Pending(Slot).LineNumber = Site.LineNumber AndAlso Pending(Slot).ColumnNumber = Site.ColumnNumber AndAlso _
                       ComparablePath(Pending(Slot).Path) = ComparablePath(Site.Path) Then
                        ExistingSlot = Slot: Exit For
                    End If
                Next Slot
                If Len(FailureText) Then Exit Do
                If ExistingSlot >= 0 Then
                    If MessageKind > PendingKinds(ExistingSlot) Then PendingKinds(ExistingSlot) = MessageKind
                    RowIndex = Schema27Rows(RowIndex).NextTag
                    Continue Do
                End If
            End If
            If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "native integer operation site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                ReDim Preserve PendingKinds(0 To UBound(Pending))
            End If
            Pending(PendingCount) = Site
            PendingKinds(PendingCount) = MessageKind
            PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: native integer operation publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String MessageText
    If Erasing Then
        MessageText = "Built-in integral operation with compiler-valued zero cannot produce a nonzero result. " + _
            "Integer division still requires a nonzero divisor. Preserve operand evaluation, conversions and ByRef copies; no automatic rewrite is applied."
    Else
        MessageText = "Built-in integral identity operation does not change the retained operand's native value or exact type. " + _
            "Preserve operand evaluation and required conversions or ByRef copies when simplifying; no automatic rewrite is applied."
    End If
    For Slot As Integer = 0 To PendingCount - 1
        If UnitModulo Then
            Select Case PendingKinds(Slot)
            Case MODULO_ONE_NEGATIVE_BOUNDARY
                MessageText = "Built-in signed integer Mod with a compiler-selected divisor of -1 can overflow at the signed minimum; otherwise its remainder is zero. "
            Case MODULO_ONE_NEGATIVE_SAFE
                MessageText = "Built-in integer Mod with a compiler-selected divisor of -1 returns zero for these operands. "
            Case Else
                MessageText = "Built-in integer Mod with a compiler-selected divisor of one returns zero. "
            End Select
            MessageText += "Preserve operand evaluation, conversions and ByRef copies; no automatic rewrite is applied."
        End If
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            RuleId, MessageText, "num"
    Next Slot
End Sub

Sub RunIntegerIdentityChecks(ByRef RootPath As String)
    RunNativeIntegerOperationChecks RootPath, "FBL-NUM-028"
End Sub

Sub RunIntegerErasingChecks(ByRef RootPath As String)
    RunNativeIntegerOperationChecks RootPath, "FBL-NUM-031"
End Sub

Sub RunModuloOneChecks(ByRef RootPath As String)
    RunNativeIntegerOperationChecks RootPath, "FBL-NUM-033"
End Sub

#EndIf
' end of fb_linter_integer_operations.bi
