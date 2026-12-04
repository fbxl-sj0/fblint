' Project: fb-linter semantic model reader
' File: fb_linter_semantic_constants.bi
' Purpose: Retain physical expression values, operators and numeric bindings.
' Responsibilities: Bounded root/header indexes and exact compiler-fact queries.
' This file intentionally does NOT evaluate source or infer control flow.
'
' Schema 20 attaches C values to E identities after compiler folding. Keep
' all physical E shapes, not just constants: conflicting exports at one
' range must veto a query rather than letting a constant child win.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_CONSTANTS_BI
#Define FB_LINTER_SEMANTIC_CONSTANTS_BI

#Include Once "fb_linter_semantic_producer.bi"

Const CEXPR_HASH_SIZE As Integer = 8191
Const CEXPR_MAX_FILES As Integer = 5000
Const CEXPR_MAX_VALUE_CHARS As LongInt = 16777216

' -------------------------------------------------------------------------
' Per-root ownership and bounded physical fact tables
' -------------------------------------------------------------------------

Type ConstantExpressionSource
    SourcePath As String
    PathKey As String
    HashNext As Integer
End Type

Type ConstantExpressionFact
    Identity As LongInt
    SourceIndex As Integer
    StartLine As LongInt
    StartColumn As LongInt
    EndLine As LongInt
    EndColumn As LongInt
    NodeClass As LongInt
    OperatorCode As LongInt
    ConceptOperator As String
    OperatorKind As String
    DataTypeId As LongInt
    SymbolId As LongInt
    SubTypeId As LongInt
    ValueKind As String
    ValueText As String
    IdentityNext As LongInt
    RangeNext As LongInt
    LineNext As LongInt
End Type

Type ConstantOperationFact
    SourceIndex As Integer
    StartLine As LongInt
    StartColumn As LongInt
    EndLine As LongInt
    EndColumn As LongInt
    OperatorText As String
    OperatorKind As String
    RangeNext As LongInt
    LineNext As LongInt
End Type

Type ConstantNumericBinding
    SourceIndex As Integer
    StartLine As LongInt
    StartColumn As LongInt
    EndLine As LongInt
    EndColumn As LongInt
    SymbolId As LongInt
    IsReference As Integer
    RangeNext As LongInt
End Type

' This single-threaded cache owns one compiling root and its physical headers.
' Reset before validation/launch so a failed next root cannot reuse old facts.
Dim Shared ConstantExpressionSources() As ConstantExpressionSource
Dim Shared ConstantExpressionFacts() As ConstantExpressionFact
Dim Shared ConstantExpressionSourceHeads() As Integer
Dim Shared ConstantExpressionIdentityHeads() As LongInt
Dim Shared ConstantExpressionRangeHeads() As LongInt
Dim Shared ConstantExpressionLineHeads() As LongInt
Dim Shared As Integer ConstantExpressionSourceCount
Dim Shared As LongInt ConstantExpressionFactCount
Dim Shared As Integer ConstantExpressionFactsComplete
' The bidi consumer can reject an unvalued literal without discarding other
' consumers' successfully retained constant facts. Reset with each root export.
Dim Shared As Integer BidiSemanticCoverageComplete
Dim Shared As String ConstantExpressionDialect
Dim Shared ConstantOperationFacts() As ConstantOperationFact
Dim Shared ConstantOperationRangeHeads() As LongInt
Dim Shared ConstantOperationLineHeads() As LongInt
Dim Shared As LongInt ConstantOperationFactCount
Dim Shared ConstantNumericBindings() As ConstantNumericBinding
Dim Shared ConstantNumericBindingHeads() As LongInt
Dim Shared As LongInt ConstantNumericBindingCount
Dim Shared ConstantNumericTypeBytes(0 To 26) As LongInt
Dim Shared ConstantNumericTypeClasses(0 To 26) As String
Dim Shared ConstantNumericTypeSigned(0 To 26) As Integer
Dim Shared ConstantNumericTypeNames(0 To 26) As String
Dim Shared AssignmentArrayDimensions() As Integer

Function SemanticAssignmentRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-ASSIGN-001", "assignment") OrElse RuleIsEnabled("FBL-ASSIGN-005", "assignment") OrElse _
        RuleIsEnabled("FBL-ASSIGN-003", "assignment") OrElse RuleIsEnabled("FBL-ASSIGN-004", "assignment"))
End Function

Function SemanticArithmeticRulesEnabled() As Integer
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-057", "num") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-055", "num") Then Return -1
    Return (RuleIsEnabled("FBL-NUM-017", "num") OrElse _
        RuleIsEnabled("FBL-NUM-033", "num") OrElse _
        (SelectedRuleCount > 0 AndAlso _
         (RuleIsEnabled("FBL-NUM-027", "num") OrElse RuleIsEnabled("FBL-NUM-032", "num") OrElse _
          RuleIsEnabled("FBL-NUM-039", "num"))))
End Function

Function SemanticCaseRulesEnabled() As Integer
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-CASE-013", "case") OrElse _
        RuleIsEnabled("FBL-CASE-014", "case")) Then Return -1
    Return (((Options.EnableStrict OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL600", "control-flow")) OrElse _
        RuleIsEnabled("FBL-CASE-001", "case") OrElse RuleIsEnabled("FBL-CASE-002", "case") OrElse _
        RuleIsEnabled("FBL-CASE-003", "case") OrElse RuleIsEnabled("FBL-CASE-004", "case") OrElse _
        RuleIsEnabled("FBL-CASE-005", "case") OrElse RuleIsEnabled("FBL-CASE-006", "case") OrElse _
        RuleIsEnabled("FBL-CASE-011", "case") OrElse _
        (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-CASE-008", "case") OrElse _
            RuleIsEnabled("FBL-CASE-012", "case"))))
End Function

Function SemanticConversionRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-NUM-037", "num") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-024", "num")))
End Function

Function SemanticDeclarationTypeRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL104", "readability") OrElse RuleIsEnabled("FBL-DECL-001", "decl") OrElse _
        RuleIsEnabled("FBL-DECL-002", "decl") OrElse _
        ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-DECL-016", "decl")) OrElse _
        (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DECL-018", "decl") OrElse _
            RuleIsEnabled("FBL-DECL-021", "decl"))))
End Function

Function SemanticProcedureTypeRulesEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso _
        (RuleIsEnabled("FBL-DECL-019", "decl") OrElse RuleIsEnabled("FBL-DECL-020", "decl"))
End Function

Function SemanticLoopValueRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-LOOP-002", "loop") OrElse _
        ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
         RuleIsEnabled("FBL-LOOP-014", "loop")) OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-015", "loop-step-style")))
End Function

Function SemanticConstantRulesEnabled() As Integer
    If Len(Options.RequiredIncludePaths) > 0 AndAlso RuleIsEnabled("FBL-INC-017", "inc") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-053", "num") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-049", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-013", "ret") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-046", "api") Then Return -1
    If Len(Options.FacadeHeaderPaths) > 0 AndAlso RuleIsEnabled("FBL-INC-018", "inc") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CASE-015", "case") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-031", "security") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-THREAD-003", "thread") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-028", "security") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PROC-001", "process") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-041", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-IO-024", "io") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-042", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-THREAD-004", "thread") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-044", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ARR-014", "arrays") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-025", "loop") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-035", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-047", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-029", "str") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-019", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-031", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-032", "sec") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-033", "sec") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-028", "string") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-024", "loop") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-038", "boolean") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-026", "string") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-051", "num") Then Return -1
    If SemanticGlobalNamePolicyEnabled() Then Return -1
    If SemanticManualLoopPolicyEnabled() Then Return -1
    If SemanticEmptyCommentPoliciesEnabled() Then Return -1
    If SemanticPreprocessorPolicyRulesEnabled() Then Return -1
    If SemanticSecurityBoundaryRulesEnabled() Then Return -1
    If SemanticRoutinePolicyRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL101", "control-flow") Then Return -1
    If RuleIsEnabled("FBL704", "networking") OrElse RuleIsEnabled("FBL705", "networking") Then Return -1
    If SemanticArrayModuleRulesEnabled() Then Return -1
    If SemanticRuntimePlatformRulesEnabled() Then Return -1
    If SemanticCFormatRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL-METH-001", "method") Then Return -1
    If RuleIsEnabled("FBL-OPT-003", "opt") OrElse RuleIsEnabled("FBL-OPT-005", "opt") OrElse _
       RuleIsEnabled("FBL-OPT-006", "opt") Then Return -1
    If RuleIsEnabled("FBL-OPT-001", "opt") OrElse RuleIsEnabled("FBL-OPT-002", "opt") OrElse _
       RuleIsEnabled("FBL-OPT-007", "opt") OrElse RuleIsEnabled("FBL-OPT-008", "opt") Then Return -1
    If RuleIsEnabled("FBL-RET-007", "ret") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-010", "ret") Then Return -1
    If RuleIsEnabled("FBL-RET-001", "ret") OrElse RuleIsEnabled("FBL-RET-002", "ret") OrElse _
       RuleIsEnabled("FBL-RET-005", "ret") OrElse RuleIsEnabled("FBL-RET-006", "ret") OrElse _
       (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-009", "ret")) Then Return -1
    If RuleIsEnabled("FBL-ERR-009", "err") OrElse RuleIsEnabled("FBL-RET-008", "ret") OrElse _
       RuleIsEnabled("FBL-PAIR-006", "pair") Then Return -1
    If RuleIsEnabled("FBL-NUM-031", "num") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-NUM-028", "num") OrElse _
       RuleIsEnabled("FBL-NUM-042", "num") OrElse RuleIsEnabled("FBL-NUM-041", "num") OrElse _
       RuleIsEnabled("FBL-NUM-040", "num")) Then Return -1
    If RuleIsEnabled("FBL-STYLE-002", "style") Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-STYLE-003", "style") OrElse RuleIsEnabled("FBL-STYLE-004", "style") OrElse _
       RuleIsEnabled("FBL-STYLE-005", "style")) Then Return -1
    If SemanticPointerCastPoliciesEnabled() OrElse SemanticUnnecessaryCastEnabled() OrElse SemanticFunctionPointerCastEnabled() OrElse _
       SemanticIntegralComparisonsEnabled() OrElse SemanticStringEmptinessEnabled() OrElse _
       SemanticTrimPatternsEnabled() OrElse SemanticCloseOnExecEnabled() OrElse SemanticCrtOpenModesEnabled() OrElse _
       SemanticNativeSecurityCallsEnabled() OrElse SemanticFloatingComparisonsEnabled() OrElse _
       SemanticFloatingArithmeticEnabled() OrElse SemanticFloatingLoopCountersEnabled() OrElse SemanticExplicitCastPolicyEnabled() OrElse SemanticPrecedenceRulesEnabled() OrElse SemanticOperatorSpacingRulesEnabled() OrElse SemanticMathGroupingRulesEnabled() Then Return -1
    Return (SemanticDeclarationPolicyRulesEnabled() OrElse SemanticAggregateAccessRulesEnabled() OrElse SemanticAssignmentRulesEnabled() OrElse _
        RuleIsEnabled("FBL-SEC-015", "sec") OrElse _
        SemanticCaseRulesEnabled() OrElse RuleIsEnabled("FBL-CASE-009", "case") OrElse _
        SemanticArithmeticRulesEnabled() OrElse SemanticConversionRulesEnabled() OrElse _
        RuleIsEnabled("FBL-BOOL-013", "bool") OrElse _
        RuleIsEnabled("FBL610", "control-flow") OrElse RuleIsEnabled("FBL-CF-001", "cf") OrElse _
        ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-BOOL-007", "bool") OrElse _
         RuleIsEnabled("FBL-BOOL-027", "bool"))))
End Function

Sub ResetSemanticConstants()
    ConstantExpressionSourceCount = 0
    ConstantExpressionFactCount = 0
    ConstantExpressionFactsComplete = 0
    BidiSemanticCoverageComplete = 0
    ConstantExpressionDialect = ""
    Erase ConstantExpressionSources
    Erase ConstantExpressionFacts
    Erase ConstantExpressionSourceHeads
    Erase ConstantExpressionIdentityHeads
    Erase ConstantExpressionRangeHeads
    Erase ConstantExpressionLineHeads
    ConstantOperationFactCount = 0
    ConstantNumericBindingCount = 0
    Erase ConstantOperationFacts
    Erase ConstantOperationRangeHeads
    Erase ConstantOperationLineHeads
    Erase ConstantNumericBindings
    Erase ConstantNumericBindingHeads
    Erase AssignmentArrayDimensions
    For TypeIndex As Integer = 0 To 26
        ConstantNumericTypeBytes(TypeIndex) = 0
        ConstantNumericTypeClasses(TypeIndex) = ""
        ConstantNumericTypeSigned(TypeIndex) = 0
        ConstantNumericTypeNames(TypeIndex) = ""
    Next TypeIndex
End Sub

Function ConstantExpressionTextHash(ByRef TextValue As String) As Integer
    Dim As UInteger HashValue
    For Position As Integer = 1 To Len(TextValue)
        HashValue = (HashValue * 131u + CUInt(Asc(TextValue, Position))) Mod CEXPR_HASH_SIZE
    Next Position
    Return CInt(HashValue)
End Function

' -------------------------------------------------------------------------
' Identity, physical range and starting-line indexes
' -------------------------------------------------------------------------

Function ConstantExpressionSourceAt(ByRef SourcePath As String) As Integer
    Dim As String PathKey = ComparablePath(SourcePath)
    Dim As Integer Bucket = ConstantExpressionTextHash(PathKey)
    Dim As Integer EntryIndex = ConstantExpressionSourceHeads(Bucket) - 1
    Do While EntryIndex >= 0
        If EntryIndex >= ConstantExpressionSourceCount Then Return -1
        With ConstantExpressionSources(EntryIndex)
            If .PathKey = PathKey Then Return EntryIndex
            EntryIndex = .HashNext - 1
        End With
    Loop
    If ConstantExpressionSourceCount >= CEXPR_MAX_FILES Then Return -1
    If ConstantExpressionSourceCount > UBound(ConstantExpressionSources) Then _
        ReDim Preserve ConstantExpressionSources(0 To ConstantExpressionSourceCount + 63)
    EntryIndex = ConstantExpressionSourceCount
    ConstantExpressionSourceCount += 1
    With ConstantExpressionSources(EntryIndex)
        .SourcePath = SourcePath
        .PathKey = PathKey
        .HashNext = ConstantExpressionSourceHeads(Bucket)
    End With
    ConstantExpressionSourceHeads(Bucket) = EntryIndex + 1
    Return EntryIndex
End Function

Function ConstantExpressionRangeHash(ByVal SourceIndex As Integer, _
    ByVal StartLine As LongInt, ByVal StartColumn As LongInt) As Integer
    Return CInt((CULngInt(SourceIndex) * 131u + CULngInt(StartLine) * 31u + _
        CULngInt(StartColumn)) Mod CEXPR_HASH_SIZE)
End Function

Function ConstantExpressionLineHash(ByVal SourceIndex As Integer, ByVal StartLine As LongInt) As Integer
    Return ConstantExpressionRangeHash(SourceIndex, StartLine, 0)
End Function

Function ConstantExpressionRemember(ByRef FactValue As ConstantExpressionFact) As Integer
    Dim As LongInt Capacity
    Dim As Integer Bucket
    If ConstantExpressionFactCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Return 0
    If ConstantExpressionFactCount > UBound(ConstantExpressionFacts) Then
        Capacity = (UBound(ConstantExpressionFacts) + 1) * 2
        If Capacity < 256 Then Capacity = 256
        If Capacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Capacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        ReDim Preserve ConstantExpressionFacts(0 To Capacity - 1)
    End If
    Bucket = CInt(FactValue.Identity Mod CEXPR_HASH_SIZE)
    FactValue.IdentityNext = ConstantExpressionIdentityHeads(Bucket)
    ConstantExpressionIdentityHeads(Bucket) = ConstantExpressionFactCount + 1
    Bucket = ConstantExpressionRangeHash(FactValue.SourceIndex, FactValue.StartLine, FactValue.StartColumn)
    FactValue.RangeNext = ConstantExpressionRangeHeads(Bucket)
    ConstantExpressionRangeHeads(Bucket) = ConstantExpressionFactCount + 1
    Bucket = ConstantExpressionLineHash(FactValue.SourceIndex, FactValue.StartLine)
    FactValue.LineNext = ConstantExpressionLineHeads(Bucket)
    ConstantExpressionLineHeads(Bucket) = ConstantExpressionFactCount + 1
    ConstantExpressionFacts(ConstantExpressionFactCount) = FactValue
    ConstantExpressionFactCount += 1
    Return -1
End Function

Function ConstantExpressionIdentityAt(ByVal Identity As LongInt) As LongInt
    Dim As LongInt EntryIndex = ConstantExpressionIdentityHeads(CInt(Identity Mod CEXPR_HASH_SIZE)) - 1
    Do While EntryIndex >= 0
        If EntryIndex >= ConstantExpressionFactCount Then Return -1
        With ConstantExpressionFacts(EntryIndex)
            If .Identity = Identity Then Return EntryIndex
            EntryIndex = .IdentityNext - 1
        End With
    Loop
    Return -1
End Function

Function ConstantExpressionAt(ByVal SourceIndex As Integer, ByVal StartLine As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndLine As LongInt, ByVal EndColumn As LongInt, _
    ByVal RequireValue As Integer = -1) As LongInt
    Dim As LongInt FoundIndex = -1
    Dim As LongInt EntryIndex
    If ConstantExpressionFactsComplete = 0 Then Return -1
    EntryIndex = ConstantExpressionRangeHeads(ConstantExpressionRangeHash(SourceIndex, StartLine, StartColumn)) - 1
    Do While EntryIndex >= 0
        If EntryIndex >= ConstantExpressionFactCount Then Return -1
        With ConstantExpressionFacts(EntryIndex)
            If .SourceIndex = SourceIndex AndAlso .StartLine = StartLine AndAlso .StartColumn = StartColumn AndAlso _
               .EndLine = EndLine AndAlso .EndColumn = EndColumn Then
                If RequireValue <> 0 AndAlso Len(.ValueKind) = 0 Then Return -1
                If FoundIndex >= 0 Then
                    If .NodeClass <> ConstantExpressionFacts(FoundIndex).NodeClass OrElse _
                       .OperatorCode <> ConstantExpressionFacts(FoundIndex).OperatorCode OrElse _
                       .ConceptOperator <> ConstantExpressionFacts(FoundIndex).ConceptOperator OrElse _
                       .OperatorKind <> ConstantExpressionFacts(FoundIndex).OperatorKind OrElse _
                       .DataTypeId <> ConstantExpressionFacts(FoundIndex).DataTypeId OrElse _
                       .SubTypeId <> ConstantExpressionFacts(FoundIndex).SubTypeId OrElse _
                       .ValueKind <> ConstantExpressionFacts(FoundIndex).ValueKind OrElse _
                       .ValueText <> ConstantExpressionFacts(FoundIndex).ValueText Then Return -1
                Else
                    FoundIndex = EntryIndex
                End If
            End If
            EntryIndex = .RangeNext - 1
        End With
    Loop
    Return FoundIndex
End Function

' -------------------------------------------------------------------------
' Compiler operator sites, numeric bindings and target-selected type widths
' -------------------------------------------------------------------------

Function ConstantNumericTypeIndex(ByVal DataTypeId As LongInt) As Integer
    ' 1.20.4 packs pointer levels above the five-bit base type. Constness does
    ' not change numeric value semantics, but a pointer is never a counter.
    If (DataTypeId And &h1e0) <> 0 Then Return -1
    Dim As Integer TypeIndex = CInt(DataTypeId And 31)
    Select Case TypeIndex
    Case 2, 3, 5, 6, 8 To 16
        If Len(ConstantNumericTypeClasses(TypeIndex)) > 0 AndAlso _
           ConstantNumericTypeBytes(TypeIndex) > 0 Then Return TypeIndex
    End Select
    Return -1
End Function

Function ConstantOperationRemember(ByRef FactValue As ConstantOperationFact) As Integer
    Dim As Integer Bucket
    Dim As LongInt Capacity
    If ConstantOperationFactCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Return 0
    If ConstantOperationFactCount > UBound(ConstantOperationFacts) Then
        Capacity = (UBound(ConstantOperationFacts) + 1) * 2
        If Capacity < 256 Then Capacity = 256
        If Capacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Capacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        ReDim Preserve ConstantOperationFacts(0 To Capacity - 1)
    End If
    Bucket = ConstantExpressionRangeHash(FactValue.SourceIndex, FactValue.StartLine, FactValue.StartColumn)
    FactValue.RangeNext = ConstantOperationRangeHeads(Bucket)
    ConstantOperationRangeHeads(Bucket) = ConstantOperationFactCount + 1
    Bucket = ConstantExpressionLineHash(FactValue.SourceIndex, FactValue.StartLine)
    FactValue.LineNext = ConstantOperationLineHeads(Bucket)
    ConstantOperationLineHeads(Bucket) = ConstantOperationFactCount + 1
    ConstantOperationFacts(ConstantOperationFactCount) = FactValue
    ConstantOperationFactCount += 1
    Return -1
End Function

Function ConstantOperationAt(ByVal SourceIndex As Integer, ByVal StartLine As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndLine As LongInt, ByVal EndColumn As LongInt, _
    ByRef OperatorText As String) As Integer
    Dim As LongInt EntryIndex = ConstantOperationRangeHeads( _
        ConstantExpressionRangeHash(SourceIndex, StartLine, StartColumn)) - 1
    Dim As Integer Found
    Do While EntryIndex >= 0
        If EntryIndex >= ConstantOperationFactCount Then Return 0
        With ConstantOperationFacts(EntryIndex)
            If .SourceIndex = SourceIndex AndAlso .StartLine = StartLine AndAlso .StartColumn = StartColumn AndAlso _
               .EndLine = EndLine AndAlso .EndColumn = EndColumn Then
                If .OperatorText <> OperatorText OrElse .OperatorKind <> "builtin" Then Return 0
                Found = -1
            End If
            EntryIndex = .RangeNext - 1
        End With
    Loop
    Return Found
End Function

Function ConstantNumericBindingRemember(ByRef FactValue As ConstantNumericBinding) As Integer
    Dim As Integer Bucket
    Dim As LongInt Capacity
    If ConstantNumericBindingCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Return 0
    If ConstantNumericBindingCount > UBound(ConstantNumericBindings) Then
        Capacity = (UBound(ConstantNumericBindings) + 1) * 2
        If Capacity < 256 Then Capacity = 256
        If Capacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then Capacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        ReDim Preserve ConstantNumericBindings(0 To Capacity - 1)
    End If
    Bucket = ConstantExpressionRangeHash(FactValue.SourceIndex, FactValue.StartLine, FactValue.StartColumn)
    FactValue.RangeNext = ConstantNumericBindingHeads(Bucket)
    ConstantNumericBindingHeads(Bucket) = ConstantNumericBindingCount + 1
    ConstantNumericBindings(ConstantNumericBindingCount) = FactValue
    ConstantNumericBindingCount += 1
    Return -1
End Function

Function ConstantNumericBindingTypeAt(ByVal SourceIndex As Integer, ByVal StartLine As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndLine As LongInt, ByVal EndColumn As LongInt) As Integer
    Dim As LongInt EntryIndex = ConstantNumericBindingHeads( _
        ConstantExpressionRangeHash(SourceIndex, StartLine, StartColumn)) - 1
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As LongInt FoundSymbol
    Dim As Integer TypeIndex
    Do While EntryIndex >= 0
        If EntryIndex >= ConstantNumericBindingCount Then Return -1
        With ConstantNumericBindings(EntryIndex)
            If .SourceIndex = SourceIndex AndAlso .StartLine = StartLine AndAlso .StartColumn = StartColumn AndAlso _
               .EndLine = EndLine AndAlso .EndColumn = EndColumn Then
                If FoundSymbol > 0 AndAlso FoundSymbol <> .SymbolId Then Return -1
                If FblintSemanticSymbolTypeForId(.SymbolId, DataTypeId, SubTypeId) = 0 Then Return -1
                TypeIndex = ConstantNumericTypeIndex(DataTypeId)
                If TypeIndex < 0 Then Return -1
                FoundSymbol = .SymbolId
            End If
            EntryIndex = .RangeNext - 1
        End With
    Loop
    If FoundSymbol = 0 Then Return -1
    Return TypeIndex
End Function

Function CaptureSemanticConstants(ByRef ModelPath As String) As Integer
    Dim As FblintModelCursor ModelCursor
    Dim As Integer FileNumber = FreeFile
    Dim As String LineText
    Dim As String SourcePath
    Dim As String ValueText
    Dim As LongInt Identity
    Dim As LongInt EntryIndex
    Dim As LongInt TotalChars
    Dim As ConstantExpressionFact FactValue
    Dim As ConstantOperationFact OperationValue
    Dim As ConstantNumericBinding BindingValue
    Dim As LongInt TypeIndex
    Dim As LongInt SignedValue
    ResetSemanticConstants
    If FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then Return 0
    ReDim ConstantExpressionSourceHeads(0 To CEXPR_HASH_SIZE - 1)
    ReDim ConstantExpressionIdentityHeads(0 To CEXPR_HASH_SIZE - 1)
    ReDim ConstantExpressionRangeHeads(0 To CEXPR_HASH_SIZE - 1)
    ReDim ConstantExpressionLineHeads(0 To CEXPR_HASH_SIZE - 1)
    ReDim ConstantOperationRangeHeads(0 To CEXPR_HASH_SIZE - 1)
    ReDim ConstantOperationLineHeads(0 To CEXPR_HASH_SIZE - 1)
    ReDim ConstantNumericBindingHeads(0 To CEXPR_HASH_SIZE - 1)
    If SemanticAssignmentRulesEnabled() Then ReDim AssignmentArrayDimensions(0 To FblintSemanticSymbolTypeCapacity)
    If FblintCursorOpen(ModelCursor, ModelPath) = 0 Then Return 0
    ' Only enter after the transport validator accepts IDs, types and C layouts.
    ' C records are resolved by identity, not assumed to follow E immediately.
    Do While FblintCursorNext(ModelCursor, LineText) <> 0
        Select Case FblintTsvField(LineText, 0)
        Case "Q"
            ConstantExpressionDialect = FblintTsvField(LineText, 4)
        Case "Y"
            If FblintParseSemanticInteger(FblintTsvField(LineText, 1), TypeIndex) = 0 OrElse _
               TypeIndex < 0 OrElse TypeIndex > 28 Then
                FblintCursorClose ModelCursor
                Return 0
            End If
            ' The arithmetic cache intentionally models at most 64 bits. Keep
            ' wider ABI identities out of these fixed-size arrays; queries for
            ' unsupported widths return unknown instead of narrowing a value.
            If TypeIndex > UBound(ConstantNumericTypeNames) Then Continue Do
            ConstantNumericTypeNames(TypeIndex) = FblintTsvField(LineText, 2)
            ConstantNumericTypeClasses(TypeIndex) = FblintTsvField(LineText, 3)
            If Len(FblintTsvField(LineText, 4)) > 0 Then _
                FblintParseSemanticInteger FblintTsvField(LineText, 4), ConstantNumericTypeBytes(TypeIndex)
            FblintParseSemanticInteger FblintTsvField(LineText, 6), SignedValue
            ConstantNumericTypeSigned(TypeIndex) = CInt(SignedValue)
        Case "O"
            OperationValue.OperatorText = FblintTsvField(LineText, 1)
            If FblintTsvField(LineText, 4) <> "1" Then
                ' Unary native dispatch is retained even when logical source
                ' coordinates are remapped. Reporting uses mapped LOC facts.
                If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-040", "num") = 0 OrElse _
                   (OperationValue.OperatorText <> "unary-plus" AndAlso OperationValue.OperatorText <> "negate") Then Continue Do
            End If
            Select Case OperationValue.OperatorText
            Case "integer-divide", "integer-divide-assign", "modulo", "modulo-assign", "divide", "divide-assign", "assign", _
                 "convert-to-integer", "convert-to-float", "convert-to-signed", "convert-to-unsigned", "convert-to-boolean", _
                 "equal", "not-equal", "less-than", "greater-than", "less-or-equal", "greater-or-equal"
            Case "unary-plus", "negate"
                If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-040", "num") = 0 Then Continue Do
            Case Else: Continue Do
            End Select
            OperationValue.OperatorKind = FblintTsvField(LineText, 2)
            FblintSemanticDecodeField FblintTsvField(LineText, 5), SourcePath
            FblintParseSemanticInteger FblintTsvField(LineText, 6), OperationValue.StartLine
            FblintParseSemanticInteger FblintTsvField(LineText, 7), OperationValue.StartColumn
            FblintParseSemanticInteger FblintTsvField(LineText, 8), OperationValue.EndLine
            FblintParseSemanticInteger FblintTsvField(LineText, 9), OperationValue.EndColumn
            OperationValue.SourceIndex = ConstantExpressionSourceAt(SourcePath)
            If OperationValue.SourceIndex < 0 OrElse ConstantOperationRemember(OperationValue) = 0 Then Exit Do
        Case "B"
            If (SemanticArithmeticRulesEnabled() = 0 AndAlso SemanticAssignmentRulesEnabled() = 0 AndAlso _
                SemanticConversionRulesEnabled() = 0) OrElse _
               FblintTsvField(LineText, 3) <> "1" Then Continue Do
            BindingValue.IsReference = (FblintTsvField(LineText, 2) = "reference")
            FblintParseSemanticInteger FblintTsvField(LineText, 1), BindingValue.SymbolId
            If BindingValue.SymbolId <= 0 OrElse BindingValue.SymbolId > FblintSemanticSymbolTypeCapacity Then Continue Do
            With FblintSemanticSymbolTypes(BindingValue.SymbolId - 1)
                If .IsKnown = 0 Then Continue Do
                If SemanticAssignmentRulesEnabled() = 0 AndAlso SemanticConversionRulesEnabled() = 0 Then
                    If (.DataTypeId And &h1e0) <> 0 Then Continue Do
                    Select Case (.DataTypeId And 31)
                    Case 2, 3, 5, 6, 8 To 16
                    Case Else: Continue Do
                    End Select
                End If
            End With
            FblintSemanticDecodeField FblintTsvField(LineText, 4), SourcePath
            FblintParseSemanticInteger FblintTsvField(LineText, 5), BindingValue.StartLine
            FblintParseSemanticInteger FblintTsvField(LineText, 6), BindingValue.StartColumn
            FblintParseSemanticInteger FblintTsvField(LineText, 7), BindingValue.EndLine
            FblintParseSemanticInteger FblintTsvField(LineText, 8), BindingValue.EndColumn
            BindingValue.SourceIndex = ConstantExpressionSourceAt(SourcePath)
            If BindingValue.SourceIndex < 0 OrElse ConstantNumericBindingRemember(BindingValue) = 0 Then Exit Do
        Case "A"
            If SemanticAssignmentRulesEnabled() = 0 Then Continue Do
            FblintParseSemanticInteger FblintTsvField(LineText, 1), Identity
            ' Unknown/runtime dimension counts use the signed -1 sentinel.
            FblintParseSemanticSignedInteger FblintTsvField(LineText, 2), EntryIndex
            If Identity > 0 AndAlso Identity <= UBound(AssignmentArrayDimensions) Then _
                AssignmentArrayDimensions(Identity) = CInt(EntryIndex)
        Case "E"
            If FblintTsvField(LineText, 2) <> "1" Then Continue Do
            FactValue.ValueKind = ""
            FactValue.ValueText = ""
            FblintParseSemanticInteger FblintTsvField(LineText, 1), FactValue.Identity
            FblintSemanticDecodeField FblintTsvField(LineText, 3), SourcePath
            FblintParseSemanticInteger FblintTsvField(LineText, 4), FactValue.StartLine
            FblintParseSemanticInteger FblintTsvField(LineText, 5), FactValue.StartColumn
            FblintParseSemanticInteger FblintTsvField(LineText, 6), FactValue.EndLine
            FblintParseSemanticInteger FblintTsvField(LineText, 7), FactValue.EndColumn
            FblintParseSemanticInteger FblintTsvField(LineText, 8), FactValue.NodeClass
            FblintParseSemanticSignedInteger FblintTsvField(LineText, 9), FactValue.OperatorCode
            FblintSemanticDecodeField FblintTsvField(LineText, 10), FactValue.ConceptOperator
            FblintSemanticDecodeField FblintTsvField(LineText, 11), FactValue.OperatorKind
            FblintParseSemanticInteger FblintTsvField(LineText, 12), FactValue.DataTypeId
            FblintParseSemanticInteger FblintTsvField(LineText, 13), FactValue.SymbolId
            FblintParseSemanticInteger FblintTsvField(LineText, 14), FactValue.SubTypeId
            FactValue.SourceIndex = ConstantExpressionSourceAt(SourcePath)
            If FactValue.SourceIndex < 0 OrElse ConstantExpressionRemember(FactValue) = 0 Then Exit Do
        Case "C"
            If FblintTsvField(LineText, 1) <> "expression" Then Continue Do
            FblintParseSemanticInteger FblintTsvField(LineText, 2), Identity
            EntryIndex = ConstantExpressionIdentityAt(Identity)
            If EntryIndex < 0 Then Continue Do
            ValueText = FblintTsvField(LineText, 4)
            If Len(ValueText) > CEXPR_MAX_VALUE_CHARS - TotalChars Then Exit Do
            TotalChars += Len(ValueText)
            ConstantExpressionFacts(EntryIndex).ValueKind = FblintTsvField(LineText, 3)
            ConstantExpressionFacts(EntryIndex).ValueText = ValueText
        End Select
    Loop
    If Eof(FileNumber) <> 0 AndAlso Len(ConstantExpressionDialect) > 0 Then ConstantExpressionFactsComplete = -1
    BidiSemanticCoverageComplete = ConstantExpressionFactsComplete
    FblintCursorClose ModelCursor
    Return ConstantExpressionFactsComplete
End Function

#EndIf
' end of fb_linter_semantic_constants.bi
