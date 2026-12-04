' Project: fb-linter assignment checks
' File: fb_linter_manual_swap_rules.bi
' Purpose: Recognize built-in copy and XOR exchanges from original storage.
' Responsibilities: Typed places, stable addresses, adjacency and temporary uses.
' This file intentionally does NOT parse assignment names or infer aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MANUAL_SWAP_RULES_BI
#Define FB_LINTER_MANUAL_SWAP_RULES_BI

Type ManualSwapCopy
    Destination As String
    Source As String
    DestinationSymbol As LongInt
    TemporaryId As LongInt
    StorageSlot As LongInt
    TypeKey As String
    SourceType As String
    IntegerWidth As Integer
    SourceIntegerWidth As Integer
    IsBoolean As Integer
    SourceIsBoolean As Integer
    ValueWidth As Integer
    SourceValueWidth As Integer
    AddressKeys As String
    IsXor As Integer
    IsInitializer As Integer
End Type

' -------------------------------------------------------------------------
' Original storage types and address dependencies
' -------------------------------------------------------------------------

Private Function ManualSwapType(ByRef Storage As AssignmentStorage, Nodes() As Long, ByVal Root As LongInt) As String
    Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Root), 4)
    Dim As LongInt Dtype = ValLng(FblintTsvField(Payload, 1)), SubtypeId = ValLng(FblintTsvField(Payload, 2))
    Dim As LongInt ModuleOrdinal = Schema27Rows(Storage.PropertyRow).ModuleOrdinal
    Dim As String TypeKey = SelfAssignmentType(Dtype, SubtypeId, ModuleOrdinal)
    If (Dtype And &H1E0ll) <> 0 Then Return TypeKey
    Select Case Dtype And 31
    Case 1: TypeKey = "boolean:" + TypeKey
    Case 2, 3, 5, 6, 8 To 17, 26
    Case 4, 7, 18
        ' Fixed buffers must have equal native element capacities. A shorter
        ' temporary would lose a value even when all three base types match.
        Dim As LongInt SymbolRow = Schema27Find("S", FblintTsvField(Payload, 3))
        If (Schema27Number(SymbolRow, 4) And &H1FFll) <> (Dtype And &H1FFll) OrElse Schema27Number(SymbolRow, 9) < 1 Then Return ""
        TypeKey += ":capacity:" + Schema27Value(SymbolRow, 9)
    Case 20
        If SubtypeId < 1 OrElse SubtypeId > UBound(ContractSymbols) Then Return ""
        With ContractSymbols(SubtypeId)
            ' SWAP uses raw record exchange. A constructor, destructor or
            ' assignment operator can make eliminating the temporary visible.
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .DefaultConstructorId OrElse .CopyConstructorId OrElse .ConstCopyConstructorId OrElse _
               .DestructorId OrElse .CopyAssignmentId OrElse .ConstCopyAssignmentId OrElse _
               .VirtualTableId OrElse .VirtualTableElements Then Return ""
        End With
    Case Else: Return ""
    End Select
    Return TypeKey
End Function

Private Function ManualSwapIntegerType(ByRef Payload As String, ByVal ModuleOrdinal As LongInt, _
    ByRef NumericType As ConversionNumericType) As Integer
    Dim As LongInt Dtype = ValLng(FblintTsvField(Payload, 1)), SubtypeId = ValLng(FblintTsvField(Payload, 2))
    If (Dtype And &H1FFll) = 1 AndAlso SubtypeId = 0 Then
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "1")
        If Schema27Value(TypeRow, 2) <> "boolean" OrElse Schema27Value(TypeRow, 3) <> "integer" Then Return 0
        NumericType.BitWidth = CInt(Schema27Number(TypeRow, 4) * 8)
        NumericType.IsSigned = -1: NumericType.IsFloating = 0: NumericType.IsBoolean = -1
        Return ConversionTypeValid(NumericType)
    End If
    If (Dtype And &H1FFll) = 10 Then
        If Schema27Number(Schema27Find("S", LTrim(Str(SubtypeId))), 3) <> SCHEMA27_FOR_ENUM_CLASS Then Return 0
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "10")
        NumericType.BitWidth = CInt(Schema27Number(TypeRow, 4) * 8)
        NumericType.IsSigned = (Schema27Number(TypeRow, 6) <> 0)
        NumericType.IsFloating = 0: NumericType.IsBoolean = 0
        Return ConversionTypeValid(NumericType)
    End If
    Return NumericSemanticType(Dtype, SubtypeId, NumericType, ModuleOrdinal)
End Function

Private Sub ManualSwapIntegerWidths(ByRef Storage As AssignmentStorage, Nodes() As Long, ByVal Root As LongInt, _
    ByRef StorageWidth As Integer, ByRef ValueWidth As Integer, ByRef IsBoolean As Integer)
    Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Root), 4)
    Dim As ConversionNumericType NumericType
    If ManualSwapIntegerType(Payload, Schema27Rows(Storage.PropertyRow).ModuleOrdinal, NumericType) = 0 OrElse NumericType.IsFloating Then Exit Sub
    StorageWidth = NumericType.BitWidth: ValueWidth = StorageWidth: IsBoolean = NumericType.IsBoolean
    Dim As LongInt FieldWidth = Schema27Number(Schema27Find("K", "symbol", FblintTsvField(Payload, 3), "bit-width"), 4)
    If FieldWidth > 0 AndAlso FieldWidth <= StorageWidth Then ValueWidth = CInt(FieldWidth)
End Sub

Private Function ManualSwapPlace(ByRef Storage As AssignmentStorage, Nodes() As Long, Keys() As String, _
    ByVal Root As LongInt, ByVal XorOperand As Integer) As LongInt
    Do While Root > 0
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Root), 4)
        Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0))
        If ClassId <> 5 Then
            If ClassId >= 17 AndAlso ClassId <= 20 AndAlso Len(Keys(Root)) Then Return Root
            Return 0
        End If
        Dim As LongInt Child = ValLng(FblintTsvField(Payload, 13))
        If Child < 1 Then Return 0
        If Keys(Root) <> Keys(Child) Then
            If XorOperand = 0 Then Return 0
            Dim As String ChildPayload = Schema27Value(Nodes(Storage.NodeBase + Child), 4)
            Dim As ConversionNumericType ParentType, ChildType
            Dim As LongInt ModuleOrdinal = Schema27Rows(Storage.PropertyRow).ModuleOrdinal
            If ManualSwapIntegerType(Payload, ModuleOrdinal, ParentType) = 0 OrElse _
               ManualSwapIntegerType(ChildPayload, ModuleOrdinal, ChildType) = 0 OrElse _
               ParentType.IsFloating OrElse ChildType.IsFloating OrElse ParentType.IsBoolean <> ChildType.IsBoolean OrElse _
               ParentType.BitWidth < ChildType.BitWidth Then Return 0
        End If
        Root = Child
    Loop
    Return 0
End Function

' Each place's descendants contribute address inputs, not its stored value.
' If a written place occurs there, a later stage may use a changed index or
' pointer. Native array-bound temporaries are read-only within these adjacent
' copies; retaining their identities does not make them eligible swap targets.
Private Function ManualSwapAddresses(ByRef Storage As AssignmentStorage, Nodes() As Long, Keys() As String, _
    ByVal Root As LongInt, ByRef AddressKeys As String, ByRef WorkLeft As LongInt) As Integer
    Dim As Long Stack(0 To Storage.NodeCount), StackCount
    Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + Root), 4)
    For EdgeIndex As Integer = 13 To 14
        Dim As LongInt Child = ValLng(FblintTsvField(Payload, EdgeIndex))
        If Child Then Stack(StackCount) = CLng(Child): StackCount += 1
    Next EdgeIndex
    Do While StackCount > 0
        StackCount -= 1
        Dim As LongInt Identity = Stack(StackCount)
        WorkLeft -= 1 + Len(Keys(Identity))
        If WorkLeft < 0 Then Return 0
        AddressKeys += Chr(9) + Keys(Identity) + Chr(9)
        Payload = Schema27Value(Nodes(Storage.NodeBase + Identity), 4)
        For EdgeIndex As Integer = 13 To 14
            Dim As LongInt Child = ValLng(FblintTsvField(Payload, EdgeIndex))
            If Child Then
                If StackCount > UBound(Stack) Then WorkLeft = -1: Return 0
                Stack(StackCount) = CLng(Child): StackCount += 1
            End If
        Next EdgeIndex
    Loop
    Return -1
End Function

Private Function ManualSwapStable(ByRef Older As ManualSwapCopy, ByRef Previous As ManualSwapCopy, _
    ByRef Current As ManualSwapCopy) As Integer
    Dim As String Addresses = Older.AddressKeys + Previous.AddressKeys + Current.AddressKeys
    Return (InStr(Addresses, Chr(9) + Older.Destination + Chr(9)) = 0 AndAlso _
        InStr(Addresses, Chr(9) + Older.Source + Chr(9)) = 0 AndAlso _
        InStr(Addresses, Chr(9) + Previous.Source + Chr(9)) = 0)
End Function

Private Function ManualSwapTemporaryType(ByRef Older As ManualSwapCopy, ByRef Previous As ManualSwapCopy, _
    ByRef Current As ManualSwapCopy) As Integer
    If Older.SourceType <> Previous.TypeKey OrElse Previous.SourceType <> Current.TypeKey OrElse _
       Previous.TypeKey <> Current.TypeKey OrElse Older.TypeKey <> Current.SourceType OrElse _
       Older.SourceValueWidth <> Previous.SourceValueWidth Then Return 0
    If Older.TypeKey = Previous.TypeKey Then Return -1
    ' An integral temporary can retain every original bit when it is at least
    ' as wide as both matching value domains. Bitfields use their declared bit
    ' width even when the compiler exposes a wider native access type.
    ' Casting back restores their domain.
    ' Boolean normalization, floating rounding and different string capacities
    ' do not have that round-trip guarantee.
    Return (Older.SourceIntegerWidth > 0 AndAlso Older.IntegerWidth >= Older.SourceValueWidth AndAlso _
        Older.IsBoolean = 0 AndAlso Older.SourceIsBoolean = 0)
End Function

' -------------------------------------------------------------------------
' Built-in copy and XOR inputs
' -------------------------------------------------------------------------

Private Function ManualSwapCopyInput(ByRef Storage As AssignmentStorage, Nodes() As Long, ByVal Slot As LongInt, _
    ByRef Copy As ManualSwapCopy, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Assignment = Schema27Value(Storage.Input.PropertyRow, 4)
    Dim As String Kind = FblintTsvField(Assignment, 2)
    If (Kind <> "copy" AndAlso Kind <> "initializer" AndAlso Kind <> "let" AndAlso Kind <> "compound") OrElse FblintTsvField(Assignment, 4) <> "builtin" Then Return 0
    Dim As String Keys()
    If SelfAssignmentKeys(Storage, Nodes(), Keys(), WorkLeft, FailureText, -1) = 0 Then Return 0
    Dim As LongInt LeftRoot = ManualSwapPlace(Storage, Nodes(), Keys(), Storage.LeftRoot, 0)
    If LeftRoot = 0 Then Return 0
    Dim As LongInt RightRoot = Storage.RightRoot
    Copy.TypeKey = ManualSwapType(Storage, Nodes(), LeftRoot)
    If Len(Copy.TypeKey) = 0 Then Return 0
    Copy.Destination = Keys(LeftRoot)
    If Kind = "compound" Then
        If FblintTsvField(Assignment, 3) <> "xor" Then Return 0
        Copy.IsXor = -1
    ElseIf Kind = "copy" OrElse Kind = "let" Then
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + RightRoot), 4)
        If FblintTsvField(Payload, 0) = "3" AndAlso FblintTsvField(Payload, 4) = "xor" Then
            Dim As LongInt FirstRoot = ManualSwapPlace(Storage, Nodes(), Keys(), ValLng(FblintTsvField(Payload, 13)), -1)
            Dim As LongInt SecondRoot = ManualSwapPlace(Storage, Nodes(), Keys(), ValLng(FblintTsvField(Payload, 14)), -1)
            If FirstRoot = 0 OrElse SecondRoot = 0 Then Return 0
            If Keys(FirstRoot) = Copy.Destination Then
                RightRoot = SecondRoot
            ElseIf Keys(SecondRoot) = Copy.Destination Then
                RightRoot = FirstRoot
            Else
                Return 0
            End If
            Copy.IsXor = -1
        End If
    End If
    RightRoot = ManualSwapPlace(Storage, Nodes(), Keys(), RightRoot, Copy.IsXor)
    If RightRoot = 0 Then Return 0
    Copy.SourceType = ManualSwapType(Storage, Nodes(), RightRoot)
    If Len(Copy.SourceType) = 0 Then Return 0
    If Copy.IsXor Then
        Dim As String Payload = Schema27Value(Nodes(Storage.NodeBase + LeftRoot), 4)
        Dim As ConversionNumericType NumericType
        If ManualSwapIntegerType(Payload, Schema27Rows(Storage.PropertyRow).ModuleOrdinal, NumericType) = 0 OrElse NumericType.IsFloating Then Return 0
    End If
    Copy.Source = Keys(RightRoot)
    ManualSwapIntegerWidths Storage, Nodes(), LeftRoot, Copy.IntegerWidth, Copy.ValueWidth, Copy.IsBoolean
    ManualSwapIntegerWidths Storage, Nodes(), RightRoot, Copy.SourceIntegerWidth, Copy.SourceValueWidth, Copy.SourceIsBoolean
    If Copy.Destination = Copy.Source Then Return 0
    Copy.IsInitializer = (Kind = "initializer")
    Dim As String LeftPayload = Schema27Value(Nodes(Storage.NodeBase + LeftRoot), 4)
    If FblintTsvField(LeftPayload, 0) = "17" Then
        Copy.DestinationSymbol = ValLng(FblintTsvField(LeftPayload, 3))
        If Copy.DestinationSymbol > 0 AndAlso Copy.DestinationSymbol <= UBound(ContractSymbols) Then _
            Copy.TemporaryId = ContractSymbols(Copy.DestinationSymbol).CanonicalId
    End If
    If ManualSwapAddresses(Storage, Nodes(), Keys(), LeftRoot, Copy.AddressKeys, WorkLeft) = 0 OrElse _
       ManualSwapAddresses(Storage, Nodes(), Keys(), RightRoot, Copy.AddressKeys, WorkLeft) = 0 Then Return 0
    Copy.StorageSlot = Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Sequence proof and atomic publication
' -------------------------------------------------------------------------

Sub RunSemanticManualSwapChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-ASSIGN-002", "assignment") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "manual swap checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, "assignment-storage-trees"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "source-assignment-inputs"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "assignment-initializers"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "bound-expression-symbols"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, "if-arm-inputs"), 3) <> "available" Then
                FailureText = "manual swap observations are unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ReferenceCounts()
    ReDim ReferenceCounts(0 To UBound(ContractSymbols))
    ' B records are compiler-resolved occurrences. A macro token without a
    ' binding range instead has its own symbol reference receipt in MR.
    For Phase As Integer = 0 To 1
        Dim As LongInt RowIndex = Schema27First(IIf(Phase = 0, "B", "MR"))
        Do While RowIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt SymbolId
            If Phase = 0 Then
                If Schema27Value(RowIndex, 2) = "reference" Then SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
                SymbolId = Schema27Number(RowIndex, 2)
            End If
            If SymbolId > 0 Then
                If SymbolId > UBound(ContractSymbols) Then FailureText = "manual swap binding is missing": Exit Do
                If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then
                    RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                End If
                Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
                If CanonicalId < 1 OrElse CanonicalId > UBound(ReferenceCounts) Then FailureText = "manual swap canonical binding is missing": Exit Do
                ReferenceCounts(CanonicalId) += 1
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If Len(FailureText) Then Exit For
    Next Phase
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount
    If Len(FailureText) = 0 AndAlso IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then FailureText = "manual swap assignment coverage is incomplete"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As Long Heads(), Tails(), NextStore()
    ReDim Heads(0 To Schema27RowCount), Tails(0 To Schema27RowCount), NextStore(0 To StoreCount)
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt StatementRow = Stores(Slot).Input.StatementRow
        If Heads(StatementRow) = 0 Then Heads(StatementRow) = CLng(Slot)
        If Tails(StatementRow) Then NextStore(Tails(StatementRow)) = CLng(Slot)
        Tails(StatementRow) = CLng(Slot)
    Next Slot
    Dim As ManualSwapCopy Older, Previous
    Dim As String PreviousDomain
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, StatementRow = Schema27First("ST")
    Do While StatementRow > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As String Domain = AssignmentSequenceDomain(StatementRow)
        Dim As LongInt Slot = Heads(StatementRow)
        WorkLeft -= Len(Domain)
        If Slot = 0 OrElse Domain <> PreviousDomain Then Older.StorageSlot = 0: Previous.StorageSlot = 0
        PreviousDomain = Domain
        Do While Slot > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As ManualSwapCopy Current
            If ManualSwapCopyInput(Stores(Slot), Nodes(), Slot, Current, WorkLeft, FailureText) = 0 Then
                Older.StorageSlot = 0: Previous.StorageSlot = 0
            Else
                If Older.StorageSlot AndAlso Previous.StorageSlot AndAlso _
                   Older.Source = Previous.Destination AndAlso Previous.Source = Current.Destination AndAlso _
                   Current.Source = Older.Destination AndAlso Older.Destination <> Older.Source AndAlso _
                   Older.Destination <> Previous.Source AndAlso Older.Source <> Previous.Source AndAlso _
                   ManualSwapTemporaryType(Older, Previous, Current) AndAlso _
                   Older.IsXor = 0 AndAlso Previous.IsXor = 0 AndAlso Current.IsXor = 0 AndAlso _
                   Previous.IsInitializer = 0 AndAlso Current.IsInitializer = 0 AndAlso Older.TemporaryId > 0 AndAlso _
                   ReferenceCounts(Older.TemporaryId) = IIf(Older.IsInitializer, 1, 2) AndAlso ManualSwapStable(Older, Previous, Current) Then
                    Dim As LongInt Attributes = ContractSymbols(Older.DestinationSymbol).Attributes
                    ' A local temporary must have no other source occurrences.
                    ' Reference/shared/static storage can remain observable outside
                    ' this procedure even when its source spelling is used twice.
                    If (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) AndAlso _
                       (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
                        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
                        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC)) = 0 Then
                        Dim As FormalSpanFinding Site
                        If SelfAssignmentSite(Stores(Slot), Site, WorkLeft, FailureText) = 0 Then Exit Do
                        WorkLeft -= Len(Site.Path) + SizeOf(FormalSpanFinding): If WorkLeft < 0 Then Exit Do
                        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        Pending(PendingCount) = Site: PendingCount += 1
                    End If
                End If
                If Older.StorageSlot AndAlso Previous.StorageSlot AndAlso Older.IsXor AndAlso Previous.IsXor AndAlso Current.IsXor AndAlso _
                   Older.Destination = Previous.Source AndAlso Older.Source = Previous.Destination AndAlso _
                   Older.Destination = Current.Destination AndAlso Older.Source = Current.Source AndAlso _
                   Older.TypeKey = Previous.TypeKey AndAlso Older.TypeKey = Current.TypeKey AndAlso _
                   Older.TypeKey = Older.SourceType AndAlso Older.ValueWidth = Older.SourceValueWidth AndAlso _
                   Older.ValueWidth = Previous.ValueWidth AndAlso Older.ValueWidth = Current.ValueWidth AndAlso ManualSwapStable(Older, Previous, Current) Then
                    Dim As FormalSpanFinding Site
                    If SelfAssignmentSite(Stores(Slot), Site, WorkLeft, FailureText) = 0 Then Exit Do
                    WorkLeft -= Len(Site.Path) + SizeOf(FormalSpanFinding): If WorkLeft < 0 Then Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    Pending(PendingCount) = Site: PendingCount += 1
                    Older.StorageSlot = 0: Previous.StorageSlot = 0
                End If
                Older = Previous: Previous = Current
            End If
            Slot = NextStore(Slot)
        Loop
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "manual swap traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-ASSIGN-002"
    Dim As String MessageText = "These compiler-selected assignments form a manual exchange; consider FreeBASIC SWAP after reviewing storage aliasing and any required temporary value."
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: manual swap publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "assignment", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_manual_swap_rules.bi
