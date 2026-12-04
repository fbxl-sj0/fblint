' Project: fb-linter enum bitmask policies
' File: fb_linter_suspicious_enum.bi
' Purpose: Review overlapping enum domains and suspicious bitmask literals.
' Responsibilities: Native enum values, original forms and atomic diagnostics.
' This file intentionally does NOT classify enum names or rewrite values.
#Ifndef FB_LINTER_SUSPICIOUS_ENUM_BI
#Define FB_LINTER_SUSPICIOUS_ENUM_BI

Const SUSPICIOUS_ENUM_WORK_LIMIT As LongInt = 64000000
Const SUSPICIOUS_ENUM_SITE_LIMIT As LongInt = 100000

Type SuspiciousEnumSummary
    GroupSlot As LongInt
    Count As LongInt
    NonPowerCount As LongInt
    MinimumValue As LongInt
    MaximumValue As LongInt
    MaximumSlot As LongInt
    PossibleBitmask As Integer
End Type

Type SuspiciousEnumFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Exact values and original initializer forms
' -------------------------------------------------------------------------

' Parser snapshots retain the original EX operation even after folding. A
' computed, grouped or explicitly cast value is not a bare integer literal.
Private Function SuspiciousEnumLiteral(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    If Schema27Find("EX", IdentityText) Then Return 0
    Return Schema27Value(Schema27Find("K", "expression", IdentityText, "numeric-literal-kind"), 4) = "integer"
End Function

Private Function SuspiciousEnumBits(ByVal Value As LongInt) As ULongInt
    Dim As ULongInt Bits = CULngInt(Value)
    Select Case ContractEnumBytes
    Case 4: Bits And= &HFFFFFFFFULL
    End Select
    Return Bits
End Function

Private Function SuspiciousEnumAllBits(ByVal Value As LongInt) As Integer
    Dim As ULongInt Bits = SuspiciousEnumBits(Value)
    If Bits = &HFFFFFFFFFFFFFFFFULL Then Return -1
    Return (Bits And (Bits + 1)) = 0
End Function

Private Function SuspiciousEnumIndex(Groups() As EnumDeclarationInput, ByVal GroupCount As LongInt, _
    Inputs() As EnumElementInput, Facts() As SuspiciousEnumSummary, Members() As Long, BadMembers() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Facts(0 To UBound(ContractSymbols))
    ReDim Members(0 To UBound(ContractSymbols))
    ReDim BadMembers(0 To UBound(Inputs))
    For GroupSlot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt EnumId = Schema27Number(Groups(GroupSlot).SymbolRow, 1)
        If EnumId < 1 OrElse EnumId > UBound(Facts) OrElse Facts(EnumId).GroupSlot > 0 Then
            FailureText = "suspicious enum group identity is inconsistent": Return 0
        End If
        With Facts(EnumId)
            .GroupSlot = GroupSlot: .Count = Groups(GroupSlot).Count
            For Ordinal As LongInt = 1 To .Count
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt Slot = Groups(GroupSlot).Offset + Ordinal
                Dim As LongInt SymbolId = Schema27Number(Inputs(Slot).SymbolRow, 1)
                Dim As LongInt CanonicalId = EnumCanonicalSymbolId(SymbolId)
                If SymbolId < 1 OrElse SymbolId > UBound(Members) OrElse Members(SymbolId) > 0 OrElse CanonicalId < 1 Then
                    FailureText = "suspicious enum member identity is inconsistent": Return 0
                End If
                Members(SymbolId) = CLng(Slot)
                Dim As String ValueText = EnumTargetValue(ContractSymbols(CanonicalId).ConstantKey)
                If Len(ValueText) = 0 Then FailureText = "suspicious enum member value is unavailable": Return 0
                Dim As LongInt Value = ValLng(ValueText)
                If Ordinal = 1 OrElse Value < .MinimumValue Then .MinimumValue = Value
                If Ordinal = 1 OrElse Value > .MaximumValue Then .MaximumValue = Value: .MaximumSlot = Slot
                If EnumValueIsSingleBit(ValueText) = 0 AndAlso _
                   (Inputs(Slot).ExplicitInitializer = 0 OrElse _
                    SuspiciousEnumLiteral(Inputs(Slot).InitializerRow, OriginHeads(), NextOrigins(), WorkLeft)) Then
                    BadMembers(Slot) = 1: .NonPowerCount += 1
                End If
            Next Ordinal
            If .Count > 0 Then
                ' Adding the small nonnegative span avoids signed max-min
                ' overflow for enum ranges spanning both signed endpoints.
                Dim As Integer ConsecutiveRange
                If .MinimumValue <= &H7FFFFFFFFFFFFFFFLL - (.Count - 1) Then _
                    ConsecutiveRange = (.MinimumValue + (.Count - 1) = .MaximumValue)
                Dim As Integer AllBitsMaximum
                If Inputs(.MaximumSlot).ExplicitInitializer Then
                    AllBitsMaximum = SuspiciousEnumAllBits(.MaximumValue) AndAlso _
                        SuspiciousEnumLiteral(Inputs(.MaximumSlot).InitializerRow, OriginHeads(), NextOrigins(), WorkLeft)
                End If
                .PossibleBitmask = (.NonPowerCount >= 1 AndAlso .NonPowerCount <= 2 AndAlso _
                    .NonPowerCount < .Count \ 2 AndAlso ConsecutiveRange = 0 AndAlso _
                    Not (.NonPowerCount = 1 AndAlso AllBitsMaximum))
            End If
        End With
    Next GroupSlot
    Return WorkLeft >= 0
End Function

Private Function SuspiciousEnumType(ByVal ExpressionRow As LongInt) As LongInt
    If ExpressionRow = 0 OrElse (Schema27Number(ExpressionRow, 12) And &H1FF) <> 10 Then Return 0
    Return Schema27Number(ExpressionRow, 14)
End Function

Private Function SuspiciousEnumInteger(ByVal ExpressionRow As LongInt) As Integer
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt Dtype = Schema27Number(ExpressionRow, 12)
    If (Dtype And &H1E0) <> 0 OrElse (Dtype And 31) = 10 Then Return 0
    Return Schema27Value(Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), LTrim(Str(Dtype And 31))), 3) = "integer"
End Function

' -------------------------------------------------------------------------
' Physical declaration and use sites, with one warning per affected declaration
' -------------------------------------------------------------------------

Private Sub SuspiciousEnumAppend(ByRef Site As FormalSpanFinding, ByRef MessageText As String, _
    Pending() As SuspiciousEnumFinding, ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    WorkLeft -= Len(Site.Path) + Len(MessageText) + 1
    If WorkLeft < 0 OrElse PendingCount >= SUSPICIOUS_ENUM_SITE_LIMIT Then
        FailureText = "suspicious enum finding budget exceeded": Exit Sub
    End If
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    Pending(PendingCount).Site = Site: Pending(PendingCount).MessageText = MessageText: PendingCount += 1
End Sub

Private Sub SuspiciousEnumUse(ByVal ExpressionRow As LongInt, ByVal EnumId As LongInt, ByRef UseSite As FormalSpanFinding, _
    Facts() As SuspiciousEnumSummary, Groups() As EnumDeclarationInput, Inputs() As EnumElementInput, _
    Members() As Long, BadMembers() As UByte, Locations() As Long, MacroRows() As Long, Warned() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, Pending() As SuspiciousEnumFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    If EnumId < 1 OrElse EnumId > UBound(Facts) Then FailureText = "suspicious enum use has no declaration": Exit Sub
    If Facts(EnumId).PossibleBitmask = 0 Then Exit Sub
    Dim As LongInt AtomRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    Dim As String IdentityText = Schema27Value(AtomRow, 1)
    Dim As LongInt SymbolId, MemberSlot
    If Schema27Find("EX", IdentityText) = 0 AndAlso _
       Schema27Value(Schema27Find("K", "expression", IdentityText, "constant-atom-kind"), 4) = "named-constant" Then
        SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "constant-symbol"), 4)
        If SymbolId > 0 AndAlso SymbolId <= UBound(Members) Then MemberSlot = Members(SymbolId)
    End If
    Dim As LongInt DeclarationRow, StatementRow
    Dim As String MessageText
    If MemberSlot > 0 Then
        If BadMembers(MemberSlot) = 0 Then Exit Sub
        DeclarationRow = Inputs(MemberSlot).SymbolRow: StatementRow = Inputs(MemberSlot).StatementRow
        MessageText = "Enum " + EnumQualifiedName(EnumId) + " resembles a bitmask, but member " + Schema27Value(DeclarationRow, 2) + _
            " is a nonzero non-power-of-two literal or automatic value."
    Else
        Dim As LongInt GroupSlot = Facts(EnumId).GroupSlot
        If GroupSlot < 1 Then FailureText = "suspicious enum use has no group": Exit Sub
        DeclarationRow = Groups(GroupSlot).SymbolRow: StatementRow = Groups(GroupSlot).StatementRow
        MessageText = "Enum " + EnumQualifiedName(EnumId) + " resembles a bitmask, but contains " + LTrim(Str(Facts(EnumId).NonPowerCount)) + _
            " nonzero non-power-of-two literal or automatic values."
    End If
    If Warned(DeclarationRow) Then Exit Sub
    Dim As AssignmentStorage Origin
    Origin.LocationRow = Locations(DeclarationRow): Origin.MacroOriginRow = MacroRows(DeclarationRow)
    If Origin.LocationRow = 0 AndAlso Origin.MacroOriginRow = 0 Then
        Dim As String StatementText = Schema27Value(StatementRow, 1)
        Origin.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
        Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementText, "start")
    End If
    Dim As FormalSpanFinding Site
    If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit Sub
    MessageText += " Used as a bitmask at " + UseSite.Path + ":" + LTrim(Str(UseSite.LineNumber)) + ":" + _
        LTrim(Str(UseSite.ColumnNumber)) + "; verify intentional composite values. No automatic renumbering."
    SuspiciousEnumAppend Site, MessageText, Pending(), PendingCount, WorkLeft, FailureText
    Warned(DeclarationRow) = 1
End Sub

' -------------------------------------------------------------------------
' Complete one model context before publishing findings
' -------------------------------------------------------------------------

Sub RunSuspiciousEnumChecks(ByRef RootPath As String)
    Const RuleId As String = "FBL-ENUM-008"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "enum") = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    Dim As String Capabilities(0 To 5) = {"enum-declaration-inputs", "parsed-expression-origins", "parsed-constant-symbols", _
        "parsed-expression-input-coverage", "parsed-numeric-literals", "source-assignment-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: complete suspicious enum inputs are unavailable for " + RootPath
                Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    If ContractEnumBytes <> 4 AndAlso ContractEnumBytes <> 8 Then
        RecordAnalysisFailure "fb-linter: suspicious enum target width is unsupported for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = SUSPICIOUS_ENUM_WORK_LIMIT, MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As AssignmentInput Assignments()
    Dim As LongInt GroupCount, InputCount, AssignmentCount
    If IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount) = 0 OrElse _
       IndexAssignmentInputs(Assignments(), AssignmentCount) = 0 Then
        RecordAnalysisFailure "fb-linter: suspicious enum declaration/assignment closure is incomplete for " + RootPath: Exit Sub
    End If
    Dim As SuspiciousEnumSummary Facts()
    Dim As Long Members(), CompoundSlots(), Locations(), MacroRows()
    Dim As UByte BadMembers(), Warned()
    Dim As String FailureText
    SuspiciousEnumIndex Groups(), GroupCount, Inputs(), Facts(), Members(), BadMembers(), OriginHeads(), NextOrigins(), WorkLeft, FailureText
    ReDim CompoundSlots(0 To MaxExpressionId)
    For Slot As LongInt = 1 To AssignmentCount
        Dim As String Payload = Schema27Value(Assignments(Slot).PropertyRow, 4)
        If FblintTsvField(Payload, 2) = "compound" Then
            Dim As LongInt LeftId = Schema27Number(Assignments(Slot).LeftRow, 1)
            If LeftId < 1 OrElse LeftId > MaxExpressionId OrElse CompoundSlots(LeftId) > 0 Then
                FailureText = "suspicious enum compound identity is inconsistent": Exit For
            End If
            CompoundSlots(LeftId) = CLng(Slot)
        End If
    Next Slot
    ReDim Locations(0 To Schema27RowCount): ReDim MacroRows(0 To Schema27RowCount): ReDim Warned(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1: BindingOrdinal += 1
        If Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
            If SymbolRow > 0 AndAlso Locations(SymbolRow) = 0 Then
                Locations(SymbolRow) = CLng(Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range"))
                MacroRows(SymbolRow) = CLng(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "range"))
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As SuspiciousEnumFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As String OperationText = Schema27Value(RowIndex, 3), IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso Schema20Choice(OperationText, "|or|add|") AndAlso _
           Schema27Value(ExpressionRow, 11) <> "overloaded" Then
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(RowIndex, 4)), RightRow = Schema27Find("E", Schema27Value(RowIndex, 5))
            Dim As LongInt LeftId = Schema27Number(LeftRow, 1), CompoundSlot
            If LeftId > 0 AndAlso LeftId <= MaxExpressionId Then CompoundSlot = CompoundSlots(LeftId)
            If CompoundSlot Then
                Dim As String Payload = Schema27Value(Assignments(CompoundSlot).PropertyRow, 4)
                If RightRow <> Assignments(CompoundSlot).RightRow OrElse FblintTsvField(Payload, 3) <> OperationText Then
                    FailureText = "suspicious enum compound operation is inconsistent": Exit Do
                End If
            End If
            Dim As LongInt LeftEnum = SuspiciousEnumType(LeftRow), RightEnum = SuspiciousEnumType(RightRow)
            Dim As Integer DifferentEnums = LeftEnum > 0 AndAlso RightEnum > 0 AndAlso _
                EnumCanonicalSymbolId(LeftEnum) <> EnumCanonicalSymbolId(RightEnum)
            Dim As Integer MixedEnums = DifferentEnums AndAlso OperationText = "or" AndAlso CompoundSlot = 0
            Dim As Integer StrictUse = Options.SuspiciousEnumStrict AndAlso (CompoundSlot > 0 OrElse _
                (DifferentEnums = 0 AndAlso LeftEnum > 0 AndAlso RightEnum > 0) OrElse _
                (LeftEnum > 0 AndAlso SuspiciousEnumInteger(RightRow)) OrElse _
                (RightEnum > 0 AndAlso SuspiciousEnumInteger(LeftRow)))
            If MixedEnums OrElse StrictUse Then
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", IdentityText), 3))
                If Schema27ParsedExpressionInputs(StatementRow) = 0 Then FailureText = "suspicious enum operation coverage is unavailable": Exit Do
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Schema27Find("LOC", "expression", IdentityText, "operator")
                Origin.MacroOriginRow = Schema27Find("MR", "expression", IdentityText, "operator")
                Dim As FormalSpanFinding UseSite
                If SelfAssignmentSite(Origin, UseSite, WorkLeft, FailureText) = 0 Then Exit Do
                If MixedEnums Then
                    If LeftEnum > UBound(Facts) OrElse RightEnum > UBound(Facts) OrElse _
                       Facts(LeftEnum).Count < 1 OrElse Facts(RightEnum).Count < 1 Then
                        FailureText = "suspicious enum operation lacks complete domains": Exit Do
                    End If
                    If Facts(LeftEnum).MaximumValue >= Facts(RightEnum).MinimumValue AndAlso _
                       Facts(RightEnum).MaximumValue >= Facts(LeftEnum).MinimumValue Then
                        Dim As String MessageText = "Or combines values from distinct enum types " + EnumQualifiedName(LeftEnum) + " and " + _
                            EnumQualifiedName(RightEnum) + " whose value ranges overlap; verify intentional bitmask composition. No automatic rewrite."
                        SuspiciousEnumAppend UseSite, MessageText, Pending(), PendingCount, WorkLeft, FailureText
                    End If
                ElseIf StrictUse Then
                    If CompoundSlot = 0 AndAlso LeftEnum > 0 Then _
                        SuspiciousEnumUse LeftRow, LeftEnum, UseSite, Facts(), Groups(), Inputs(), Members(), BadMembers(), Locations(), MacroRows(), _
                            Warned(), OriginHeads(), NextOrigins(), Pending(), PendingCount, WorkLeft, FailureText
                    If Len(FailureText) = 0 AndAlso RightEnum > 0 Then _
                        SuspiciousEnumUse RightRow, RightEnum, UseSite, Facts(), Groups(), Inputs(), Members(), BadMembers(), Locations(), MacroRows(), _
                            Warned(), OriginHeads(), NextOrigins(), Pending(), PendingCount, WorkLeft, FailureText
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "suspicious enum traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: suspicious enum publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "enum"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_suspicious_enum.bi
