' Project: fb-linter
' File: fb_linter_override_rules.bi
' Purpose: Enforce visibility policy on actual compiler-selected overrides.
' Responsibilities: Direction, method kinds, base-name exclusions and locations.
' This file intentionally does NOT guess overrides from spelling, invent
' restricted inheritance, or rewrite public interfaces automatically.
'
' FreeBASIC has one publicly inherited base. F records identify the actual
' overridden procedure even when the new declaration is not VIRTUAL. Access
' remains a property of the static declaration, independent of that slot.
' Regexes match the canonical base name, case-insensitively, using TRE's POSIX
' extended syntax. Destructors use Type.Destructor; operators Type.Operator.op.
' Each accepted root owns and frees its compiled regexes and suppression state.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_OVERRIDE_RULES_BI
#Define FB_LINTER_OVERRIDE_RULES_BI

Const OVERRIDE_MAX_PATTERN_CHARS As Integer = 16384
Const OVERRIDE_MAX_PATTERNS As Integer = 128
Const OVERRIDE_MAX_WORK As LongInt = 1000000

Type OverrideIgnoredPattern
    Compiled As regex_t
    Ready As Integer
    SourceText As String
End Type

Sub OverrideFreePatterns(Patterns() As OverrideIgnoredPattern, ByVal Count As Integer)
    For Index As Integer = 0 To Count - 1
        If Patterns(Index).Ready Then tre_regfree @Patterns(Index).Compiled
        Patterns(Index).Ready = 0
    Next Index
    Erase Patterns
End Sub

Function OverrideCompilePatterns(ByRef PatternList As String, Patterns() As OverrideIgnoredPattern, _
    ByRef Count As Integer, ByRef ErrorText As String) As Integer

    Dim As Integer StartPosition = 1, Separator, EndPosition, CompileResult
    Dim As String PatternText
    Count = 0
    ErrorText = ""
    ReDim Patterns(0 To OVERRIDE_MAX_PATTERNS - 1) As OverrideIgnoredPattern
    If Len(PatternList) > OVERRIDE_MAX_PATTERN_CHARS Then
        ErrorText = "exceeds the 16384-character pattern-list bound"
    Else
        Do While StartPosition <= Len(PatternList)
            Separator = InStr(StartPosition, PatternList, ";")
            EndPosition = IIf(Separator > 0, Separator, Len(PatternList) + 1)
            PatternText = Trim(Mid(PatternList, StartPosition, EndPosition - StartPosition))
            If Len(PatternText) Then
                If Count >= OVERRIDE_MAX_PATTERNS Then
                    ErrorText = "exceeds the 128-pattern bound"
                    Exit Do
                End If
                CompileResult = tre_regcomp(@Patterns(Count).Compiled, StrPtr(PatternText), REG_EXTENDED Or REG_ICASE)
                If CompileResult <> REG_OK Then
                    ErrorText = "contains an invalid POSIX extended regular expression"
                    Exit Do
                End If
                Patterns(Count).Ready = -1
                Patterns(Count).SourceText = PatternText
                Count += 1
            End If
            StartPosition = EndPosition + 1
        Loop
    End If
    If Len(ErrorText) Then
        OverrideFreePatterns Patterns(), Count
        Count = 0
        Return 0
    End If
    Return -1
End Function

Function OverrideQualifiedName(ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As String
    Dim As String Result = ContractSymbols(ProcedureId).NameText, PartText
    Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId, Visits
    If ContractSymbols(ProcedureId).ProcedureKind = "destructor" Then Result = "Destructor"
    If ContractSymbols(ProcedureId).ProcedureKind = "operator" Then _
        Result = "Operator." + ContractSymbols(ProcedureId).OperatorText
    Do While OwnerId > 0
        WorkLeft -= 1
        Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) OrElse OwnerId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return ""
        End If
        PartText = ContractSymbols(OwnerId).NameText
        If Len(PartText) Then Result = PartText + "." + Result
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    Return Result
End Function

Function OverrideBaseIgnored(ByRef QualifiedName As String, Patterns() As OverrideIgnoredPattern, _
    ByVal Count As Integer, ByRef WorkLeft As LongInt) As Integer

    Dim As Integer MatchResult
    For Index As Integer = 0 To Count - 1
        WorkLeft -= Len(QualifiedName) + Len(Patterns(Index).SourceText) + 1
        If WorkLeft < 0 Then Return 0
        MatchResult = tre_regnexec(@Patterns(Index).Compiled, StrPtr(QualifiedName), Len(QualifiedName), 0, 0, 0)
        If MatchResult = REG_OK Then Return -1
        If MatchResult <> REG_NOMATCH Then
            WorkLeft = -1
            Return 0
        End If
    Next Index
    Return 0
End Function

Function OverrideVisibilityRank(ByRef VisibilityText As String) As Integer
    Select Case VisibilityText
    Case "private": Return 1
    Case "protected": Return 2
    Case "public": Return 3
    End Select
    Return 0
End Function

Sub RunOverrideVisibilityChecks(ByRef RootPath As String)
    Dim As OverrideIgnoredPattern Patterns(Any)
    Dim As Integer PatternCount, BaseRank, DerivedRank
    Dim As LongInt BaseId, WorkLeft = OVERRIDE_MAX_WORK
    Dim As String ErrorText, QualifiedName, MessageText
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-API-016", "api") = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If OverrideCompilePatterns(Options.OverrideIgnoredFunctions, Patterns(), PatternCount, ErrorText) = 0 Then
        RecordAnalysisFailure "fb-linter: override regex configuration " + ErrorText
        Exit Sub
    End If
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractSymbols(ProcedureId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" Then Continue For
            Select Case .ProcedureKind
            Case "sub", "function", "property-get", "property-set"
            Case "destructor"
                If Options.OverrideCheckDestructors = 0 Then Continue For
            Case "operator"
                If Options.OverrideCheckOperators = 0 Then Continue For
            Case Else
                Continue For
            End Select
            BaseId = .OverrideId
            If BaseId < 1 OrElse BaseId > UBound(ContractSymbols) Then Continue For
            If .VirtualSlot < 2 OrElse .VirtualSlot <> ContractSymbols(BaseId).VirtualSlot Then Continue For
            BaseRank = OverrideVisibilityRank(ContractSymbols(BaseId).VisibilityText)
            DerivedRank = OverrideVisibilityRank(.VisibilityText)
            If BaseRank = 0 OrElse DerivedRank = 0 OrElse BaseRank = DerivedRank Then Continue For
            If Options.OverrideVisibilityChange = "widening" AndAlso DerivedRank < BaseRank Then Continue For
            If Options.OverrideVisibilityChange = "narrowing" AndAlso DerivedRank > BaseRank Then Continue For
            QualifiedName = OverrideQualifiedName(BaseId, WorkLeft)
            If OverrideBaseIgnored(QualifiedName, Patterns(), PatternCount, WorkLeft) Then Continue For
            If WorkLeft < 0 Then Exit For
            MessageText = "Override changes inherited method visibility from " + _
                ContractSymbols(BaseId).VisibilityText + " to " + .VisibilityText + _
                "; access is checked through the caller's static type while virtual dispatch remains unchanged. " + _
                "The overridden declaration is " + QualifiedName + "."
        End With
        DispatchReportDeclaration RootPath, ProcedureId, "FBL-API-016", MessageText, "api"
    Next ProcedureId
    OverrideFreePatterns Patterns(), PatternCount
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: override visibility analysis exceeded its regex/ownership/work bound for " + RootPath
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_override_rules.bi
