' Project: fb-linter security boundary policies
' File: fb_linter_security_boundary_rules.bi
' Purpose: Review selected execution, file, output and socket-address boundaries.
' Responsibilities: Actual runtime identities, typed arguments and physical findings.
' This file intentionally does NOT infer taint, wrapper effects or runtime variable values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SECURITY_BOUNDARY_RULES_BI
#Define FB_LINTER_SECURITY_BOUNDARY_RULES_BI
#Include Once "fb_linter_shell_command_rules.bi"
#Include Once "fb_linter_semantic_source_policy.bi"

' EX retains builtin concatenation before descriptor lowering. A completely
' folded command has no dynamic contribution. Overloaded addition and numeric
' arithmetic are not evidence of command construction.
Private Function SecurityBoundaryConcat(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 Then Return 0
    If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 OrElse _
       Schema20Choice(Fact.Primitive, "|string|zstring|wstring|fixstr|") = 0 Then Return 0
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) = 0 Then Return 0
    Return Operation.Family = "binary" AndAlso Operation.OperatorText = "concatenate"
End Function

Private Function SecurityBoundaryCredentialValue(ByVal ValueId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) Then Return 0
    With ContractNodes(ValueId)
        Select Case .ClassId
        Case 17, 18, 19 ' Native variable, index and field bindings.
            If .SymbolId > 0 AndAlso .SymbolId <= UBound(ContractSymbols) Then
                With ContractSymbols(.SymbolId)
                    If .OriginText = "source" AndAlso (.Attributes And &H400) = 0 Then
                        ' The existing naming policy is an interface convention,
                        ' not a conclusion derived from quoted credential words.
                        Dim As String NameText = .NameText
                        If HardcodedCredentialName(NameText) Then Return -1
                    End If
                End With
            End If
            Return 0
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_DEREF, 23, 28
            Return SecurityBoundaryCredentialValue(.LeftId, WorkLeft, Depth + 1)
        Case 6
            If .OperatorText = "address-of" Then Return SecurityBoundaryCredentialValue(.LeftId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Select Case FileCallRuntime(ValueId)
            Case "fb_StrConcat", "fb_WstrConcat"
                For Operand As Integer = 0 To 1
                    Dim As Integer Ordinal = Operand
                    If FileCallRuntime(ValueId) = "fb_StrConcat" Then Ordinal = 1 + Operand * 2
                    If SecurityBoundaryCredentialValue(MemorySizeArgument(ValueId, Ordinal, WorkLeft), WorkLeft, Depth + 1) Then Return -1
                Next Operand
            Case "fb_StrAllocTempDescF", "fb_StrAllocTempDescZ", "fb_StrAllocTempDescZEx"
                Return SecurityBoundaryCredentialValue(MemorySizeArgument(ValueId, 0, WorkLeft), WorkLeft, Depth + 1)
            End Select
        End Select
    End With
    ' A user call such as Transform(inputValue) owns its result. Propagating its
    ' argument into the return value would invent a flow that the rule cannot prove.
    Return 0
End Function

Private Sub SecurityBoundaryPrintedParameters(ByVal ValueId As LongInt, ByVal ProcedureId As LongInt, _
    Printed() As UByte, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) OrElse ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Exit Sub
    With ContractNodes(ValueId)
        Select Case .ClassId
        Case 17, 18, 19
            Dim As LongInt ParameterSlot = ContractSymbols(ProcedureId).FirstParameter, Visits
            Do While ParameterSlot > 0
                WorkLeft -= 1: Visits += 1
                If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse Visits > ContractParameterCount Then WorkLeft = -1: Exit Sub
                With ContractParameters(ParameterSlot - 1)
                    If .Ordinal >= 0 AndAlso (.VariableId = ContractNodes(ValueId).SymbolId OrElse .SymbolId = ContractNodes(ValueId).SymbolId) Then Printed(ParameterSlot - 1) = 1
                    ParameterSlot = .NextParameter
                End With
            Loop
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_DEREF, 23, 28
            SecurityBoundaryPrintedParameters .LeftId, ProcedureId, Printed(), WorkLeft, Depth + 1
        Case 6
            If .OperatorText = "address-of" Then SecurityBoundaryPrintedParameters .LeftId, ProcedureId, Printed(), WorkLeft, Depth + 1
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            Select Case FileCallRuntime(ValueId)
            Case "fb_StrConcat", "fb_WstrConcat"
                For Operand As Integer = 0 To 1
                    Dim As Integer Ordinal = Operand
                    If FileCallRuntime(ValueId) = "fb_StrConcat" Then Ordinal = 1 + Operand * 2
                    SecurityBoundaryPrintedParameters MemorySizeArgument(ValueId, Ordinal, WorkLeft), ProcedureId, Printed(), WorkLeft, Depth + 1
                Next Operand
            Case "fb_StrAllocTempDescF", "fb_StrAllocTempDescZ", "fb_StrAllocTempDescZEx"
                SecurityBoundaryPrintedParameters MemorySizeArgument(ValueId, 0, WorkLeft), ProcedureId, Printed(), WorkLeft, Depth + 1
            End Select
        End Select
    End With
End Sub

Private Function SecurityBoundaryOutputRuntime(ByRef RuntimeText As String) As Integer
    Return Left(RuntimeText, 8) = "fb_Print" OrElse Left(RuntimeText, 8) = "fb_Write" OrElse Left(RuntimeText, 9) = "fb_LPrint"
End Function

' A logger name supplies no effect contract. Instead, the accepted body must
' actually send the corresponding formal directly to a selected output call.
' Unknown transformations and calls end this one-level forwarding proof.
Private Function SecurityBoundaryForwardedOutput(ByVal NodeId As LongInt, Printed() As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    With ContractNodes(NodeId)
        If .CallKind <> "direct" OrElse .LeftId <> 0 OrElse .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.SymbolId).BodyHasOpaqueCode Then Return 0
        Dim As LongInt ParameterSlot = ContractSymbols(.SymbolId).FirstParameter, Visits
        Do While ParameterSlot > 0
            WorkLeft -= 1: Visits += 1
            If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse Visits > ContractParameterCount Then WorkLeft = -1: Return 0
            With ContractParameters(ParameterSlot - 1)
                If .Ordinal >= 0 AndAlso Printed(ParameterSlot - 1) Then
                    If SecurityBoundaryCredentialValue(MemorySizeArgument(NodeId, .Ordinal, WorkLeft), WorkLeft) Then Return -1
                End If
                ParameterSlot = .NextParameter
            End With
        Loop
    End With
    Return 0
End Function

Private Function SecurityBoundarySharedLiteral(ByRef PathText As String) As Integer
    Dim As String Path = ReplaceAll(PathText, Chr(92), "/")
    If LCase(Options.Target) = "windows" Then
        Path = LCase(Path)
        If CommandValueAbsolute(Path, "windows") = 0 Then Return 0
        If Len(Path) >= 3 AndAlso Mid(Path, 2, 1) = ":" Then Path = Mid(Path, 3)
        If Left(Path, 6) <> "/temp/" AndAlso Left(Path, 5) <> "/tmp/" Then Return 0
    Else
        If Left(Path, 5) <> "/tmp/" AndAlso Left(Path, 9) <> "/var/tmp/" Then Return 0
    End If
    Return Len(Path) > InStrRev(Path, "/")
End Function

' A selected environment query followed only by constant concatenation is
' a fixed leaf under a caller-controlled temporary root. The actual directory
' value is not assumed. Additional dynamic fragments make this proof unknown.
Private Function SecurityBoundaryTempParts(ByVal CallId As LongInt, ByVal Ordinal As Integer, _
    ByRef TailText As String, ByRef HasTempRoot As Integer, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If FileCallAsciiArgument(CallId, Ordinal, TailText, WorkLeft) Then HasTempRoot = 0: Return -1
    Dim As LongInt ValueId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Ordinal, WorkLeft), WorkLeft)
    Dim As String RuntimeText = FileCallRuntime(ValueId)
    If RuntimeText = "fb_GetEnviron" Then
        Dim As String EnvironmentName
        If FileCallAsciiArgument(ValueId, 0, EnvironmentName, WorkLeft) = 0 Then Return 0
        EnvironmentName = UCase(EnvironmentName)
        If EnvironmentName <> "TEMP" AndAlso EnvironmentName <> "TMP" AndAlso EnvironmentName <> "TMPDIR" Then Return 0
        TailText = "": HasTempRoot = -1: Return -1
    End If
    If RuntimeText <> "fb_StrConcat" AndAlso RuntimeText <> "fb_WstrConcat" Then Return 0
    Dim As String LeftText, RightText
    Dim As Integer LeftRoot, RightRoot
    Dim As Integer LeftOrdinal = 0, RightOrdinal = 1
    If RuntimeText = "fb_StrConcat" Then LeftOrdinal = 1: RightOrdinal = 3
    If SecurityBoundaryTempParts(ValueId, LeftOrdinal, LeftText, LeftRoot, WorkLeft, Depth + 1) = 0 OrElse _
       SecurityBoundaryTempParts(ValueId, RightOrdinal, RightText, RightRoot, WorkLeft, Depth + 1) = 0 Then Return 0
    If RightRoot OrElse (LeftRoot AndAlso Len(LeftText) = 0 AndAlso Len(RightText) = 0) Then Return 0
    TailText = LeftText + RightText: HasTempRoot = LeftRoot
    Return -1
End Function

Private Function SecurityBoundaryPredictableOpen(ByVal NodeId As LongInt, ByRef RuntimeText As String, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As ULongInt ModeValue, AccessValue
    Dim As Integer UnitOrdinal
    If FileCallModes(NodeId, RuntimeText, ModeValue, AccessValue, UnitOrdinal, WorkLeft) = 0 Then Return 0
    ' FB_FILE_MODE_INPUT and FB_FILE_ACCESS_READ do not create or replace a
    ' shared temporary file. Binary/random with default access can write.
    If ModeValue = 2 OrElse AccessValue = 1 Then Return 0
    Dim As Integer PathOrdinal = IIf(RuntimeText = "fb_FileOpenShort", 2, 0)
    Dim As String PathText
    Dim As Integer HasTempRoot
    If SecurityBoundaryTempParts(NodeId, PathOrdinal, PathText, HasTempRoot, WorkLeft) = 0 Then Return 0
    If HasTempRoot = 0 Then Return SecurityBoundarySharedLiteral(PathText)
    PathText = ReplaceAll(PathText, Chr(92), "/")
    Return Left(PathText, 1) = "/" AndAlso Len(PathText) > 1 AndAlso InStr(2, PathText, "/") = 0
End Function

Private Function SecurityBoundaryInetAddress(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    Inputs() As ParsedLiteralInput, ByVal InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt NodeId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 1)
    Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
    If SemanticCallExternalAlias(Snapshot, Slot, WorkLeft, FailureText, 0, 0, -1) <> "inet_addr" Then Return 0
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", ProcedureText, "value")
    If Schema27Number(Schema27Find("F", ProcedureText), 4) <> 1 OrElse SemanticCallFormal(ProcedureId, 0, "char") = 0 OrElse _
       Schema27Number(TypeRow, 9) <> 4 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema20Choice(Schema27Value(TypeRow, 4), "|ulong|uinteger|") = 0 Then Return 0
    Dim As SemanticExpressionFact Argument
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Snapshot, Slot, 0, ArgumentSlot, Argument, WorkLeft, FailureText) = 0 Then Return 0
    Dim As SemanticExpressionOrigin ArgumentOrigin
    If SemanticExpressionGetOrigin(Argument, ArgumentOrigin, WorkLeft) = 0 OrElse _
       ArgumentOrigin.Generated OrElse ArgumentOrigin.HasPhysicalRange = 0 Then Return 0
    Dim As LongInt LiteralExpression
    For InputSlot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "inet_addr literal input budget exceeded": Return 0
        With Inputs(InputSlot)
            If .KindText <> "string-literal" OrElse .ExpressionId < 1 OrElse _
               .StatementRow <> Argument.StatementRow Then Continue For
            Dim As SemanticExpressionFact Candidate
            If SemanticExpressionRead(.ExpressionId, Candidate) = 0 Then
                FailureText = "inet_addr literal expression is unavailable": Return 0
            End If
            Dim As SemanticExpressionOrigin CandidateOrigin
            If SemanticExpressionGetOrigin(Candidate, CandidateOrigin, WorkLeft) = 0 OrElse _
               CandidateOrigin.Generated OrElse CandidateOrigin.HasPhysicalRange = 0 OrElse _
               SemanticExpressionSameType(Argument, Candidate) = 0 Then Continue For
            If CandidateOrigin.SourceRow <> ArgumentOrigin.SourceRow OrElse _
               CandidateOrigin.StartByte <> ArgumentOrigin.StartByte OrElse _
               CandidateOrigin.EndByte <> ArgumentOrigin.EndByte Then Continue For
            If LiteralExpression > 0 Then Return 0
            LiteralExpression = .ExpressionId
        End With
    Next InputSlot
    If LiteralExpression = 0 Then Return 0
    Dim As SemanticExpressionFact LiteralFact
    If SemanticExpressionRead(LiteralExpression, LiteralFact) = 0 Then
        FailureText = "inet_addr literal value is unavailable": Return 0
    End If
    Dim As LongInt ConstantRow = Schema27Find("C", "symbol", LTrim(Str(LiteralFact.SymbolId)))
    If ConstantRow = 0 OrElse Schema27Value(ConstantRow, 3) <> "bytes" Then Return 0
    ' The accepted call argument and the parsed-literal input are separate E
    ' observations. Match their exact physical span before using the compiler's
    ' validated byte payload for the literal symbol.
    LiteralFact.ValueRow = ConstantRow
    LiteralFact.ValueKind = Schema27Value(ConstantRow, 3)
    LiteralFact.ValueText = Schema27Value(ConstantRow, 4)
    Dim As ULong Units()
    Dim As Integer UnitCount, Known
    If SemanticStringConstantUnits(LiteralFact, 1, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 OrElse _
       Known = 0 Then Return 0
    Dim As String AddressText
    For UnitSlot As Integer = 0 To UnitCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "inet_addr string value budget exceeded": Return 0
        AddressText += Chr(CInt(Units(UnitSlot)))
    Next UnitSlot
    If AddressText <> "0.0.0.0" Then Return 0
    Dim As LongInt ChildId = NodeId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(ChildId).ParentId
        If ParentId = 0 Then Return 0
        With ContractNodes(ParentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                ChildId = ParentId: Continue For
            End If
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse .RightId <> ChildId Then Return 0
            Dim As LongInt Destination = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If Destination < 1 Then Return 0
            Dim As LongInt FieldId = ContractNodes(Destination).SymbolId
            If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
            With ContractSymbols(FieldId)
                If .ClassId <> 12 Then Return 0 ' FB_SYMBCLASS_FIELD
                Dim As String NameText = UCase(.NameText)
                If NameText = "SIN_ADDR" Then Return -1
                If NameText = "S_ADDR" AndAlso .OwnerId > 0 AndAlso .OwnerId <= UBound(ContractSymbols) Then _
                    Return UCase(ContractSymbols(.OwnerId).NameText) = "IN_ADDR"
            End With
            Return 0
        End With
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Sub SecurityBoundaryStageShell(ByVal NodeId As LongInt, ByRef Site As FormalSpanFinding, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, Pending() As PrivateUseFinding, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    Dim As LongInt ExpressionRow = MemorySemanticArgumentExpression(NodeId, 0, WorkLeft)
    Dim As SemanticExpressionFact Argument
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Argument) = 0 Then FailureText = "selected Shell command input is unavailable": Exit Sub
    Dim As String CommandText
    Dim As Integer Known
    If CommandValueString(Argument, CommandText, Known, WorkLeft, FailureText) = 0 Then Exit Sub
    If Known = 0 Then
        If RuleIsEnabled("FBL-SEC-001", "sec") AndAlso SecurityBoundaryConcat(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft) Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL-SEC-001", "Selected Shell command concatenates a runtime string contribution; review argument quoting and input validation.", WorkLeft
        Exit Sub
    End If
    Dim As Integer Flags = ShellPolicyCommands(CommandText, Options.Target, WorkLeft)
    If (Flags And SHELL_POLICY_RELATIVE) AndAlso RuleIsEnabled("FBL-SEC-002", "sec") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-SEC-002", "Compiler-valued shell executable is relative to the working directory or command search path.", WorkLeft
    If (Flags And SHELL_POLICY_REMOTE) AndAlso RuleIsEnabled("FBL-SEC-007", "sec") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-SEC-007", "Compiler-valued command pipeline sends a remote fetcher's output to a command interpreter; verify the content before execution.", WorkLeft
    If (Flags And SHELL_POLICY_OUTPUT) AndAlso RuleIsEnabled("FBL-BUILD-001", "build") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-BUILD-001", "Selected compiler command has no explicit output path with a directory component.", WorkLeft
    If (Flags And SHELL_POLICY_CLEAN) AndAlso RuleIsEnabled("FBL-BUILD-002", "build") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-BUILD-002", "Selected packaging command has no earlier cleanup command in this command value; review staging cleanliness.", WorkLeft
    If (Flags And SHELL_POLICY_GLOB) AndAlso RuleIsEnabled("FBL-BUILD-003", "build") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-BUILD-003", "Selected packaging input includes a broad wildcard, build artifact pattern or credential-policy name.", WorkLeft
    If ((Flags And SHELL_POLICY_MASKED) OrElse ((Flags And SHELL_POLICY_COMPILER) AndAlso FileStatusDiscarded(NodeId, WorkLeft))) AndAlso RuleIsEnabled("FBL-BUILD-004", "build") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-BUILD-004", "Selected compiler command discards its process result or explicitly replaces failure with success.", WorkLeft
    If (Flags And SHELL_POLICY_COVERAGE) AndAlso RuleIsEnabled("FBL-BUILD-005", "build") Then _
        PrivateUseAppend Pending(), PendingCount, Site, "FBL-BUILD-005", "Selected command value lists a compiler source omitted from its explicit linter source list.", WorkLeft
End Sub

' CI_LINT_TARGET is the original explicit configuration convention. Resolve
' the actual String declaration rather than matching this word in arbitrary
' lines. Its name alone requests a coverage review; it cannot establish that
' a release job ran or that a different file list exists outside this model.
Private Sub SecurityBoundaryStageCiTargets(Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    If RuleIsEnabled("FBL-BUILD-005", "build") = 0 Then Exit Sub
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        With ContractSymbols(SymbolId)
            If .ClassId <> 1 OrElse .OriginText <> "source" OrElse UCase(.NameText) <> "CI_LINT_TARGET" OrElse _
               (.DataTypeId And &H1E0) <> 0 OrElse .SubTypeId <> 0 Then Continue For
            Select Case .DataTypeId And 31
            Case 4, 7, 17, 18
            Case Else: Continue For
            End Select
            Dim As LongInt DeclarationSlot = .FirstDeclaration
            If DeclarationSlot < 1 OrElse DeclarationSlot > ContractDeclarationCount Then FailureText = "CI target declaration is unavailable": Exit Sub
            Dim As String StatementText = LTrim(Str(ContractDeclarations(DeclarationSlot - 1).StatementId))
            Dim As AssignmentStorage Origin
            Origin.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
            Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementText, "start")
            Dim As FormalSpanFinding Site
            If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit Sub
            If CompilerPolicySdkSource(Site.Path) = 0 Then PrivateUseAppend Pending(), PendingCount, Site, "FBL-BUILD-005", _
                "Compiler-resolved CI_LINT_TARGET string configuration requires a source-set coverage review against the release build.", WorkLeft
        End With
    Next SymbolId
End Sub

Sub RunSemanticSecurityBoundaryChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticSecurityBoundaryRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: security boundaries require complete selected calls for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: security boundary call inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount, MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    Dim As ParsedLiteralInput LiteralInputs()
    Dim As LongInt LiteralInputCount
    Dim As Integer LiteralInputsIndexed
    SecurityBoundaryStageCiTargets Pending(), PendingCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As UByte Printed()
    ReDim Printed(0 To ContractParameterCount)
    If RuleIsEnabled("FBL-SEC-005", "sec") Then
        For Slot As LongInt = 1 To Snapshot.NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt NodeId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 1)
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            If SecurityBoundaryOutputRuntime(RuntimeText) AndAlso Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 Then _
                SecurityBoundaryPrintedParameters MemorySizeArgument(NodeId, 1, WorkLeft), ContractNodes(NodeId).OwnerId, Printed(), WorkLeft
        Next Slot
    End If
    If RuleIsEnabled("FBL-SEC-005", "sec") Then
        Dim As UByte Changed()
        ReDim Changed(0 To ContractParameterCount)
        For Slot As LongInt = 1 To Snapshot.NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt NodeId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 1)
            If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
            With ContractNodes(NodeId)
                If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                    SecurityBoundaryPrintedParameters .LeftId, .OwnerId, Changed(), WorkLeft
                ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                    Dim As String RuntimeText = FileCallRuntime(NodeId)
                    Dim As Integer Preserves = SecurityBoundaryOutputRuntime(RuntimeText)
                    Select Case RuntimeText
                    Case "fb_StrConcat", "fb_WstrConcat", "fb_StrAllocTempDescF", "fb_StrAllocTempDescZ", "fb_StrAllocTempDescZEx", "fb_StrDelete"
                        Preserves = -1
                    End Select
                    If .SymbolId > 0 AndAlso .SymbolId <= UBound(ContractSymbols) Then
                        If ContractSymbols(.SymbolId).StatusFlags And &H80000 Then Preserves = -1 ' Compiler CANBECLONED contract.
                    End If
                    If Preserves = 0 Then
                        Dim As LongInt ArgumentId = .RightId, Visits
                        Do While ArgumentId > 0
                            WorkLeft -= 1: Visits += 1
                            If WorkLeft < 0 OrElse ArgumentId > UBound(ContractNodes) OrElse Visits > UBound(ContractNodes) Then WorkLeft = -1: Exit Do
                            If ContractNodes(ArgumentId).ClassId <> 22 Then WorkLeft = -1: Exit Do
                            SecurityBoundaryPrintedParameters ContractNodes(ArgumentId).LeftId, .OwnerId, Changed(), WorkLeft
                            ArgumentId = ContractNodes(ArgumentId).RightId
                        Loop
                    End If
                End If
            End With
        Next Slot
        For ParameterSlot As LongInt = 0 To ContractParameterCount - 1
            If Changed(ParameterSlot) Then Printed(ParameterSlot) = 0
        Next ParameterSlot
    End If
    For Slot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt NodeId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 1)
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As String RuntimeText = FileCallRuntime(NodeId), RuleText
        If RuntimeText = "fb_Shell" Then
            RuleText = "shell"
        ElseIf RuleIsEnabled("FBL-SEC-003", "sec") AndAlso _
               (RuntimeText = "fb_FileOpen" OrElse RuntimeText = "fb_FileOpenEncod" OrElse RuntimeText = "fb_FileOpenShort") Then
            If SecurityBoundaryPredictableOpen(NodeId, RuntimeText, WorkLeft) Then RuleText = "FBL-SEC-003"
        ElseIf RuleIsEnabled("FBL-SEC-005", "sec") AndAlso SecurityBoundaryOutputRuntime(RuntimeText) Then
            If SecurityBoundaryCredentialValue(MemorySizeArgument(NodeId, 1, WorkLeft), WorkLeft) Then RuleText = "FBL-SEC-005"
        End If
        If Len(RuleText) = 0 AndAlso RuleIsEnabled("FBL-SEC-005", "sec") Then
            If SecurityBoundaryForwardedOutput(NodeId, Printed(), WorkLeft) Then RuleText = "FBL-SEC-005"
        End If
        If Len(RuleText) = 0 AndAlso RuleIsEnabled("FBL-SEC-006", "sec") Then
            Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
            If ProcedureId > 0 AndAlso ProcedureId <= UBound(ContractSymbols) AndAlso ContractSymbols(ProcedureId).AliasText = "inet_addr" Then
                If LiteralInputsIndexed = 0 Then
                    If IndexParsedLiteralInputs(LiteralInputs(), LiteralInputCount) = 0 Then
                        FailureText = "inet_addr parsed literal inputs are unavailable": Exit For
                    End If
                    LiteralInputsIndexed = -1
                End If
                If SecurityBoundaryInetAddress(Snapshot, Slot, LiteralInputs(), LiteralInputCount, _
                    WorkLeft, FailureText) Then RuleText = "FBL-SEC-006"
            End If
        End If
        If Len(FailureText) Then Exit For
        If Len(RuleText) = 0 Then Continue For
        Dim As LongInt LocationRow
        If RuntimePlatformLocation(Snapshot, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Exit For
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        If CompilerPolicySdkSource(Site.Path) Then Continue For
        Select Case RuleText
        Case "shell"
            SecurityBoundaryStageShell NodeId, Site, OriginHeads(), NextOrigins(), Pending(), PendingCount, WorkLeft, FailureText
        Case "FBL-SEC-003"
            PrivateUseAppend Pending(), PendingCount, Site, RuleText, "Selected writable OPEN uses a fixed leaf in a shared temporary directory or under a selected temporary-environment query; use exclusive creation and appropriate permissions.", WorkLeft
        Case "FBL-SEC-005"
            PrivateUseAppend Pending(), PendingCount, Site, RuleText, "Selected output call or a routine that directly prints the corresponding formal consumes a credential-policy binding; redact or omit the value.", WorkLeft
        Case "FBL-SEC-006"
            PrivateUseAppend Pending(), PendingCount, Site, RuleText, "Selected native inet_addr wildcard initializes a socket-address field; review interface exposure before binding.", WorkLeft
        End Select
        If Len(FailureText) Then Exit For
    Next Slot
    If WorkLeft < 0 Then FailureText = "security boundary traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: security boundary publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = IIf(Left(.RuleId, 10) = "FBL-BUILD-", "build", "sec")
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_security_boundary_rules.bi
