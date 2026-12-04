' Project: fb-linter decimal-input policies
' File: fb_linter_decimal_float_literal.bi
' Purpose: Review binary floating literals passed to configured decimal APIs.
' Responsibilities: Actual constructor identity, original literal provenance,
' accessible string alternatives and atomic physical-source publication.
' This file intentionally does NOT recognize decimal types by name or rewrite.
#Ifndef FB_LINTER_DECIMAL_FLOAT_LITERAL_BI
#Define FB_LINTER_DECIMAL_FLOAT_LITERAL_BI
#Include Once "fb_linter_decimal_float_inputs.bi"

Const DECIMAL_FLOAT_SITE_LIMIT As Integer = 4096

' Only groups, unary signs and immutable source captures preserve the upstream
' literal predicate. Folded arithmetic and named constants are distinct inputs,
' even when the backend represents each as the same floating CONST node.
Private Function DecimalFloatLiteral(ByRef InputFact As SemanticExpressionFact, _
    ByRef LiteralFact As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = InputFact
    For Depth As Integer = 0 To DECIMAL_FLOAT_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As SemanticExpressionFact Child
        If Current.OperatorRow > 0 Then
            Dim As String Family = Schema27Value(Current.OperatorRow, 2), OperationText = Schema27Value(Current.OperatorRow, 3)
            If Family <> "group" AndAlso (Family <> "unary" OrElse _
               Schema20Choice(OperationText, "|negate|unary-plus|") = 0) Then Return 0
            If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 Then
                FailureText = "decimal floating literal wrapper is incomplete": Return 0
            End If
        Else
            Dim As SemanticNumericLiteral Literal
            If SemanticExpressionGetLiteral(Current, Literal) Then
                If Literal.Kind <> "float" Then Return 0
                If Literal.TextComplete = 0 Then FailureText = "decimal floating literal spelling is incomplete": Return 0
                LiteralFact = Current
                Return (Current.PointerDepth = 0 AndAlso (Current.Primitive = "single" OrElse Current.Primitive = "double"))
            End If
            If Len(Schema27Value(Current.RowIndex, 10)) OrElse SemanticExpressionPredecessor(Current, Child) = 0 Then Return 0
        End If
        If Child.Identity >= Current.Identity OrElse Child.ModuleOrdinal <> Current.ModuleOrdinal Then
            FailureText = "decimal floating literal provenance is inconsistent": Return 0
        End If
        Current = Child
    Next Depth
    FailureText = "decimal floating literal depth exceeded": Return 0
End Function

' Queries can also arise while the compiler considers conversions which it
' ultimately rejects. Join only the original selected constructor and the actual
' CALL's first source argument. A query on its own never establishes a use.
Private Function DecimalFloatAlternative(ByRef Fact As SemanticExpressionFact, ByVal ProcedureId As LongInt, _
    Queries() As DecimalStringQuery, Heads() As LongInt, NextRows() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = Fact
    For Depth As Integer = 0 To DECIMAL_FLOAT_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt Slot = Heads(Current.Identity), Chosen, Observed
        Dim As String StatusText
        Do While Slot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            With Queries(Slot)
                If .Values(1) = ProcedureId Then
                    If Observed AndAlso (Chosen <> .Values(5) OrElse StatusText <> .StatusText) Then
                        FailureText = "decimal constructor alternatives disagree": Return 0
                    End If
                    Observed = -1: Chosen = .Values(5): StatusText = .StatusText
                End If
            End With
            Slot = NextRows(Slot)
        Loop
        If Observed Then Return (StatusText = "selected" AndAlso DecimalStringParameter(Chosen))
        Dim As SemanticExpressionFact Child
        If Current.OperatorRow > 0 OrElse SemanticExpressionPredecessor(Current, Child) = 0 Then Exit For
        If Child.Identity >= Current.Identity OrElse Child.ModuleOrdinal <> Current.ModuleOrdinal Then
            FailureText = "decimal constructor argument provenance is inconsistent": Return 0
        End If
        Current = Child
    Next Depth
    FailureText = "decimal constructor string alternative observation is missing": Return 0
End Function

Sub RunDecimalFloatLiteralChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-061", "num") = 0 Then Exit Sub
    If Len(Options.DecimalStringTypes) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: decimal input review needs complete compiler inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 5) = {"typed-source-expressions", "parsed-expression-origins", "parsed-numeric-literals", _
        "selected-call-argument-inputs", "procedure-linkage", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: decimal input review needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = DECIMAL_FLOAT_WORK_LIMIT, QueryCount
    Dim As String FailureText
    Dim As DecimalStringQuery Queries()
    Dim As LongInt Heads(), NextRows()
    Dim As SemanticCallIndex Calls
    If DecimalStringQueries(Queries(), QueryCount, Heads(), NextRows(), WorkLeft, FailureText) = 0 OrElse _
       SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte StringTypes(0 To UBound(ContractSymbols))
    ' A numeric-only constructor can bypass overload lookup entirely. Its type
    ' has no exact-string API, so it cannot qualify. String-bearing signatures
    ' are only candidates; the compiler query still proves actual callability.
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        With ContractSymbols(ProcedureId)
            If .ProcedureKind = "constructor" AndAlso .OwnerId > 0 AndAlso DecimalStringParameter(ProcedureId) Then StringTypes(.OwnerId) = 1
        End With
    Next ProcedureId
    Dim As FormalSpanFinding Sites(0 To DECIMAL_FLOAT_SITE_LIMIT - 1)
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), SiteCount, ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: decimal input sources are incomplete: " + FailureText: Exit Sub
    End If
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
        If Schema27Number(CallRow, 4) <> 9 OrElse ProcedureId < 1 Then Continue For
        ProcedureId = NativeLifetimeIdentity(ProcedureId, FailureText)
        If ProcedureId = 0 Then Exit For
        If ContractSymbols(ProcedureId).ProcedureKind <> "constructor" Then Continue For
        Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId
        If OwnerId < 1 OrElse StringTypes(OwnerId) = 0 Then Continue For
        Dim As String QualifiedName
        If DeniedTypeQualifiedName(OwnerId, QualifiedName, WorkLeft) = 0 Then Continue For
        If InStr(";" + Options.DecimalStringTypes + ";", ";" + QualifiedName + ";") = 0 Then Continue For
        If ContractSymbols(ProcedureId).ExplicitCount < 1 Then Continue For
        Dim As LongInt ArgumentSlot
        Dim As SemanticExpressionFact InputFact, LiteralFact
        If SemanticCallSelectedArgument(Calls, Slot, 0, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String ArgumentText = Schema27Value(Calls.Nodes(ArgumentSlot).RowIndex, 1)
        ' Omitted defaults are not positional literals written at this call.
        If Schema27Value(Schema27Find("K", "node", ArgumentText, "default-argument"), 4) <> "0" Then Continue For
        If SemanticCallArgumentInput(ValLng(ArgumentText), InputFact) = 0 Then
            FailureText = "decimal constructor source argument is unavailable": Exit For
        End If
        If DecimalFloatLiteral(InputFact, LiteralFact, WorkLeft, FailureText) = 0 Then Continue For
        If DecimalFloatAlternative(InputFact, ProcedureId, Queries(), Heads(), NextRows(), WorkLeft, FailureText) = 0 Then Continue For
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(LiteralFact, Origin, WorkLeft) = 0 Then FailureText = "decimal floating literal origin is unavailable": Exit For
        If SiteCount >= DECIMAL_FLOAT_SITE_LIMIT Then FailureText = "decimal input site budget exceeded": Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Dim As Integer Duplicate
        For Position As LongInt = 0 To SiteCount - 1
            WorkLeft -= 1
            If Sites(Position).Path = Sites(SiteCount).Path AndAlso Sites(Position).LineNumber = Sites(SiteCount).LineNumber AndAlso _
               Sites(Position).ColumnNumber = Sites(SiteCount).ColumnNumber Then Duplicate = -1: Exit For
        Next Position
        If Duplicate = 0 Then SiteCount += 1
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "decimal input traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-NUM-061", _
            "Binary floating literal passed to a configured decimal constructor. Review exact text input through its accessible string constructor; the numeric value may change. No automatic rewrite.", "num"
    Next Position
End Sub

#EndIf
' end of fb_linter_decimal_float_literal.bi
