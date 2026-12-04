' Project: fb-linter
' File: fb_linter_file_ownership_effects.bi
' Purpose: Classify native effects on one possible successful file OPEN.
' Responsibilities: Typed units, status-zero branches and returned unit values.
' This file intentionally does NOT equate distinct variables or certify callees.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_OWNERSHIP_EFFECTS_BI
#Define FB_LINTER_FILE_OWNERSHIP_EFFECTS_BI

' On a successful OPEN its status is zero. Selected scalar conversions keep
' zero. A later write to a stored status ends that fact; arbitrary expressions
' and predicate correlations are outside this local state domain.
Private Function FileOwnershipZero(ByVal NodeId As LongInt, ByVal OpenId As LongInt, _
    ByVal StatusOwner As LongInt, ByVal Flags As Integer, ByRef WorkLeft As LongInt) As Integer
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 Then Return 0
    If NodeId = OpenId Then Return -1
    If (Flags And 1) AndAlso ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       StatusOwner > 0 AndAlso ContractNodes(NodeId).SymbolId = StatusOwner Then Return -1
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    Return (MemorySizeInteger(NodeId, Magnitude, NegativeValue) AndAlso Magnitude = 0)
End Function

' A CLOSE is unmatched only when its own unique predecessor path establishes
' a closed slot. Procedure entry alone says nothing about caller-owned units.
Private Function FileOwnershipClosedBefore(ByVal Slot As LongInt, ByRef UnitKey As String, ByVal OwnerId As LongInt, _
    ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Mode.Flow.Incoming(Slot) <> 1 Then Return 0
        Dim As LongInt PreviousSlot = Context.Mode.Flow.Predecessors(Slot)
        If PreviousSlot < 1 OrElse Context.Mode.Flow.Blocks(PreviousSlot).PhaseRow <> Context.Mode.Flow.Blocks(Slot).PhaseRow OrElse _
           Context.Mode.Flow.Blocks(PreviousSlot).HasOpaqueFlow Then Return 0
        Slot = PreviousSlot
        Dim As LongInt NodeId = Context.Mode.Flow.FirstNodes(Slot)
        Dim As LongInt EventId, DefinitionId
        Dim As Integer EventCount, UnknownEffect
        Do While NodeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If FileModeWrites(NodeId, OwnerId, WorkLeft) Then
                If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
                   FileCallRuntime(MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft)) = "fb_FileFree" Then
                    DefinitionId = NodeId
                Else
                    UnknownEffect = -1
                End If
            End If
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                Dim As String RuntimeText = FileCallRuntime(NodeId)
                If FileModeUnitOrdinal(RuntimeText) >= 0 OrElse RuntimeText = "fb_FileClose" OrElse _
                   RuntimeText = "fb_FileCloseAll" OrElse RuntimeText = "fb_FileReset" Then
                    EventCount += 1: EventId = NodeId
                ElseIf FileModePreserves(NodeId) = 0 AndAlso RuntimeText <> "fb_FileResetEx" Then
                    UnknownEffect = -1
                End If
            End If
            NodeId = Context.Mode.Flow.NextNodes(NodeId)
        Loop
        If WorkLeft < 0 OrElse UnknownEffect OrElse EventCount > 1 OrElse (EventId > 0 AndAlso DefinitionId > 0) Then Return 0
        If DefinitionId > 0 Then Return FileSessionTargetFits(OwnerId, 1)
        If EventId > 0 Then
            Dim As String RuntimeText = FileCallRuntime(EventId)
            If RuntimeText = "fb_FileCloseAll" OrElse RuntimeText = "fb_FileReset" Then Return -1
            Dim As Integer Ordinal = FileModeUnitOrdinal(RuntimeText)
            If Ordinal < 0 Then Ordinal = 0
            Dim As LongInt OtherOwner
            Dim As String OtherKey = FileModeUnit(Context.Mode, MemorySizeArgument(EventId, Ordinal, WorkLeft), OtherOwner, WorkLeft)
            If OtherKey = UnitKey Then Return (RuntimeText = "fb_FileClose")
            If Left(UnitKey, 9) <> "constant:" OrElse Left(OtherKey, 9) <> "constant:" Then Return 0
        End If
    Next Depth
    Return 0
End Function

Private Function FileOwnershipBranch(ByVal Slot As LongInt, ByVal OpenId As LongInt, ByVal StatusOwner As LongInt, _
    ByVal Flags As Integer, ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt NodeId = Schema27Number(Context.Mode.Flow.Blocks(Slot).NodeRow, 1)
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return 0
    If FileOwnershipZero(ContractNodes(NodeId).LeftId, OpenId, StatusOwner, Flags, WorkLeft) = 0 OrElse _
       FileOwnershipZero(ContractNodes(NodeId).RightId, OpenId, StatusOwner, Flags, WorkLeft) = 0 Then Return 0
    Select Case ContractNodes(NodeId).OperatorText
    Case "equal", "less-or-equal", "greater-or-equal": Return 1
    Case "not-equal", "less-than", "greater-than": Return -1
    End Select
    Return 0
End Function

Private Function FileOwnershipStableUnit(ByVal Slot As LongInt, ByVal OwnerId As LongInt, _
    ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt) As Integer
    If OwnerId < 1 OrElse FileSessionTargetFits(OwnerId, 1) = 0 Then Return 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Context.Mode.Flow.Incoming(Slot) <> 1 Then Return 0
        Dim As LongInt PreviousSlot = Context.Mode.Flow.Predecessors(Slot)
        If PreviousSlot < 1 OrElse Context.Mode.Flow.Blocks(PreviousSlot).PhaseRow <> Context.Mode.Flow.Blocks(Slot).PhaseRow OrElse _
           Context.Mode.Flow.Blocks(PreviousSlot).HasOpaqueFlow Then Return 0
        Slot = PreviousSlot
        Dim As LongInt NodeId = Context.Mode.Flow.FirstNodes(Slot)
        Do While NodeId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               FileModeLocal(ContractNodes(NodeId).LeftId, WorkLeft) = OwnerId Then
                Dim As LongInt ValueId = MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft)
                If FileCallRuntime(ValueId) = "fb_FileFree" Then Return -1
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                Return (MemorySizeInteger(ValueId, Magnitude, NegativeValue) AndAlso NegativeValue = 0 AndAlso Magnitude >= 1 AndAlso Magnitude <= 255)
            End If
            If FileModeWrites(NodeId, OwnerId, WorkLeft) Then Return 0
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso FileModePreserves(NodeId) = 0 Then Return 0
            NodeId = Context.Mode.Flow.NextNodes(NodeId)
        Loop
    Next Depth
    Return 0
End Function

' Returning the unit exposes its ownership to the caller. Equal selected keys
' suffice. A stable FreeFile/constant initializer additionally proves 1..255,
' allowing wider result storage only when every conversion retains that range.
Private Function FileOwnershipReturned(ByVal NodeId As LongInt, ByRef UnitKey As String, ByVal OwnerId As LongInt, _
    ByVal StableDomain As Integer, ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt OtherOwner
    Dim As String OtherKey = FileModeUnit(Context.Mode, NodeId, OtherOwner, WorkLeft)
    If Len(OtherKey) AndAlso OtherKey = UnitKey Then Return -1
    If StableDomain = 0 OrElse OwnerId < 1 OrElse OtherOwner <> OwnerId Then Return 0
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 Then Return 0
        Dim As ConversionNumericType SelectedType
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
        If NumericSemanticType(ContractNodes(NodeId).DataTypeId, ContractNodes(NodeId).SubTypeId, SelectedType, Schema27Rows(NodeRow).ModuleOrdinal) = 0 Then Return 0
        If SelectedType.IsFloating OrElse ConversionIntegerFits(255, 0, SelectedType) = 0 Then Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then Return (FileModeLocal(NodeId, WorkLeft) = OwnerId)
        NodeId = ContractNodes(NodeId).LeftId
    Next Depth
    Return 0
End Function

' Result: -1 keeps a possible live owner; zero ends local ownership; one
' means unknown effects. All effects in a CB are inspected before accepting
' a resource event, so serializer visitation order cannot order two calls.
Private Function FileOwnershipEffects(ByVal Slot As LongInt, ByVal OpenId As LongInt, ByRef UnitKey As String, _
    ByVal OwnerId As LongInt, ByVal StatusOwner As LongInt, ByVal StableDomain As Integer, ByRef Flags As Integer, _
    ByVal Starting As Integer, ByRef Context As FileOwnershipContext, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt PhaseRow = Context.Mode.Flow.Blocks(Slot).PhaseRow
    Dim As LongInt ResultOwner = Context.Results(PhaseRow)
    Dim As LongInt NodeId = Context.Mode.Flow.FirstNodes(Slot)
    Dim As LongInt ResourceId
    Dim As Integer ResourceCount, UnknownEffect, ResultWrites
    Do While NodeId > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If FileModeWrites(NodeId, OwnerId, WorkLeft) Then UnknownEffect = -1
        If FileModeWrites(NodeId, StatusOwner, WorkLeft) AndAlso _
           (Starting = 0 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
            MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft) <> OpenId) Then Flags And= Not 1
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt TargetId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
            Dim As LongInt ValueId = MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft)
            ' Copying status to other storage needs a larger correlation domain.
            ' Storing the unit outside ordinary local/result storage can expose
            ' ownership to another subsystem. Neither case proves a local leak.
            If StatusOwner > 0 AndAlso ValueId > 0 AndAlso ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
               ContractNodes(ValueId).SymbolId = StatusOwner AndAlso _
               (TargetId < 1 OrElse ContractNodes(TargetId).SymbolId <> StatusOwner) Then UnknownEffect = -1
            If FileOwnershipReturned(ContractNodes(NodeId).RightId, UnitKey, OwnerId, StableDomain, Context, WorkLeft) Then
                If FileSessionLocal(ContractNodes(NodeId).LeftId, WorkLeft) = 0 AndAlso _
                   (TargetId < 1 OrElse ContractNodes(TargetId).SymbolId <> ResultOwner OrElse ResultOwner = 0) Then UnknownEffect = -1
            End If
            If TargetId > 0 AndAlso ContractNodes(TargetId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                Dim As LongInt TargetOwner = ContractNodes(TargetId).SymbolId
                If TargetOwner = StatusOwner AndAlso StatusOwner > 0 Then
                    If Starting = 0 OrElse MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft) <> OpenId Then Flags And= Not 1
                End If
                If TargetOwner = ResultOwner AndAlso ResultOwner > 0 Then
                    ResultWrites += 1
                    Flags And= Not 2
                    If FileOwnershipReturned(ContractNodes(NodeId).RightId, UnitKey, OwnerId, StableDomain, Context, WorkLeft) Then Flags Or= 2
                End If
            End If
        End If
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As String RuntimeText = FileCallRuntime(NodeId)
            If FileModeUnitOrdinal(RuntimeText) >= 0 OrElse RuntimeText = "fb_FileClose" OrElse _
               RuntimeText = "fb_FileCloseAll" OrElse RuntimeText = "fb_FileReset" Then
                ResourceCount += 1: ResourceId = NodeId
            ElseIf FileModePreserves(NodeId) = 0 AndAlso RuntimeText <> "fb_FileResetEx" Then
                UnknownEffect = -1
            End If
        End If
        NodeId = Context.Mode.Flow.NextNodes(NodeId)
    Loop
    If WorkLeft < 0 OrElse UnknownEffect OrElse ResourceCount > 1 OrElse ResultWrites > 1 Then Return 1
    If ResourceId = 0 OrElse (Starting AndAlso ResourceId = OpenId) Then Return -1
    Dim As String RuntimeText = FileCallRuntime(ResourceId)
    If RuntimeText = "fb_FileCloseAll" OrElse RuntimeText = "fb_FileReset" Then Return 0
    Dim As Integer Ordinal = FileModeUnitOrdinal(RuntimeText)
    If Ordinal < 0 Then Ordinal = 0
    Dim As LongInt OtherOwner
    Dim As String OtherKey = FileModeUnit(Context.Mode, MemorySizeArgument(ResourceId, Ordinal, WorkLeft), OtherOwner, WorkLeft)
    If OtherKey = UnitKey Then
        If RuntimeText = "fb_FileClose" Then Return 0
        Context.Reused(ResourceId) = 1
        Return 1
    End If
    ' Distinct canonical variables are not proof of distinct numeric values.
    If Left(UnitKey, 9) = "constant:" AndAlso Left(OtherKey, 9) = "constant:" Then Return -1
    Return 1
End Function

#EndIf
' end of fb_linter_file_ownership_effects.bi
