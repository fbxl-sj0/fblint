' Project: fb-linter control-flow policy
' File: fb_linter_process_termination.bi
' Purpose: Stage direct C process termination beside native END findings.
' Responsibilities: Selected C ABI, source owners, evaluation and interposition.
' This file intentionally does NOT infer termination from names or callbacks.
#Ifndef FB_LINTER_PROCESS_TERMINATION_BI
#Define FB_LINTER_PROCESS_TERMINATION_BI

' C termination imports take a signed C int and return void. Win64 shares
' CDECL/STDCALL calling conventions; the common call index rejects the
' incompatible Win32 STDCALL convention before accepting an external alias.
Private Function ProcessTerminationPrototype(ByVal ProcedureId As LongInt, _
    ByRef FailureText As String) As Integer
    If ProcessResultDeclaration(ProcedureId, FailureText) = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", IdentityText)
    If Schema27Value(ProcedureRow, 2) <> "sub" OrElse Schema27Number(ProcedureRow, 4) <> 1 OrElse _
       Schema27Number(ProcedureRow, 6) <> 0 OrElse Schema27Number(ProcedureRow, 7) <> 0 Then Return 0
    Dim As LongInt FormalRow = Schema27Find("G", IdentityText, "0")
    If Schema27Value(FormalRow, 4) <> "byval" Then Return 0
    Return ProcessPathInteger(Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value"), 4)
End Function

' This synchronous staging pass shares the control-symbol queue. END and
' imported termination findings are published together only after all facts
' and source revisions pass, including capabilities of later model modules.
Function StageExternalTermination(Pending() As ControlSymbolFinding, ByRef Count As LongInt, _
    Seen() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "process termination requires complete current compiler contracts": Return 0
    End If
    Dim As String Features(0 To 3) = {"procedure-linkage", "selected-call-argument-inputs", _
        "parsed-expression-origins", "statement-opening-tokens"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Index)) = 0 Then
                FailureText = "process termination requires " + Features(Index): Return 0
            End If
        Next Index
    Next ModuleOrdinal
    ' Most roots never call a termination import. Avoid building the full call
    ' projection for the existing default END policy in that common case.
    Dim As LongInt RowIndex = Schema27First("N")
    Dim As Integer HasCandidate
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Number(RowIndex, 4) = 9 Then
            Dim As String AliasText = Schema27Value(Schema27Find("T", Schema27Value(RowIndex, 9)), 15)
            Select Case AliasText
            Case "exit", "_exit", "_Exit", "quick_exit": HasCandidate = -1: Exit Do
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "process termination candidate budget exceeded": Return 0
    If HasCandidate = 0 Then Return -1

    ' Absence from P alone does not establish an external declaration: a
    ' damaged model can omit a body entry and repair its footer count. Native
    ' root nodes and statement owners independently require the body inventory.
    Dim As UByte Bodies()
    ReDim Bodies(0 To UBound(ContractSymbols))
    RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 1)
        If ProcedureId < 1 OrElse ProcedureId > UBound(Bodies) Then
            FailureText = "process termination body identity is invalid": Return 0
        End If
        Bodies(ProcedureId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 3) = "root" Then
            Dim As LongInt ProcedureId = Schema27Number(RowIndex, 2)
            ' Default argument and variable initializers are also native roots.
            ' Their owners are storage symbols, not procedure bodies.
            If ProcedureId > 0 AndAlso ProcedureId <= UBound(Bodies) Then
                If ContractSymbols(ProcedureId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso Bodies(ProcedureId) = 0 Then
                    FailureText = "process termination native body inventory is incomplete": Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 4)
        If ProcedureId > 0 AndAlso ProcedureId <= UBound(Bodies) Then
            If ContractSymbols(ProcedureId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso Bodies(ProcedureId) = 0 Then
                FailureText = "process termination statement body inventory is incomplete": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "process termination body budget exceeded": Return 0
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String BodyAliases()
    Dim As Integer BodyCount
    If ProcessResultBodies(BodyAliases(), BodyCount, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
        Dim As String AliasText = Schema27Value(Schema27Find("T", LTrim(Str(ProcedureId))), 15)
        Select Case AliasText
        Case "exit", "_exit", "_Exit", "quick_exit"
        Case Else: Continue For
        End Select
        If ProcessPathFamily(Schema27Rows(CallRow).ModuleOrdinal) = 0 Then Continue For
        If ProcessTerminationPrototype(ProcedureId, FailureText) = 0 Then
            If Len(FailureText) Then Return 0
            Continue For
        End If
        Dim As String SelectedAlias = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, -1)
        If Len(FailureText) Then Return 0
        If SelectedAlias <> AliasText Then Continue For
        Dim As Integer Interposed
        For Index As Integer = 0 To BodyCount - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            If BodyAliases(Index) = AliasText Then Interposed = -1: Exit For
        Next Index
        If Interposed Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(Schema27Number(CallRow, 1))
        If PhaseRow = 0 Then FailureText = "process termination evaluation phase is incomplete": Return 0
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As String NodeText = Schema27Value(CallRow, 1)
        Dim As LongInt OwnerRow = Schema27Find("OWN", "node", NodeText)
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow = 0 Then FailureText = "process termination statement owner is incomplete": Return 0
        Dim As LongInt SourceProcedure = Schema27Find("T", Schema27Value(StatementRow, 4))
        If Schema27Value(SourceProcedure, 3) <> "procedure" OrElse Schema27Value(SourceProcedure, 18) <> "source" Then Continue For
        If Schema27Value(Schema27Find("STE", Schema27Value(StatementRow, 1)), 3) <> "parsed" Then
            FailureText = "process termination source statement is incomplete": Return 0
        End If
        If Seen(StatementRow) Then Continue For
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Calls, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Return 0
        If LocationRow = 0 Then Continue For
        If AddControlSymbolFinding(Pending(), Count, StatementRow, 5, AliasText) = 0 Then
            FailureText = "process termination finding budget exceeded": Return 0
        End If
        Pending(Count).LocationRow = LocationRow
        Seen(StatementRow) = 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "process termination work budget exceeded": Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_process_termination.bi
