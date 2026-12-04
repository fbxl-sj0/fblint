' Project: fb-linter SELECT body comparison
' File: fb_linter_same_case_inputs.bi
' Purpose: Normalize executed arm scopes without losing storage identities.
' Responsibilities: Native phase order, scope closure, selected payloads and labels.
' This file intentionally does NOT parse source text or infer unknown effects.
#Ifndef FB_LINTER_SAME_CASE_INPUTS_BI
#Define FB_LINTER_SAME_CASE_INPUTS_BI

Const SAME_CASE_WORK_LIMIT As LongInt = 64000000
Const SAME_CASE_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const SAME_CASE_KEY_LIMIT As LongInt = 512 * 1024
Const SAME_CASE_BOUND_LIMIT As LongInt = 100000
Const SAME_CASE_SITE_LIMIT As LongInt = 100000

Type SameCaseNativeIndex
    Roots(Any) As Long
    RootCount As Long
    Position(Any) As Long
    ScopeBegin(Any) As Long
    ScopeEnd(Any) As Long
    LabelDefinition(Any) As Long
    DeclarationRoot(Any) As Long
    DeclarationSlot(Any) As Long
    FirstUse(Any) As Long
    FirstUseSlot(Any) As Long
    LastUse(Any) As Long
    Properties(Any) As Long
    Relations(Any) As Long
    Jumps(Any) As Long
    NextRow(Any) As Long
    StatementRoots(Any) As Long
    StatementScope(Any) As Long
    DiagnosticInput(Any) As UByte
End Type

#Include Once "fb_linter_same_case_check_inputs.bi"

Private Function SameCasePart(ByVal ValueText As String) As String
    Return LTrim(Str(Len(ValueText))) + ":" + ValueText
End Function

Private Function SameCaseAppend(ByRef KeyText As String, ByVal PartText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= Len(PartText) + 32
    If WorkLeft < 0 OrElse Len(KeyText) + Len(PartText) + 32 > SAME_CASE_KEY_LIMIT Then
        FailureText = "SELECT body comparison key budget exceeded": Return 0
    End If
    KeyText += SameCasePart(PartText)
    Return -1
End Function

Private Sub SameCaseUse(ByRef Graph As SameCaseNativeIndex, ByVal RawSymbol As LongInt, ByVal Position As LongInt, ByVal NodeSlot As LongInt = 0)
    Dim As LongInt SymbolId = EnumCanonicalSymbolId(RawSymbol)
    If SymbolId < 1 Then Exit Sub
    If Graph.FirstUse(SymbolId) = 0 OrElse Graph.FirstUse(SymbolId) > Position Then
        Graph.FirstUse(SymbolId) = CLng(Position): Graph.FirstUseSlot(SymbolId) = CLng(NodeSlot)
    ElseIf Graph.FirstUse(SymbolId) = Position AndAlso Graph.FirstUseSlot(SymbolId) > NodeSlot Then
        Graph.FirstUseSlot(SymbolId) = CLng(NodeSlot)
    End If
    If Graph.LastUse(SymbolId) < Position Then Graph.LastUse(SymbolId) = CLng(Position)
End Sub

' The CASE header owns its comparisons and the following SCOPEBEGIN. The next
' CASE header owns the preceding SCOPEEND and its cleanup. Source line ranges
' therefore cannot identify the executed body. Exact native scope identities
' retain both endpoints and all cleanup between them.
Private Function SameCaseIndexBuild(ByRef Graph As SameCaseNativeIndex, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt Nodes = UBound(ContractNodes), Symbols = UBound(ContractSymbols)
    ReDim Graph.Roots(0 To Nodes): ReDim Graph.Position(0 To Nodes)
    ReDim Graph.ScopeBegin(0 To Symbols): ReDim Graph.ScopeEnd(0 To Symbols)
    ReDim Graph.LabelDefinition(0 To Symbols): ReDim Graph.FirstUse(0 To Symbols): ReDim Graph.LastUse(0 To Symbols)
    ReDim Graph.FirstUseSlot(0 To Symbols)
    ReDim Graph.DeclarationRoot(0 To Symbols): ReDim Graph.DeclarationSlot(0 To Symbols)
    ReDim Graph.Properties(0 To Nodes): ReDim Graph.Relations(0 To Nodes): ReDim Graph.Jumps(0 To Nodes)
    ReDim Graph.NextRow(0 To Schema27RowCount): ReDim Graph.StatementRoots(0 To Schema27RowCount)
    ReDim Graph.StatementScope(0 To Schema27RowCount)
    ReDim Graph.DiagnosticInput(0 To Nodes)
    Dim As UByte ActiveNodes()
    ReDim ActiveNodes(0 To Nodes)
    Dim As LongInt RowIndex = Schema27First("NP")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1), PhaseRow = Schema27Find("PH", Schema27Value(RowIndex, 2))
        If Schema27Value(PhaseRow, 3) = "pre-load" Then
            If ContractNodes(NodeId).OwnerId <> EnumCanonicalSymbolId(Schema27Number(PhaseRow, 2)) Then
                FailureText = "SELECT body native phase ownership disagrees": Return 0
            End If
            ActiveNodes(NodeId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Long Stack(), StackCount, CurrentOwner
    ReDim Stack(0 To MEMORY_SEMANTIC_DEPTH_LIMIT)
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If ActiveNodes(NodeId) AndAlso Schema27Value(RowIndex, 3) = "root" Then
            With ContractNodes(NodeId)
                If CurrentOwner <> .OwnerId Then
                    If StackCount <> 0 Then FailureText = "SELECT body scope crosses native procedures": Return 0
                    CurrentOwner = CLng(.OwnerId)
                End If
                Graph.RootCount += 1: Graph.Roots(Graph.RootCount) = CLng(NodeId)
                Graph.Position(NodeId) = Graph.RootCount
                Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
                If .ClassId = 33 Then ' FBC SCOPEBEGIN.
                    If SymbolId < 1 OrElse ContractSymbols(SymbolId).ClassId <> 15 OrElse Graph.ScopeBegin(SymbolId) Then
                        FailureText = "SELECT body scope opening is inconsistent": Return 0
                    End If
                    If StackCount >= UBound(Stack) Then FailureText = "SELECT body scope nesting limit exceeded": Return 0
                    StackCount += 1: Stack(StackCount) = CLng(SymbolId)
                    Graph.ScopeBegin(SymbolId) = Graph.RootCount
                ElseIf .ClassId = 34 Then ' FBC SCOPEEND.
                    If StackCount < 1 OrElse SymbolId <> Stack(StackCount) OrElse Graph.ScopeEnd(SymbolId) Then
                        FailureText = "SELECT body scope closing is inconsistent": Return 0
                    End If
                    Graph.ScopeEnd(SymbolId) = Graph.RootCount: StackCount -= 1
                ElseIf .ClassId = 21 Then ' FBC LABEL.
                    If SymbolId < 1 OrElse Graph.LabelDefinition(SymbolId) Then
                        FailureText = "SELECT body label definition is inconsistent": Return 0
                    End If
                    Graph.LabelDefinition(SymbolId) = Graph.RootCount
                End If
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
                If StatementRow > 0 Then Graph.StatementRoots(StatementRow) += 1
                If .ClassId = 33 AndAlso StatementRow > 0 AndAlso Schema27Number(StatementRow, 9) = SELECT_INPUT_CASE_TOKEN Then
                    If Graph.StatementScope(StatementRow) Then
                        Graph.StatementScope(StatementRow) = -1
                    Else
                        Graph.StatementScope(StatementRow) = CLng(SymbolId)
                    End If
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If StackCount <> 0 Then FailureText = "SELECT body native scopes are incomplete": Return 0
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If ActiveNodes(NodeId) Then
            Dim As LongInt Position = Graph.Position(ContractNodes(NodeId).RootId)
            If Position < 1 Then FailureText = "SELECT body native root membership is missing": Return 0
            SameCaseUse Graph, ContractNodes(NodeId).SymbolId, Position, NodeId - ContractNodes(NodeId).RootId
            SameCaseUse Graph, ContractNodes(NodeId).BranchTargetId, Position
            SameCaseUse Graph, ContractNodes(NodeId).ConditionalFalseTargetId, Position
            If ContractNodes(NodeId).ClassId = 24 Then
                Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
                If SymbolId > 0 Then
                    If Graph.DeclarationRoot(SymbolId) Then FailureText = "SELECT body variable has repeated native declarations": Return 0
                    Graph.DeclarationRoot(SymbolId) = CLng(Position)
                    Graph.DeclarationSlot(SymbolId) = CLng(NodeId - ContractNodes(NodeId).RootId)
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Prepending gives each payload list a deterministic reverse producer
    ' order. No source occurrence identity participates in that ordering.
    For TagOrdinal As Integer = 0 To 2
        Dim As String TagText = IIf(TagOrdinal = 0, "K", IIf(TagOrdinal = 1, "H", "J"))
        RowIndex = Schema27First(TagText)
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            Dim As LongInt NodeId
            If TagOrdinal = 2 Then
                NodeId = Schema27Number(RowIndex, 1)
            ElseIf Schema27Value(RowIndex, 1) = "node" Then
                NodeId = Schema27Number(RowIndex, 2)
            End If
            If NodeId > 0 AndAlso NodeId <= Nodes Then
                Select Case TagOrdinal
                Case 0
                    Graph.NextRow(RowIndex) = Graph.Properties(NodeId): Graph.Properties(NodeId) = CLng(RowIndex)
                Case 1
                    Graph.NextRow(RowIndex) = Graph.Relations(NodeId): Graph.Relations(NodeId) = CLng(RowIndex)
                    If ActiveNodes(NodeId) AndAlso Schema27Value(RowIndex, 3) = "symbol" Then
                        SameCaseUse Graph, Schema27Number(RowIndex, 4), Graph.Position(ContractNodes(NodeId).RootId), NodeId - ContractNodes(NodeId).RootId
                    End If
                Case 2
                    Graph.NextRow(RowIndex) = Graph.Jumps(NodeId): Graph.Jumps(NodeId) = CLng(RowIndex)
                    If ActiveNodes(NodeId) Then SameCaseUse Graph, Schema27Number(RowIndex, 4), Graph.Position(ContractNodes(NodeId).RootId)
                End Select
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next TagOrdinal
    ' ASM tokens distinguish compiler-bound BASIC symbols from assembler text.
    ' A label referenced outside its arm must retain its external entry identity,
    ' even when that reference appears in an otherwise opaque ASM statement.
    RowIndex = Schema27First("ASM")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If ActiveNodes(NodeId) AndAlso Schema27Value(RowIndex, 3) = "symbol" Then
            SameCaseUse Graph, Schema27Number(RowIndex, 4), Graph.Position(ContractNodes(NodeId).RootId), NodeId - ContractNodes(NodeId).RootId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "SELECT body index budget exceeded": Return 0
    If SameCaseIndexCheckInputs(Graph, WorkLeft, FailureText) = 0 Then Return 0
    Return -1
End Function

Private Function SameCaseSymbolKey(ByVal RawSymbol As LongInt, ByVal FirstRoot As LongInt, ByVal LastRoot As LongInt, _
    ByRef Graph As SameCaseNativeIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then FailureText = "SELECT body symbol budget exceeded": Return ""
    If RawSymbol = 0 Then Return "zero"
    Dim As LongInt SymbolId = EnumCanonicalSymbolId(RawSymbol)
    If SymbolId < 1 Then FailureText = "SELECT body canonical symbol is missing": Return ""
    With ContractSymbols(SymbolId)
        If Len(.ConstantKey) Then Return "constant:" + LTrim(Str(.DataTypeId)) + ":" + LTrim(Str(.SubTypeId)) + ":" + SameCasePart(.ConstantKey)
        If .ClassId = 15 AndAlso Graph.ScopeBegin(SymbolId) >= FirstRoot AndAlso Graph.ScopeEnd(SymbolId) <= LastRoot AndAlso _
           Graph.ScopeEnd(SymbolId) > 0 Then Return "scope:" + LTrim(Str(Graph.ScopeBegin(SymbolId) - FirstRoot))
        If .ClassId = 7 AndAlso Graph.LabelDefinition(SymbolId) >= FirstRoot AndAlso Graph.LabelDefinition(SymbolId) <= LastRoot Then
            ' A written label can have incoming edges outside the arm. Such a
            ' label cannot be alpha-renamed when comparing candidate bodies.
            If Graph.FirstUse(SymbolId) < FirstRoot OrElse Graph.LastUse(SymbolId) > LastRoot Then Return ""
            Return "label:" + LTrim(Str(Graph.LabelDefinition(SymbolId) - FirstRoot))
        End If
        If .ClassId = 1 AndAlso (.Attributes And &H80) AndAlso (.Attributes And &H2) = 0 AndAlso .OwnerId > 0 Then
            Dim As LongInt OwnerId = EnumCanonicalSymbolId(.OwnerId)
            If OwnerId > 0 AndAlso Graph.ScopeBegin(OwnerId) >= FirstRoot AndAlso Graph.ScopeEnd(OwnerId) <= LastRoot AndAlso _
               Graph.ScopeEnd(OwnerId) > 0 Then
                Dim As String OwnerKey = SameCaseSymbolKey(OwnerId, FirstRoot, LastRoot, Graph, WorkLeft, FailureText, Depth + 1)
                If Len(OwnerKey) = 0 Then Return ""
                Dim As LongInt Declaration = Graph.DeclarationRoot(SymbolId), NativeSlot = Graph.DeclarationSlot(SymbolId)
                Dim As String NameKey = .NameText
                If .OriginText = "compiler" Then
                    ' Compiler-created SELECT caches and check temporaries can
                    ' have unstable generated names and no DECL node. Their
                    ' first native occurrence retains a unique template slot.
                    NameKey = ""
                    If Declaration = 0 Then Declaration = Graph.FirstUse(SymbolId): NativeSlot = Graph.FirstUseSlot(SymbolId)
                End If
                If Declaration < FirstRoot OrElse Declaration > LastRoot Then Return ""
                Return "local:" + SameCasePart(OwnerKey) + SameCasePart(NameKey) + ":" + _
                    LTrim(Str(Declaration - FirstRoot)) + ":" + LTrim(Str(NativeSlot)) + ":" + LTrim(Str(.DataTypeId)) + ":" + _
                    LTrim(Str(.SubTypeId)) + ":" + LTrim(Str(.Attributes)) + ":" + LTrim(Str(.ElementBytes)) + ":" + _
                    LTrim(Str(.ArrayRank)) + ":" + LTrim(Str(.ArrayIsRuntime))
            End If
        End If
    End With
    Return "symbol:" + LTrim(Str(SymbolId))
End Function

Private Function SameCaseMacroKey(ByVal MacroRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String KeyText
    Dim As LongInt ExpansionId = Schema27Number(MacroRow, 3)
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "SELECT body macro ancestry budget exceeded": Return ""
        If ExpansionId = 0 Then Return KeyText
        Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(ExpansionId)))
        If InvocationRow = 0 Then FailureText = "SELECT body macro ancestry is incomplete": Return ""
        KeyText += ":" + Schema27Value(InvocationRow, 3)
        ExpansionId = Schema27Number(InvocationRow, 2)
    Next Depth
    FailureText = "SELECT body macro ancestry depth exceeded": Return ""
End Function

' All class-specific K payloads participate. Source occurrence identities are
' provenance, not operands. H symbol edges and jump-table labels keep their
' semantic identity after arm-local scopes and internal labels are normalized.
Private Function SameCaseNodeKey(ByVal NodeId As LongInt, ByVal FirstRoot As LongInt, ByVal LastRoot As LongInt, _
    ByRef Graph As SameCaseNativeIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then FailureText = "SELECT body node budget exceeded": Return ""
    If NodeId = 0 Then Return "zero"
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then FailureText = "SELECT body native node is missing": Return ""
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case 1 To 12, 15 To 27, 31 To 34, 36 To 42, 44, 45
        Case Else: Return ""
        End Select
        Dim As String SymbolKey = SameCaseSymbolKey(.SymbolId, FirstRoot, LastRoot, Graph, WorkLeft, FailureText)
        If Len(SymbolKey) = 0 Then Return ""
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
        Dim As String KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.DataTypeId)) + ":" + _
            LTrim(Str(.SubTypeId)) + ":" + SameCasePart(SymbolKey) + ":" + Schema27Value(NodeRow, 5) + ":" + _
            SameCasePart(.OperatorText) + ":" + Schema27Value(NodeRow, 7)
        If .ClassId = 16 Then
            If Len(.ConstantKey) = 0 Then FailureText = "SELECT body constant observation is missing": Return ""
            If SameCaseAppend(KeyText, .ConstantKey, WorkLeft, FailureText) = 0 Then Return ""
        End If
        Dim As LongInt RowIndex = Graph.Properties(NodeId)
        Do While RowIndex > 0
            Dim As String PropertyText = Schema27Value(RowIndex, 3)
            If PropertyText <> "call-argument-expression" Then
                If SameCaseAppend(KeyText, PropertyText + ":" + Schema27Value(RowIndex, 4), WorkLeft, FailureText) = 0 Then Return ""
            End If
            RowIndex = Graph.NextRow(RowIndex)
        Loop
        RowIndex = Graph.Relations(NodeId)
        Do While RowIndex > 0
            Dim As String RelationKind = Schema27Value(RowIndex, 3)
            If RelationKind = "symbol" Then
                SymbolKey = SameCaseSymbolKey(Schema27Number(RowIndex, 4), FirstRoot, LastRoot, Graph, WorkLeft, FailureText)
                If Len(SymbolKey) = 0 Then Return ""
                If SameCaseAppend(KeyText, Schema27Value(RowIndex, 5) + ":" + SymbolKey, WorkLeft, FailureText) = 0 Then Return ""
            ElseIf RelationKind = "expression" OrElse RelationKind = "binding" Then
                ' Distinct macro definitions can intentionally expand to the
                ' same native code. Preserve their semantic origin boundary,
                ' including generated operands of an otherwise physical call.
                Dim As String Roles(0 To 2) = {"start", "operator", "end"}
                For RoleOrdinal As Integer = 0 To UBound(Roles)
                    Dim As LongInt MacroRow = Schema27Find("MR", RelationKind, Schema27Value(RowIndex, 4), Roles(RoleOrdinal))
                    If MacroRow > 0 Then
                        Dim As String MacroKey = SameCaseMacroKey(MacroRow, WorkLeft, FailureText)
                        If Len(MacroKey) = 0 OrElse SameCaseAppend(KeyText, "macro:" + Roles(RoleOrdinal) + MacroKey, WorkLeft, FailureText) = 0 Then Return ""
                    End If
                Next RoleOrdinal
            Else
                Return ""
            End If
            RowIndex = Graph.NextRow(RowIndex)
        Loop
        RowIndex = Graph.Jumps(NodeId)
        Do While RowIndex > 0
            SymbolKey = SameCaseSymbolKey(Schema27Number(RowIndex, 4), FirstRoot, LastRoot, Graph, WorkLeft, FailureText)
            If Len(SymbolKey) = 0 Then Return ""
            If SameCaseAppend(KeyText, Schema27Value(RowIndex, 2) + ":" + Schema27Value(RowIndex, 3) + ":" + SymbolKey, WorkLeft, FailureText) = 0 Then Return ""
            RowIndex = Graph.NextRow(RowIndex)
        Loop
        Dim As String ChildKey
        If Graph.DiagnosticInput(NodeId) Then
            ChildKey = "compiler-diagnostic-location"
        Else
            ChildKey = SameCaseNodeKey(.LeftId, FirstRoot, LastRoot, Graph, WorkLeft, FailureText, Depth + 1)
        End If
        If Len(ChildKey) = 0 OrElse SameCaseAppend(KeyText, ChildKey, WorkLeft, FailureText) = 0 Then Return ""
        ChildKey = SameCaseNodeKey(.RightId, FirstRoot, LastRoot, Graph, WorkLeft, FailureText, Depth + 1)
        If Len(ChildKey) = 0 OrElse SameCaseAppend(KeyText, ChildKey, WorkLeft, FailureText) = 0 Then Return ""
        Return KeyText
    End With
End Function

Private Function SameCaseBodyKey(ByRef Clause As SelectInputClause, ByVal EndStatementRow As LongInt, _
    ByRef Graph As SameCaseNativeIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As LongInt ScopeId = Graph.StatementScope(Clause.StatementRow)
    If ScopeId < 1 Then FailureText = "SELECT clause lacks a unique native body scope": Return ""
    Dim As LongInt FirstRoot = Graph.ScopeBegin(ScopeId), LastRoot = Graph.ScopeEnd(ScopeId)
    If LastRoot <= FirstRoot Then FailureText = "SELECT clause native scope has no completed body": Return ""
    Dim As String KeyText
    Dim As LongInt StatementRow = Schema27Rows(Clause.StatementRow).NextTag
    Do While StatementRow > 0 AndAlso StatementRow <> EndStatementRow
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "SELECT body statement budget exceeded": Return ""
        Dim As LongInt EndRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
        If Schema27Value(EndRow, 3) <> "parsed" Then Return ""
        ' Missing operation ownership cannot silently turn a statement into an
        ' empty body. Declarations without executable roots remain unknown.
        If Graph.StatementRoots(StatementRow) = 0 Then Return ""
        Dim As String StatementKey = Schema27Value(StatementRow, 9) + ":" + Schema27Value(EndRow, 2)
        Dim As LongInt MacroRow = Schema27Find("MR", "statement", Schema27Value(StatementRow, 1), "start")
        If MacroRow > 0 Then
            Dim As String MacroKey = SameCaseMacroKey(MacroRow, WorkLeft, FailureText)
            If Len(MacroKey) = 0 Then Return ""
            StatementKey += ":macro:" + MacroKey
        End If
        If SameCaseAppend(KeyText, StatementKey, WorkLeft, FailureText) = 0 Then Return ""
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    If StatementRow <> EndStatementRow Then FailureText = "SELECT body statement boundary is missing": Return ""
    For Position As LongInt = FirstRoot To LastRoot
        Dim As String NodeKey = SameCaseNodeKey(Graph.Roots(Position), FirstRoot, LastRoot, Graph, WorkLeft, FailureText)
        If Len(NodeKey) = 0 OrElse SameCaseAppend(KeyText, NodeKey, WorkLeft, FailureText) = 0 Then Return ""
    Next Position
    Return KeyText
End Function

#EndIf
' end of fb_linter_same_case_inputs.bi
