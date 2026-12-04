' Project: fb-linter copy-assignment safety
' File: fb_linter_unhandled_self_assignment.bi
' Purpose: Detect user-defined Operator Let bodies without self protection.
' Responsibilities: Prove copy identity, direct suspicious fields, guards and
' complete copy-first/swap implementations from compiler-owned facts.
' This file intentionally does NOT infer safety from names or call-site x = x.
'
' The normal rule follows clang-tidy's pointer and fixed-array field boundary.
' Its CERT alias selects all user-defined copy assignments. This consumer is
' stricter than the upstream matcher about suppressions: a comparison must
' control the body, and copy-first must be followed by a complete field swap.
#Ifndef FB_LINTER_UNHANDLED_SELF_ASSIGNMENT_BI
#Define FB_LINTER_UNHANDLED_SELF_ASSIGNMENT_BI

Const UNHANDLED_SELF_ASSIGNMENT_RULE_ID As String = "FBL-ASSIGN-008"
Const UNHANDLED_SELF_ASSIGNMENT_WORK_LIMIT As LongInt = 32000000
Const UNHANDLED_SELF_ASSIGNMENT_DEPTH_LIMIT As Integer = 128

Type UnhandledSelfAssignmentFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
End Type

Type UnhandledSelfAssignmentOperand
    Kind As Integer
    SymbolId As LongInt
    FieldId As LongInt
    BaseId As LongInt
End Type

' -------------------------------------------------------------------------
' Exact copy-assignment and field contracts
' -------------------------------------------------------------------------

Private Function UnhandledSelfAssignmentProcedure(ByVal OwnerId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef InstanceId As LongInt, _
    ByRef SourceId As LongInt) As Integer
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse _
       ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(OwnerId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           .OriginText <> "source" OrElse _
           (ProcedureId <> .CopyAssignmentId AndAlso _
            ProcedureId <> .ConstCopyAssignmentId) Then Return 0
    End With
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OwnerId <> OwnerId OrElse .OriginText <> "source" OrElse _
           .ProcedureKind <> "operator" OrElse .OperatorText <> "assign" OrElse _
           .ExplicitCount <> 1 OrElse Len(.BodySourcePath) = 0 OrElse _
           .BodyStartLine < 1 Then Return 0
        InstanceId = .ReceiverVariableId
    End With
    Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, 0)
    If ParameterIndex < 0 OrElse ParameterIndex >= ContractParameterCount OrElse _
       ContractParameters(ParameterIndex).ModeText <> "byref" Then Return 0
    Dim As LongInt ParameterId = ContractParameters(ParameterIndex).SymbolId
    SourceId = ContractParameters(ParameterIndex).VariableId
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
       InstanceId < 1 OrElse InstanceId > UBound(ContractSymbols) OrElse _
       SourceId < 1 OrElse SourceId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ParameterId)
        If (.DataTypeId And 31) <> 20 OrElse .SubTypeId <> OwnerId OrElse _
           .OriginText <> "source" Then Return 0
    End With
    With ContractSymbols(InstanceId)
        If .SubTypeId <> OwnerId OrElse .OriginText <> "compiler" Then Return 0
    End With
    With ContractSymbols(SourceId)
        If .SubTypeId <> OwnerId OrElse .OriginText <> "source" Then Return 0
    End With
    Return -1
End Function

Private Function UnhandledSelfAssignmentFields(ByVal OwnerId As LongInt, _
    ByRef FieldCount As LongInt, ByRef SuspiciousCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    FieldCount = 0: SuspiciousCount = 0
    If ContractSymbols(OwnerId).HasDeclaredFieldCount = 0 OrElse _
       ContractSymbols(OwnerId).DeclaredFieldCount < 0 OrElse _
       ContractSymbols(OwnerId).DeclaredFieldCount > UBound(ContractSymbols) Then
        FailureText = "unhandled self-assignment field count is incomplete": Return 0
    End If
    FieldCount = ContractSymbols(OwnerId).DeclaredFieldCount
    For Ordinal As LongInt = 1 To FieldCount
        WorkLeft -= 1
        Dim As LongInt FieldId = AggregateDeclaredFieldId(OwnerId, Ordinal)
        If WorkLeft < 0 OrElse FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then
            FailureText = "unhandled self-assignment field list is invalid": Return 0
        End If
        With ContractSymbols(FieldId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
               .OwnerId <> OwnerId OrElse .OriginText <> "source" Then
                FailureText = "unhandled self-assignment field ownership is invalid": Return 0
            End If
            If (.DataTypeId And &H1E0) <> 0 OrElse _
               (.FieldArrayRank > 0 AndAlso .ArrayIsRuntime = 0) Then SuspiciousCount += 1
        End With
    Next Ordinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Statement and If structure
' -------------------------------------------------------------------------

Private Function UnhandledSelfAssignmentProcedureBlock(ByVal ProcedureId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt MatchRow, RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unhandled self-assignment block budget exceeded": Return 0
        If Schema27Value(RowIndex, 4) = LTrim(Str(ProcedureId)) AndAlso _
           Schema27Value(RowIndex, 5) = "procedure" Then
            If MatchRow <> 0 AndAlso MatchRow <> RowIndex Then _
                FailureText = "unhandled self-assignment procedure block is ambiguous": Return 0
            MatchRow = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return MatchRow
End Function

Private Function UnhandledSelfAssignmentOpensBlock(ByVal StatementId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(RowIndex, 3) = StatementId AndAlso _
           Schema27Number(RowIndex, 4) = ProcedureId Then Return -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Private Function UnhandledSelfAssignmentDirectStatements(ByVal ProcedureId As LongInt, _
    Statements() As LongInt, ByRef StatementCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BlockRow = UnhandledSelfAssignmentProcedureBlock(ProcedureId, _
        WorkLeft, FailureText)
    If BlockRow = 0 Then
        If Len(FailureText) = 0 Then FailureText = "unhandled self-assignment procedure block is unavailable"
        Return 0
    End If
    StatementCount = 0
    ReDim Statements(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unhandled self-assignment statement budget exceeded": Return 0
        If Schema27Number(RowIndex, 3) = Schema27Number(BlockRow, 1) AndAlso _
           Schema27Number(RowIndex, 4) = ProcedureId Then
            Dim As LongInt StatementId = Schema27Number(RowIndex, 1)
            Dim As LongInt EndRow = Schema27Find("STE", LTrim(Str(StatementId)))
            If Schema27Value(EndRow, 2) <> "compound" OrElse _
               UnhandledSelfAssignmentOpensBlock(StatementId, ProcedureId, WorkLeft) Then
                If StatementCount > UBound(Statements) Then _
                    ReDim Preserve Statements(0 To (UBound(Statements) + 1) * 2 - 1)
                Statements(StatementCount) = StatementId
                StatementCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "unhandled self-assignment statement work budget exceeded": Return 0
    ' ST observations retain parser order. Physical line numbers are reporting
    ' coordinates and may restart in an included file; sorting by them would
    ' reverse a copy and its later swap. Keep the already ordered collection.
    Return -1
End Function

Private Function UnhandledSelfAssignmentPayload(ByRef ValueText As String) As String
    Dim As String Result
    Dim As Integer Cursor = 1, Separator
    Do
        Separator = InStr(Cursor, ValueText, "%09")
        If Separator = 0 Then
            Result += Mid(ValueText, Cursor)
            Exit Do
        End If
        Result += Mid(ValueText, Cursor, Separator - Cursor) + Chr(9)
        Cursor = Separator + 3
    Loop
    Return Result
End Function

Private Function UnhandledSelfAssignmentIdentityGuard(ByVal ProcedureId As LongInt, _
    ByVal InstanceId As LongInt, ByVal SourceId As LongInt, _
    ExitInputs() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Statements(), StatementCount
    Dim As LongInt RowIndex, ConditionStatement, ConditionId, OperatorRow
    Dim As LongInt LeftId, RightId, LeftSymbol, RightSymbol
    Dim As LongInt IfRow, IfCount, BlockRow, ArmCount, MemberCount, ExitCount
    Dim As LongInt PropertyRow, MemberId
    Dim As String ProcedureText, KeyText, OperatorText, IfText
    Dim As String PropertyKey, Payload
    If UnhandledSelfAssignmentDirectStatements(ProcedureId, Statements(), _
       StatementCount, WorkLeft, FailureText) = 0 Then Return 0
    ProcedureText = LTrim(Str(ProcedureId))
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unhandled self-assignment guard budget exceeded": Return 0
        KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
           Schema27Value(RowIndex, 2) <> ProcedureText OrElse _
           Left(KeyText, Len("if-condition-expression:")) <> _
               "if-condition-expression:" Then GoTo UnhandledSelfAssignmentNextGuard
        ConditionStatement = 0: ConditionId = 0
        If FblintParseSemanticInteger(Mid(KeyText, Len("if-condition-expression:") + 1), _
           ConditionStatement) = 0 OrElse ConditionStatement < 1 OrElse _
           FblintParseSemanticInteger(Schema27Value(RowIndex, 4), ConditionId) = 0 OrElse _
           ConditionId < 1 Then GoTo UnhandledSelfAssignmentNextGuard
        OperatorRow = Schema27Find("EX", LTrim(Str(ConditionId)))
        OperatorText = Schema27Value(OperatorRow, 3)
        If Schema27Value(OperatorRow, 2) <> "binary" OrElse _
           (OperatorText <> "equal" AndAlso OperatorText <> "not-equal") Then _
            GoTo UnhandledSelfAssignmentNextGuard
        LeftId = Schema27Number(OperatorRow, 4)
        RightId = Schema27Number(OperatorRow, 5)
        LeftSymbol = Schema27Number(Schema27Find("K", "expression", _
            LTrim(Str(LeftId)), "bound-value-symbol"), 4)
        RightSymbol = Schema27Number(Schema27Find("K", "expression", _
            LTrim(Str(RightId)), "bound-value-symbol"), 4)
        If TraceEnabled() Then TraceLog "copy guard identities procedure=" + ProcedureText + _
            " receiver=" + LTrim(Str(InstanceId)) + " source=" + LTrim(Str(SourceId)) + _
            " left=" + LTrim(Str(LeftSymbol)) + " right=" + LTrim(Str(RightSymbol))
        If Not ((LeftSymbol = InstanceId AndAlso RightSymbol = SourceId) OrElse _
                (LeftSymbol = SourceId AndAlso RightSymbol = InstanceId)) Then _
            GoTo UnhandledSelfAssignmentNextGuard

        IfRow = 0: IfCount = 0: BlockRow = Schema27First("BLK")
        Do While BlockRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "unhandled self-assignment If budget exceeded": Return 0
            If Schema27Number(BlockRow, 3) = ConditionStatement AndAlso _
               Schema27Number(BlockRow, 4) = ProcedureId AndAlso _
               Schema27Value(BlockRow, 5) = "if" Then IfRow = BlockRow: IfCount += 1
            BlockRow = Schema27Rows(BlockRow).NextTag
        Loop
        If IfCount <> 1 Then GoTo UnhandledSelfAssignmentNextGuard
        IfText = LTrim(Str(Schema27Number(IfRow, 1)))
        ArmCount = 0: MemberCount = 0: ExitCount = 0
        PropertyRow = Schema27First("K")
        Do While PropertyRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "unhandled self-assignment If-arm budget exceeded": Return 0
            If Schema27Value(PropertyRow, 1) = "symbol" AndAlso _
               Schema27Value(PropertyRow, 2) = ProcedureText Then
                PropertyKey = Schema27Value(PropertyRow, 3)
                Payload = UnhandledSelfAssignmentPayload(Schema27Value(PropertyRow, 4))
                If Left(PropertyKey, Len("if-arm:" + IfText + ":")) = _
                   "if-arm:" + IfText + ":" Then
                    ArmCount += 1
                    If FblintTsvField(Payload, 0) <> "then" Then ArmCount += 1000
                ElseIf Left(PropertyKey, Len("if-arm-statement:")) = _
                       "if-arm-statement:" AndAlso FblintTsvField(Payload, 0) = IfText AndAlso _
                       FblintTsvField(Payload, 1) = "1" Then
                    MemberCount += 1
                    MemberId = 0
                    If FblintParseSemanticInteger(Mid(PropertyKey, _
                       Len("if-arm-statement:") + 1), MemberId) Then
                        Dim As LongInt MemberRow = Schema27Find("ST", LTrim(Str(MemberId)))
                        ' SOP rows use sequential keys. The shared exit index
                        ' joins each operation with its exact statement/target.
                        If MemberRow > 0 AndAlso MemberRow <= UBound(ExitInputs) Then
                            If ExitInputs(MemberRow) > 0 Then ExitCount += 1
                        End If
                    End If
                End If
            End If
            PropertyRow = Schema27Rows(PropertyRow).NextTag
        Loop
        If ArmCount <> 1 OrElse MemberCount = 0 Then GoTo UnhandledSelfAssignmentNextGuard
        If TraceEnabled() Then TraceLog "copy guard arms procedure=" + ProcedureText + _
            " statements=" + LTrim(Str(StatementCount)) + " members=" + LTrim(Str(MemberCount)) + _
            " exits=" + LTrim(Str(ExitCount))
        If OperatorText = "not-equal" AndAlso StatementCount = 1 AndAlso _
           Statements(0) = ConditionStatement Then Return -1
        If OperatorText = "equal" AndAlso StatementCount > 0 AndAlso _
           Statements(0) = ConditionStatement AndAlso ExitCount = 1 Then Return -1
UnhandledSelfAssignmentNextGuard:
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Complete copy-first/swap proof
' -------------------------------------------------------------------------

Private Function UnhandledSelfAssignmentSourceUse(ByVal StatementId As LongInt, _
    ByVal SourceId As LongInt, ByVal OwnerId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String ExpressionText = Schema27Value(RowIndex, 1)
        If Schema27Number(Schema27Find("OWN", "expression", ExpressionText), 3) = StatementId AndAlso _
           Schema27Number(Schema27Find("K", "expression", ExpressionText, _
               "bound-value-symbol"), 4) = SourceId AndAlso _
           Schema27Number(RowIndex, 14) = OwnerId Then Return -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Private Function UnhandledSelfAssignmentCopiedLocal(ByVal ProcedureId As LongInt, _
    ByVal OwnerId As LongInt, ByVal SourceId As LongInt, _
    ByRef LocalId As LongInt, ByRef StatementId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt MatchCount, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unhandled self-assignment construction budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(KeyText, Len("construction-observation:")) = _
               "construction-observation:" Then
            Dim As LongInt CandidateId = Schema27Number(RowIndex, 2)
            If CandidateId > 0 AndAlso CandidateId <= UBound(ContractSymbols) Then
                With ContractSymbols(CandidateId)
                    If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
                       .SubTypeId = OwnerId AndAlso .OriginText = "source" AndAlso _
                       .StorageText = "local" Then
                        Dim As String Payload = UnhandledSelfAssignmentPayload(Schema27Value(RowIndex, 4))
                        Dim As LongInt ConstructorId, CandidateStatement
                        If FblintTsvFieldCount(Payload) = 6 AndAlso _
                           FblintParseSemanticInteger(FblintTsvField(Payload, 0), ConstructorId) AndAlso _
                           FblintParseSemanticInteger(FblintTsvField(Payload, 3), CandidateStatement) AndAlso _
                           FblintTsvField(Payload, 1) = LTrim(Str(OwnerId)) AndAlso _
                           FblintTsvField(Payload, 2) = "initializer-constructor" AndAlso _
                           (ConstructorId = ContractSymbols(OwnerId).CopyConstructorId OrElse _
                            ConstructorId = ContractSymbols(OwnerId).ConstCopyConstructorId) AndAlso _
                           UnhandledSelfAssignmentSourceUse(CandidateStatement, SourceId, _
                               OwnerId, WorkLeft) Then
                            LocalId = CandidateId: StatementId = CandidateStatement: MatchCount += 1
                        End If
                    End If
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If MatchCount > 1 Then FailureText = "unhandled self-assignment copy-first local is ambiguous": Return 0
    If TraceEnabled() Then TraceLog "copy-first candidates procedure=" + LTrim(Str(ProcedureId)) + _
        " count=" + LTrim(Str(MatchCount))
    Return (MatchCount = 1)
End Function

Private Function UnhandledSelfAssignmentFieldBase(ByVal NodeId As LongInt, _
    ByVal OwnerId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth >= UNHANDLED_SELF_ASSIGNMENT_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            If .SymbolId > 0 AndAlso .SymbolId <= UBound(ContractSymbols) AndAlso _
               ContractSymbols(.SymbolId).SubTypeId = OwnerId Then Return .SymbolId
            Return 0
        End If
        Dim As LongInt LeftBase = UnhandledSelfAssignmentFieldBase(.LeftId, _
            OwnerId, WorkLeft, Depth + 1)
        Dim As LongInt RightBase = UnhandledSelfAssignmentFieldBase(.RightId, _
            OwnerId, WorkLeft, Depth + 1)
        If LeftBase > 0 AndAlso RightBase > 0 AndAlso LeftBase <> RightBase Then Return 0
        If LeftBase > 0 Then Return LeftBase
        Return RightBase
    End With
End Function

Private Function UnhandledSelfAssignmentReadOperand(ByVal NodeId As LongInt, _
    ByVal OwnerId As LongInt, ByRef Result As UnhandledSelfAssignmentOperand, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Result.Kind = 1: Result.SymbolId = .SymbolId
            Return (.SymbolId > 0 AndAlso .SymbolId <= UBound(ContractSymbols))
        End If
        If .ClassId <> 19 OrElse .SymbolId < 1 OrElse _
           .SymbolId > UBound(ContractSymbols) Then Return 0
        Result.Kind = 2: Result.FieldId = .SymbolId
        With ContractSymbols(Result.FieldId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
               .OwnerId <> OwnerId Then Return 0
        End With
        Result.BaseId = UnhandledSelfAssignmentFieldBase(NodeId, OwnerId, WorkLeft)
        Return (Result.BaseId > 0)
    End With
End Function

Private Function UnhandledSelfAssignmentOperandMatches(ByRef Operand As UnhandledSelfAssignmentOperand, _
    ByVal Kind As Integer, ByVal SymbolId As LongInt, ByVal FieldId As LongInt, _
    ByVal BaseId As LongInt) As Integer
    Return (Operand.Kind = Kind AndAlso Operand.SymbolId = SymbolId AndAlso _
        Operand.FieldId = FieldId AndAlso Operand.BaseId = BaseId)
End Function

Private Function UnhandledSelfAssignmentSwapStatement(ByVal StatementId As LongInt, _
    ByVal OwnerId As LongInt, ByVal InstanceId As LongInt, ByVal LocalId As LongInt, _
    ByRef FieldId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As UnhandledSelfAssignmentOperand LeftOperands(0 To 2), RightOperands(0 To 2)
    Dim As LongInt AssignmentCount
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If Schema27Number(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3) <> StatementId OrElse _
               .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
            If AssignmentCount > 2 OrElse _
               UnhandledSelfAssignmentReadOperand(.LeftId, OwnerId, _
                   LeftOperands(AssignmentCount), WorkLeft) = 0 OrElse _
               UnhandledSelfAssignmentReadOperand(.RightId, OwnerId, _
                   RightOperands(AssignmentCount), WorkLeft) = 0 Then Return 0
            AssignmentCount += 1
        End With
    Next NodeId
    If AssignmentCount <> 3 Then Return 0
    For FirstIndex As Integer = 0 To 2
        If LeftOperands(FirstIndex).Kind <> 1 OrElse _
           RightOperands(FirstIndex).Kind <> 2 OrElse _
           RightOperands(FirstIndex).BaseId <> InstanceId Then Continue For
        Dim As LongInt TemporaryId = LeftOperands(FirstIndex).SymbolId
        Dim As LongInt CandidateField = RightOperands(FirstIndex).FieldId
        If ContractSymbols(TemporaryId).OriginText <> "compiler" Then Continue For
        Dim As Integer MiddleFound, LastFound
        For PairIndex As Integer = 0 To 2
            If UnhandledSelfAssignmentOperandMatches(LeftOperands(PairIndex), _
               2, 0, CandidateField, InstanceId) AndAlso _
               UnhandledSelfAssignmentOperandMatches(RightOperands(PairIndex), _
               2, 0, CandidateField, LocalId) Then MiddleFound = -1
            If UnhandledSelfAssignmentOperandMatches(LeftOperands(PairIndex), _
               2, 0, CandidateField, LocalId) AndAlso _
               UnhandledSelfAssignmentOperandMatches(RightOperands(PairIndex), _
               1, TemporaryId, 0, 0) Then LastFound = -1
        Next PairIndex
        If MiddleFound AndAlso LastFound Then FieldId = CandidateField: Return -1
    Next FirstIndex
    Return 0
End Function

Private Function UnhandledSelfAssignmentCopyAndSwap(ByVal ProcedureId As LongInt, _
    ByVal OwnerId As LongInt, ByVal InstanceId As LongInt, ByVal SourceId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt LocalId, DeclarationStatement
    If UnhandledSelfAssignmentCopiedLocal(ProcedureId, OwnerId, SourceId, _
       LocalId, DeclarationStatement, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt Statements(), StatementCount
    If UnhandledSelfAssignmentDirectStatements(ProcedureId, Statements(), _
       StatementCount, WorkLeft, FailureText) = 0 Then Return 0
    If StatementCount < 2 OrElse Statements(0) <> DeclarationStatement Then Return 0
    Dim As UByte SwappedFields()
    ReDim SwappedFields(0 To UBound(ContractSymbols))
    For StatementIndex As LongInt = 1 To StatementCount - 1
        Dim As LongInt FieldId
        If UnhandledSelfAssignmentSwapStatement(Statements(StatementIndex), _
           OwnerId, InstanceId, LocalId, FieldId, WorkLeft) = 0 Then Return 0
        If FieldId < 1 OrElse FieldId > UBound(SwappedFields) OrElse _
           SwappedFields(FieldId) Then Return 0
        SwappedFields(FieldId) = 1
    Next StatementIndex
    For Ordinal As LongInt = 1 To ContractSymbols(OwnerId).DeclaredFieldCount
        WorkLeft -= 1
        Dim As LongInt FieldId = AggregateDeclaredFieldId(OwnerId, Ordinal)
        If WorkLeft < 0 OrElse FieldId < 1 OrElse FieldId > UBound(SwappedFields) Then
            FailureText = "unhandled self-assignment swap field list is invalid": Return 0
        End If
        If SwappedFields(FieldId) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Rule entry point and atomic publication
' -------------------------------------------------------------------------

Sub RunUnhandledSelfAssignmentChecks(ByRef RootPath As String)
    Dim As Integer AllFields = (Options.UnhandledSelfAssignmentSuspiciousOnly = 0)
    Dim As String RuleId = UNHANDLED_SELF_ASSIGNMENT_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "assign") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "aggregate-field-order"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "if-condition-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "procedure-exit-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "procedure-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: unhandled self-assignment inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27ValidateAggregateFields() = 0 Then
        RecordAnalysisFailure "fb-linter: unhandled self-assignment field contract is invalid for " + RootPath
        Exit Sub
    End If

    Dim As LongInt WorkLeft = UNHANDLED_SELF_ASSIGNMENT_WORK_LIMIT
    Dim As UnhandledSelfAssignmentFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount
    Dim As String FailureText
    If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As Long ExitInputs()
    If IndexExplicitProcedureExits(ExitInputs()) = 0 Then
        RecordAnalysisFailure "fb-linter: copy assignment exit inputs are invalid for " + RootPath
        Exit Sub
    End If
    For OwnerId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unhandled self-assignment work budget exceeded": Exit For
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           ContractSymbols(OwnerId).OriginText <> "source" Then Continue For
        For Variant As Integer = 0 To 1
            Dim As LongInt ProcedureId = ContractSymbols(OwnerId).CopyAssignmentId
            If Variant Then ProcedureId = ContractSymbols(OwnerId).ConstCopyAssignmentId
            If ProcedureId = 0 OrElse _
               (Variant AndAlso ProcedureId = ContractSymbols(OwnerId).CopyAssignmentId) Then Continue For
            Dim As LongInt InstanceId, SourceId, FieldCount, SuspiciousCount
            If UnhandledSelfAssignmentProcedure(OwnerId, ProcedureId, InstanceId, SourceId) = 0 Then Continue For
            If UnhandledSelfAssignmentFields(OwnerId, FieldCount, SuspiciousCount, _
               WorkLeft, FailureText) = 0 Then Exit For
            If AllFields = 0 AndAlso SuspiciousCount = 0 Then Continue For
            If UnhandledSelfAssignmentIdentityGuard(ProcedureId, InstanceId, SourceId, ExitInputs(), _
               WorkLeft, FailureText) Then Continue For
            If Len(FailureText) Then Exit For
            If UnhandledSelfAssignmentCopyAndSwap(ProcedureId, OwnerId, InstanceId, SourceId, _
               WorkLeft, FailureText) Then Continue For
            If Len(FailureText) Then Exit For
            If PendingCount > UBound(Pending) Then _
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount).Path = ContractSymbols(ProcedureId).BodySourcePath
            Pending(PendingCount).LineNumber = ContractSymbols(ProcedureId).BodyStartLine
            Pending(PendingCount).ColumnNumber = 0
            PendingCount += 1
        Next Variant
        If Len(FailureText) Then Exit For
    Next OwnerId
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As String MessageText = "user-defined copy assignment has no proved self-assignment guard or complete copy-first/swap implementation."
    BeginFindingPublicationPlan WorkLeft
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, MessageText) = 0 Then Exit For
        End With
    Next FindingIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: unhandled self-assignment publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                MessageText, "assign", SEVERITY_WARNING
        End With
    Next FindingIndex
End Sub

#EndIf
' end of fb_linter_unhandled_self_assignment.bi
