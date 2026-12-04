' Project: fb-linter
' File: fb_linter_contract_paths.bi
' Purpose: Follow compiler-owned storage and selected member-call arguments.
' Responsibilities: Bounded alias paths, receiver slots and body-header reporting.
' This file intentionally does NOT infer copy roles, resolve overloads or prove
' writes from a non-Const interface. All traversal state belongs to one root.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CONTRACT_PATHS_BI
#Define FB_LINTER_CONTRACT_PATHS_BI

' FBC symb.bi: a local ByRef variable is a permanent storage alias.
Const CONTRACT_SYMBOL_ATTRIB_REF As LongInt = &H00040000
Const CONTRACT_MAX_PATH_DEPTH As Integer = 64

Type ContractStoragePath
    VariableId As LongInt
    BaseFieldId As LongInt
    State As Integer
    FieldCount As LongInt
    NonBaseFieldCount As LongInt
End Type

' -------------------------------------------------------------------------
' Typed storage, canonical call slots and honest body locations
' -------------------------------------------------------------------------

Function ContractResolveSymbol(ByVal SymbolId As LongInt, AliasLinks() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While SymbolId > 0 AndAlso SymbolId <= UBound(AliasLinks)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > CONTRACT_MAX_PATH_DEPTH Then WorkLeft = -1: Return 0
        If AliasLinks(SymbolId) = 0 Then Return SymbolId
        SymbolId = AliasLinks(SymbolId)
    Loop
    Return 0
End Function

Function ContractStorageRoot(ByVal NodeId As LongInt, Paths() As ContractStoragePath, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As LongInt

    Dim As LongInt ChildId, SymbolId, InitializerId, RootId
    Dim As LongInt FieldId
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > CONTRACT_MAX_PATH_DEPTH Then
        WorkLeft = -1
        Return 0
    End If
    If Paths(NodeId).State = 2 Then Return Paths(NodeId).VariableId
    If Paths(NodeId).State = 1 Then
        WorkLeft = -1
        Return 0
    End If
    Paths(NodeId).State = 1
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            SymbolId = .SymbolId
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                RootId = SymbolId
                If (ContractSymbols(SymbolId).Attributes And CONTRACT_SYMBOL_ATTRIB_REF) <> 0 Then
                    InitializerId = ContractSymbols(SymbolId).InitializerAssignmentId
                    If InitializerId > 0 AndAlso InitializerId <= UBound(ContractNodes) Then
                        ChildId = ContractNodes(InitializerId).RightId
                    Else
                        RootId = 0
                    End If
                End If
            End If
        Case 5, 6, 19, 20
            ' CONV, ADDROF, FIELD and DEREF preserve a storage owner.
            ChildId = .LeftId
            If .ClassId = 19 Then FieldId = .SymbolId
        Case 18
            ' FBC's IDX stores the index on the left and the array variable
            ' on the right. The index value never owns the array storage.
            ChildId = .RightId
        Case 3
            ' FBC lowers field offsets and pointer indexing to pointer +/-
            ' integer arithmetic. The offset is not the storage owner.
            If (.DataTypeId And &H1E0) <> 0 AndAlso _
               (.OperatorText = "add" OrElse .OperatorText = "subtract") AndAlso _
               .RightId > 0 AndAlso .RightId <= UBound(ContractNodes) Then
                Select Case (ContractNodes(.RightId).DataTypeId And &H1FF)
                Case 2, 3, 5, 6, 8 To 14
                    ChildId = .LeftId
                End Select
            End If
        Case 15
            If .ResultEdge = "left" Then ChildId = .LeftId
            If .ResultEdge = "right" Then ChildId = .RightId
        End Select
    End With
    If ChildId > 0 Then
        RootId = ContractStorageRoot(ChildId, Paths(), WorkLeft, Depth + 1)
        Paths(NodeId).BaseFieldId = Paths(ChildId).BaseFieldId
        Paths(NodeId).FieldCount = Paths(ChildId).FieldCount
        Paths(NodeId).NonBaseFieldCount = Paths(ChildId).NonBaseFieldCount
    End If
    If FieldId > 0 AndAlso FieldId <= UBound(ContractSymbols) Then
        Paths(NodeId).FieldCount += 1
        With ContractSymbols(FieldId)
            ' BASE$ is compiler-owned storage, not a user identifier guess.
            If .OriginText = "compiler" AndAlso .NameText = "BASE$" AndAlso _
               .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                Paths(NodeId).BaseFieldId = FieldId
            Else
                Paths(NodeId).NonBaseFieldCount += 1
            End If
        End With
    End If
    Paths(NodeId).VariableId = RootId
    Paths(NodeId).State = 2
    Return RootId
End Function

Function ContractCallArgument(ByVal CallId As LongInt, ByVal ParameterId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
    Dim As LongInt VisitedCount
    ' The exported ARG chain is reversed. Identify a slot by its canonical
    ' formal symbol, not by its physical position in the chain.
    Do While ArgumentId > 0
        WorkLeft -= 1
        VisitedCount += 1
        If WorkLeft < 0 OrElse VisitedCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
           ArgumentId > UBound(ContractNodes) Then
            WorkLeft = -1
            Return 0
        End If
        With ContractNodes(ArgumentId)
            If .ClassId <> 22 Then Return 0
            If .SymbolId = ParameterId Then Return .LeftId
            ArgumentId = .RightId
        End With
    Loop
    Return 0
End Function

Function ContractMethodReceiver(ByVal NodeId As LongInt, ByRef CalleeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt ReceiverId, SlotIndex, CallTypeId
    With ContractNodes(NodeId)
        If .CallKind <> "direct" AndAlso .CallKind <> "virtual" Then Return 0
        CalleeId = .SymbolId
        If .CallKind = "virtual" Then CalleeId = .StaticTargetId
        If CalleeId < 1 OrElse CalleeId > UBound(ContractSymbols) Then Return 0
        ReceiverId = ContractSymbols(CalleeId).ReceiverParameterId
        If ReceiverId < 1 Then Return 0
        If .CallKind = "virtual" Then
            ' The static target owns the method body, but the ARG symbols
            ' belong to the lowered procedure-pointer prototype. Its first
            ' explicit formal is the receiver, not the target's hidden THIS.
            CallTypeId = .SymbolId
            SlotIndex = ContractParameterAt(CallTypeId, 0)
            If SlotIndex < 0 Then Return 0
            ReceiverId = ContractParameters(SlotIndex).SymbolId
        End If
    End With
    Return ContractCallArgument(NodeId, ReceiverId, WorkLeft)
End Function

Sub ContractReportBody(ByRef FilePath As String, ByVal ProcedureId As LongInt, _
    ByRef RuleId As String, ByRef FamilyText As String, ByRef MessageText As String)

    Dim As String SourcePath = ContractSymbols(ProcedureId).BodySourcePath
    Dim As LongInt LineNumber = ContractSymbols(ProcedureId).BodyStartLine
    Dim As LongInt CacheIndex, LineCount
    Dim As String PreviousLine
    If Len(SourcePath) > 0 AndAlso LineNumber > 0 Then
        CacheIndex = SourceCacheLoad(SourcePath) - 1
        If CacheIndex >= 0 Then
            LineCount = SourceCacheFiles(CacheIndex).LineCount
            If SourceCacheFiles(CacheIndex).HasWideEncoding Then _
                LineCount = SourceCacheFiles(CacheIndex).UnicodeLineCount
            If LineNumber > LineCount Then
                LineNumber = 0
            Else
                ' P starts at the end of a continued header. Move only over
                ' physical continuation lines, retaining macro invocation sites.
                For HeaderLine As Integer = 1 To FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES - 1
                    If LineNumber <= 1 Then Exit For
                    If SourceCacheFiles(CacheIndex).HasWideEncoding Then
                        PreviousLine = SourceCacheUnicodeLines(SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex + LineNumber - 2)
                    Else
                        PreviousLine = SourceCacheLines(SourceCacheFiles(CacheIndex).FirstLineIndex + LineNumber - 2)
                    End If
                    PreviousLine = StripStringsAndComments(PreviousLine)
                    If CodeLineEndsWithContinuation(PreviousLine) = 0 Then Exit For
                    LineNumber -= 1
                Next HeaderLine
            End If
        Else
            LineNumber = 0
        End If
    End If
    If Len(SourcePath) = 0 OrElse LineNumber < 1 Then
        SourcePath = FilePath
        LineNumber = 0
    End If
    ContractReportAt FilePath, SourcePath, LineNumber, 0, RuleId, FamilyText, MessageText
End Sub

#EndIf
' end of fb_linter_contract_paths.bi
