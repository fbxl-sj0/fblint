' Project: fb-linter declaration ordering
' File: fb_linter_declaration_order.bi
' Purpose: Apply explicit project grouping and alphabetical declaration policy.
' Responsibilities: Bounded configuration, native ordering and atomic advice.
' This file intentionally does NOT reorder code or impose a default convention.
#Ifndef FB_LINTER_DECLARATION_ORDER_BI
#Define FB_LINTER_DECLARATION_ORDER_BI

#Include Once "fb_linter_declaration_order_inputs.bi"

Const DECLARATION_ORDER_KIND_LIMIT As Integer = 11

Type DeclarationOrderPolicy
    KindText As String
    GroupRank As Integer
    Alphabetical As Integer
End Type

' -------------------------------------------------------------------------
' Project-defined groups; an optional :alpha suffix orders their names
' -------------------------------------------------------------------------

Private Function DeclarationOrderParse(ByRef ValueText As String, Entries() As DeclarationOrderPolicy, _
    ByRef EntryCount As Integer, ByRef FailureText As String) As Integer
    ReDim Entries(0 To DECLARATION_ORDER_KIND_LIMIT - 1): EntryCount = 0
    ' Eleven short category names and separators fit well below this bound;
    ' the extra room permits ordinary whitespace in a project config file.
    If Len(ValueText) > 4096 Then FailureText = "declaration order exceeds its input limit": Return 0
    Dim As Integer First = 1, GroupRank
    Do While First <= Len(ValueText)
        Dim As Integer Last = InStr(First, ValueText, ";")
        If Last = 0 Then Last = Len(ValueText) + 1
        Dim As String GroupText = LCase(Trim(Mid(ValueText, First, Last - First)))
        First = Last + 1
        If Len(GroupText) = 0 Then Continue Do
        Dim As Integer Alphabetical
        If Right(GroupText, 6) = ":alpha" Then Alphabetical = -1: GroupText = Trim(Left(GroupText, Len(GroupText) - 6))
        GroupRank += 1
        Dim As Integer KindFirst = 1
        Do
            Dim As Integer KindLast = InStr(KindFirst, GroupText, "+")
            If KindLast = 0 Then KindLast = Len(GroupText) + 1
            Dim As String KindText = Trim(Mid(GroupText, KindFirst, KindLast - KindFirst))
            If Schema20Choice(KindText, "|namespace|constant|enum|type|type-alias|variable|prototype|procedure|constructor|destructor|operator|") = 0 OrElse _
               EntryCount >= DECLARATION_ORDER_KIND_LIMIT Then
                FailureText = "unknown or excessive declaration ordering kind": Return 0
            End If
            For Previous As Integer = 0 To EntryCount - 1
                If Entries(Previous).KindText = KindText Then FailureText = "duplicate declaration ordering kind": Return 0
            Next Previous
            Entries(EntryCount).KindText = KindText: Entries(EntryCount).GroupRank = GroupRank
            Entries(EntryCount).Alphabetical = Alphabetical: EntryCount += 1
            If KindLast > Len(GroupText) Then Exit Do
            KindFirst = KindLast + 1
        Loop
    Loop
    Return -1
End Function

Function ParseDeclarationOrder(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As DeclarationOrderPolicy Entries()
    Dim As Integer EntryCount
    Dim As String FailureText
    If DeclarationOrderParse(ValueText, Entries(), EntryCount, FailureText) = 0 Then
        Print "fb-linter: "; OptionName; ": "; FailureText: End 2
    End If
    Return ValueText
End Function

' -------------------------------------------------------------------------
' Native source positions, ordered without recursion or declaration parsing
' -------------------------------------------------------------------------

Private Function DeclarationOrderBefore(ByRef First As DeclarationOrderInput, ByRef Second As DeclarationOrderInput) As Integer
    If First.SourceId <> Second.SourceId Then Return First.SourceId < Second.SourceId
    If First.ScopeId <> Second.ScopeId Then Return First.ScopeId < Second.ScopeId
    If First.FirstByte <> Second.FirstByte Then Return First.FirstByte < Second.FirstByte
    Return First.AcceptedOrdinal < Second.AcceptedOrdinal
End Function

Private Function DeclarationOrderSort(Inputs() As DeclarationOrderInput, Order() As LongInt, _
    ByVal InputCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Scratch()
    ReDim Order(0 To InputCount), Scratch(0 To InputCount)
    For Slot As LongInt = 0 To InputCount - 1: Order(Slot) = Slot: Next Slot
    Dim As LongInt MergeWidth = 1
    Do While MergeWidth < InputCount
        For First As LongInt = 0 To InputCount - 1 Step MergeWidth * 2
            Dim As LongInt Middle = First + MergeWidth, Ending = First + MergeWidth * 2
            If Middle > InputCount Then Middle = InputCount
            If Ending > InputCount Then Ending = InputCount
            Dim As LongInt LeftSlot = First, RightSlot = Middle
            For Slot As LongInt = First To Ending - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As Integer ChooseLeft
                If LeftSlot >= Middle Then
                    ChooseLeft = 0
                ElseIf RightSlot >= Ending Then
                    ChooseLeft = -1
                Else
                    ChooseLeft = DeclarationOrderBefore(Inputs(Order(LeftSlot)), Inputs(Order(RightSlot)))
                End If
                If ChooseLeft Then
                    Scratch(Slot) = Order(LeftSlot): LeftSlot += 1
                Else
                    Scratch(Slot) = Order(RightSlot): RightSlot += 1
                End If
            Next Slot
        Next First
        For Slot As LongInt = 0 To InputCount - 1: Order(Slot) = Scratch(Slot): Next Slot
        MergeWidth *= 2
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete proof before publication; source order is advice, not a safe move
' -------------------------------------------------------------------------

Sub RunDeclarationOrderChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Len(Options.DeclarationOrder) = 0 OrElse _
       RuleIsEnabled("FBL-ORDER-001", "declaration-order") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: declaration ordering requires complete native facts for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 3) = {"accepted-source-declaration-order", "accepted-macro-declaration-order", _
        "macro-reference-origins", "procedure-abi-policy-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: declaration ordering requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    ' Receipt maps, copied declaration records and pending advice each have
    ' a separate 64 MiB ceiling. The common source buffer is bounded likewise;
    ' maps are released before pending advice is built.
    If Schema27RowCount + Schema27Count("B") * 8ll > DECLARATION_ORDER_SCRATCH Then
        RecordAnalysisFailure "fb-linter: declaration ordering scratch exceeds its memory limit for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = DECLARATION_ORDER_WORK, ByteCount, InputCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, EntryCount
    Dim As DeclarationOrderPolicy Entries()
    Dim As DeclarationOrderInput Inputs()
    Dim As LongInt Order()
    If DeclarationOrderParse(Options.DeclarationOrder, Entries(), EntryCount, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 OrElse _
       DeclarationOrderCollect(Inputs(), InputCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 OrElse _
       DeclarationOrderSort(Inputs(), Order(), InputCount, WorkLeft) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "declaration ordering native proof exceeded its bound"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount, PendingBytes, SourceId = -1, ScopeId = -1
    ReDim Pending(0 To 31)
    Dim As Integer HighestRank
    Dim As String HighestName(0 To DECLARATION_ORDER_KIND_LIMIT)
    For Position As LongInt = 0 To InputCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(Order(Position))
            If .SourceId <> SourceId OrElse .ScopeId <> ScopeId OrElse .IsBarrier Then
                SourceId = .SourceId: ScopeId = .ScopeId: HighestRank = 0
                For Slot As Integer = 0 To UBound(HighestName): HighestName(Slot) = "": Next Slot
            End If
            If .IsBarrier Then Continue For
            Dim As Integer PolicySlot = -1
            For Slot As Integer = 0 To EntryCount - 1
                If Entries(Slot).KindText = .KindText Then PolicySlot = Slot: Exit For
            Next Slot
            If PolicySlot < 0 Then Continue For
            Dim As Integer Rank = Entries(PolicySlot).GroupRank
            Dim As String MessageText
            If Rank < HighestRank Then MessageText = "Declaration kind '" + .KindText + "' follows a later configured group."
            If Rank > HighestRank Then HighestRank = Rank
            If Entries(PolicySlot).Alphabetical Then
                WorkLeft -= Len(.NameText) + Len(HighestName(Rank))
                If Len(.NameText) = 0 Then
                    HighestName(Rank) = ""
                ElseIf .NameText < HighestName(Rank) Then
                    If Len(MessageText) Then MessageText += " "
                    MessageText += "Declaration '" + .NameText + "' is not in the configured alphabetical group order."
                Else
                    HighestName(Rank) = .NameText
                End If
            End If
            If Len(MessageText) Then
                MessageText += " Review visibility, initialization and interface dependencies before moving code; no automatic reorder."
                PendingBytes += 512 + Len(.Site.Path) + Len(MessageText)
                If PendingBytes > DECLARATION_ORDER_SCRATCH Then
                    RecordAnalysisFailure "fb-linter: declaration ordering finding memory limit exceeded for " + RootPath: Exit Sub
                End If
                PrivateUseAppend Pending(), PendingCount, .Site, "FBL-ORDER-001", MessageText, WorkLeft
            End If
        End With
    Next Position
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: declaration ordering work budget exceeded for " + RootPath: Exit Sub
    FileCount = 0: ByteCount = 0
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: declaration ordering publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "declaration-order"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_declaration_order.bi
