' Project: fb-linter unsafe function policy
' File: fb_linter_unsafe_functions.bi
' Purpose: Review resolved function references using original library policies.
' Responsibilities: Exact imported aliases, configured names and atomic source sites.
' This file intentionally does NOT infer calls, library availability or safe rewrites.
#Ifndef FB_LINTER_UNSAFE_FUNCTIONS_BI
#Define FB_LINTER_UNSAFE_FUNCTIONS_BI
#Include Once "fb_linter_unsafe_function_sets.bi"
#Include Once "fb_linter_unsafe_function_patterns.bi"

Const UNSAFE_FUNCTION_WORK_LIMIT As LongInt = 64000000
Const UNSAFE_FUNCTION_SITE_LIMIT As LongInt = 100000
' Bound owned symbol indexes and retained diagnostic strings independently of
' the parser's model limits and the number of references to a single symbol.
Const UNSAFE_FUNCTION_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024

Private Function UnsafeFunctionComesFirst(Pending() As FormalSpanFinding, ByVal FirstSlot As Long, _
    ByVal SecondSlot As Long, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= Len(Pending(FirstSlot).Path) + Len(Pending(SecondSlot).Path) + 1
    If Pending(FirstSlot).Path <> Pending(SecondSlot).Path Then Return Pending(FirstSlot).Path < Pending(SecondSlot).Path
    If Pending(FirstSlot).LineNumber <> Pending(SecondSlot).LineNumber Then Return Pending(FirstSlot).LineNumber < Pending(SecondSlot).LineNumber
    If Pending(FirstSlot).ColumnNumber <> Pending(SecondSlot).ColumnNumber Then Return Pending(FirstSlot).ColumnNumber < Pending(SecondSlot).ColumnNumber
    Return FirstSlot < SecondSlot
End Function

' Physical bindings and generated references are independent inventories.
' Merge-sort small indexes, retaining the original strings exactly once.
Private Function UnsafeFunctionOrder(Pending() As FormalSpanFinding, ByVal Count As Long, _
    Order() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As Long Scratch()
    ReDim Order(0 To Count), Scratch(0 To Count)
    For Slot As Long = 0 To Count - 1
        Order(Slot) = Slot
    Next Slot
    Dim As Long MergeWidth = 1
    Do While MergeWidth < Count
        For StartSlot As Long = 0 To Count - 1 Step MergeWidth * 2
            Dim As Long Middle = StartSlot + MergeWidth, Finish = StartSlot + MergeWidth * 2
            If Middle > Count Then Middle = Count
            If Finish > Count Then Finish = Count
            Dim As Long FirstSlot = StartSlot, SecondSlot = Middle
            For Destination As Long = StartSlot To Finish - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As Integer TakeFirst = (SecondSlot >= Finish)
                If FirstSlot < Middle AndAlso SecondSlot < Finish Then _
                    TakeFirst = UnsafeFunctionComesFirst(Pending(), Order(FirstSlot), Order(SecondSlot), WorkLeft)
                If FirstSlot >= Middle Then TakeFirst = 0
                If TakeFirst Then
                    Scratch(Destination) = Order(FirstSlot): FirstSlot += 1
                Else
                    Scratch(Destination) = Order(SecondSlot): SecondSlot += 1
                End If
            Next Destination
        Next StartSlot
        For Slot As Long = 0 To Count - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Order(Slot) = Scratch(Slot)
        Next Slot
        MergeWidth *= 2
    Loop
    Return WorkLeft >= 0
End Function

' A parenthesized expression can retain the selected CALL class and symbol.
' It is the same operator occurrence. Follow only compiler-owned groups whose
' child selects this exact callee; a different implicit conversion stays distinct.
Private Function UnsafeFunctionOperatorOrigin(ByVal ExpressionRow As LongInt, ByVal ProcedureId As LongInt, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then FailureText = "unsafe operator origin is unavailable": Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
        Dim As LongInt ChildRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        If ChildRow = 0 Then FailureText = "unsafe operator group input is unavailable": Return 0
        Dim As LongInt ChildSymbol = Schema27Number(ChildRow, 13)
        If ChildSymbol < 1 Then Return ExpressionRow
        If DeniedApiCanonical(ChildSymbol, Aliases(), WorkLeft) <> ProcedureId Then Return ExpressionRow
        ExpressionRow = ChildRow
    Next Depth
    FailureText = "unsafe operator grouping exceeds its depth bound": Return 0
End Function

Function ConfigureUnsafeFunctionsBoolean(ByRef ValueText As String, ByRef Flag As Integer) As Integer
    Select Case LCase(Trim(ValueText))
    Case "true": Flag = -1: Return -1
    Case "false": Flag = 0: Return -1
    End Select
    Return 0
End Function

Function ConfigureUnsafeFunctionsAnnexK(ByRef ValueText As String) As Integer
    Dim As String Normalized = LCase(Trim(ValueText))
    If Normalized <> "available" AndAlso Normalized <> "unavailable" Then Return 0
    Options.UnsafeFunctionsAnnexK = Normalized: Return -1
End Function

Private Function UnsafeFunctionMessage(ByRef FunctionName As String, ByRef ReplacementText As String, _
    ByRef ReasonText As String) As String
    Dim As String MessageText = "Function '" + FunctionName + "' "
    If Left(ReasonText, 1) = ">" Then Return MessageText + Trim(Mid(ReasonText, 2))
    MessageText += ReasonText
    If Len(ReplacementText) Then
        Return MessageText + "; review replacement '" + ReplacementText + "'. No automatic rewrite."
    End If
    Return MessageText + "; it should not be used. No automatic rewrite."
End Function

Private Function UnsafeFunctionExternal(ByVal ProcedureId As LongInt, ByVal CppTemporary As Integer, _
    Bodies() As UByte, ByRef FailureText As String) As Integer
    If Bodies(ProcedureId) Then Return 0
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt LinkageRow = Schema27Find("K", "symbol", ProcedureText, "procedure-linkage")
    If LinkageRow = 0 Then FailureText = "unsafe function linkage is unavailable": Return 0
    Dim As String LinkageText = Schema27Value(LinkageRow, 4)
    If CppTemporary Then
        If LinkageText <> "c++" Then Return 0
    ElseIf LinkageText <> "c" AndAlso LinkageText <> "basic" Then
        Return 0
    End If
    If Schema20Choice(Schema27Value(ProcedureRow, 2), "|function|sub|") = 0 OrElse _
       Schema27Find("G", ProcedureText, "-1") <> 0 OrElse Schema27Number(ProcedureRow, 6) <> 0 Then Return 0
    Dim As String Convention = Schema27Value(ProcedureRow, 3)
    If Convention <> "cdecl" Then
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(ProcedureRow).ModuleOrdinal)))
        If Convention <> "stdcall" OrElse Schema27Value(TargetRow, 2) <> "win64" OrElse Schema27Number(TargetRow, 6) <> 8 Then Return 0
    End If
    Return -1
End Function

Private Function UnsafeFunctionPolicy(ByVal SymbolId As LongInt, Entries() As UnsafeFunctionPattern, _
    ByVal EntryCount As Integer, Bodies() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String NativeName, QualifiedName, LeafName = ContractSymbols(SymbolId).NameText
    If DeniedApiQualifiedName(SymbolId, NativeName, WorkLeft) = 0 Then
        If WorkLeft < 0 Then FailureText = "unsafe function qualified identity is unavailable"
        Return ""
    End If
    ' Preserve LLVM's unqualified/qualified/fully-qualified regex modes. Scope
    ' components come from compiler owners; :: is the configuration notation.
    For Position As Integer = 1 To Len(NativeName)
        If Mid(NativeName, Position, 1) = "." Then QualifiedName += "::" Else QualifiedName += Mid(NativeName, Position, 1)
    Next Position
    For Slot As Integer = 0 To EntryCount - 1
        If UnsafeFunctionPatternMatch(Entries(Slot), LeafName, QualifiedName, WorkLeft, FailureText) Then
            Dim As String ReasonText = Entries(Slot).ReasonText
            If Len(ReasonText) = 0 Then ReasonText = "is marked as unsafe"
            Return UnsafeFunctionMessage(NativeName, Entries(Slot).ReplacementText, ReasonText)
        End If
        If Len(FailureText) Then Return ""
    Next Slot
    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId)))
    Dim As String AliasText = Schema27Value(TypeRow, 15)
    Dim As Integer CppTemporary = (NativeName = "STD.GET_TEMPORARY_BUFFER")
    If CppTemporary Then AliasText = "std::get_temporary_buffer"
    Dim As Integer GroupCode = UnsafeFunctionSet(AliasText, CppTemporary)
    If GroupCode = 0 OrElse UnsafeFunctionExternal(SymbolId, CppTemporary, Bodies(), FailureText) = 0 Then Return ""
    Dim As String ReplacementText = UnsafeFunctionReplacement(AliasText, GroupCode)
    Dim As String ReasonText = UnsafeFunctionReason(AliasText)
    Return UnsafeFunctionMessage(AliasText, ReplacementText, ReasonText)
End Function

Sub RunUnsafeFunctionChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-API-050"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "api") = 0 Then Exit Sub
    Dim As UnsafeFunctionPattern Entries(0 To UNSAFE_FUNCTION_MAX_ENTRIES - 1)
    Dim As Integer EntryCount
    Dim As String FailureText
    If UnsafeFunctionPatterns(Options.UnsafeFunctionsCustom, Entries(), EntryCount, FailureText) = 0 Then
        UnsafeFunctionFreePatterns Entries(), EntryCount
        RecordAnalysisFailure "fb-linter: " + FailureText: Exit Sub
    End If
    If Options.UnsafeFunctionsDefaults = 0 AndAlso EntryCount = 0 Then Exit Sub
    If Options.UnsafeFunctionsAnnexK <> "available" AndAlso Options.UnsafeFunctionsAnnexK <> "unavailable" Then
        FailureText = "unsafe function Annex K policy is invalid"
    ElseIf Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        FailureText = "unsafe function references require complete compiler facts"
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Len(FailureText) Then Exit For
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then _
            FailureText = "unsafe function identities and macro origins are unavailable"
        If EntryCount > 0 AndAlso (ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0) Then _
            FailureText = "unsafe function operator identities and origins are unavailable"
    Next ModuleOrdinal
    If Len(FailureText) Then
        UnsafeFunctionFreePatterns Entries(), EntryCount
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt ScratchBytes = (CLngInt(UBound(ContractSymbols)) + 1) * (SizeOf(LongInt) + 2 * SizeOf(UByte) + SizeOf(String))
    If ScratchBytes > UNSAFE_FUNCTION_SCRATCH_LIMIT Then
        UnsafeFunctionFreePatterns Entries(), EntryCount
        RecordAnalysisFailure "fb-linter: unsafe function index scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = UNSAFE_FUNCTION_WORK_LIMIT, Aliases(), ByteCount
    Dim As UByte Bodies(), Referenced()
    Dim As String Messages()
    ReDim Aliases(0 To UBound(ContractSymbols)), Bodies(0 To UBound(ContractSymbols)), _
        Referenced(0 To UBound(ContractSymbols)), Messages(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "unsafe function identity budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("P")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "unsafe function body budget exceeded": Exit Do
        Dim As LongInt SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
        If SymbolId = 0 Then FailureText = "unsafe function body identity is invalid": Exit Do
        Bodies(SymbolId) = 1: RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Pass As Integer = 0 To 2
        If Pass = 2 AndAlso EntryCount = 0 Then Continue For
        RowIndex = Schema27First(IIf(Pass = 0, "B", IIf(Pass = 1, "MR", "E")))
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "unsafe function reference budget exceeded": Exit Do
            Dim As LongInt SymbolId
            If Pass = 0 Then
                If Schema27Value(RowIndex, 2) = "reference" Then SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Pass = 1 Then
                If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then _
                    SymbolId = Schema27Number(RowIndex, 2)
            ElseIf Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso Schema27Value(RowIndex, 11) = "overloaded" Then
                SymbolId = Schema27Number(RowIndex, 13)
                Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(SymbolId)))
                If ProcedureRow = 0 Then FailureText = "unsafe overloaded function identity is unavailable": Exit Do
                If Schema27Value(ProcedureRow, 2) <> "operator" Then SymbolId = 0
            End If
            If SymbolId > 0 Then
                SymbolId = DeniedApiCanonical(SymbolId, Aliases(), WorkLeft)
                If SymbolId = 0 Then FailureText = "unsafe function reference identity is invalid": Exit Do
                If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Referenced(SymbolId) = 1
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Pass
    For SymbolId As LongInt = 1 To UBound(Referenced)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "unsafe function policy budget exceeded": Exit For
        If Referenced(SymbolId) = 0 Then Continue For
        Dim As String SymbolText = LTrim(Str(SymbolId))
        If Schema27Find("T", SymbolText) = 0 OrElse Schema27Find("F", SymbolText) = 0 Then
            FailureText = "unsafe function selected procedure facts are unavailable": Exit For
        End If
        Messages(SymbolId) = UnsafeFunctionPolicy(SymbolId, Entries(), EntryCount, Bodies(), WorkLeft, FailureText)
        ScratchBytes += Len(Messages(SymbolId)): WorkLeft -= Len(Messages(SymbolId))
        If ScratchBytes > UNSAFE_FUNCTION_SCRATCH_LIMIT Then FailureText = "unsafe function message scratch limit exceeded"
    Next SymbolId
    UnsafeFunctionFreePatterns Entries(), EntryCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    Dim As String PendingMessages()
    ReDim Pending(0 To 31): ReDim PendingMessages(0 To 31)
    ScratchBytes += 32 * (SizeOf(FormalSpanFinding) + SizeOf(String))
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As LongInt BindingOrdinal
    For Pass As Integer = 0 To 2
        If Pass = 2 AndAlso EntryCount = 0 Then Continue For
        RowIndex = Schema27First(IIf(Pass = 0, "B", IIf(Pass = 1, "MR", "E")))
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "unsafe function publication budget exceeded": Exit Do
            Dim As LongInt SymbolId, ExpansionId, LocationRow
            Dim As String NameText
            If Pass = 0 Then
                BindingOrdinal += 1
                If Schema27Value(RowIndex, 2) <> "reference" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Pass = 1 Then
                If Schema27Value(RowIndex, 1) <> "symbol" OrElse Left(Schema27Value(RowIndex, 4), 10) <> "reference-" Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
                SymbolId = Schema27Number(RowIndex, 2): ExpansionId = Schema27Number(RowIndex, 3)
            Else
                If Schema27Number(RowIndex, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse Schema27Value(RowIndex, 11) <> "overloaded" Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
                SymbolId = Schema27Number(RowIndex, 13)
                If Schema27Value(Schema27Find("F", LTrim(Str(SymbolId))), 2) <> "operator" Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
            End If
            SymbolId = DeniedApiCanonical(SymbolId, Aliases(), WorkLeft)
            If SymbolId = 0 Then FailureText = "unsafe function publication identity is invalid": Exit Do
            If Len(Messages(SymbolId)) = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            If PendingCount >= UNSAFE_FUNCTION_SITE_LIMIT Then FailureText = "unsafe function finding limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ScratchBytes += (UBound(Pending) + 1) * (SizeOf(FormalSpanFinding) + SizeOf(String))
                If ScratchBytes > UNSAFE_FUNCTION_SCRATCH_LIMIT Then FailureText = "unsafe function finding scratch limit exceeded": Exit Do
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingMessages(0 To UBound(Pending))
            End If
            NameText = ContractSymbols(SymbolId).NameText
            If Pass = 0 Then
                ExpansionId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name"), 3)
                LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            ElseIf Pass = 2 Then
                Dim As LongInt OperatorRow = UnsafeFunctionOperatorOrigin(RowIndex, SymbolId, Aliases(), WorkLeft, FailureText)
                If OperatorRow = 0 Then Exit Do
                Dim As String ExpressionText = Schema27Value(OperatorRow, 1)
                ExpansionId = Schema27Number(Schema27Find("MR", "expression", ExpressionText, "start"), 3)
                LocationRow = Schema27Find("LOC", "expression", ExpressionText, "operator")
                If LocationRow = 0 Then LocationRow = Schema27Find("LOC", "expression", ExpressionText, "range")
            End If
            If ExpansionId > 0 Then
                If DeniedApiMacroSite(ExpansionId, LocationRow, NameText, WorkLeft, FailureText) = 0 Then Exit Do
            End If
            Pending(PendingCount).NameText = NameText
            If Pass = 2 Then
                Dim As String OperatorText
                If UnusedRoundingLocation(LocationRow, Pending(PendingCount), OperatorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            Else
                If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            End If
            Dim As LongInt StringBytes = Len(Pending(PendingCount).Path) + Len(Pending(PendingCount).NameText) + Len(Messages(SymbolId))
            ScratchBytes += StringBytes: WorkLeft -= StringBytes
            If ScratchBytes > UNSAFE_FUNCTION_SCRATCH_LIMIT Then FailureText = "unsafe function finding text limit exceeded": Exit Do
            PendingMessages(PendingCount) = Messages(SymbolId): PendingCount += 1
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Pass
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "unsafe function work budget exceeded"
    Dim As Long Order()
    ScratchBytes += (CLngInt(PendingCount) + 1) * 2 * SizeOf(Long)
    If ScratchBytes > UNSAFE_FUNCTION_SCRATCH_LIMIT Then FailureText = "unsafe function ordering scratch limit exceeded"
    If Len(FailureText) = 0 Then
        If UnsafeFunctionOrder(Pending(), PendingCount, Order(), WorkLeft) = 0 Then FailureText = "unsafe function ordering budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As Integer = 0 To PendingCount - 1
        Dim As Long Slot = Order(Position)
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, PendingMessages(Slot)) = 0 Then Exit For
        End With
    Next Position
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: unsafe function publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Position As Integer = 0 To PendingCount - 1
        Dim As Long Slot = Order(Position)
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, PendingMessages(Slot), "api"
        End With
    Next Position
End Sub

#EndIf
' end of fb_linter_unsafe_functions.bi
