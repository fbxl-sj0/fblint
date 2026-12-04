' Project: fb-linter compiler-owned Boolean API policies
' File: fb_linter_boolean_api.bi
' Purpose: Review Boolean formals, literal defaults and literal call arguments.
' Responsibilities: Independent propositions, original ownership and verified sites.
' This file intentionally does NOT parse signatures, infer indirect targets or rewrite APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_API_BI
#Define FB_LINTER_BOOLEAN_API_BI
#Include Once "fb_linter_semantic_native_calls.bi"

Const BOOLEAN_API_WORK_LIMIT As LongInt = 8000000

Type BooleanApiBinding
    KeyText As String
    Ordinal As LongInt
    NextSlot As LongInt
End Type

Type BooleanApiEvidence
    BindingHeads(0 To SCHEMA27_HASH_SIZE - 1) As LongInt
    Bindings(Any) As BooleanApiBinding
    SourceExpressions(Any) As LongInt
    DefaultRoots(Any) As LongInt
End Type

' -------------------------------------------------------------------------
' Exact policy configuration and literal identity
' -------------------------------------------------------------------------

Function ParseBooleanAllowedCalls(ByRef OptionName As String, ByRef ValueText As String) As String
    If Len(ValueText) > DENIED_API_MAX_CHARS Then
        Print "fb-linter: "; OptionName; " exceeds the supported list size": End 2
    End If
    Dim As String Result
    Dim As Integer First = 1, EntryCount
    For Position As Integer = 1 To Len(ValueText) + 1
        If Position <= Len(ValueText) AndAlso Mid(ValueText, Position, 1) <> ";" Then Continue For
        Dim As String ItemText = UCase(Trim(Mid(ValueText, First, Position - First)))
        First = Position + 1
        If Len(ItemText) = 0 Then Continue For
        EntryCount += 1
        If EntryCount > DENIED_API_MAX_ENTRIES OrElse DeniedApiPath(ItemText) = 0 Then
            Print "fb-linter: "; OptionName; " expects at most 128 qualified procedure names": End 2
        End If
        If Len(Result) Then Result += ";"
        Result += ItemText
    Next Position
    Return Result
End Function

Function BooleanApiBindingKey(ByVal RowIndex As LongInt, ByVal IsExpression As Integer) As String
    Dim As Integer FirstField = IIf(IsExpression, 3, 4)
    Dim As String Coordinates
    For FieldIndex As Integer = FirstField + 1 To FirstField + 4
        Coordinates += Schema27Value(RowIndex, FieldIndex) + ":"
    Next FieldIndex
    Return Schema27Key("boolean-binding", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), _
        Schema27Value(RowIndex, FirstField), Coordinates)
End Function

Function BooleanApiBuildEvidence(ByRef Calls As SemanticCallIndex, ByRef Evidence As BooleanApiEvidence, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Evidence.Bindings(0 To Schema27Count("B"))
    ReDim Evidence.SourceExpressions(0 To Calls.NodeCount)
    ReDim Evidence.DefaultRoots(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("B"), Ordinal, BindingCount
    Do While RowIndex > 0
        WorkLeft -= 1: Ordinal += 1
        If WorkLeft < 0 Then FailureText = "Boolean binding budget exceeded": Return 0
        Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 1))
        Dim As String SymbolName = Schema27Value(SymbolRow, 2)
        ' TRUE/FALSE are compiler constants, not language literal AST nodes.
        ' A user constant with that spelling, or a folded Boolean expression,
        ' cannot establish this proposition. Binding identity supplies the proof.
        If Schema27Value(RowIndex, 2) = "reference" AndAlso Schema27Value(SymbolRow, 3) = "constant" AndAlso _
           Schema27Value(SymbolRow, 5) = "boolean" AndAlso Schema27Value(SymbolRow, 18) = "compiler" AndAlso _
           Schema20Choice(SymbolName, "|TRUE|FALSE|__TRUE|__FALSE|") Then
            BindingCount += 1
            With Evidence.Bindings(BindingCount)
                .KeyText = BooleanApiBindingKey(RowIndex, 0): .Ordinal = Ordinal
                Dim As Integer Bucket = Schema27Bucket(.KeyText)
                .NextSlot = Evidence.BindingHeads(Bucket): Evidence.BindingHeads(Bucket) = BindingCount
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "Boolean expression ownership budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "node" AndAlso _
           Schema27Value(RowIndex, 5) = "default-initializer" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2), NodeId = Schema27Number(RowIndex, 4)
            If SymbolId < 1 OrElse SymbolId > UBound(Evidence.DefaultRoots) OrElse _
               (Evidence.DefaultRoots(SymbolId) > 0 AndAlso Evidence.DefaultRoots(SymbolId) <> NodeId) Then
                FailureText = "Boolean original default ownership is inconsistent": Return 0
            End If
            Evidence.DefaultRoots(SymbolId) = NodeId
        End If
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt Slot = Calls.RowToNode(NodeRow), ExpressionId = Schema27Number(RowIndex, 4)
            If Slot > 0 AndAlso ExpressionId > Evidence.SourceExpressions(Slot) Then
                ' Parser expression IDs are postorder: grouping, casts and folded
                ' operations follow their operands. Retain the final original
                ' observation, not a literal child whose storage was reused.
                Evidence.SourceExpressions(Slot) = ExpressionId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' The first argument in a multi-argument call can have a parser observation
' beginning at the call's opening parenthesis, without an EX group. Its
' parsed-expression-source predecessor owns the actual expression. Accept
' only an unchanged value/type and a source prefix consisting of that one
' delimiter plus lexer trivia. Never follow folding provenance as equality.
Function BooleanApiInputObservation(ByRef Fact As SemanticExpressionFact, ByRef Original As SemanticExpressionFact, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticExpressionUngroup(Fact, Original, WorkLeft) = 0 Then Return 0
    Do While Original.OperatorRow = 0 AndAlso Original.ClassId = 16
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Original, Previous) = 0 Then Exit Do
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "Boolean input observation budget exceeded": Return 0
        If SemanticExpressionSameType(Original, Previous) = 0 OrElse Original.ClassId <> Previous.ClassId OrElse _
           Original.ValueRow = 0 OrElse Previous.ValueRow = 0 OrElse Original.ValueKind <> Previous.ValueKind OrElse _
           Original.ValueText <> Previous.ValueText Then Exit Do
        Dim As SemanticExpressionOrigin ParentOrigin, ChildOrigin
        If SemanticExpressionGetOrigin(Original, ParentOrigin, WorkLeft) = 0 OrElse _
           SemanticExpressionGetOrigin(Previous, ChildOrigin, WorkLeft) = 0 Then Exit Do
        If ParentOrigin.HasPhysicalRange = 0 OrElse ChildOrigin.HasPhysicalRange = 0 OrElse _
           ParentOrigin.SourceRow <> ChildOrigin.SourceRow OrElse ParentOrigin.EndByte <> ChildOrigin.EndByte OrElse _
           ParentOrigin.StartByte >= ChildOrigin.StartByte Then Exit Do
        Dim As Integer FileSlot = 1
        Do While FileSlot <= FileCount AndAlso VerifiedFiles(FileSlot) <> ParentOrigin.FileRow
            WorkLeft -= 1: FileSlot += 1
        Loop
        Dim As LongInt PrefixBytes = ChildOrigin.StartByte - ParentOrigin.StartByte
        If FileSlot > FileCount OrElse ParentOrigin.StartByte < 0 OrElse ChildOrigin.StartByte > Len(SourceBytes(FileSlot)) OrElse _
           PrefixBytes > WorkLeft Then
            FailureText = "Boolean input source prefix is unavailable": Return 0
        End If
        WorkLeft -= PrefixBytes
        Dim As String PrefixText = Mid(SourceBytes(FileSlot), CInt(ParentOrigin.StartByte + 1), CInt(PrefixBytes))
        Dim As String Marker, DecodedText
        Select Case Schema27Value(ParentOrigin.FileRow, 5)
        Case "utf-16le": Marker = Chr(255, 254)
        Case "utf-16be": Marker = Chr(254, 255)
        Case "utf-32le": Marker = Chr(255, 254, 0, 0)
        Case "utf-32be": Marker = Chr(0, 0, 254, 255)
        End Select
        If Len(Marker) Then
            PrefixText = Marker + PrefixText
            If SourceUnicodeDecodeWide(PrefixText, DecodedText, FailureText) = 0 Then Return 0
            PrefixText = DecodedText
        End If
        Dim As LongInt Position = 1
        Dim As Integer DelimiterCount
        Do While Position <= Len(PrefixText)
            If FblintSemanticHeaderSkipTrivia(PrefixText, Len(PrefixText), Position) = 0 Then
                DelimiterCount = -1: Exit Do
            End If
            If Position > Len(PrefixText) Then Exit Do
            Dim As String CharacterText = Mid(PrefixText, Position, 1)
            If CharacterText = "(" Then
                DelimiterCount += 1
            ElseIf CharacterText <> "_" Then
                DelimiterCount = -1: Exit Do
            End If
            Position += 1
        Loop
        If DelimiterCount <> 1 Then Exit Do
        If SemanticExpressionUngroup(Previous, Original, WorkLeft) = 0 Then Return 0
    Loop
    Return -1
End Function

Function BooleanApiLiteral(ByRef Fact As SemanticExpressionFact, ByRef Evidence As BooleanApiEvidence, _
    ByRef BindingOrdinal As LongInt, SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    BindingOrdinal = 0
    Dim As SemanticExpressionFact Original
    If BooleanApiInputObservation(Fact, Original, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
        FailureText = "Boolean original expression is unavailable": Return 0
    End If
    If Original.ClassId <> 16 OrElse Original.Primitive <> "boolean" OrElse _
       Original.PointerDepth <> 0 OrElse Original.OperatorRow > 0 Then Return -1
    Dim As String KeyText = BooleanApiBindingKey(Original.RowIndex, -1)
    Dim As LongInt Slot = Evidence.BindingHeads(Schema27Bucket(KeyText))
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "Boolean literal binding budget exceeded": Return 0
        If Evidence.Bindings(Slot).KeyText = KeyText Then
            If BindingOrdinal > 0 Then
                FailureText = "Boolean literal has ambiguous original bindings": Return 0
            End If
            BindingOrdinal = Evidence.Bindings(Slot).Ordinal
        End If
        Slot = Evidence.Bindings(Slot).NextSlot
    Loop
    Return -1
End Function

' Defaults are retained TYPEINI trees even when the original parameter has
' been replaced during prototype/body merging. Traverse only that owned tree.
' The newest original observation is the complete default, not its operands.
Function BooleanApiDefault(ByVal SymbolId As LongInt, ByRef Calls As SemanticCallIndex, _
    ByRef Evidence As BooleanApiEvidence, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(Evidence.DefaultRoots) Then
        FailureText = "Boolean original default identity is invalid": Return 0
    End If
    If Evidence.DefaultRoots(SymbolId) = 0 Then Return -1
    Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(Evidence.DefaultRoots(SymbolId))))
    Dim As LongInt Stack(Any), Count = 1, ExpressionId
    ReDim Stack(0 To Calls.NodeCount)
    Stack(0) = Calls.RowToNode(NodeRow)
    Do While Count > 0
        WorkLeft -= 1: Count -= 1
        Dim As LongInt Slot = Stack(Count)
        If WorkLeft < 0 OrElse Slot < 1 OrElse Slot > Calls.NodeCount Then
            FailureText = "Boolean default ownership is unavailable": Return 0
        End If
        If Evidence.SourceExpressions(Slot) > ExpressionId Then ExpressionId = Evidence.SourceExpressions(Slot)
        With Calls.Nodes(Slot)
            If .LeftSlot > 0 Then Stack(Count) = .LeftSlot: Count += 1
            If .RightSlot > 0 Then Stack(Count) = .RightSlot: Count += 1
        End With
    Loop
    If ExpressionId > 0 AndAlso SemanticExpressionRead(ExpressionId, Fact) = 0 Then
        FailureText = "Boolean default original expression is unavailable": Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Source-verified publication sites
' -------------------------------------------------------------------------

Function BooleanApiSite(ByVal LocationRow As LongInt, ByVal MacroRow As LongInt, ByRef NameText As String, _
    ByVal Slot As Integer, Pending() As FormalSpanFinding, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Pending(Slot).NameText = UCase(NameText)
    If MacroRow > 0 Then
        If DeniedApiMacroSite(Schema27Number(MacroRow, 3), LocationRow, Pending(Slot).NameText, _
           WorkLeft, FailureText, -1) = 0 Then Return 0
    End If
    Return DeniedNameAtLocation(LocationRow, Slot, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

Sub RunBooleanApiChecks(ByRef RootPath As String)
    If SemanticBooleanApiRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: Boolean API policies require complete compiler ownership for " + RootPath: Exit Sub
    End If
    If UBound(ContractSymbols) > DEFAULT_DECLARATION_SYMBOL_LIMIT Then
        RecordAnalysisFailure "fb-linter: Boolean API identity limit exceeded for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 1 To 4
            Dim As String FeatureText
            Select Case FeatureIndex
            Case 1
                If RuleIsEnabled("FBL-API-009", "api") = 0 AndAlso RuleIsEnabled("FBL-API-010", "api") = 0 Then Continue For
                FeatureText = "formal-parameter-spans"
            Case 2: FeatureText = "macro-reference-origins"
            Case 3
                If RuleIsEnabled("FBL-API-008", "api") = 0 Then Continue For
                FeatureText = "selected-call-argument-inputs"
            Case 4
                If RuleIsEnabled("FBL-API-008", "api") = 0 AndAlso RuleIsEnabled("FBL-API-010", "api") = 0 Then Continue For
                FeatureText = "parsed-expression-origins"
            End Select
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), FeatureText), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: Boolean API receipt " + FeatureText + " is unavailable for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = BOOLEAN_API_WORK_LIMIT, ByteCount
    Dim As SemanticCallIndex Calls
    Dim As BooleanApiEvidence Evidence
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       BooleanApiBuildEvidence(Calls, Evidence, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt Aliases(Any)
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "Boolean canonical ownership budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), CanonicalId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(Aliases) OrElse CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then
                FailureText = "Boolean canonical identity is invalid": Exit Do
            End If
            Aliases(OriginalId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Rules(Any), Messages(Any), SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    ReDim Pending(0 To Schema27Count("S") * 2 + Calls.NodeCount)
    ReDim Rules(0 To UBound(Pending)): ReDim Messages(0 To UBound(Pending))
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) = 0 AndAlso (RuleIsEnabled("FBL-API-009", "api") OrElse RuleIsEnabled("FBL-API-010", "api")) Then
        UniqueFormalModeReceipts WorkLeft, FailureText
    End If

    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "Boolean formal policy budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "formal-span-kind" Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        Dim As String SymbolText = Schema27Value(RowIndex, 2)
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 2), SymbolRow = Schema27Find("S", SymbolText)
        Dim As LongInt AcceptedMode = Schema27Number(Schema27Find("K", "symbol", SymbolText, "formal-accepted-mode"), 4)
        If Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse AcceptedMode < 1 OrElse AcceptedMode > 4 Then
            FailureText = "Boolean original formal passing receipt is unavailable": Exit Do
        End If
        ' An ellipsis is not a typed positional formal and cannot have a
        ' default. Its ANY/sentinel type need not have a native type receipt.
        If AcceptedMode = 4 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt OwnerId = DeniedApiCanonical(Schema27Number(SymbolRow, 11), Aliases(), WorkLeft)
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse WorkLeft < 0 Then
            FailureText = "Boolean formal owner is invalid": Exit Do
        End If
        With ContractSymbols(OwnerId)
            ' An actual override must preserve its inherited interface. A base
            ' virtual declaration remains a new API and is not an override.
            If .ProcedureKind = "procedure-pointer" OrElse .ProcedureKind = "operator" OrElse .OverrideId > 0 OrElse _
               .ProcedureKind = "property-set" Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
        End With
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", SymbolText, "value")
        If TypeRow = 0 Then
            Dim As LongInt CanonicalId = DeniedApiCanonical(SymbolId, Aliases(), WorkLeft)
            If CanonicalId > 0 AndAlso WorkLeft >= 0 Then TypeRow = Schema27Find("NT", "symbol", LTrim(Str(CanonicalId)), "value")
        End If
        If TypeRow = 0 Then FailureText = "Boolean original formal type is unavailable: " + SymbolText: Exit Do
        Dim As Integer IsBoolean = (Schema27Value(TypeRow, 4) = "boolean" AndAlso Schema27Number(TypeRow, 6) = 0 AndAlso _
            (AcceptedMode = 1 OrElse AcceptedMode = 2))
        Dim As LongInt BindingOrdinal
        Dim As SemanticExpressionFact DefaultFact
        If RuleIsEnabled("FBL-API-010", "api") Then
            If BooleanApiDefault(SymbolId, Calls, Evidence, DefaultFact, WorkLeft, FailureText) = 0 Then Exit Do
            If DefaultFact.Identity > 0 AndAlso BooleanApiLiteral(DefaultFact, Evidence, BindingOrdinal, _
               SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
        End If
        If (RuleIsEnabled("FBL-API-009", "api") AndAlso IsBoolean) OrElse BindingOrdinal > 0 Then
            Dim As String DeclarationText = Schema27Value(Schema27Find("K", "symbol", SymbolText, "formal-declaration"), 4)
            Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", DeclarationText, "range")
            Dim As LongInt MacroRow = Schema27Find("MR", "symbol", SymbolText, "formal-name")
            Dim As String NameText = Schema27Value(Schema27Find("K", "symbol", SymbolText, "declaration-name"), 4)
            If Len(NameText) = 0 Then
                Select Case Schema27Number(Schema27Find("K", "symbol", SymbolText, "formal-written-mode"), 4)
                Case 1: NameText = "BYVAL"
                Case 2: NameText = "BYREF"
                Case Else: NameText = "AS"
                End Select
            End If
            If BooleanApiSite(LocationRow, MacroRow, NameText, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
               FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If RuleIsEnabled("FBL-API-009", "api") AndAlso IsBoolean Then
                Rules(PendingCount) = "FBL-API-009"
                Messages(PendingCount) = "Compiler-confirmed scalar Boolean positional parameter; consider an enum or separate operation when its meaning is unclear. FreeBASIC has no named-argument call syntax."
                PendingCount += 1
            End If
            If BindingOrdinal > 0 Then
                If BooleanApiSite(LocationRow, MacroRow, NameText, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                   FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Rules(PendingCount) = "FBL-API-010"
                Messages(PendingCount) = "Compiler-bound Boolean literal default on a positional parameter, independently of its declared type; consider an enum or separate operation."
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    If RuleIsEnabled("FBL-API-008", "api") Then
        For CallSlot As LongInt = 1 To Calls.NodeCount
            If Len(FailureText) Then Exit For
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "Boolean call policy budget exceeded": Exit For
            Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
            If Schema27Number(CallRow, 4) <> 9 Then Continue For
            Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
                FailureText = "Boolean selected callee is unavailable": Exit For
            End If
            With ContractSymbols(ProcedureId)
                If .ProcedureKind = "operator" OrElse .ProcedureKind = "property-set" OrElse _
                   (.ProcedureKind <> "procedure-pointer" AndAlso .OriginText <> "source") Then Continue For
            End With
            Dim As String QualifiedName
            If Len(Options.BooleanAllowedCalls) AndAlso DeniedApiQualifiedName(ProcedureId, QualifiedName, WorkLeft) Then
                If InStr(";" + Options.BooleanAllowedCalls + ";", ";" + QualifiedName + ";") Then Continue For
            End If
            Dim As LongInt ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
            Do While ArgumentSlot > 0
                WorkLeft -= 1
                Dim As LongInt ArgumentRow = Calls.Nodes(ArgumentSlot).RowIndex
                If WorkLeft < 0 OrElse Schema27Number(ArgumentRow, 4) <> 22 Then
                    FailureText = "Boolean argument ownership is inconsistent": Exit Do
                End If
                Dim As String ArgumentText = Schema27Value(ArgumentRow, 1)
                Dim As LongInt InputRow = Schema27Find("K", "node", ArgumentText, "call-argument-expression")
                If InputRow > 0 AndAlso Schema27Property(ArgumentText, "default-argument") = "0" Then
                    Dim As SemanticExpressionFact ArgumentFact
                    Dim As LongInt BindingOrdinal
                    If SemanticCallArgumentInput(Schema27Number(ArgumentRow, 1), ArgumentFact) = 0 OrElse _
                       BooleanApiLiteral(ArgumentFact, Evidence, BindingOrdinal, SourceBytes(), VerifiedFiles(), _
                           FileCount, WorkLeft, FailureText) = 0 Then
                        If Len(FailureText) = 0 Then FailureText = "Boolean original call argument is unavailable"
                        Exit Do
                    End If
                    If BindingOrdinal > 0 Then
                        Dim As String BindingText = LTrim(Str(BindingOrdinal))
                        Dim As LongInt LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
                        Dim As LongInt MacroRow = Schema27Find("MR", "binding", BindingText, "name")
                        Dim As LongInt BindingRow = Schema27Find("B", BindingText)
                        Dim As String NameText = Schema27Value(Schema27Find("T", Schema27Value(BindingRow, 1)), 2)
                        If BooleanApiSite(LocationRow, MacroRow, NameText, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                           FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        Rules(PendingCount) = "FBL-API-008"
                        Messages(PendingCount) = "Boolean literal supplied positionally to a compiler-selected call, independently of the formal type; consider an enum or separate operation. FreeBASIC has no named-argument call syntax."
                        PendingCount += 1
                    End If
                End If
                ArgumentSlot = Calls.Nodes(ArgumentSlot).RightSlot
            Loop
        Next CallSlot
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: Boolean API publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, Rules(Slot), Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_boolean_api.bi
