' Project: fb-linter original pointer-cast policies
' File: fb_linter_pointer_cast_policies.bi
' Purpose: Review explicit Any Ptr bridges and integer address conversions.
' Responsibilities: Original typed operands, literal identity and verified sites.
' This file intentionally does NOT infer provenance, parse casts or rewrite them.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_CAST_POLICIES_BI
#Define FB_LINTER_POINTER_CAST_POLICIES_BI

' These advisories deliberately remain opt-in outside the style profile.
' FreeBASIC can require an Any Ptr bridge between unrelated UDT pointers;
' recognizing type erasure does not prove that the bridge is redundant.
' Query handles and pending findings belong to one synchronous model epoch.
Const POINTER_CAST_POLICY_WORK_LIMIT As LongInt = 8000000
Const POINTER_CAST_POLICY_VOID As Integer = 1
Const POINTER_CAST_POLICY_INTEGER As Integer = 2
' Two dense LongInt indexes and one byte flag per accepted wire row.
Const POINTER_CAST_POLICY_INDEX_LIMIT As LongInt = 64 * 1024 * 1024

' -------------------------------------------------------------------------
' Original cast ownership and canonical source types
' -------------------------------------------------------------------------

Private Function PointerCastPolicyAny(ByRef Fact As SemanticExpressionFact) As Integer
    Return (Fact.Primitive = "any" AndAlso Fact.PointerDepth = 1 AndAlso Fact.SubtypeId = 0)
End Function

Private Function PointerCastPolicyOperand(ByRef Parent As SemanticExpressionFact, _
    ByRef Child As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticValueSpendWork(WorkLeft, "pointer cast operand budget exceeded", FailureText) = 0 Then Return 0
    If SemanticExpressionRead(Schema27Number(Parent.OperatorRow, 4), Child) = 0 OrElse _
       Child.Identity >= Parent.Identity OrElse Child.ModuleOrdinal <> Parent.ModuleOrdinal Then
        FailureText = "pointer cast original operand is unavailable": Return 0
    End If
    Dim As SemanticExpressionFact Original
    If SemanticExpressionUngroup(Child, Original, WorkLeft) = 0 Then
        FailureText = "pointer cast original grouping is unavailable": Return 0
    End If
    Child = Original
    Return -1
End Function

Private Function PointerCastPolicyFacts(ByVal RowIndex As LongInt, ByVal NativeEpoch As ULongInt, _
    ByRef Policies As Integer, ByRef Outer As SemanticExpressionFact, ByRef Bridge As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Policies = 0
    If SemanticValueSpendWork(WorkLeft, "pointer cast query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse NativeEpoch = 0 OrElse NativeEpoch <> Schema27Epoch Then
        FailureText = "pointer cast native epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Value(RowIndex, 0) <> "EX" Then
        FailureText = "pointer cast operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "cast" OrElse Schema27Value(RowIndex, 3) <> "cast" Then Return -1
    Dim As SemanticExpressionFact Child
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), Outer) = 0 Then
        FailureText = "pointer cast original result is unavailable": Return 0
    End If
    If PointerCastPolicyOperand(Outer, Child, WorkLeft, FailureText) = 0 Then Return 0
    If PointerCastPolicyAny(Outer) = 0 AndAlso PointerCastPolicyAny(Child) AndAlso _
       Schema27Value(Child.OperatorRow, 2) = "cast" AndAlso Schema27Value(Child.OperatorRow, 3) = "cast" Then
        Dim As SemanticExpressionFact Source
        If PointerCastPolicyOperand(Child, Source, WorkLeft, FailureText) = 0 Then Return 0
        If PointerCastPolicyAny(Source) = 0 Then
            Policies Or= POINTER_CAST_POLICY_VOID: Bridge = Child
        End If
    End If
    ' The original scalar type matters, not the lowered CONST/VAR class.
    ' In particular, named constants and folded arithmetic are not literals.
    If Outer.PointerDepth > 0 AndAlso Child.PointerDepth = 0 AndAlso Child.ClassId <> 25 AndAlso _
       (SemanticExpressionIsInteger(Child) OrElse Child.Primitive = "enum") Then
        Dim As SemanticNumericLiteral Literal
        ' FBC records harmless parser-precedence observations between the
        ' operand and its literal token. This bounded helper follows only
        ' equal typed values without a selected operator. It cannot follow a
        ' folded calculation or a named constant back into its initializer.
        Dim As Integer IsLiteral = SemanticExpressionFindLiteral(Child, Literal, WorkLeft)
        If WorkLeft < 0 Then FailureText = "pointer cast literal query budget exceeded": Return 0
        If IsLiteral = 0 OrElse Literal.Kind <> "integer" Then Policies Or= POINTER_CAST_POLICY_INTEGER
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Verified physical attribution and all-or-nothing publication
' -------------------------------------------------------------------------

Private Function PointerCastPolicyNativeIndex(Sources() As LongInt, Children() As LongInt, ExplicitCasts() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27RowCount < 1 OrElse Schema27RowCount > POINTER_CAST_POLICY_INDEX_LIMIT \ 17 - 1 Then
        FailureText = "pointer cast native index exceeds its storage limit": Return 0
    End If
    ReDim Sources(0 To Schema27RowCount): ReDim Children(0 To Schema27RowCount)
    ReDim ExplicitCasts(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "pointer cast native index budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "left" Then
            Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If ParentRow > 0 Then Children(ParentRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "pointer cast source index budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As SemanticExpressionFact Fact
            If NodeRow = 0 OrElse SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
               Fact.ModuleOrdinal <> Schema27Rows(NodeRow).ModuleOrdinal Then
                FailureText = "pointer cast native source ownership is invalid": Return 0
            End If
            ' Keep the outer original observation, not an earlier literal
            ' that happened to share the mutable folded AST node.
            If ExpressionId > Sources(NodeRow) Then Sources(NodeRow) = ExpressionId
            If Schema27Value(Fact.OperatorRow, 2) = "cast" Then ExplicitCasts(NodeRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function PointerCastPolicyImplicit(ByVal NodeRow As LongInt, Sources() As LongInt, Children() As LongInt, _
    ExplicitCasts() As UByte, ByRef Eligible As Integer, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0
    If SemanticValueSpendWork(WorkLeft, "implicit pointer cast budget exceeded", FailureText) = 0 Then Return 0
    If ExplicitCasts(NodeRow) OrElse (Schema27Number(NodeRow, 8) And &H1E0) = 0 Then Return -1
    ' Pointer arithmetic lowered through integer addresses is excluded below,
    ' using its positively retained original pointer type. A prototype default
    ' may have no node path but still owns an exact original expression.
    Dim As LongInt ClassId = Schema27Number(NodeRow, 4), SourceId
    If ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
        Dim As LongInt ChildRow = Children(NodeRow)
        If ChildRow = 0 Then FailureText = "implicit pointer cast lacks its native operand": Return 0
        Dim As LongInt Dtype = Schema27Number(ChildRow, 8)
        If (Dtype And &H1E0) <> 0 Then Return -1
        Select Case Dtype And 31
        Case 1, 2, 3, 5, 6, 8, 9, 10, 11, 12, 13, 14
        Case Else: Return -1
        End Select
        SourceId = Sources(ChildRow)
    ElseIf ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST Then
        Dim As LongInt ValueRow = Schema27Find("C", "node", Schema27Value(NodeRow, 1))
        If ValueRow = 0 Then FailureText = "implicit pointer constant value is unavailable": Return 0
        If Schema27Value(ValueRow, 3) <> "signed" AndAlso Schema27Value(ValueRow, 3) <> "unsigned" Then Return -1
        ' An implicit folded null value is a null-pointer conversion, not a
        ' runtime integer address conversion. Explicit casts retain intent.
        If Schema27Value(ValueRow, 4) = "0" Then Return -1
        SourceId = Sources(NodeRow)
    Else
        Return -1
    End If
    ' Native source links are partial. Missing links therefore REFUSE the
    ' transaction; they never establish that an integer address is safe.
    If SourceId = 0 OrElse SemanticExpressionRead(SourceId, Fact) = 0 Then
        FailureText = "implicit pointer cast original input is unavailable": Return 0
    End If
    If Fact.ModuleOrdinal <> Schema27Rows(NodeRow).ModuleOrdinal Then
        FailureText = "implicit pointer cast input belongs to another module": Return 0
    End If
    Dim As SemanticExpressionFact Original
    If SemanticExpressionUngroup(Fact, Original, WorkLeft) = 0 Then
        FailureText = "implicit pointer cast grouping is unavailable": Return 0
    End If
    Fact = Original
    If Fact.PointerDepth > 0 OrElse Fact.ClassId = 25 Then Return -1
    If SemanticExpressionIsInteger(Fact) = 0 AndAlso Fact.Primitive <> "enum" Then Return -1
    Dim As SemanticNumericLiteral Literal
    Dim As Integer IsLiteral = SemanticExpressionFindLiteral(Fact, Literal, WorkLeft)
    If WorkLeft < 0 Then FailureText = "implicit pointer cast literal budget exceeded": Return 0
    Eligible = (IsLiteral = 0 OrElse Literal.Kind <> "integer")
    Return -1
End Function

Private Function PointerCastPolicySite(ByRef Fact As SemanticExpressionFact, ByRef Site As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal ExplicitCast As Integer = -1) As Integer
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, ExplicitCast) = 0 Then
        FailureText = "pointer cast reporting origin is unavailable": Return 0
    End If
    If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
        FailureText = "pointer cast reporting token exceeds its limit": Return 0
    End If
    Dim As String AnchorText
    If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    If ExplicitCast AndAlso Origin.Generated = 0 AndAlso UnnecessaryCastPhysicalToken(Fact, AnchorText) = 0 Then
        FailureText = "pointer cast does not match its physical token": Return 0
    End If
    Return -1
End Function

Sub RunPointerCastPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticPointerCastPoliciesEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: pointer cast policies require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As Integer Enabled = IIf(RuleIsEnabled("FBL-PTR-037", "ptr"), POINTER_CAST_POLICY_VOID, 0) Or _
        IIf(RuleIsEnabled("FBL-PTR-038", "ptr"), POINTER_CAST_POLICY_INTEGER, 0)
    Dim As LongInt WorkLeft = POINTER_CAST_POLICY_WORK_LIMIT, ModuleRow = Schema27First("M"), RowIndex, ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "pointer cast capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 OrElse _
           ((Enabled And POINTER_CAST_POLICY_INTEGER) AndAlso _
            (ExpressionReceiptCapability(ModuleOrdinal, "parsed-numeric-literals") = 0 OrElse _
             ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
             ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0)) Then
            FailureText = "pointer cast policies require original operands, literals and macro origins": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingPolicies()
    ReDim Pending(0 To 31): ReDim PendingPolicies(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As Integer Policies
        Dim As SemanticExpressionFact Outer, Bridge
        If PointerCastPolicyFacts(RowIndex, Schema27Epoch, Policies, Outer, Bridge, WorkLeft, FailureText) = 0 Then Exit Do
        Policies And= Enabled
        For Policy As Integer = POINTER_CAST_POLICY_VOID To POINTER_CAST_POLICY_INTEGER
            If (Policies And Policy) = 0 Then Continue For
            If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "pointer cast site limit exceeded": Exit For
            Dim As SemanticExpressionFact Anchor = Outer
            If Policy = POINTER_CAST_POLICY_VOID Then Anchor = Bridge
            Dim As FormalSpanFinding Site
            If PointerCastPolicySite(Anchor, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingPolicies(0 To UBound(Pending))
            End If
            Pending(PendingCount) = Site: PendingPolicies(PendingCount) = Policy: PendingCount += 1
        Next Policy
        If Len(FailureText) Then Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 AndAlso (Enabled And POINTER_CAST_POLICY_INTEGER) Then
        Dim As LongInt Sources(), Children()
        Dim As UByte ExplicitCasts()
        If PointerCastPolicyNativeIndex(Sources(), Children(), ExplicitCasts(), WorkLeft, FailureText) Then
            RowIndex = Schema27First("N")
            Do While RowIndex > 0
                Dim As Integer Eligible
                Dim As SemanticExpressionFact Fact
                If PointerCastPolicyImplicit(RowIndex, Sources(), Children(), ExplicitCasts(), Eligible, Fact, WorkLeft, FailureText) = 0 Then Exit Do
                If Eligible Then
                    If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "implicit pointer cast site limit exceeded": Exit Do
                    Dim As FormalSpanFinding Site
                    If PointerCastPolicySite(Fact, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText, 0) = 0 Then Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        ReDim Preserve PendingPolicies(0 To UBound(Pending))
                    End If
                    Pending(PendingCount) = Site: PendingPolicies(PendingCount) = POINTER_CAST_POLICY_INTEGER: PendingCount += 1
                End If
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
        End If
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' The reporter deduplicates each rule and physical macro site separately.
    ' Reserve its worst-case scans before reporting, rather than publishing a
    ' partial root and discovering a resource or source failure afterwards.
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: pointer cast publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        If PendingPolicies(Slot) = POINTER_CAST_POLICY_VOID Then
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-PTR-037", _
                "Explicit cast chain erases its original type through Any Ptr. Review the pointee/layout contract; FreeBASIC may require this bridge, so removal is not presumed safe.", "ptr"
        Else
            ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-PTR-038", _
                "Nonliteral integer-to-pointer conversion. Keeping address arithmetic pointer-typed can preserve optimizer provenance on C/LLVM backends; literal hardware addresses are exempt. No automatic rewrite.", "ptr"
        End If
    Next Slot
End Sub

#EndIf
' end of fb_linter_pointer_cast_policies.bi
