' Project: fb-linter
' File: fb_linter_file_mode_rules.bi
' Purpose: Compare selected file transfers with a preceding disk OPEN request.
' Responsibilities: Typed unit identity, actual access modes and native barriers.
' This file intentionally does NOT infer OPEN success or identify units by spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_MODE_RULES_BI
#Define FB_LINTER_FILE_MODE_RULES_BI

Type FileModeContext
    Flow As FileBufferContext
    TemporaryAssignments(Any) As LongInt
End Type

' -------------------------------------------------------------------------
' Selected unit values and runtime direction contracts
' -------------------------------------------------------------------------

Private Function FileModeLocal(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerId = FileSessionLocal(NodeId, WorkLeft)
    If OwnerId < 1 Then Return 0
    Dim As ConversionNumericType ValueType
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
    If NumericSemanticType(ContractSymbols(OwnerId).DataTypeId, 0, ValueType, Schema27Rows(NodeRow).ModuleOrdinal) = 0 Then Return 0
    If ValueType.IsFloating Then Return 0
    Return OwnerId
End Function

' FBC captures PRINT's unit once before evaluating its item expressions.
' Its compiler-owned temporary must have one native assignment and a unique
' predecessor path to this use. User locals retain their own identities.
Private Function FileModeTemporaryReaches(ByRef Context As FileModeContext, ByVal AssignmentId As LongInt, _
    ByVal UseId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt DefinitionSlot = Schema27Rows(Schema27Find("N", LTrim(Str(AssignmentId)))).WorkOrdinal
    Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(UseId)))).WorkOrdinal
    If DefinitionSlot < 1 OrElse Slot < 1 Then Return 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Flow.Blocks(Slot).PhaseRow <> Context.Flow.Blocks(DefinitionSlot).PhaseRow OrElse _
           Context.Flow.Blocks(Slot).HasOpaqueFlow Then Return 0
        If Slot = DefinitionSlot Then Return -1
        If Context.Flow.Incoming(Slot) <> 1 Then Return 0
        Slot = Context.Flow.Predecessors(Slot)
        If Slot < 1 Then Return 0
    Next Depth
    Return 0
End Function

' Preserve conversion layers. CByte(unit) and unit can select different files;
' equal variable names or stripping all CONV nodes cannot establish equality.
' Parsed constant units have already undergone the runtime's selected conversion.
Private Function FileModeUnit(ByRef Context As FileModeContext, ByVal NodeId As LongInt, ByRef OwnerId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Dim As String InputKey = FileModeUnit(Context, .LeftId, OwnerId, WorkLeft, Depth + 1)
            If Len(InputKey) Then Return LTrim(Str(.DataTypeId And &H1FF)) + "(" + InputKey + ")"
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If MemorySizeInteger(NodeId, Magnitude, NegativeValue) AndAlso NegativeValue = 0 AndAlso Magnitude >= 1 AndAlso Magnitude <= 255 Then _
                Return "constant:" + LTrim(Str(Magnitude))
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            OwnerId = FileModeLocal(NodeId, WorkLeft)
            If OwnerId > 0 Then Return "variable:" + LTrim(Str(OwnerId)) + ":" + LTrim(Str(.DataTypeId And &H1FF))
            Dim As LongInt SymbolId = .SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(Context.TemporaryAssignments) Then Return ""
            Dim As LongInt AssignmentId = Context.TemporaryAssignments(SymbolId)
            If AssignmentId > 0 AndAlso FileModeTemporaryReaches(Context, AssignmentId, NodeId, WorkLeft) Then _
                Return FileModeUnit(Context, ContractNodes(AssignmentId).RightId, OwnerId, WorkLeft, Depth + 1)
        End Select
    End With
    Return ""
End Function

Private Function FileModeDirection(ByVal NodeId As LongInt, ByRef Ordinal As Integer) As Integer
    Dim As String RuntimeText = FileCallRuntime(NodeId)
    Ordinal = 0
    If Left(RuntimeText, 10) = "fb_FileGet" Then Return 1
    If Left(RuntimeText, 10) = "fb_FilePut" Then Return 2
    Select Case RuntimeText
    Case "fb_FileInput", "fb_FileLineInput", "fb_FileLineInputWstr": Return 1
    Case "fb_FileStrInput", "fb_FileWstrInput": Ordinal = 1: Return 1
    End Select
    If Left(RuntimeText, 8) <> "fb_Print" AndAlso Left(RuntimeText, 8) <> "fb_Write" Then Return 0
    Dim As LongInt ParameterIndex = ContractParameterAt(ContractNodes(NodeId).SymbolId, 0)
    If ParameterIndex < 0 Then Return 0
    Dim As ConversionNumericType ParameterType
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
    If NumericSemanticType(ContractSymbols(ContractParameters(ParameterIndex).SymbolId).DataTypeId, 0, _
        ParameterType, Schema27Rows(NodeRow).ModuleOrdinal) Then
        ' PRINT USING's format initializer has a String first parameter.
        ' Selected print/write families with integer unit slots use ordinal zero.
        If ParameterType.IsFloating = 0 Then Return 2
    End If
    Return 0
End Function

Private Function FileModeAllowed(ByVal OpenId As LongInt, ByVal Direction As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As String RuntimeText = FileCallRuntime(OpenId)
    Dim As ULongInt ModeValue, AccessValue
    Dim As Integer Ordinal
    If FileCallModes(OpenId, RuntimeText, ModeValue, AccessValue, Ordinal, WorkLeft) = 0 Then Return -1
    ' The invalid text-mode/access combinations have their own IO-020 check.
    If ModeValue = 2 Then
        If AccessValue = 2 OrElse AccessValue = 3 Then Return -1
        Return (Direction = 1)
    End If
    If ModeValue = 3 OrElse ModeValue = 4 Then
        If AccessValue = 1 OrElse AccessValue = 3 Then Return -1
        Return (Direction = 2)
    End If
    If AccessValue = 1 Then Return (Direction = 1)
    If AccessValue = 2 Then Return (Direction = 2)
    Return -1
End Function

Private Function FileModeUnitOrdinal(ByRef RuntimeText As String) As Integer
    Select Case RuntimeText
    Case "fb_FileOpen", "fb_FileOpenEncod": Return 4
    Case "fb_FileOpenShort": Return 1
    End Select
    Return -1
End Function

Private Function FileModePreserves(ByVal NodeId As LongInt) As Integer
    Dim As String RuntimeText = FileCallRuntime(NodeId)
    Dim As Integer Ordinal
    If FileModeDirection(NodeId, Ordinal) Then Return -1
    If FileBufferKnownRuntime(RuntimeText) Then Return -1
    If Left(RuntimeText, 8) = "fb_Input" Then Return -1
    Select Case RuntimeText
    ' These selected runtime entries take scalar values by value. Printing
    ' changes file contents, but does not close or replace the caller's unit.
    Case "fb_PrintVoid", "fb_PrintVoidWstr", "fb_PrintBool", "fb_PrintByte", "fb_PrintUByte", _
         "fb_PrintShort", "fb_PrintUShort", "fb_PrintInt", "fb_PrintUInt", "fb_PrintLongint", _
         "fb_PrintULongint", "fb_PrintSingle", "fb_PrintDouble": Return -1
    Case "fb_FileFree", "fb_FileEof", "fb_FileTell", "fb_FileSeek", "fb_FileSeekLarge", _
         "fb_FileLock", "fb_FileLockLarge", "fb_FileUnlock", "fb_FileUnlockLarge", _
         "fb_PrintUsingInit", "fb_ErrorThrowAt", "fb_UStrFromWstr", "fb_UStrFromBytes", _
         "fb_UStrToStr", "fb_UStrToWstr", "fb_UStrDelete": Return -1
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Bounded predecessor proof
' -------------------------------------------------------------------------

' A selected read can overwrite the scalar also used as its file unit.
' Stop the association at actual output storage, not at every ByRef argument.
Private Function FileModeWrites(ByVal NodeId As LongInt, ByVal OwnerId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If OwnerId < 1 Then Return 0
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return (FileModeLocal(ContractNodes(NodeId).LeftId, WorkLeft) = OwnerId)
    Dim As String RuntimeText = FileCallRuntime(NodeId)
    If Left(RuntimeText, 10) = "fb_FileGet" Then
        ' GET's data pointer and IOB byte-count pointer are output storage,
        ' even when their runtime ABI passes the pointer itself ByVal.
        If FileModeLocal(MemorySizeArgument(NodeId, 2, WorkLeft), WorkLeft) = OwnerId Then Return -1
        If Right(RuntimeText, 3) = "IOB" Then
            Dim As LongInt Ordinal = ContractSymbols(ContractNodes(NodeId).SymbolId).ExplicitCount - 1
            If Ordinal >= 0 AndAlso FileModeLocal(MemorySizeArgument(NodeId, Ordinal, WorkLeft), WorkLeft) = OwnerId Then Return -1
        End If
        Dim As LongInt ParameterIndex = ContractSymbols(ContractNodes(NodeId).SymbolId).FirstParameter
        Do While ParameterIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            With ContractParameters(ParameterIndex - 1)
                If .ModeText = "byref" AndAlso FileModeLocal(ContractCallArgument(NodeId, .SymbolId, WorkLeft), WorkLeft) = OwnerId Then Return -1
                ParameterIndex = .NextParameter
            End With
        Loop
        Return 0
    End If
    If Left(RuntimeText, 8) = "fb_Input" Then _
        Return (FileModeLocal(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft) = OwnerId)
    Return 0
End Function

Private Function FileModeCurrentEffects(ByVal Slot As LongInt, ByVal CallId As LongInt, ByVal OwnerId As LongInt, _
    ByRef Context As FileModeContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt NodeId = Context.Flow.FirstNodes(Slot)
    Do While NodeId > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If NodeId <> CallId Then
            If FileModeWrites(NodeId, OwnerId, WorkLeft) Then Return -1
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso FileModePreserves(NodeId) = 0 Then Return -1
        End If
        NodeId = Context.Flow.NextNodes(NodeId)
    Loop
    Return 0
End Function

Private Function FileModePreviousOpen(ByVal Slot As LongInt, ByRef UnitKey As String, ByVal OwnerId As LongInt, _
    ByRef Context As FileModeContext, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Flow.Incoming(Slot) <> 1 Then Return 0
        Dim As LongInt PreviousSlot = Context.Flow.Predecessors(Slot)
        If PreviousSlot < 1 OrElse Context.Flow.Blocks(PreviousSlot).PhaseRow <> Context.Flow.Blocks(Slot).PhaseRow OrElse _
           Context.Flow.Blocks(PreviousSlot).HasOpaqueFlow Then Return 0
        Slot = PreviousSlot
        Dim As LongInt OpenId
        Dim As LongInt NodeId = Context.Flow.FirstNodes(Slot)
        Dim As Integer UnknownEffect
        Do While NodeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If FileModeWrites(NodeId, OwnerId, WorkLeft) Then UnknownEffect = -1
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As String RuntimeText = FileCallRuntime(NodeId)
                Dim As Integer Ordinal = FileModeUnitOrdinal(RuntimeText)
                If Ordinal >= 0 Then
                    Dim As LongInt OtherOwner
                    Dim As String OtherKey = FileModeUnit(Context, MemorySizeArgument(NodeId, Ordinal, WorkLeft), OtherOwner, WorkLeft)
                    If OtherKey = UnitKey AndAlso OpenId = 0 Then OpenId = NodeId Else UnknownEffect = -1
                ElseIf FileModePreserves(NodeId) = 0 Then
                    UnknownEffect = -1
                End If
            End If
            NodeId = Context.Flow.NextNodes(NodeId)
        Loop
        If UnknownEffect Then Return 0
        If OpenId > 0 Then Return OpenId
    Next Depth
    Return 0
End Function

Private Sub FileModeEscapes(ByRef Context As FileModeContext, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Continue For
        Dim As LongInt OwnerId = FileModeLocal(NodeId, WorkLeft)
        If OwnerId < 1 OrElse ArrayLoopInitializationAddress(NodeId, OwnerId) Then Continue For
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            WorkLeft -= 1
            If WorkLeft < 0 OrElse ParentId < 1 Then Exit For
            Select Case ContractNodes(ParentId).ClassId
            Case 5, 22: ParentId = ContractNodes(ParentId).ParentId
            Case Else: Exit For
            End Select
        Next Depth
        Dim As Integer Ordinal
        If FileModeDirection(ParentId, Ordinal) = 0 Then Context.Flow.Escapes(OwnerId) = 1
    Next NodeId
End Sub

Private Sub FileModeTemporaries(ByRef Context As FileModeContext, ByRef WorkLeft As LongInt)
    ReDim Context.TemporaryAssignments(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
        Dim As LongInt TargetId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
        If TargetId < 1 OrElse ContractNodes(TargetId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = ContractNodes(TargetId).SymbolId
        If SymbolId < 1 OrElse ContractSymbols(SymbolId).OriginText <> "compiler" OrElse _
           (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) = 0 Then Continue For
        If Context.TemporaryAssignments(SymbolId) = 0 Then Context.TemporaryAssignments(SymbolId) = NodeId Else Context.TemporaryAssignments(SymbolId) = -1
    Next NodeId
End Sub

Sub RunFileModeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-IO-015", "io") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected file mode inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As FileModeContext Context
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Flow.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: file mode " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Flow.Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: file mode reachability is incomplete for " + RootPath: Exit Sub
    FileBufferIndex Context.Flow, WorkLeft
    FileModeEscapes Context, WorkLeft
    FileModeTemporaries Context, WorkLeft
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As Integer Ordinal
        Dim As Integer Direction = FileModeDirection(NodeId, Ordinal)
        If Direction = 0 Then Continue For
        Dim As LongInt OwnerId
        Dim As String UnitKey = FileModeUnit(Context, MemorySizeArgument(NodeId, Ordinal, WorkLeft), OwnerId, WorkLeft)
        If Len(UnitKey) = 0 OrElse Context.Flow.Escapes(OwnerId) Then Continue For
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 OrElse (Reachable(Slot) = 0 AndAlso UnknownPhases(PhaseRow) = 0) Then Continue For
        If FileModeCurrentEffects(Slot, NodeId, OwnerId, Context, WorkLeft) Then Continue For
        Dim As LongInt OpenId = FileModePreviousOpen(Slot, UnitKey, OwnerId, Context, WorkLeft)
        If OpenId > 0 AndAlso FileModeAllowed(OpenId, Direction, WorkLeft) = 0 Then Context.Flow.Pending(NodeId) = 1
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: file mode traversal budget exhausted for " + RootPath: Exit Sub
    Dim As UByte ReportedStatements()
    ReDim ReportedStatements(0 To Schema27RowCount)
    For NodeId As LongInt = 1 To UBound(Context.Flow.Pending)
        If Context.Flow.Pending(NodeId) = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        ' One PRINT/WRITE statement can lower to several item calls.
        If ReportedStatements(StatementRow) Then Continue For
        ReportedStatements(StatementRow) = 1
        MemorySemanticReport RootPath, NodeId, "FBL-IO-015", _
            "selected file transfer conflicts with the preceding disk OPEN's requested mode or ACCESS direction; review failure and direction handling.", "io"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_file_mode_rules.bi
