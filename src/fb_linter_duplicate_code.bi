' Project: fb-linter
' File: fb_linter_duplicate_code.bi
' Purpose: Detect substantial compiler-selected statement clones across files.
' Responsibilities: Stable semantic fingerprints, bounded matching and reporting.
' This file intentionally does NOT compare source text or rewrite duplicated code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

#Ifndef FB_LINTER_DUPLICATE_CODE_BI
#Define FB_LINTER_DUPLICATE_CODE_BI

Const DUPLICATE_CODE_RULE_ID As String = "FBL-DESIGN-022"
Const DUPLICATE_CODE_MAX_PROCEDURES As LongInt = 50000
Const DUPLICATE_CODE_MAX_STATEMENTS As LongInt = 500000
Const DUPLICATE_CODE_MAX_FINDINGS As LongInt = 100000
Const DUPLICATE_CODE_MAX_REPRESENTATIVES As LongInt = 500
Const DUPLICATE_CODE_MAX_KEY_BYTES As LongInt = 67108864
Const DUPLICATE_CODE_STATEMENT_KEY_LIMIT As LongInt = 65536
Const DUPLICATE_CODE_HASH_MODULUS As LongInt = 2147483629
Const DUPLICATE_CODE_NODE_ARGUMENT As LongInt = 22

Type DuplicateCodeStatement
    KeyText As String
    SourcePath As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    HashOne As LongInt
    HashTwo As LongInt
End Type

Type DuplicateCodeProcedure
    IdentityText As String
    SourcePath As String
    ComparableSourcePath As String
    FirstStatement As LongInt
    StatementCount As LongInt
End Type

Type DuplicateCodeWindow
    ProcedureIndex As LongInt
    StatementOffset As LongInt
    OriginalOrdinal As LongInt
    HashOne As LongInt
    HashTwo As LongInt
End Type

Type DuplicateCodeFinding
    SourcePath As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

Dim Shared DuplicateCodeProcedures() As DuplicateCodeProcedure
Dim Shared DuplicateCodeStatements() As DuplicateCodeStatement
Dim Shared As LongInt DuplicateCodeProcedureCount
Dim Shared As LongInt DuplicateCodeStatementCount
Dim Shared As LongInt DuplicateCodeKeyBytes
Dim Shared As String DuplicateCodeFailureText

' -------------------------------------------------------------------------
' Run ownership and stable identities
' -------------------------------------------------------------------------

Function DuplicateCodeRunEnabled() As Integer
    Return Options.SemanticAnalysis <> 0 AndAlso Options.DuplicateCodeMinStatements > 0 AndAlso _
        SelectedRuleCount > 0 AndAlso RuleIsEnabled(DUPLICATE_CODE_RULE_ID, "design")
End Function

Sub DuplicateCodeBeginRun()
    DuplicateCodeProcedureCount = 0
    DuplicateCodeStatementCount = 0
    DuplicateCodeKeyBytes = 0
    DuplicateCodeFailureText = ""
    ReDim DuplicateCodeProcedures(0 To 31) As DuplicateCodeProcedure
    ReDim DuplicateCodeStatements(0 To 255) As DuplicateCodeStatement
End Sub

Private Function DuplicateCodePart(ByRef ValueText As String) As String
    Return LTrim(Str(Len(ValueText))) + ":" + ValueText
End Function

Private Function DuplicateCodeNativeProcedure(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return SymbolId
        SymbolId = ContractSymbols(SymbolId).OwnerId
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function DuplicateCodeQualifiedSymbol(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String ResultText, PartText
    Dim As LongInt Visits
    Do While SymbolId > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse SymbolId > UBound(ContractSymbols) OrElse _
           Visits > UBound(ContractSymbols) Then
            FailureText = "duplicate-code symbol ownership is incomplete"
            Return ""
        End If
        With ContractSymbols(SymbolId)
            PartText = UCase(.NameText)
            If Len(PartText) = 0 Then PartText = UCase(.AliasText)
            If Len(PartText) AndAlso PartText <> "{MODLEVEL}" Then
                PartText = LTrim(Str(.ClassId)) + ":" + PartText
                If Len(ResultText) Then ResultText = PartText + "." + ResultText Else ResultText = PartText
            End If
            SymbolId = .OwnerId
        End With
        If Len(ResultText) > DUPLICATE_CODE_STATEMENT_KEY_LIMIT Then
            FailureText = "duplicate-code qualified identity exceeds its size limit"
            Return ""
        End If
    Loop
    If Len(ResultText) = 0 Then FailureText = "duplicate-code symbol has no stable qualified identity"
    Return ResultText
End Function

Private Function DuplicateCodeTypeKey(ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String ResultText = LTrim(Str(DataTypeId)) + ":zero"
    If SubTypeId = 0 Then Return ResultText
    Dim As String SubTypeText = DuplicateCodeQualifiedSymbol(SubTypeId, WorkLeft, FailureText)
    If Len(SubTypeText) = 0 Then Return ""
    Return LTrim(Str(DataTypeId)) + ":" + DuplicateCodePart(SubTypeText)
End Function

Private Function DuplicateCodeExternalSymbol(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    WorkLeft -= 1
    If WorkLeft < 0 Then Return ""
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "duplicate-code selected symbol is missing"
        Return ""
    End If
    With ContractSymbols(SymbolId)
        If .CanonicalId < 1 OrElse .CanonicalId > UBound(ContractSymbols) Then
            FailureText = "duplicate-code canonical symbol is missing"
            Return ""
        End If
        SymbolId = .CanonicalId
    End With
    With ContractSymbols(SymbolId)
        If Len(.ConstantKey) Then Return "literal:" + DuplicateCodePart(.ConstantKey)
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) <> 0 Then Return ""
        Dim As String QualifiedText = DuplicateCodeQualifiedSymbol(SymbolId, WorkLeft, FailureText)
        Dim As String TypeText = DuplicateCodeTypeKey(.DataTypeId, .SubTypeId, WorkLeft, FailureText)
        If Len(QualifiedText) = 0 OrElse Len(TypeText) = 0 Then Return ""
        Dim As String ResultText = "external:" + DuplicateCodePart(QualifiedText) + ":" + _
            DuplicateCodePart(TypeText) + ":" + DuplicateCodePart(.StorageText)
        If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            ResultText += ":procedure:" + DuplicateCodePart(.ProcedureKind) + ":" + _
                DuplicateCodePart(.OperatorText) + ":" + DuplicateCodePart(.CallingConvention) + ":" + _
                LTrim(Str(.ExplicitCount))
            Dim As LongInt ParameterSlot = .FirstParameter, ParameterVisits
            Do While ParameterSlot > 0
                WorkLeft -= 1
                ParameterVisits += 1
                If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse _
                   ParameterVisits > ContractParameterCount Then
                    FailureText = "duplicate-code procedure signature is incomplete"
                    Return ""
                End If
                With ContractParameters(ParameterSlot - 1)
                    If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then
                        FailureText = "duplicate-code formal identity is incomplete"
                        Return ""
                    End If
                    Dim As String ParameterType = DuplicateCodeTypeKey( _
                        ContractSymbols(.SymbolId).DataTypeId, ContractSymbols(.SymbolId).SubTypeId, _
                        WorkLeft, FailureText)
                    If Len(ParameterType) = 0 Then Return ""
                    ResultText += ":formal:" + LTrim(Str(.Ordinal)) + ":" + _
                        DuplicateCodePart(.ModeText) + ":" + DuplicateCodePart(ParameterType)
                    ParameterSlot = .NextParameter
                End With
            Loop
        End If
        Return ResultText
    End With
End Function

Private Sub DuplicateCodeBuildLocalRoles(LocalRoles() As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String)
    Dim As LongInt SymbolCount = UBound(ContractSymbols)
    ReDim LocalRoles(0 To SymbolCount)
    For ProcedureId As LongInt = 1 To SymbolCount
        If ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Continue For
        Dim As LongInt ParameterSlot = ContractSymbols(ProcedureId).FirstParameter, Visits
        Do While ParameterSlot > 0
            WorkLeft -= 1
            Visits += 1
            If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse Visits > ContractParameterCount Then
                FailureText = "duplicate-code formal chain is incomplete"
                Exit Sub
            End If
            With ContractParameters(ParameterSlot - 1)
                If .SymbolId < 1 OrElse .SymbolId > SymbolCount OrElse _
                   .VariableId < 0 OrElse .VariableId > SymbolCount Then
                    FailureText = "duplicate-code formal symbol is incomplete"
                    Exit Sub
                End If
                Dim As String RoleText = "formal:" + LTrim(Str(.Ordinal)) + ":" + DuplicateCodePart(.ModeText)
                LocalRoles(.SymbolId) = RoleText
                If .VariableId > 0 Then LocalRoles(.VariableId) = "formal-value:" + RoleText
                ParameterSlot = .NextParameter
            End With
        Loop
        If ContractSymbols(ProcedureId).ReceiverVariableId > 0 AndAlso _
           ContractSymbols(ProcedureId).ReceiverVariableId <= SymbolCount Then _
            LocalRoles(ContractSymbols(ProcedureId).ReceiverVariableId) = "receiver-value"
        If ContractSymbols(ProcedureId).ReceiverParameterId > 0 AndAlso _
           ContractSymbols(ProcedureId).ReceiverParameterId <= SymbolCount Then _
            LocalRoles(ContractSymbols(ProcedureId).ReceiverParameterId) = "receiver-formal"
    Next ProcedureId
    Dim As LongInt LocalRanks(0 To SymbolCount)
    For SymbolId As LongInt = 1 To SymbolCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        With ContractSymbols(SymbolId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) <> 0 OrElse _
               Len(LocalRoles(SymbolId)) Then Continue For
            Dim As LongInt ProcedureId = DuplicateCodeNativeProcedure(.OwnerId, WorkLeft)
            If ProcedureId < 1 Then Continue For
            If UCase(.NameText) = UCase(ContractSymbols(ProcedureId).NameText) AndAlso _
               .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .FirstDeclaration = 0 Then
                LocalRoles(SymbolId) = "result-value"
            Else
                LocalRanks(ProcedureId) += 1
                LocalRoles(SymbolId) = "local:" + LTrim(Str(.ClassId)) + ":" + _
                    LTrim(Str(LocalRanks(ProcedureId)))
            End If
        End With
    Next SymbolId
End Sub

Private Function DuplicateCodeSymbolKey(ByVal SymbolId As LongInt, ByVal ProcedureId As LongInt, _
    LocalRoles() As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    If SymbolId = 0 Then Return "zero"
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "duplicate-code selected symbol is outside the accepted model"
        Return ""
    End If
    SymbolId = ContractSymbols(SymbolId).CanonicalId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "duplicate-code canonical binding is unavailable"
        Return ""
    End If
    With ContractSymbols(SymbolId)
        If Len(.ConstantKey) Then Return "literal:" + DuplicateCodePart(.ConstantKey)
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) <> 0 Then Return ""
        If DuplicateCodeNativeProcedure(.OwnerId, WorkLeft) = ProcedureId AndAlso _
           Len(LocalRoles(SymbolId)) Then
            Dim As String TypeText = DuplicateCodeTypeKey(.DataTypeId, .SubTypeId, WorkLeft, FailureText)
            If Len(TypeText) = 0 Then Return ""
            Return "local:" + DuplicateCodePart(LocalRoles(SymbolId)) + ":" + DuplicateCodePart(TypeText)
        End If
    End With
    Return DuplicateCodeExternalSymbol(SymbolId, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Compiler-selected statement fingerprints
' -------------------------------------------------------------------------

Private Function DuplicateCodeNodeKey(ByVal NodeId As LongInt, ByVal StatementId As LongInt, _
    ByVal ProcedureId As LongInt, LocalRoles() As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId = 0 Then Return "zero"
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        FailureText = "duplicate-code selected node is missing"
        Return ""
    End If
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
    If NodeRow = 0 OrElse OwnerRow = 0 OrElse Schema27Number(OwnerRow, 3) <> StatementId OrElse _
       Schema27Number(NodeRow, 4) <> ContractNodes(NodeId).ClassId Then
        FailureText = "duplicate-code native node ownership is incomplete"
        Return ""
    End If
    If DuplicateCodeNativeProcedure(ContractNodes(NodeId).OwnerId, WorkLeft) <> ProcedureId Then Return ""
    Dim As String NodeText = LTrim(Str(NodeId))
    Dim As String KindText = Schema27Value(Schema27Find("K", "node", NodeText, "kind"), 4)
    If Len(KindText) = 0 Then
        FailureText = "duplicate-code native node kind is missing"
        Return ""
    End If
    With ContractNodes(NodeId)
        Dim As String SymbolText = DuplicateCodeSymbolKey(.SymbolId, ProcedureId, LocalRoles(), WorkLeft, FailureText)
        If Len(SymbolText) = 0 Then Return ""
        Dim As String TypeText = DuplicateCodeTypeKey(.DataTypeId, .SubTypeId, WorkLeft, FailureText)
        If Len(TypeText) = 0 Then Return ""
        Dim As String KeyText = "node:" + LTrim(Str(.ClassId)) + ":" + DuplicateCodePart(KindText) + ":" + _
            DuplicateCodePart(TypeText) + ":" + DuplicateCodePart(SymbolText) + ":" + _
            DuplicateCodePart(.OperatorText) + ":" + DuplicateCodePart(.CallKind) + ":" + _
            DuplicateCodePart(.MemoryOperation) + ":" + LTrim(Str(.MemoryBytes)) + ":" + _
            DuplicateCodePart(.ResultEdge) + ":" + DuplicateCodePart(.StackOperation) + ":" + _
            LTrim(Str(.ByteOffset)) + ":" + DuplicateCodePart(.ArgumentMode) + ":" + _
            LTrim(Str(.InitializationFlag)) + ":" + LTrim(Str(.IsZeroFill)) + ":" + LTrim(Str(.FillByte)) + ":" + _
            DuplicateCodePart(.BranchKind) + ":" + LTrim(Str(.InverseBranch))
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST Then
            If Len(.ConstantKey) = 0 Then
                FailureText = "duplicate-code constant value is missing"
                Return ""
            End If
            KeyText += ":constant:" + DuplicateCodePart(.ConstantKey)
        End If
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN, FBLINT_SEMANTIC_NODE_CLASS_BOP, _
             FBLINT_SEMANTIC_NODE_CLASS_UOP
            If .OperatorOptionsKnown = 0 Then
                FailureText = "duplicate-code selected operator options are missing"
                Return ""
            End If
            KeyText += ":options:" + LTrim(Str(.OperatorOptions))
        End Select
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            If Schema20Choice(.CallKind, "|direct|virtual|runtime|") = 0 Then Return ""
            Dim As LongInt CopyRow = Schema27Find("K", "node", NodeText, "copyback-count")
            If CopyRow = 0 Then
                FailureText = "duplicate-code selected call copyback count is missing"
                Return ""
            End If
            If Schema27Number(CopyRow, 4) <> 0 Then Return ""
        End If
        Dim As String StaticTarget = DuplicateCodeSymbolKey(.StaticTargetId, ProcedureId, LocalRoles(), WorkLeft, FailureText)
        Dim As String BranchTarget = DuplicateCodeSymbolKey(.BranchTargetId, ProcedureId, LocalRoles(), WorkLeft, FailureText)
        Dim As String FalseTarget = DuplicateCodeSymbolKey(.ConditionalFalseTargetId, ProcedureId, LocalRoles(), WorkLeft, FailureText)
        If Len(StaticTarget) = 0 OrElse Len(BranchTarget) = 0 OrElse Len(FalseTarget) = 0 Then Return ""
        KeyText += ":targets:" + DuplicateCodePart(StaticTarget) + DuplicateCodePart(BranchTarget) + _
            DuplicateCodePart(FalseTarget)
        Dim As String LeftText = DuplicateCodeNodeKey(.LeftId, StatementId, ProcedureId, _
            LocalRoles(), WorkLeft, FailureText, Depth + 1)
        Dim As String RightText = DuplicateCodeNodeKey(.RightId, StatementId, ProcedureId, _
            LocalRoles(), WorkLeft, FailureText, Depth + 1)
        If Len(LeftText) = 0 OrElse Len(RightText) = 0 Then Return ""
        WorkLeft -= Len(KeyText) + Len(LeftText) + Len(RightText)
        If WorkLeft < 0 OrElse Len(KeyText) + Len(LeftText) + Len(RightText) > _
           DUPLICATE_CODE_STATEMENT_KEY_LIMIT Then
            WorkLeft = -1
            Return ""
        End If
        Return KeyText + ":children:" + DuplicateCodePart(LeftText) + DuplicateCodePart(RightText)
    End With
End Function

Private Function DuplicateCodeStatementSite(ByVal StatementRow As LongInt, _
    ByRef SourcePath As String, ByRef LineNumber As LongInt, ByRef ColumnNumber As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    If Schema27Find("MR", "statement", StatementText, "start") > 0 OrElse _
       Schema27Find("MR", "statement", StatementText, "end") > 0 Then Return 0
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    LineNumber = Schema27Number(LocationRow, 5)
    ColumnNumber = Schema27Number(LocationRow, 6) + 1
    If SourceRow = 0 OrElse FileRow = 0 OrElse LineNumber < 1 OrElse _
       LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnNumber < 1 OrElse _
       ColumnNumber > CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "duplicate-code physical statement site is incomplete"
        Return 0
    End If
    SourcePath = Schema27Value(FileRow, 2)
    If Len(SourcePath) = 0 Then FailureText = "duplicate-code statement source path is missing": Return 0
    Return -1
End Function

Private Function DuplicateCodeStatementKey(ByVal StatementRow As LongInt, ByVal ProcedureId As LongInt, _
    Heads() As LongInt, Links() As LongInt, LocalRoles() As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As String
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    Dim As LongInt EndRow = Schema27Find("STE", StatementText)
    If EndRow = 0 OrElse Schema27Value(EndRow, 3) <> "parsed" Then
        FailureText = "duplicate-code accepted statement closure is incomplete"
        Return ""
    End If
    Dim As String KeyText = "statement:" + DuplicateCodePart(Schema27Value(EndRow, 2))
    Dim As LongInt NodeId = Heads(StatementRow)
    If NodeId = 0 Then Return ""
    Do While NodeId > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId > UBound(ContractNodes) Then Return ""
        Dim As String NodeKey = DuplicateCodeNodeKey(NodeId, Schema27Number(StatementRow, 1), _
            ProcedureId, LocalRoles(), WorkLeft, FailureText)
        If Len(NodeKey) = 0 Then Return ""
        KeyText += ":root:" + DuplicateCodePart(NodeKey)
        If Len(KeyText) > DUPLICATE_CODE_STATEMENT_KEY_LIMIT Then WorkLeft = -1: Return ""
        NodeId = Links(NodeId)
    Loop
    Return KeyText
End Function

Private Function DuplicateCodeHash(ByRef KeyText As String, ByVal Seed As LongInt, _
    ByVal Factor As LongInt) As LongInt
    Dim As LongInt ResultValue = Seed
    For Position As LongInt = 1 To Len(KeyText)
        ResultValue = CLngInt((ResultValue * Factor + Asc(Mid(KeyText, Position, 1))) Mod _
            DUPLICATE_CODE_HASH_MODULUS)
    Next Position
    Return ResultValue
End Function

Private Sub DuplicateCodeAppendStatement(ByRef KeyText As String, ByRef SourcePath As String, _
    ByVal LineNumber As LongInt, ByVal ColumnNumber As LongInt)
    If DuplicateCodeStatementCount > UBound(DuplicateCodeStatements) Then
        ReDim Preserve DuplicateCodeStatements(0 To (UBound(DuplicateCodeStatements) + 1) * 2 - 1) _
            As DuplicateCodeStatement
    End If
    With DuplicateCodeStatements(DuplicateCodeStatementCount)
        .KeyText = KeyText
        .SourcePath = SourcePath
        .LineNumber = LineNumber
        .ColumnNumber = ColumnNumber
        If Len(KeyText) Then
            .HashOne = DuplicateCodeHash(KeyText, 17, 257)
            .HashTwo = DuplicateCodeHash(KeyText, 97, 263)
        End If
    End With
    DuplicateCodeKeyBytes += Len(KeyText) + Len(SourcePath)
    DuplicateCodeStatementCount += 1
End Sub

' -------------------------------------------------------------------------
' Per-model collection
' -------------------------------------------------------------------------

Sub DuplicateCodeCollectRoot(ByRef RootPath As String)
    If DuplicateCodeRunEnabled() = 0 OrElse Len(DuplicateCodeFailureText) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        DuplicateCodeFailureText = "duplicate-code requires a complete current compiler model"
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "lowered-ast"), 3) <> "available" Then
            DuplicateCodeFailureText = "duplicate-code lowered AST observations are unavailable"
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    Dim As LongInt Heads(0 To Schema27RowCount), Tails(0 To Schema27RowCount)
    Dim As LongInt Links(0 To UBound(ContractNodes))
    Dim As LongInt ProcedureHeads(0 To UBound(ContractSymbols)), ProcedureTails(0 To UBound(ContractSymbols))
    Dim As LongInt StatementLinks(0 To Schema27RowCount)
    Dim As String LocalRoles(), FailureText
    DuplicateCodeBuildLocalRoles LocalRoles(), WorkLeft, FailureText
    If Len(FailureText) OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then FailureText = "duplicate-code local identity budget exceeded"
        DuplicateCodeFailureText = FailureText
        Exit Sub
    End If
    Dim As LongInt NodeRow = Schema27First("N")
    Do While NodeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(NodeRow, 1)
        Dim As LongInt OwnershipRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
        If OwnershipRow > 0 AndAlso Schema27Value(NodeRow, 3) = "root" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnershipRow, 3))
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse StatementRow = 0 OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                FailureText = "duplicate-code statement root ownership is incomplete"
                Exit Do
            End If
            If Heads(StatementRow) = 0 Then Heads(StatementRow) = NodeId Else Links(Tails(StatementRow)) = NodeId
            Tails(StatementRow) = NodeId
        End If
        NodeRow = Schema27Rows(NodeRow).NextTag
    Loop
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ProcedureId = Schema27Number(StatementRow, 4)
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
           ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            FailureText = "duplicate-code statement procedure ownership is incomplete"
            Exit Do
        End If
        If ProcedureHeads(ProcedureId) = 0 Then ProcedureHeads(ProcedureId) = StatementRow _
            Else StatementLinks(ProcedureTails(ProcedureId)) = StatementRow
        ProcedureTails(ProcedureId) = StatementRow
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "duplicate-code model indexing budget exceeded"
    If Len(FailureText) Then DuplicateCodeFailureText = FailureText: Exit Sub
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        If ProcedureHeads(ProcedureId) = 0 Then Continue For
        With ContractSymbols(ProcedureId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .BodyHasOpaqueCode OrElse _
               Len(.BodySourcePath) = 0 Then Continue For
            If .OriginText <> "source" AndAlso UCase(.NameText) <> "{MODLEVEL}" Then Continue For
        End With
        Dim As LongInt FirstNewStatement = DuplicateCodeStatementCount
        StatementRow = ProcedureHeads(ProcedureId)
        Do While StatementRow > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            Dim As String SourcePath, KeyText
            Dim As LongInt LineNumber, ColumnNumber
            Dim As Integer HasSite = DuplicateCodeStatementSite(StatementRow, SourcePath, _
                LineNumber, ColumnNumber, FailureText)
            Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
            Dim As String RouteText = Schema27Value(EndRow, 2)
            Dim As Integer IgnoreSignature = (HasSite <> 0 AndAlso _
                LineNumber = ContractSymbols(ProcedureId).BodyStartLine AndAlso RouteText = "declaration")
            Dim As Integer IgnoreCloser = (HasSite <> 0 AndAlso _
                LineNumber = ContractSymbols(ProcedureId).BodyEndLine AndAlso RouteText = "compound")
            If IgnoreSignature = 0 AndAlso IgnoreCloser = 0 Then
                If HasSite Then KeyText = DuplicateCodeStatementKey(StatementRow, ProcedureId, _
                    Heads(), Links(), LocalRoles(), WorkLeft, FailureText)
                DuplicateCodeAppendStatement KeyText, SourcePath, LineNumber, ColumnNumber
            End If
            StatementRow = StatementLinks(StatementRow)
        Loop
        If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "duplicate-code fingerprint budget exceeded"
        If Len(FailureText) Then Exit For
        Dim As LongInt NewStatementCount = DuplicateCodeStatementCount - FirstNewStatement
        If NewStatementCount = 0 Then Continue For
        Dim As String IdentityText = ComparablePath(ContractSymbols(ProcedureId).BodySourcePath) + ":" + _
            LTrim(Str(ContractSymbols(ProcedureId).BodyStartLine)) + ":" + _
            LTrim(Str(ContractSymbols(ProcedureId).BodyEndLine)) + ":" + _
            UCase(ContractSymbols(ProcedureId).NameText) + ":" + ContractSymbols(ProcedureId).ProcedureKind
        Dim As LongInt ExistingIndex = -1
        For Index As LongInt = 0 To DuplicateCodeProcedureCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            If DuplicateCodeProcedures(Index).IdentityText = IdentityText Then ExistingIndex = Index: Exit For
        Next Index
        If WorkLeft < 0 Then FailureText = "duplicate-code procedure identity budget exceeded": Exit For
        If ExistingIndex >= 0 Then
            Dim As Integer SameProcedure = (DuplicateCodeProcedures(ExistingIndex).StatementCount = NewStatementCount)
            If SameProcedure Then
                For Offset As LongInt = 0 To NewStatementCount - 1
                    WorkLeft -= 1
                    If WorkLeft < 0 OrElse DuplicateCodeStatements( _
                       DuplicateCodeProcedures(ExistingIndex).FirstStatement + Offset).KeyText <> _
                       DuplicateCodeStatements(FirstNewStatement + Offset).KeyText Then
                        SameProcedure = 0
                        Exit For
                    End If
                Next Offset
            End If
            For Offset As LongInt = FirstNewStatement To DuplicateCodeStatementCount - 1
                DuplicateCodeKeyBytes -= Len(DuplicateCodeStatements(Offset).KeyText) + _
                    Len(DuplicateCodeStatements(Offset).SourcePath)
                DuplicateCodeStatements(Offset).KeyText = ""
                DuplicateCodeStatements(Offset).SourcePath = ""
            Next Offset
            DuplicateCodeStatementCount = FirstNewStatement
            If SameProcedure = 0 Then
                FailureText = "duplicate-code saw conflicting semantic forms for " + IdentityText
                Exit For
            End If
        Else
            If DuplicateCodeProcedureCount >= DUPLICATE_CODE_MAX_PROCEDURES OrElse _
               DuplicateCodeStatementCount > DUPLICATE_CODE_MAX_STATEMENTS OrElse _
               DuplicateCodeKeyBytes > DUPLICATE_CODE_MAX_KEY_BYTES Then
                FailureText = "duplicate-code collection limit exceeded"
                Exit For
            End If
            If DuplicateCodeProcedureCount > UBound(DuplicateCodeProcedures) Then
                ReDim Preserve DuplicateCodeProcedures(0 To (UBound(DuplicateCodeProcedures) + 1) * 2 - 1) _
                    As DuplicateCodeProcedure
            End If
            With DuplicateCodeProcedures(DuplicateCodeProcedureCount)
                .IdentityText = IdentityText
                .SourcePath = ContractSymbols(ProcedureId).BodySourcePath
                .ComparableSourcePath = ComparablePath(.SourcePath)
                .FirstStatement = FirstNewStatement
                .StatementCount = NewStatementCount
            End With
            DuplicateCodeProcedureCount += 1
        End If
    Next ProcedureId
    If Len(FailureText) Then DuplicateCodeFailureText = FailureText
End Sub

' -------------------------------------------------------------------------
' Bounded project-level matching
' -------------------------------------------------------------------------

Private Function DuplicateCodeWindowGreater(ByRef LeftWindow As DuplicateCodeWindow, _
    ByRef RightWindow As DuplicateCodeWindow) As Integer
    If LeftWindow.HashOne <> RightWindow.HashOne Then Return LeftWindow.HashOne > RightWindow.HashOne
    If LeftWindow.HashTwo <> RightWindow.HashTwo Then Return LeftWindow.HashTwo > RightWindow.HashTwo
    Return LeftWindow.OriginalOrdinal > RightWindow.OriginalOrdinal
End Function

Private Sub DuplicateCodeSwapWindow(ByRef LeftWindow As DuplicateCodeWindow, _
    ByRef RightWindow As DuplicateCodeWindow)
    Dim As DuplicateCodeWindow TemporaryWindow = LeftWindow
    LeftWindow = RightWindow
    RightWindow = TemporaryWindow
End Sub

Private Sub DuplicateCodeSiftWindows(Windows() As DuplicateCodeWindow, ByVal RootIndex As LongInt, _
    ByVal LastIndex As LongInt)
    Do
        Dim As LongInt ChildIndex = RootIndex * 2 + 1
        If ChildIndex > LastIndex Then Exit Do
        If ChildIndex < LastIndex AndAlso DuplicateCodeWindowGreater( _
           Windows(ChildIndex + 1), Windows(ChildIndex)) Then ChildIndex += 1
        If DuplicateCodeWindowGreater(Windows(ChildIndex), Windows(RootIndex)) = 0 Then Exit Do
        DuplicateCodeSwapWindow Windows(RootIndex), Windows(ChildIndex)
        RootIndex = ChildIndex
    Loop
End Sub

Private Sub DuplicateCodeSortWindows(Windows() As DuplicateCodeWindow, ByVal WindowCount As LongInt)
    If WindowCount < 2 Then Exit Sub
    For RootIndex As LongInt = (WindowCount \ 2) - 1 To 0 Step -1
        DuplicateCodeSiftWindows Windows(), RootIndex, WindowCount - 1
    Next RootIndex
    For LastIndex As LongInt = WindowCount - 1 To 1 Step -1
        DuplicateCodeSwapWindow Windows(0), Windows(LastIndex)
        DuplicateCodeSiftWindows Windows(), 0, LastIndex - 1
    Next LastIndex
End Sub

Private Function DuplicateCodeFindingGreater(ByRef LeftFinding As DuplicateCodeFinding, _
    ByRef RightFinding As DuplicateCodeFinding) As Integer
    Dim As String LeftPath = ComparablePath(LeftFinding.SourcePath)
    Dim As String RightPath = ComparablePath(RightFinding.SourcePath)
    If LeftPath <> RightPath Then Return LeftPath > RightPath
    If LeftFinding.LineNumber <> RightFinding.LineNumber Then _
        Return LeftFinding.LineNumber > RightFinding.LineNumber
    If LeftFinding.ColumnNumber <> RightFinding.ColumnNumber Then _
        Return LeftFinding.ColumnNumber > RightFinding.ColumnNumber
    Return LeftFinding.MessageText > RightFinding.MessageText
End Function

Private Sub DuplicateCodeSwapFinding(ByRef LeftFinding As DuplicateCodeFinding, _
    ByRef RightFinding As DuplicateCodeFinding)
    Dim As DuplicateCodeFinding TemporaryFinding = LeftFinding
    LeftFinding = RightFinding
    RightFinding = TemporaryFinding
End Sub

Private Sub DuplicateCodeSiftFindings(FindingsToSort() As DuplicateCodeFinding, _
    ByVal RootIndex As LongInt, ByVal LastIndex As LongInt)
    Do
        Dim As LongInt ChildIndex = RootIndex * 2 + 1
        If ChildIndex > LastIndex Then Exit Do
        If ChildIndex < LastIndex AndAlso DuplicateCodeFindingGreater( _
           FindingsToSort(ChildIndex + 1), FindingsToSort(ChildIndex)) Then ChildIndex += 1
        If DuplicateCodeFindingGreater(FindingsToSort(ChildIndex), _
           FindingsToSort(RootIndex)) = 0 Then Exit Do
        DuplicateCodeSwapFinding FindingsToSort(RootIndex), FindingsToSort(ChildIndex)
        RootIndex = ChildIndex
    Loop
End Sub

Private Sub DuplicateCodeSortFindings(FindingsToSort() As DuplicateCodeFinding, _
    ByVal FindingTotal As LongInt)
    If FindingTotal < 2 Then Exit Sub
    For RootIndex As LongInt = (FindingTotal \ 2) - 1 To 0 Step -1
        DuplicateCodeSiftFindings FindingsToSort(), RootIndex, FindingTotal - 1
    Next RootIndex
    For LastIndex As LongInt = FindingTotal - 1 To 1 Step -1
        DuplicateCodeSwapFinding FindingsToSort(0), FindingsToSort(LastIndex)
        DuplicateCodeSiftFindings FindingsToSort(), 0, LastIndex - 1
    Next LastIndex
End Sub

Private Function DuplicateCodeSequencesEqual(ByRef LeftWindow As DuplicateCodeWindow, _
    ByRef RightWindow As DuplicateCodeWindow, ByVal Count As LongInt, ByRef WorkLeft As LongInt) As Integer
    For Offset As LongInt = 0 To Count - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With DuplicateCodeProcedures(LeftWindow.ProcedureIndex)
            Dim As LongInt LeftStatement = .FirstStatement + LeftWindow.StatementOffset + Offset
            With DuplicateCodeProcedures(RightWindow.ProcedureIndex)
                Dim As LongInt RightStatement = .FirstStatement + RightWindow.StatementOffset + Offset
                If DuplicateCodeStatements(LeftStatement).KeyText <> _
                   DuplicateCodeStatements(RightStatement).KeyText Then Return 0
            End With
        End With
    Next Offset
    Return -1
End Function

Sub DuplicateCodeFinishRun()
    If DuplicateCodeRunEnabled() = 0 Then Exit Sub
    If Len(DuplicateCodeFailureText) Then
        RecordAnalysisFailure "fb-linter: " + DuplicateCodeFailureText
        Exit Sub
    End If
    Dim As LongInt MinimumCount = Options.DuplicateCodeMinStatements
    Dim As LongInt WindowCount
    For ProcedureIndex As LongInt = 0 To DuplicateCodeProcedureCount - 1
        If DuplicateCodeProcedures(ProcedureIndex).StatementCount >= MinimumCount Then _
            WindowCount += DuplicateCodeProcedures(ProcedureIndex).StatementCount - MinimumCount + 1
        If WindowCount > DUPLICATE_CODE_MAX_STATEMENTS Then
            RecordAnalysisFailure "fb-linter: duplicate-code window limit exceeded"
            Exit Sub
        End If
    Next ProcedureIndex
    If WindowCount = 0 Then Exit Sub
    Dim As DuplicateCodeWindow Windows(0 To WindowCount - 1)
    Dim As LongInt WindowIndex, WorkLeft = FormalSpanWorkBudget()
    For ProcedureIndex As LongInt = 0 To DuplicateCodeProcedureCount - 1
        With DuplicateCodeProcedures(ProcedureIndex)
            For StatementOffset As LongInt = 0 To .StatementCount - MinimumCount
                Dim As LongInt HashOne = 23, HashTwo = 101
                Dim As Integer CompleteWindow = -1
                For Offset As LongInt = 0 To MinimumCount - 1
                    WorkLeft -= 1
                    Dim As LongInt StatementIndex = .FirstStatement + StatementOffset + Offset
                    If WorkLeft < 0 OrElse Len(DuplicateCodeStatements(StatementIndex).KeyText) = 0 Then
                        CompleteWindow = 0
                        Exit For
                    End If
                    HashOne = CLngInt((HashOne * 131 + DuplicateCodeStatements(StatementIndex).HashOne) Mod _
                        DUPLICATE_CODE_HASH_MODULUS)
                    HashTwo = CLngInt((HashTwo * 137 + DuplicateCodeStatements(StatementIndex).HashTwo) Mod _
                        DUPLICATE_CODE_HASH_MODULUS)
                Next Offset
                If CompleteWindow Then
                    With Windows(WindowIndex)
                        .ProcedureIndex = ProcedureIndex
                        .StatementOffset = StatementOffset
                        .OriginalOrdinal = WindowIndex
                        .HashOne = HashOne
                        .HashTwo = HashTwo
                    End With
                    WindowIndex += 1
                End If
            Next StatementOffset
        End With
    Next ProcedureIndex
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: duplicate-code window budget exceeded": Exit Sub
    WindowCount = WindowIndex
    If WindowCount = 0 Then Exit Sub
    ReDim Preserve Windows(0 To WindowCount - 1) As DuplicateCodeWindow
    DuplicateCodeSortWindows Windows(), WindowCount
    Dim As DuplicateCodeFinding Pending(0 To 31)
    Dim As LongInt PendingCount
    Dim As LongInt ReportedThrough(0 To DuplicateCodeProcedureCount - 1)
    For ProcedureIndex As LongInt = 0 To DuplicateCodeProcedureCount - 1
        ReportedThrough(ProcedureIndex) = -1
    Next ProcedureIndex
    Dim As LongInt GroupStart
    Do While GroupStart < WindowCount AndAlso WorkLeft >= 0
        Dim As LongInt GroupEnd = GroupStart + 1
        Do While GroupEnd < WindowCount AndAlso Windows(GroupEnd).HashOne = Windows(GroupStart).HashOne AndAlso _
                 Windows(GroupEnd).HashTwo = Windows(GroupStart).HashTwo
            GroupEnd += 1
        Loop
        Dim As LongInt Representatives(0 To DUPLICATE_CODE_MAX_REPRESENTATIVES - 1)
        Dim As LongInt RepresentativeCount
        For CurrentIndex As LongInt = GroupStart To GroupEnd - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            Dim As DuplicateCodeWindow CurrentWindow = Windows(CurrentIndex)
            Dim As LongInt MatchIndex = -1
            Dim As Integer SamePathRepresentative
            For RepresentativeIndex As LongInt = 0 To RepresentativeCount - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit For
                Dim As DuplicateCodeWindow EarlierWindow = Windows(Representatives(RepresentativeIndex))
                If DuplicateCodeSequencesEqual(EarlierWindow, CurrentWindow, MinimumCount, WorkLeft) Then
                    If DuplicateCodeProcedures(EarlierWindow.ProcedureIndex).ComparableSourcePath = _
                       DuplicateCodeProcedures(CurrentWindow.ProcedureIndex).ComparableSourcePath Then
                        SamePathRepresentative = -1
                    ElseIf MatchIndex < 0 Then
                        MatchIndex = Representatives(RepresentativeIndex)
                    End If
                End If
            Next RepresentativeIndex
            If WorkLeft < 0 Then Exit For
            If SamePathRepresentative = 0 Then
                If RepresentativeCount >= DUPLICATE_CODE_MAX_REPRESENTATIVES Then
                    DuplicateCodeFailureText = "duplicate-code hash bucket representative limit exceeded"
                    Exit For
                End If
                Representatives(RepresentativeCount) = CurrentIndex
                RepresentativeCount += 1
            End If
            If MatchIndex < 0 OrElse CurrentWindow.StatementOffset <= _
               ReportedThrough(CurrentWindow.ProcedureIndex) Then Continue For
            Dim As DuplicateCodeWindow EarlierWindow = Windows(MatchIndex)
            If EarlierWindow.StatementOffset > 0 AndAlso CurrentWindow.StatementOffset > 0 Then
                Dim As DuplicateCodeWindow EarlierPrevious = EarlierWindow
                Dim As DuplicateCodeWindow CurrentPrevious = CurrentWindow
                EarlierPrevious.StatementOffset -= 1
                CurrentPrevious.StatementOffset -= 1
                If DuplicateCodeSequencesEqual(EarlierPrevious, CurrentPrevious, 1, WorkLeft) Then Continue For
            End If
            Dim As LongInt CloneCount = MinimumCount
            Do While EarlierWindow.StatementOffset + CloneCount < _
                     DuplicateCodeProcedures(EarlierWindow.ProcedureIndex).StatementCount AndAlso _
                     CurrentWindow.StatementOffset + CloneCount < _
                     DuplicateCodeProcedures(CurrentWindow.ProcedureIndex).StatementCount
                Dim As DuplicateCodeWindow EarlierNext = EarlierWindow
                Dim As DuplicateCodeWindow CurrentNext = CurrentWindow
                EarlierNext.StatementOffset += CloneCount
                CurrentNext.StatementOffset += CloneCount
                If DuplicateCodeSequencesEqual(EarlierNext, CurrentNext, 1, WorkLeft) = 0 Then Exit Do
                CloneCount += 1
            Loop
            If WorkLeft < 0 Then Exit For
            ReportedThrough(CurrentWindow.ProcedureIndex) = CurrentWindow.StatementOffset + CloneCount - 1
            If PendingCount >= DUPLICATE_CODE_MAX_FINDINGS Then
                DuplicateCodeFailureText = "duplicate-code finding limit exceeded"
                Exit For
            End If
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1) As DuplicateCodeFinding
            End If
            Dim As LongInt CurrentStatement = DuplicateCodeProcedures(CurrentWindow.ProcedureIndex).FirstStatement + _
                CurrentWindow.StatementOffset
            Dim As LongInt EarlierStatement = DuplicateCodeProcedures(EarlierWindow.ProcedureIndex).FirstStatement + _
                EarlierWindow.StatementOffset
            With Pending(PendingCount)
                .SourcePath = DuplicateCodeStatements(CurrentStatement).SourcePath
                .LineNumber = DuplicateCodeStatements(CurrentStatement).LineNumber
                .ColumnNumber = DuplicateCodeStatements(CurrentStatement).ColumnNumber
                .MessageText = LTrim(Str(CloneCount)) + " compiler-selected statements duplicate " + _
                    DuplicateCodeStatements(EarlierStatement).SourcePath + ":" + _
                    LTrim(Str(DuplicateCodeStatements(EarlierStatement).LineNumber)) + _
                    "; extract shared behavior when the duplication is intentional."
            End With
            PendingCount += 1
        Next CurrentIndex
        If Len(DuplicateCodeFailureText) Then Exit Do
        GroupStart = GroupEnd
    Loop
    If WorkLeft < 0 AndAlso Len(DuplicateCodeFailureText) = 0 Then _
        DuplicateCodeFailureText = "duplicate-code comparison budget exceeded"
    If Len(DuplicateCodeFailureText) Then
        RecordAnalysisFailure "fb-linter: " + DuplicateCodeFailureText
        Exit Sub
    End If
    DuplicateCodeSortFindings Pending(), PendingCount
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Index As LongInt = 0 To PendingCount - 1
            With Pending(Index)
                If PlanFindingPublication(.SourcePath, .LineNumber, .ColumnNumber, _
                   DUPLICATE_CODE_RULE_ID, .MessageText) = 0 Then Exit For
            End With
        Next Index
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: duplicate-code publication budget exceeded"
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Index As LongInt = 0 To PendingCount - 1
        With Pending(Index)
            If ConstantIncludedSuppressed(.SourcePath, .LineNumber, _
               DUPLICATE_CODE_RULE_ID) = 0 Then _
                ConstantReportAt .SourcePath, .LineNumber, .ColumnNumber, _
                    DUPLICATE_CODE_RULE_ID, .MessageText, "design"
        End With
    Next Index
    ConstantFinishReporting
End Sub

Sub RunDuplicateCodeChecks(ByRef RootPath As String)
    DuplicateCodeCollectRoot RootPath
End Sub

#EndIf
' end of fb_linter_duplicate_code.bi
