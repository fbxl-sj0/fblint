' Project: fb-linter typed pointer policies
' File: fb_linter_typed_pointer_policies.bi
' Purpose: Review Boolean pointer predicates and polymorphic pointer strides.
' Responsibilities: Native types, complete IF uses and staged physical advice.
' This file intentionally does NOT prove dynamic object types or rewrite pointers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TYPED_POINTER_POLICIES_BI
#Define FB_LINTER_TYPED_POINTER_POLICIES_BI

Const TYPED_POINTER_WORK_LIMIT As LongInt = 8 * SCHEMA27_ROW_LIMIT
' Refuse before allocating the transaction's dense indexes. The shared native
' reader and provenance cache have separate budgets; this is this pass's share.
Const TYPED_POINTER_STORAGE_LIMIT As LongInt = 256 * 1024 * 1024
' FBC symb-comp.bas reserves the first two vtable entries for RTTI machinery.
' Entries after those establish actual virtual methods, including inherited ones.
Const TYPED_POINTER_VTABLE_HEADER As LongInt = 2
Const TYPED_POINTER_VIRTUAL_ATTRIBUTE As LongInt = &H100

Type TypedPointerUse
    StatementRow As LongInt
    NextUse As LongInt
End Type
Type TypedPointerFinding
    Site As FormalSpanFinding
    RuleText As String
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Original reference identities and native IF ownership
' -------------------------------------------------------------------------

Private Function TypedPointerReference(ByVal ExpressionId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While ExpressionId > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > SEMANTIC_EXPRESSION_MACRO_DEPTH Then WorkLeft = -1: Return 0
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        Dim As LongInt OperationRow = Schema27Find("EX", LTrim(Str(ExpressionId)))
        If Schema27Value(OperationRow, 2) = "group" Then
            ExpressionId = Schema27Number(OperationRow, 4): Continue Do
        End If
        ' A redundant explicit cast can lower back to a variable node. Keep
        ' the original cast intent instead of treating the lowered class as
        ' proof of a bare source reference.
        If OperationRow > 0 Then Return 0
        ' These are FBC's actual variable/member expression classes. A call,
        ' explicit cast, array element or computed address is not a bare guard.
        If Schema27Number(ExpressionRow, 8) <> 17 AndAlso Schema27Number(ExpressionRow, 8) <> 19 Then Return 0
        If (Schema27Number(ExpressionRow, 12) And &H1FF) <> 1 + &H20 Then Return 0 ' One BOOLEAN pointer.
        Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        Return SymbolId
    Loop
    Return 0
End Function

Private Sub TypedPointerAddUse(ByVal ExpressionId As LongInt, Uses() As TypedPointerUse, _
    Heads() As LongInt, ByRef UseCount As LongInt, ByRef WorkLeft As LongInt)
    Dim As LongInt SymbolId = TypedPointerReference(ExpressionId, WorkLeft)
    If SymbolId = 0 Then Exit Sub
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value( _
        Schema27Find("OWN", "expression", LTrim(Str(ExpressionId))), 3))
    If StatementRow = 0 OrElse UseCount >= UBound(Uses) Then WorkLeft = -1: Exit Sub
    UseCount += 1
    Uses(UseCount).StatementRow = StatementRow
    Uses(UseCount).NextUse = Heads(SymbolId): Heads(SymbolId) = UseCount
End Sub

Private Sub TypedPointerUseIndex(Uses() As TypedPointerUse, Heads() As LongInt, _
    ByRef UseCount As LongInt, ByRef WorkLeft As LongInt)
    ReDim Uses(0 To Schema27Count("K")): ReDim Heads(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "expression" Then
            Select Case PropertyText
            Case "pointer-dereference-operand", "pointer-index-operand"
                TypedPointerAddUse Schema27Number(RowIndex, 4), Uses(), Heads(), UseCount, WorkLeft
            Case "memory-release-kind"
                TypedPointerAddUse Schema27Number(RowIndex, 2), Uses(), Heads(), UseCount, WorkLeft
            End Select
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso PropertyText = "call-argument-expression" Then
            TypedPointerAddUse Schema27Number(RowIndex, 4), Uses(), Heads(), UseCount, WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Private Function TypedPointerGuardUse(ByVal SymbolId As LongInt, ByVal HeaderRow As LongInt, _
    ByVal IfBlockRow As LongInt, Uses() As TypedPointerUse, Heads() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Slot = Heads(SymbolId)
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = Uses(Slot).StatementRow
        If StatementRow = HeaderRow Then Return -1
        ' ELSEIF is the remaining tail of its parent IF. Uses in an earlier
        ' arm cannot excuse a later predicate; source indentation is irrelevant.
        If Schema27Number(StatementRow, 8) >= Schema27Number(HeaderRow, 8) Then
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
            Do While BlockRow > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If BlockRow = IfBlockRow Then Return -1
                BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
            Loop
        End If
        Slot = Uses(Slot).NextUse
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Target-specific class identity, not source names or presumed heap layouts
' -------------------------------------------------------------------------

Private Function TypedPointerPolymorphic(ByVal ExpressionRow As LongInt, _
    OwnVirtual() As UByte, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then Return 0
    If (Schema27Number(ExpressionRow, 12) And &H1FF) <> 20 + &H20 Then Return 0 ' One UDT pointer.
    Dim As LongInt TypeId = Schema27Number(ExpressionRow, 14)
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
    Dim As LongInt TypeRow = Schema27Find("S", LTrim(Str(TypeId)))
    Dim As LongInt ReceiptRow = Schema27Find("K", "symbol", LTrim(Str(TypeId)), "virtual-table-elements")
    If Schema27Number(TypeRow, 3) <> 10 Then WorkLeft = -1: Return 0
    ' Plain UDTs have no compiler vtable extension and consequently no K row.
    ' A type which does expose its table must also retain the element receipt;
    ' losing that receipt is incomplete evidence, not a nonvirtual exemption.
    If ReceiptRow = 0 Then
        If ContractSymbols(TypeId).VirtualTableId > 0 Then WorkLeft = -1
        Return 0
    End If
    If Schema27Number(ReceiptRow, 4) <= TYPED_POINTER_VTABLE_HEADER Then Return 0
    If Options.IgnoreInheritedVirtualFunctions Then
        Dim As LongInt ShapeRow = Schema27Find("U", LTrim(Str(TypeId)))
        ' U field 8 is FBC's unresolved abstract-method count, including
        ' inherited slots and resolved overrides. Abstract types stay eligible
        ' under the upstream option even without a locally written method.
        If ShapeRow = 0 OrElse Schema27Value(ShapeRow, 2) <> "type" Then WorkLeft = -1: Return 0
        If Schema27Number(ShapeRow, 8) = 0 AndAlso OwnVirtual(TypeId) = 0 Then Return 0
    End If
    Return -1
End Function

Private Sub TypedPointerOwnVirtualIndex(OwnVirtual() As UByte, ByRef WorkLeft As LongInt)
    ReDim OwnVirtual(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        With ContractSymbols(SymbolId)
            If .ClassId <> 3 OrElse .OriginText <> "source" OrElse _
               (.ProcedureAttributes And TYPED_POINTER_VIRTUAL_ATTRIBUTE) = 0 Then Continue For
            If .OwnerId > 0 AndAlso .OwnerId <= UBound(OwnVirtual) Then OwnVirtual(.OwnerId) = 1
        End With
    Next SymbolId
End Sub

' -------------------------------------------------------------------------
' Verify every source revision and stage every reporting site before output
' -------------------------------------------------------------------------

Private Function TypedPointerStage(ByVal ExpressionRow As LongInt, ByVal AtOperator As Integer, _
    ByRef RuleText As String, ByRef MessageText As String, Pending() As TypedPointerFinding, _
    ByRef PendingCount As LongInt, VerifiedFiles() As LongInt, SourceBytes() As String, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Fact
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, AtOperator) = 0 Then
        FailureText = "typed pointer reporting origin is unavailable": Return 0
    End If
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If VerifiedFiles(FileSlot) = Origin.FileRow Then Exit Do
        FileSlot += 1
    Loop
    Dim As LongInt LocationRow = Origin.LocationRow
    Dim As LongInt StartByte = Schema27Number(LocationRow, 9), EndByte = Schema27Number(LocationRow, 10)
    If WorkLeft < 0 OrElse FileSlot > FileCount OrElse StartByte < 0 OrElse EndByte <= StartByte OrElse _
       EndByte > Len(SourceBytes(FileSlot)) OrElse Origin.LineNumber < 1 OrElse _
       Origin.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse Origin.ColumnNumber < 1 OrElse _
       Origin.ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse PendingCount >= UBound(Pending) Then
        FailureText = "typed pointer physical range or publication budget is invalid": Return 0
    End If
    PendingCount += 1
    With Pending(PendingCount)
        .Site.Path = Origin.Path: .Site.LineNumber = CInt(Origin.LineNumber)
        .Site.ColumnNumber = CInt(Origin.ColumnNumber)
        .RuleText = RuleText: .MessageText = MessageText
    End With
    Return -1
End Function

Private Sub TypedPointerCondition(ByVal ExpressionRow As LongInt, ByVal HeaderRow As LongInt, _
    ByVal IfBlockRow As LongInt, Uses() As TypedPointerUse, Heads() As LongInt, _
    Seen() As UByte, Pending() As TypedPointerFinding, ByRef PendingCount As LongInt, VerifiedFiles() As LongInt, _
    SourceBytes() As String, ByVal FileCount As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > SEMANTIC_EXPRESSION_MACRO_DEPTH Then WorkLeft = -1: Exit Sub
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt OperationRow = Schema27Find("EX", IdentityText)
    Dim As String FamilyText = Schema27Value(OperationRow, 2), OperatorText = Schema27Value(OperationRow, 3)
    If FamilyText = "group" OrElse (FamilyText = "binary" AndAlso _
       (OperatorText = "logical-and" OrElse OperatorText = "logical-or")) Then
        TypedPointerCondition Schema27Find("E", Schema27Value(OperationRow, 4)), HeaderRow, IfBlockRow, _
            Uses(), Heads(), Seen(), Pending(), PendingCount, VerifiedFiles(), SourceBytes(), FileCount, WorkLeft, FailureText, Depth + 1
        If FamilyText = "binary" Then TypedPointerCondition Schema27Find("E", Schema27Value(OperationRow, 5)), _
            HeaderRow, IfBlockRow, Uses(), Heads(), Seen(), Pending(), PendingCount, VerifiedFiles(), SourceBytes(), _
            FileCount, WorkLeft, FailureText, Depth + 1
        Exit Sub
    End If
    Dim As LongInt SymbolId = TypedPointerReference(Schema27Number(ExpressionRow, 1), WorkLeft)
    If SymbolId = 0 Then Exit Sub
    ' Like the upstream checker, macro-generated guards and explicit pointer
    ' comparisons, casts and negations are outside this implicit-reference case.
    If Schema27Find("MR", "expression", IdentityText, "start") > 0 OrElse _
       Schema27Find("MR", "expression", IdentityText, "end") > 0 Then Exit Sub
    If TypedPointerGuardUse(SymbolId, HeaderRow, IfBlockRow, Uses(), Heads(), WorkLeft) Then Exit Sub
    If Seen(ExpressionRow) Then Exit Sub
    Seen(ExpressionRow) = 1
    TypedPointerStage ExpressionRow, 0, "FBL-BOOL-037", _
        "IF tests a BOOLEAN PTR address, not its Boolean value. Use an explicit presence test or review whether a guarded dereference was intended; no automatic fix.", _
        Pending(), PendingCount, VerifiedFiles(), SourceBytes(), FileCount, WorkLeft, FailureText
End Sub

Sub RunTypedPointerPolicies(ByRef RootPath As String)
    If SemanticTypedPointerRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: typed pointer policies require complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As Integer CheckBoolean = RuleIsEnabled("FBL-BOOL-037", "bool")
    Dim As Integer CheckPolymorphic = RuleIsEnabled("FBL-PTR-036", "ptr")
    Dim As LongInt PendingLimit = 2 * Schema27Count("E")
    Dim As LongInt StorageBytes = (PendingLimit + 1) * SizeOf(TypedPointerFinding) + _
        (Schema27RowCount + 1) * (SizeOf(LongInt) + 2 * SizeOf(UByte)) + _
        (Schema27Count("K") + 1) * SizeOf(TypedPointerUse) + _
        (CLngInt(UBound(ContractSymbols)) + 1) * (SizeOf(LongInt) + SizeOf(UByte))
    If StorageBytes > TYPED_POINTER_STORAGE_LIMIT Then
        RecordAnalysisFailure "fb-linter: typed pointer index storage budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = TYPED_POINTER_WORK_LIMIT, RowIndex = Schema27First("M")
    Do While RowIndex > 0
        Dim As String ModuleText = LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "parsed-expression-origins"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "parsed-pointer-indexes"), 3) <> "available" OrElse _
           (CheckBoolean AndAlso (Schema27Value(Schema27Find("CAP", ModuleText, "if-condition-inputs"), 3) <> "available" OrElse _
            Schema27Value(Schema27Find("CAP", ModuleText, "original-iif-inputs"), 3) <> "available" OrElse _
            Schema27Value(Schema27Find("CAP", ModuleText, "parsed-pointer-dereferences"), 3) <> "available" OrElse _
            Schema27Value(Schema27Find("CAP", ModuleText, "selected-call-argument-inputs"), 3) <> "available")) Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: typed pointer policy inputs are unavailable for " + RootPath
            Exit Sub
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount, PendingCount
    Dim As Integer FileCount
    DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As TypedPointerFinding Pending()
    ReDim Pending(0 To PendingLimit)
    If CheckBoolean AndAlso Len(FailureText) = 0 Then
        Dim As IfConditionInput Inputs()
        Dim As LongInt InputCount, HeaderBlocks(), UseHeads(), UseCount
        Dim As UByte HeaderEligible(), Seen()
        Dim As TypedPointerUse Uses()
        If IndexIfConditionInputs(Inputs(), InputCount) = 0 Then FailureText = "original IF condition closure is incomplete"
        ReDim HeaderBlocks(0 To Schema27RowCount)
        ReDim HeaderEligible(0 To Schema27RowCount): ReDim Seen(0 To Schema27RowCount)
        RowIndex = Schema27First("BLK")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Schema27Value(RowIndex, 5) = "if" Then _
                HeaderBlocks(Schema27Find("ST", Schema27Value(RowIndex, 3))) = RowIndex
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        TypedPointerUseIndex Uses(), UseHeads(), UseCount, WorkLeft
        For Slot As LongInt = 1 To InputCount
            If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
            Dim As LongInt HeaderRow = Inputs(Slot).StatementRow, IfBlockRow = HeaderBlocks(HeaderRow)
            If IfBlockRow = 0 Then IfBlockRow = Schema27Find("BLK", Schema27Value(HeaderRow, 3))
            If Schema27Value(IfBlockRow, 5) <> "if" Then FailureText = "original IF block ownership is unavailable": Exit For
            HeaderBlocks(HeaderRow) = IfBlockRow: HeaderEligible(HeaderRow) = 1
            TypedPointerCondition Inputs(Slot).ExpressionRow, HeaderRow, IfBlockRow, Uses(), UseHeads(), Seen(), _
                Pending(), PendingCount, VerifiedFiles(), SourceBytes(), FileCount, WorkLeft, FailureText
        Next Slot
        ' IF ownership is a grammar fact: expressions owned by the header are
        ' its predicate, not its THEN body. Inspect original logical inputs
        ' even inside a comparison, Not, cast or call. Their Boolean contexts
        ' survive lowering without inventing a conversion for pointer + offset.
        RowIndex = Schema27First("EX")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If Schema27Value(RowIndex, 2) = "binary" AndAlso _
               (Schema27Value(RowIndex, 3) = "logical-and" OrElse Schema27Value(RowIndex, 3) = "logical-or") Then
                Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value( _
                    Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3))
                If HeaderEligible(HeaderRow) Then TypedPointerCondition Schema27Find("E", Schema27Value(RowIndex, 1)), _
                    HeaderRow, HeaderBlocks(HeaderRow), Uses(), UseHeads(), Seen(), Pending(), PendingCount, _
                    VerifiedFiles(), SourceBytes(), FileCount, WorkLeft, FailureText
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        Dim As IifExpressionInput IifInputs()
        Dim As LongInt IifCount
        If Len(FailureText) = 0 AndAlso IndexIifExpressionInputs(IifInputs(), IifCount) = 0 Then _
            FailureText = "original IIf input closure is incomplete"
        For Slot As LongInt = 1 To IifCount
            If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value( _
                Schema27Find("OWN", "expression", Schema27Value(IifInputs(Slot).ExpressionRow, 1)), 3))
            If HeaderEligible(HeaderRow) Then TypedPointerCondition IifInputs(Slot).ConditionRow, HeaderRow, _
                HeaderBlocks(HeaderRow), Uses(), UseHeads(), Seen(), Pending(), PendingCount, _
                VerifiedFiles(), SourceBytes(), FileCount, WorkLeft, FailureText
        Next Slot
    End If
    If CheckPolymorphic AndAlso Len(FailureText) = 0 Then
        Dim As UByte OwnVirtual(), Unevaluated()
        Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
        TypedPointerOwnVirtualIndex OwnVirtual(), WorkLeft
        ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
        RowIndex = Schema27First("E")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            Dim As String IdentityText = Schema27Value(RowIndex, 1)
            Dim As LongInt OperationRow = Schema27Find("EX", IdentityText), PointerRow, ReportRow = RowIndex
            Dim As Integer AtOperator
            Dim As String OperationText
            PointerRow = 0: AtOperator = 0: OperationText = ""
            If Unevaluated(Schema27Number(RowIndex, 1)) = 0 Then
                If Schema27Value(OperationRow, 2) = "binary" AndAlso Schema27Value(RowIndex, 11) <> "overloaded" Then
                    Dim As String OperatorText = Schema27Value(OperationRow, 3)
                    If OperatorText = "add" OrElse OperatorText = "subtract" Then
                        PointerRow = Schema27Find("E", Schema27Value(OperationRow, 4))
                        If TypedPointerPolymorphic(PointerRow, OwnVirtual(), WorkLeft) = 0 Then _
                            PointerRow = Schema27Find("E", Schema27Value(OperationRow, 5))
                        If TypedPointerPolymorphic(PointerRow, OwnVirtual(), WorkLeft) Then OperationText = OperatorText
                    End If
                Else
                    Dim As LongInt IndexRow = Schema27Find("K", "expression", IdentityText, "pointer-index-operand")
                    If IndexRow > 0 Then
                        PointerRow = Schema27Find("E", Schema27Value(IndexRow, 4))
                        If TypedPointerPolymorphic(PointerRow, OwnVirtual(), WorkLeft) Then OperationText = "index"
                    End If
                End If
            End If
            If Len(OperationText) Then
                ReportRow = PointerRow
                ' Compound assignment synthesizes its load at the parsed +=/-=
                ' operator. Its operator LOC is real; the synthetic load has no
                ' editable pointer-name range. Use the real operator instead.
                If Schema27Value(Schema27Find("LOC", "expression", Schema27Value(PointerRow, 1), "range"), 11) <> "mapped" AndAlso _
                   Schema27Find("MR", "expression", Schema27Value(PointerRow, 1), "start") = 0 Then ReportRow = RowIndex: AtOperator = -1
                Dim As LongInt TypeId = Schema27Number(PointerRow, 14)
                Dim As String MessageText = "Pointer " + OperationText + " uses polymorphic compiler type '" + ContractSymbols(TypeId).NameText + _
                    "'. Its static element stride can be wrong if the dynamic object type differs; review the object or array contract. No automatic rewrite."
                TypedPointerStage ReportRow, AtOperator, "FBL-PTR-036", MessageText, Pending(), PendingCount, _
                    VerifiedFiles(), SourceBytes(), FileCount, WorkLeft, FailureText
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "typed pointer analysis budget exceeded or native type facts are incomplete"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then _
            FailureText = "typed pointer publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleText, .MessageText, _
                IIf(.RuleText = "FBL-BOOL-037", "bool", "ptr")
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_typed_pointer_policies.bi
