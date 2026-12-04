' Project: fb-linter assignment checks
' File: fb_linter_numeric_assignment_rules.bi
' Purpose: Review built-in reassignment from original compiler operands.
' Responsibilities: Selected operators, canonical storage and exact origins.
' This file intentionally does NOT parse operators or variable names from text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_ASSIGNMENT_RULES_BI
#Define FB_LINTER_NUMERIC_ASSIGNMENT_RULES_BI

Type NumericAssignmentFinding
    Site As FormalSpanFinding
    RuleId As String
    MessageText As String
End Type

Private Function NumericAssignmentVariable(ByVal ExpressionRow As LongInt) As LongInt
    Dim As ConversionNumericType NumericType
    Dim As LongInt ClassId = Schema27Number(ExpressionRow, 8)
    If NumericSemanticExpressionType(ExpressionRow, NumericType) = 0 OrElse _
       (ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF) OrElse _
       Schema27Find("EX", Schema27Value(ExpressionRow, 1)) <> 0 Then Return 0
    ' The atom parser distinguishes an implicit BYREF load from a written
    ' pointer dereference. Its bound-value receipt survives AST lowering.
    Dim As LongInt BindingRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "bound-value-symbol")
    Dim As LongInt SymbolId = Schema27Number(BindingRow, 4)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT)) Then Return 0
        Return .CanonicalId
    End With
End Function

' -------------------------------------------------------------------------
' Original operators and matching storage operands
' -------------------------------------------------------------------------

Private Function NumericAssignmentOperator(ByRef Code As String) As String
    Select Case Code
    Case "add": Return "+="
    Case "subtract": Return "-="
    Case "multiply": Return "*="
    Case "divide": Return "/="
    Case "integer-divide": Return "\="
    Case "modulo": Return "Mod="
    Case "and": Return "And="
    Case "or": Return "Or="
    Case "xor": Return "Xor="
    Case "equivalence": Return "Eqv="
    Case "implication": Return "Imp="
    Case "shift-left": Return "Shl="
    Case "shift-right": Return "Shr="
    Case "power": Return "^="
    Case "concatenate": Return "&="
    Case "logical-and": Return "AndAlso="
    Case "logical-or": Return "OrElse="
    End Select
    Return ""
End Function

Private Function NumericAssignmentOriginal(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Do While ExpressionRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt OriginalRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OriginalRow, 2) <> "group" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OriginalRow, 4))
    Loop
    Return 0
End Function

Private Function NumericAssignmentPlace(ByRef Storage As AssignmentStorage, Nodes() As Long, Keys() As String, _
    ByVal Root As LongInt, ByVal OriginalRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    OriginalRow = NumericAssignmentOriginal(OriginalRow, WorkLeft)
    If OriginalRow = 0 Then Return 0
    ' A written cast is part of the source operation. Grouping can disappear,
    ' but converting that value is not an implicit promotion to discard.
    If Schema27Value(Schema27Find("EX", Schema27Value(OriginalRow, 1)), 2) = "cast" Then Return 0
    Do While Root > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Root), 4)
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        If ClassId <> 5 Then
            If ClassId >= 17 AndAlso ClassId <= 20 AndAlso Len(Keys(Root)) Then Return Root
            Return 0
        End If
        ' EX proves the operand was an original place, rather than a written
        ' cast. These AST conversions are fbc's selected operator promotions.
        Root = ValLng(FblintTsvField(Payload, 13))
    Loop
    Return 0
End Function

Private Function NumericAssignmentCommutative(ByRef Code As String, ByVal Dtype As LongInt, _
    ByVal Compound As Integer) As Integer
    If (Dtype And &H1E0ll) <> 0 Then Return 0
    Select Case Dtype And 31
    Case 1 To 16
    Case Else: Return 0
    End Select
    Select Case Code
    Case "and", "or", "xor", "equivalence": Return -1
    Case "add", "multiply"
        ' A warning about a repeated target makes no numerical rewrite claim.
        ' Copy advice must also preserve floating NaN payload/order behavior.
        Return (Compound OrElse ((Dtype And 31) <> 15 AndAlso (Dtype And 31) <> 16))
    End Select
    ' Lazy logical operands have observable evaluation/error order even when
    ' their storage trees contain no call. String and pointer order also matter.
    Return 0
End Function

Private Function NumericAssignmentOccurrences(ByRef Storage As AssignmentStorage, Nodes() As Long, Keys() As String, _
    ByVal Root As LongInt, ByRef TargetKey As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Long Stack(0 To Storage.NodeCount), StackCount = 1
    Dim As Integer Count
    Stack(0) = CLng(Root)
    Do While StackCount > 0
        StackCount -= 1
        Dim As LongInt Identity = Stack(StackCount)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Identity), 4)
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        If ClassId >= 17 AndAlso ClassId <= 20 AndAlso Keys(Identity) = TargetKey Then Count += 1
        If Count > 1 Then Return Count
        For EdgeIndex As Integer = 13 To 14
            Dim As LongInt Child = ValLng(FblintTsvField(Payload, EdgeIndex))
            If Child Then
                If StackCount > UBound(Stack) Then WorkLeft = -1: Return 0
                Stack(StackCount) = CLng(Child): StackCount += 1
            End If
        Next EdgeIndex
    Loop
    Return Count
End Function

Private Function NumericAssignmentTruthType(ByVal ExpressionRow As LongInt) As Integer
    Dim As LongInt Dtype = Schema27Number(ExpressionRow, 12)
    If (Dtype And &H1E0ll) Then Return -1
    ' Arithmetic evaluation keeps Boolean and enums out of its numeric domain.
    ' Both still have built-in scalar truth conversion in logical operations.
    Dim As LongInt TypeId = Dtype And 31
    If TypeId = 1 OrElse TypeId = 10 Then
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), LTrim(Str(TypeId)))
        Return Schema27Value(TypeRow, 3) = "integer"
    End If
    Dim As ConversionNumericType NumericType
    Return NumericSemanticExpressionType(ExpressionRow, NumericType)
End Function

' A lowered IIF has no ordinary pure-storage key. Follow its original EX and
' private operand forests instead. All other opaque operations remain unknown.
' The traversal owns no ASTs and preserves the source operand order.
Private Function IndexAssignmentValueStorage(Stores() As LogicalStorage, ByRef StoreCount As LongInt, _
    NodeRows() As Long, ByRef NodeCount As LongInt, Slots() As Long) As Integer
    If IndexLogicalStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots()) = 0 Then Return 0
    Dim As LogicalStorage Strings()
    Dim As Long StringNodes(), StringSlots()
    Dim As LongInt StringCount, StringNodeCount
    If IndexLogicalStorage(Strings(), StringCount, StringNodes(), StringNodeCount, StringSlots(), 2) = 0 Then Return 0
    If StringNodeCount > Schema27RowCount - NodeCount OrElse StringCount > Schema27RowCount - StoreCount Then Return 0
    If StringCount = 0 Then Return -1
    ReDim Preserve Stores(0 To StoreCount + StringCount)
    ReDim Preserve NodeRows(0 To NodeCount + StringNodeCount)
    For Index As LongInt = 1 To StringNodeCount
        NodeRows(NodeCount + Index) = StringNodes(Index)
    Next Index
    For Index As LongInt = 1 To StringCount
        Dim As LongInt ExpressionRow = Strings(Index).ExpressionRow
        If Slots(ExpressionRow) Then Return 0
        Stores(StoreCount + Index) = Strings(Index)
        Stores(StoreCount + Index).InputStorage.NodeBase += NodeCount
        Slots(ExpressionRow) = CLng(StoreCount + Index)
    Next Index
    StoreCount += StringCount: NodeCount += StringNodeCount
    Return -1
End Function

Private Function NumericAssignmentInputPure(ByRef InputStorage As AssignmentStorage, Nodes() As Long, Keys() As String, _
    ByVal Root As LongInt, ByVal ExpressionRow As LongInt, LogicalStores() As LogicalStorage, LogicalNodes() As Long, _
    LogicalSlots() As Long, ByRef TargetKey As String, ByRef Occurrences As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > 64 OrElse Root = 0 OrElse ExpressionRow = 0 Then Return 0
    If Len(Keys(Root)) Then
        Occurrences += NumericAssignmentOccurrences(InputStorage, Nodes(), Keys(), Root, TargetKey, WorkLeft)
        Return WorkLeft >= 0
    End If
    ExpressionRow = NumericAssignmentOriginal(ExpressionRow, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OriginalRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String Payload = Schema27Value(Nodes(InputStorage.NodeBase + Root), 4)
    Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0)), LeftRoot = ValLng(FblintTsvField(Payload, 13))
    If ClassId = 5 Then
        If Schema27Value(OriginalRow, 2) = "cast" Then ExpressionRow = Schema27Find("E", Schema27Value(OriginalRow, 4))
        Return NumericAssignmentInputPure(InputStorage, Nodes(), Keys(), LeftRoot, ExpressionRow, LogicalStores(), _
            LogicalNodes(), LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText, Depth + 1)
    End If
    Dim As String Code = Schema27Value(OriginalRow, 3)
    Dim As Integer StringInputs = Schema27StringInputs(ExpressionRow)
    If Schema27Value(OriginalRow, 2) = "binary" AndAlso _
       (Code = "logical-and" OrElse Code = "logical-or" OrElse StringInputs) Then
        Dim As LongInt Slot = LogicalSlots(ExpressionRow)
        If Slot = 0 Then Return 0
        Dim As AssignmentStorage Nested = LogicalStores(Slot).InputStorage
        ' Shared storage keys use the enclosing accepted statement only for
        ' its module identity. These operand forests remain private metadata.
        Nested.Input.StatementRow = InputStorage.Input.StatementRow
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        If StringInputs = 0 AndAlso (NumericAssignmentTruthType(Nested.Input.LeftRow) = 0 OrElse _
           NumericAssignmentTruthType(Nested.Input.RightRow) = 0) Then Return 0
        Dim As String NestedKeys()
        If SelfAssignmentKeys(Nested, LogicalNodes(), NestedKeys(), WorkLeft, FailureText, -1) = 0 Then Return 0
        If NumericAssignmentInputPure(Nested, LogicalNodes(), NestedKeys(), Nested.LeftRoot, Nested.Input.LeftRow, _
           LogicalStores(), LogicalNodes(), LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        Return NumericAssignmentInputPure(Nested, LogicalNodes(), NestedKeys(), Nested.RightRoot, Nested.Input.RightRow, _
            LogicalStores(), LogicalNodes(), LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText, Depth + 1)
    End If
    If FblintTsvField(Payload, 15) <> "complete" Then Return 0
    If (ClassId = 3 OrElse ClassId = 9) AndAlso Schema27Value(OriginalRow, 2) = "binary" AndAlso _
       FblintTsvField(Payload, 4) = Code AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then
        If NumericAssignmentInputPure(InputStorage, Nodes(), Keys(), LeftRoot, Schema27Find("E", Schema27Value(OriginalRow, 4)), _
           LogicalStores(), LogicalNodes(), LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        Return NumericAssignmentInputPure(InputStorage, Nodes(), Keys(), ValLng(FblintTsvField(Payload, 14)), _
            Schema27Find("E", Schema27Value(OriginalRow, 5)), LogicalStores(), LogicalNodes(), LogicalSlots(), _
            TargetKey, Occurrences, WorkLeft, FailureText, Depth + 1)
    End If
    If ClassId = 4 AndAlso Schema27Value(OriginalRow, 2) = "unary" AndAlso FblintTsvField(Payload, 4) = Code Then
        Return NumericAssignmentInputPure(InputStorage, Nodes(), Keys(), LeftRoot, Schema27Find("E", Schema27Value(OriginalRow, 4)), _
            LogicalStores(), LogicalNodes(), LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText, Depth + 1)
    End If
    Return 0
End Function

Private Function NumericAssignmentLogicalPattern(ByRef Storage As AssignmentStorage, ByVal OriginalRow As LongInt, _
    LogicalStores() As LogicalStorage, LogicalNodes() As Long, LogicalSlots() As Long, ByRef TargetKey As String, _
    ByVal Compound As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Slot = LogicalSlots(OriginalRow)
    If Slot = 0 Then Return 0
    Dim As AssignmentStorage InputStorage = LogicalStores(Slot).InputStorage
    InputStorage.Input.StatementRow = Storage.Input.StatementRow
    Dim As String Keys()
    If SelfAssignmentKeys(InputStorage, LogicalNodes(), Keys(), WorkLeft, FailureText, -1) = 0 Then Return 0
    Dim As LongInt LeftRoot = NumericAssignmentPlace(InputStorage, LogicalNodes(), Keys(), InputStorage.LeftRoot, InputStorage.Input.LeftRow, WorkLeft)
    Dim As Integer StringInputs = Schema27StringInputs(OriginalRow)
    If LeftRoot = 0 OrElse Keys(LeftRoot) <> TargetKey Then Return 0
    If StringInputs = 0 AndAlso NumericAssignmentTruthType(InputStorage.Input.LeftRow) = 0 Then Return 0
    If Compound Then Return -1
    If StringInputs = 0 AndAlso NumericAssignmentTruthType(InputStorage.Input.RightRow) = 0 Then Return 0
    Dim As Integer Occurrences
    If NumericAssignmentInputPure(InputStorage, LogicalNodes(), Keys(), InputStorage.LeftRoot, InputStorage.Input.LeftRow, LogicalStores(), _
       LogicalNodes(), LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText) = 0 Then Return 0
    If NumericAssignmentInputPure(InputStorage, LogicalNodes(), Keys(), InputStorage.RightRoot, InputStorage.Input.RightRow, LogicalStores(), _
       LogicalNodes(), LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText) = 0 Then Return 0
    Return Occurrences = 1
End Function

Private Function NumericAssignmentPattern(ByRef Storage As AssignmentStorage, Nodes() As Long, _
    LogicalStores() As LogicalStorage, LogicalNodes() As Long, LogicalSlots() As Long, _
    ByVal Compound As Integer, ByRef AssignedCode As String, ByRef RuleId As String, ByRef MessageText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt OriginalRow = NumericAssignmentOriginal(Storage.Input.RightRow, WorkLeft)
    Dim As LongInt OperandsRow = Schema27Find("EX", Schema27Value(OriginalRow, 1))
    Dim As String Code = Schema27Value(OperandsRow, 3), OperatorText = NumericAssignmentOperator(Code)
    If Schema27Value(OperandsRow, 2) <> "binary" OrElse Len(OperatorText) = 0 OrElse _
       Schema27Value(OriginalRow, 11) = "overloaded" OrElse (Compound AndAlso AssignedCode <> Code) Then Return 0
    Dim As String Keys()
    If SelfAssignmentKeys(Storage, Nodes(), Keys(), WorkLeft, FailureText, -1) = 0 Then Return 0
    Dim As LongInt TargetRoot = NumericAssignmentPlace(Storage, Nodes(), Keys(), Storage.LeftRoot, Storage.Input.LeftRow, WorkLeft)
    If TargetRoot = 0 Then Return 0
    Dim As String TargetPayload = Schema27Value(Nodes(Storage.NodeBase + TargetRoot), 4), TargetKey = Keys(TargetRoot)
    Dim As LongInt TargetSymbol = ValLng(FblintTsvField(TargetPayload, 3))
    If TargetSymbol > 0 AndAlso (ContractSymbols(TargetSymbol).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return 0
    If Code = "logical-and" OrElse Code = "logical-or" OrElse Schema27StringInputs(OriginalRow) Then
        If NumericAssignmentLogicalPattern(Storage, OriginalRow, LogicalStores(), LogicalNodes(), LogicalSlots(), _
           TargetKey, Compound, WorkLeft, FailureText) = 0 Then Return 0
    Else
        Dim As LongInt Root = Storage.RightRoot
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Root), 4)
        If FblintTsvField(Payload, 0) <> "3" AndAlso (FblintTsvField(Payload, 0) <> "9" OrElse Code <> "power") Then Return 0
        Dim As LongInt LeftRoot = NumericAssignmentPlace(Storage, Nodes(), Keys(), ValLng(FblintTsvField(Payload, 13)), _
            Schema27Find("E", Schema27Value(OperandsRow, 4)), WorkLeft)
        Dim As LongInt RightRoot = NumericAssignmentPlace(Storage, Nodes(), Keys(), ValLng(FblintTsvField(Payload, 14)), _
            Schema27Find("E", Schema27Value(OperandsRow, 5)), WorkLeft)
        Dim As Integer LeftMatch = (LeftRoot > 0 AndAlso Keys(LeftRoot) = TargetKey)
        Dim As Integer RightMatch = (RightRoot > 0 AndAlso Keys(RightRoot) = TargetKey)
        If LeftMatch = 0 AndAlso (RightMatch = 0 OrElse _
           NumericAssignmentCommutative(Code, ValLng(FblintTsvField(TargetPayload, 1)), Compound) = 0) Then Return 0
        If (ValLng(FblintTsvField(TargetPayload, 1)) And &H1E0ll) Then
            ' Pointer self-add/subtract takes an element count, not another pointer.
            ' A pointer difference can be assigned through a conversion, but the
            ' corresponding pointer compound assignment would not be valid.
            Dim As LongInt OtherRow = Schema27Find("E", Schema27Value(OperandsRow, 5))
            If (Code <> "add" AndAlso Code <> "subtract") OrElse (Schema27Number(OtherRow, 12) And &H1E0ll) Then Return 0
        End If
        If Compound = 0 Then
            Dim As Integer Occurrences
            If NumericAssignmentInputPure(Storage, Nodes(), Keys(), Root, OriginalRow, LogicalStores(), LogicalNodes(), _
               LogicalSlots(), TargetKey, Occurrences, WorkLeft, FailureText) = 0 OrElse Occurrences <> 1 Then Return 0
        End If
        End If
    If Compound = 0 Then
        RuleId = "FBL-ASSIGN-003"
        MessageText = "This compiler-selected built-in reassignment can use " + OperatorText + " for clarity; review evaluation and storage before rewriting."
    Else
        RuleId = "FBL-ASSIGN-004"
        MessageText = "This compound operation repeats its compiler-bound target inside the right-hand operation; check whether the repeated operand is intended."
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded proof and atomic publication
' -------------------------------------------------------------------------

Sub RunSemanticNumericAssignmentChecks(ByRef RootPath As String)
    Dim As Integer CopyEnabled = RuleIsEnabled("FBL-ASSIGN-003", "assignment")
    Dim As Integer CompoundEnabled = RuleIsEnabled("FBL-ASSIGN-004", "assignment")
    If Options.SemanticAnalysis = 0 OrElse (CopyEnabled = 0 AndAlso CompoundEnabled = 0) Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "numeric assignment checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, "assignment-storage-trees"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "selected-numeric-operands"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "bound-expression-symbols"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "original-logical-storage-trees"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "original-string-storage-trees"), 3) <> "available" Then
                FailureText = "numeric assignment observations are unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As AssignmentStorage Stores()
    Dim As LogicalStorage LogicalStores()
    Dim As Long LogicalNodes(), LogicalSlots()
    Dim As LongInt LogicalCount, LogicalNodeCount
    If IndexAssignmentValueStorage(LogicalStores(), LogicalCount, LogicalNodes(), LogicalNodeCount, LogicalSlots()) = 0 Then
        RecordAnalysisFailure "fb-linter: original assignment value storage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount, WorkLeft = FormalSpanWorkBudget()
    If IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then
        RecordAnalysisFailure "fb-linter: numeric assignment storage coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As NumericAssignmentFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As String Assignment = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
        If FblintTsvField(Assignment, 4) <> "builtin" Then Continue For
        Dim As String AssignmentKind = FblintTsvField(Assignment, 2), AssignedCode = FblintTsvField(Assignment, 3)
        If AssignmentKind <> "copy" AndAlso AssignmentKind <> "let" AndAlso AssignmentKind <> "compound" Then Continue For
        If (AssignmentKind <> "compound" AndAlso CopyEnabled = 0) OrElse _
           (AssignmentKind = "compound" AndAlso CompoundEnabled = 0) Then Continue For
        Dim As String RuleId, MessageText
        If NumericAssignmentPattern(Stores(Slot), Nodes(), LogicalStores(), LogicalNodes(), LogicalSlots(), (AssignmentKind = "compound"), AssignedCode, _
            RuleId, MessageText, WorkLeft, FailureText) = 0 Then Continue For
        Dim As FormalSpanFinding Site
        If SelfAssignmentSite(Stores(Slot), Site, WorkLeft, FailureText) = 0 Then Exit For
        WorkLeft -= Len(Site.Path) + Len(MessageText) + SizeOf(FormalSpanFinding): If WorkLeft < 0 Then Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Pending(PendingCount).Site = Site
        Pending(PendingCount).RuleId = RuleId: Pending(PendingCount).MessageText = MessageText
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "numeric assignment traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: numeric assignment publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As Integer Severity = IIf(.RuleId = "FBL-ASSIGN-003", SEVERITY_INFO, SEVERITY_WARNING)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "assignment", Severity
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_numeric_assignment_rules.bi
