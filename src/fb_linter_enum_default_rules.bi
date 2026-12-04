' Project: fb-linter
' File: fb_linter_enum_default_rules.bi
' Purpose: Review compiler-defined zero initialization of enum storage.
' Responsibilities: Original initializer choices, native storage and atomic advice.
' This file intentionally does NOT parse declarations or infer constructor effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ENUM_DEFAULT_RULES_BI
#Define FB_LINTER_ENUM_DEFAULT_RULES_BI

' FBC 1.20.4 dtype 20 is inline UDT storage. FIELD and LOOP are native AST
' classes 19 and 28. The producer gate below protects these compiler codes.
Const ENUM_DEFAULT_STRUCT_TYPE As LongInt = 20
Const ENUM_DEFAULT_FIELD_NODE As LongInt = 19
Const ENUM_DEFAULT_LOOP_NODE As LongInt = 28

' -------------------------------------------------------------------------
' Exact declaration choices and physical declaration bindings
' -------------------------------------------------------------------------

Private Function EnumDefaultDeclarations(Kinds() As UByte, Bindings() As Long, Locations() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    ReDim Kinds(0 To UBound(ContractSymbols)): ReDim Bindings(0 To UBound(ContractSymbols))
    ReDim Locations(0 To UBound(ContractSymbols))
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        FailureText = "enum storage declaration choices are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum storage declaration lookup exceeds work budget": Return 0
        With Inputs(Slot)
            ' EXTERN introduces a contract, rather than allocating storage.
            ' VAR's mandatory initializer is outside these DIM/STATIC groups;
            ' an absent group never becomes proof of no initializer.
            If Schema20Choice(Groups(.GroupSlot).KindText, "|dim|static|common|") = 0 Then Continue For
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(.SymbolRow, 1))
            If SymbolId = 0 Then FailureText = "enum storage declaration identity is unavailable": Return 0
            Dim As UByte KindValue = CUByte(.InitializerKind + 1)
            If Kinds(SymbolId) <> 0 AndAlso Kinds(SymbolId) <> KindValue Then
                FailureText = "enum storage declaration choices disagree": Return 0
            End If
            Kinds(SymbolId) = KindValue
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(.SourceId)), Schema27Value(.PropertyRow, 3))
            If LocationRow = 0 Then
                ' Generated identifiers have an MR receipt and no physical LOC.
                ' Remapped statement openers are likewise nonphysical. Missing
                ' coordinates for an ordinary declaration reject the batch.
                Dim As LongInt OriginRow = Schema27Find("MR", "symbol", Schema27Value(.PropertyRow, 2), Schema27Value(.PropertyRow, 3))
                If OriginRow = 0 AndAlso Schema27Number(Groups(.GroupSlot).StatementRow, 11) = 1 Then
                    FailureText = "enum storage declaration range is unavailable": Return 0
                End If
            End If
            If Schema27Value(LocationRow, 11) = "mapped" AndAlso Locations(SymbolId) = 0 Then Locations(SymbolId) = CLng(LocationRow)
        End With
    Next Slot
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum storage binding lookup exceeds work budget": Return 0
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso Schema27Number(RowIndex, 3) = 1 Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
            If SymbolId = 0 Then FailureText = "enum storage binding identity is unavailable": Return 0
            If Bindings(SymbolId) = 0 Then Bindings(SymbolId) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' A selected field identifies the actual cleared storage. Its lowered receiver
' pointer is an address, not another object. Calls and generated loops require
' their own target proof and cannot establish this simple zero-fill policy.
Private Function EnumDefaultStorageTarget(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Dim As LongInt Pending(0 To FBLINT_SEMANTIC_MAX_ENUM_PENDING_DEPTH - 1)
    Dim As LongInt PendingCount = 1, VisitedCount, ResultId
    Pending(0) = NodeId
    Do While PendingCount > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum storage target traversal exceeds work budget": Return 0
        PendingCount -= 1: NodeId = Pending(PendingCount)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "enum storage target node is unavailable": Return 0
        End If
        VisitedCount += 1
        If VisitedCount > UBound(ContractNodes) Then FailureText = "enum storage target graph is cyclic": Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .ClassId = ENUM_DEFAULT_LOOP_NODE Then Return 0
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ClassId = ENUM_DEFAULT_FIELD_NODE Then
                Dim As LongInt SymbolId = .SymbolId
                If SymbolId < 0 OrElse SymbolId > UBound(ContractSymbols) Then
                    FailureText = "enum storage target symbol is unavailable": Return 0
                End If
                If SymbolId > 0 AndAlso ContractSymbols(SymbolId).OriginText = "source" Then
                    If EnumIsScalarType(ContractSymbols(SymbolId).DataTypeId, FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) OrElse _
                       EnumIsScalarType(ContractSymbols(SymbolId).DataTypeId, ENUM_DEFAULT_STRUCT_TYPE) Then
                        If ResultId <> 0 AndAlso ResultId <> SymbolId Then Return 0
                        ResultId = SymbolId
                        If .ClassId = ENUM_DEFAULT_FIELD_NODE Then Continue Do
                    End If
                End If
            End If
            If .LeftId > 0 Then
                If PendingCount > UBound(Pending) Then FailureText = "enum storage target nesting exceeds depth limit": Return 0
                Pending(PendingCount) = .LeftId: PendingCount += 1
            End If
            If .RightId > 0 Then
                If PendingCount > UBound(Pending) Then FailureText = "enum storage target nesting exceeds depth limit": Return 0
                Pending(PendingCount) = .RightId: PendingCount += 1
            End If
        End With
    Loop
    Return ResultId
End Function

' Layout does not select a union member or prove what a user constructor does.
' Follow only inline ordinary fields whose compiler initializer is absent.
Private Function EnumDefaultUninitializedMember(ByVal TypeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Dim As LongInt Pending(0 To FBLINT_SEMANTIC_MAX_ENUM_PENDING_DEPTH - 1)
    Dim As LongInt PendingCount = 1, FieldCount
    Pending(0) = TypeId
    Do While PendingCount > 0
        PendingCount -= 1: TypeId = Pending(PendingCount)
        If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then
            FailureText = "enum storage aggregate identity is unavailable": Return 0
        End If
        With ContractSymbols(TypeId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .IsUnion OrElse .DefaultConstructorId <> 0 Then Continue Do
            Dim As LongInt FieldId = .FirstField
            Do While FieldId > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "enum storage field traversal exceeds work budget": Return 0
                FieldCount += 1
                If FieldId > UBound(ContractSymbols) OrElse FieldCount > UBound(ContractSymbols) Then
                    FailureText = "enum storage field graph is invalid": Return 0
                End If
                With ContractSymbols(FieldId)
                    If .InitializerNodeId = 0 AndAlso .ArrayIsRuntime = 0 AndAlso (.StatusFlags And ENUM_STATUS_DONTINIT) = 0 Then
                        If EnumIsScalarType(.DataTypeId, FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) Then
                            If EnumWithoutZero(.SubTypeId) Then Return FieldId
                        ElseIf EnumIsScalarType(.DataTypeId, ENUM_DEFAULT_STRUCT_TYPE) Then
                            If PendingCount > UBound(Pending) Then FailureText = "enum storage field nesting exceeds depth limit": Return 0
                            Pending(PendingCount) = .SubTypeId: PendingCount += 1
                        End If
                    End If
                    FieldId = .NextField
                End With
            Loop
        End With
    Loop
    Return 0
End Function

Private Function EnumDefaultStage(ByVal SymbolId As LongInt, ByVal MemberId As LongInt, _
    Bindings() As Long, Locations() As Long, Reported() As UByte, Pending() As FormalSpanFinding, Messages() As String, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Reported(SymbolId) Then Return -1
    Dim As LongInt EnumId = ContractSymbols(SymbolId).SubTypeId
    If MemberId > 0 Then EnumId = ContractSymbols(MemberId).SubTypeId
    If EnumWithoutZero(EnumId) = 0 Then Return -1
    Dim As LongInt BindingRow = Bindings(SymbolId), LocationRow = Locations(SymbolId)
    If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso LocationRow = 0 Then Return -1
    ' A raw byte LOC can remain mapped under #LINE. The physical binding
    ' still decides whether the established policy offers source advice there.
    If BindingRow = 0 Then Return -1
    Dim As LongInt LineValue = Schema27Number(BindingRow, 5), ColumnValue = Schema27Number(BindingRow, 6)
    Dim As String SourcePath = Schema27Value(BindingRow, 4)
    If LocationRow > 0 Then
        ' The allocating declaration owns its advice, rather than an earlier
        ' EXTERN contract. Field declarations retain their physical B receipt.
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        SourcePath = Schema27Value(FileRow, 2)
        LineValue = Schema27Number(LocationRow, 5): ColumnValue = Schema27Number(LocationRow, 6)
    End If
    If Len(SourcePath) = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "enum storage declaration coordinates are invalid": Return 0
    End If
    Dim As String SubjectText = ContractSymbols(SymbolId).NameText
    If MemberId > 0 Then SubjectText += "." + ContractSymbols(MemberId).NameText
    Dim As String MessageText = "Compiler-defined default initialization gives " + SubjectText + _
        " a zero enum value, but " + EnumQualifiedName(EnumId) + _
        " declares no zero enumerator; consider an explicit initial state or a documented zero sentinel."
    WorkLeft -= Len(SourcePath) + Len(MessageText) + 1
    If WorkLeft < 0 Then FailureText = "enum storage finding storage exceeds work budget": Return 0
    If PendingCount > UBound(Pending) Then
        Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
        ReDim Preserve Pending(0 To Capacity - 1): ReDim Preserve Messages(0 To Capacity - 1)
    End If
    With Pending(PendingCount)
        .Path = SourcePath: .LineNumber = CInt(LineValue): .ColumnNumber = CInt(ColumnValue + 1)
    End With
    Messages(PendingCount) = MessageText: PendingCount += 1: Reported(SymbolId) = 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Native declaration zero-fill and backend static storage
' -------------------------------------------------------------------------

Private Function EnumDefaultZeroFills(Bindings() As Long, Locations() As Long, Reported() As UByte, _
    Pending() As FormalSpanFinding, Messages() As String, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum storage zero-fill review exceeds work budget": Exit For
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_MEM OrElse .IsZeroFill = 0 OrElse .FillByte <> 0 Then Continue For
            Dim As LongInt SizeNodeId = .RightId
            If SizeNodeId < 1 OrElse SizeNodeId > UBound(ContractNodes) Then Continue For
            Dim As String SizeText = EnumIntegerText(ContractNodes(SizeNodeId).ConstantKey)
            If Len(SizeText) = 0 OrElse Left(SizeText, 1) = "-" Then Continue For
            Dim As ULongInt SizeBytes = ValULng(SizeText)
            If SizeBytes = 0 Then Continue For
            Dim As LongInt TargetId = EnumDefaultStorageTarget(.LeftId, WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If TargetId = 0 OrElse ContractSymbols(TargetId).ArrayIsRuntime <> 0 OrElse _
               (ContractSymbols(TargetId).StatusFlags And ENUM_STATUS_DONTINIT) <> 0 Then Continue For
            If ContractSymbols(TargetId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                Dim As LongInt OwnerId = .OwnerId
                If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse ContractSymbols(OwnerId).OriginText <> "compiler" OrElse _
                   ContractSymbols(OwnerId).ProcedureKind <> "constructor" OrElse ContractSymbols(TargetId).InitializerNodeId <> 0 Then Continue For
            ElseIf ContractSymbols(TargetId).DeclarationRootId < 1 OrElse .RootId <> ContractSymbols(TargetId).DeclarationRootId Then
                Continue For
            End If
            Dim As LongInt MemberId
            If EnumIsScalarType(ContractSymbols(TargetId).DataTypeId, FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) Then
                If SizeBytes < CULngInt(ContractEnumBytes) Then Continue For
            ElseIf EnumIsScalarType(ContractSymbols(TargetId).DataTypeId, ENUM_DEFAULT_STRUCT_TYPE) Then
                If ContractSymbols(TargetId).ElementBytes < 1 OrElse SizeBytes < CULngInt(ContractSymbols(TargetId).ElementBytes) Then Continue For
                MemberId = EnumDefaultUninitializedMember(ContractSymbols(TargetId).SubTypeId, WorkLeft, FailureText)
                If Len(FailureText) Then Exit For
                If MemberId = 0 Then Continue For
            Else
                Continue For
            End If
            If EnumDefaultStage(TargetId, MemberId, Bindings(), Locations(), Reported(), Pending(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        End With
    Next NodeId
    Return Len(FailureText) = 0
End Function

Private Function EnumDefaultStaticStorage(Kinds() As UByte, Bindings() As Long, Locations() As Long, Reported() As UByte, _
    Pending() As FormalSpanFinding, Messages() As String, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum static storage review exceeds work budget": Exit For
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
               .InitializerNodeId <> 0 OrElse (.StatusFlags And ENUM_STATUS_DONTINIT) <> 0 OrElse _
               (.Attributes And ENUM_PARAMETER_VARIABLE_ATTRIBUTES) <> 0 OrElse .ArrayIsRuntime <> 0 Then Continue For
            If .StorageText <> "static" AndAlso .StorageText <> "shared" AndAlso .StorageText <> "global" Then Continue For
            ' Kind zero is unknown; one represents the parser's explicit "none"
            ' observation. ANY and both explicit initializer kinds stay quiet.
            If Kinds(SymbolId) <> 1 Then Continue For
            Dim As LongInt MemberId
            If EnumIsScalarType(.DataTypeId, ENUM_DEFAULT_STRUCT_TYPE) Then
                MemberId = EnumDefaultUninitializedMember(.SubTypeId, WorkLeft, FailureText)
                If Len(FailureText) Then Exit For
                If MemberId = 0 Then Continue For
            ElseIf EnumIsScalarType(.DataTypeId, FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) = 0 Then
                Continue For
            End If
            If EnumDefaultStage(SymbolId, MemberId, Bindings(), Locations(), Reported(), Pending(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        End With
    Next SymbolId
    Return Len(FailureText) = 0
End Function

Sub RunEnumDefaultChecks(ByRef RootPath As String)
    ' Rejected or unsupported models already have a semantic availability
    ' outcome. Ownership checks apply only to an accepted native model.
    If FblintCompilerIsAuthoritative() = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    If Options.SemanticAnalysis = 0 OrElse (Options.Profile <> "strict" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-ENUM-004", "enum") = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "enum default storage requires complete compiler ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" Then
                FailureText = "enum storage declaration choices are unavailable in this compiler export": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As LongInt GroupCount, InputCount, WorkLeft = FormalSpanWorkBudget(), PendingCount
    If IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: enum storage member groups are incomplete for " + RootPath: Exit Sub
    End If
    Dim As UByte Kinds(), Reported()
    Dim As Long Bindings(), Locations()
    ReDim Reported(0 To UBound(ContractSymbols))
    If EnumBuildValueIndex(Groups(), GroupCount, Inputs(), InputCount, WorkLeft) = 0 Then
        FailureText = "enum storage member values are incomplete or exceed work budget"
    Else
        EnumDefaultDeclarations Kinds(), Bindings(), Locations(), WorkLeft, FailureText
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    If Len(FailureText) = 0 Then _
        EnumDefaultZeroFills Bindings(), Locations(), Reported(), Pending(), Messages(), PendingCount, WorkLeft, FailureText
    If Len(FailureText) = 0 Then _
        EnumDefaultStaticStorage Kinds(), Bindings(), Locations(), Reported(), Pending(), Messages(), PendingCount, WorkLeft, FailureText
    EnumValueCount = 0: Erase EnumValues: Erase EnumSummaries: Erase EnumValueOrder
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                "FBL-ENUM-004", Messages(Slot)) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: enum storage finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-ENUM-004", Messages(Slot), "enum"
    Next Slot
End Sub

#EndIf
' end of fb_linter_enum_default_rules.bi
