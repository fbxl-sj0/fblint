' Project: fb-linter semantic model reader
' File: fb_linter_semantic_contracts.bi
' Purpose: Retain compiler-defined declaration and procedure contracts.
' Responsibilities: Canonical types, slots, values, declarations and typed storage.
' This file intentionally does NOT resolve names or parse procedure signatures.
'
' These tables belong to one accepted root-module model. The main reader
' validates the whole schema before this selective retention pass is called.
' Reset erases every owned string and array before another module is analyzed.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_CONTRACTS_BI
#Define FB_LINTER_SEMANTIC_CONTRACTS_BI

' Formatter retention is included later, but can request these shared tables.
Declare Function SemanticCFormatRulesEnabled() As Integer
Declare Function SemanticTemporaryConstructionEnabled() As Integer
Declare Function SemanticExplicitConstructorEnabled() As Integer

' FBC 1.20.4 symb.bi: accepted aliases retain their own canonical typedef ID.
Const CONTRACT_SYMBOL_TYPEDEF As LongInt = 13

Type SemanticContractSymbol
    ' Aliases keep their validated destination even when they have no T snapshot.
    CanonicalId As LongInt
    ClassId As Integer
    DataTypeId As LongInt
    SubTypeId As LongInt
    OwnerId As LongInt
    Attributes As LongInt
    StatusFlags As LongInt
    StorageText As String
    ElementBytes As LongInt
    ConstantKey As String
    EnumElementCount As LongInt
    DeclaredFieldCount As LongInt
    HasDeclaredFieldCount As Integer
    FieldArrayRank As LongInt
    HasFieldArrayRank As Integer
    ArrayRank As LongInt
    ArrayIsRuntime As Integer
    DeclarationRootId As LongInt
    InitializerAssignmentId As LongInt
    InitializerNodeId As LongInt
    DefaultConstructorId As LongInt
    DestructorId As LongInt
    VirtualTableElements As LongInt
    VirtualTableId As LongInt
    CopyConstructorId As LongInt
    ConstCopyConstructorId As LongInt
    CopyAssignmentId As LongInt
    ConstCopyAssignmentId As LongInt
    ProcedureAttributes As LongInt
    CallingConvention As String
    ReturnByRef As Integer
    NameText As String
    DeclaredParameterName As String
    HasDeclaredParameterName As Integer
    ParameterDefinitionRowId As LongInt
    ProcedurePrototypeRowId As LongInt
    TypeText As String
    VisibilityText As String
    OriginText As String
    AliasText As String
    IsUnion As Integer
    PackingAlignment As LongInt
    ProcedureKind As String
    OperatorText As String
    ExplicitCount As LongInt
    OverrideId As LongInt
    HasWrittenOverrideReceipt As Integer
    WrittenOverride As Integer
    VirtualSlot As LongInt
    BaseTypeId As LongInt
    FirstParameter As LongInt
    FirstDeclaration As LongInt
    FirstSourceReference As LongInt
    FirstField As LongInt
    NextField As LongInt
    DefaultNodeId As LongInt
    ReceiverParameterId As LongInt
    ReceiverVariableId As LongInt
    HasBindingReference As Integer
    HasAstValueReference As Integer
    HasUserInstanceMethod As Integer
    BodySourcePath As String
    BodyStartLine As LongInt
    BodyEndLine As LongInt
    BodyHasOperations As Integer
    BodyHasOpaqueCode As Integer
End Type

Type SemanticContractParameter
    SymbolId As LongInt
    VariableId As LongInt
    Ordinal As LongInt
    OptionalFlag As Integer
    ModeText As String
    DescriptorRank As LongInt
    NextParameter As LongInt
End Type

Type SemanticContractDeclaration
    SymbolId As LongInt
    BindingOrdinal As LongInt
    StatementId As LongInt
    SourcePath As String
    LineNumber As LongInt
    StartColumn As LongInt
    EndColumn As LongInt
    NextDeclaration As LongInt
End Type

Type SemanticContractNode
    ClassId As LongInt
    DataTypeId As LongInt
    SubTypeId As LongInt
    SymbolId As LongInt
    RootId As LongInt
    ParentId As LongInt
    LeftId As LongInt
    RightId As LongInt
    OwnerId As LongInt
    ConstantKey As String
    InitializationFlag As Integer
    IsZeroFill As Integer
    FillByte As LongInt
    BodyScaffold As Integer
    OperatorText As String
    CallKind As String
    MemoryOperation As String
    MemoryBytes As LongInt
    ResultEdge As String
    OperatorOptions As LongInt
    OperatorOptionsKnown As Integer
    StackOperation As String
    StaticTargetId As LongInt
    BranchTargetId As LongInt
    ConditionalFalseTargetId As LongInt
    BranchKind As String
    InverseBranch As Integer
    ByteOffset As LongInt
    ArgumentMode As String
End Type

Type SemanticContractReference
    SymbolId As LongInt
    SourcePath As String
    LineNumber As LongInt
    StartColumn As LongInt
    EndColumn As LongInt
End Type

Dim Shared ContractSymbols() As SemanticContractSymbol
Dim Shared ContractParameters() As SemanticContractParameter
Dim Shared ContractDeclarations() As SemanticContractDeclaration
Dim Shared ContractNodes() As SemanticContractNode
Dim Shared ContractSourceReferences() As SemanticContractReference
Dim Shared As LongInt ContractParameterCount
Dim Shared As LongInt ContractDeclarationCount
Dim Shared As LongInt ContractSourceReferenceCount
Dim Shared As LongInt ContractEnumBytes
Dim Shared As Integer ContractFactsComplete
Dim Shared As String ContractTargetText, ContractLanguageText

' -------------------------------------------------------------------------
' Selection and model ownership
' -------------------------------------------------------------------------

Function SemanticFloatLiteralRulesEnabled() As Integer
    Return ((SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-023", "num")) OrElse _
        ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-NUM-049", "num")))
End Function

Function SemanticDeclarationPolicyRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-DECL-030", "decl"))
End Function

Function SemanticCallbackRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-DECL-012", "decl")
End Function

Function SemanticProcedureDocumentationRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-DECL-015", "decl")
End Function

Function SemanticStringDeclarationRulesEnabled() As Integer
    Return (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-DECL-031", "decl")
End Function

Function SemanticFieldInitializationRulesEnabled() As Integer
    Return (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-DECL-024", "decl")
End Function

Function SemanticShadowValueRulesEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso _
        (RuleIsEnabled("FBL-DECL-036", "decl") OrElse RuleIsEnabled("FBL-DECL-037", "decl") OrElse _
         RuleIsEnabled("FBL-DECL-038", "decl"))
End Function

Function SemanticBindingScopeRulesEnabled() As Integer
    Return RuleIsEnabled("FBL313", "symbols") OrElse RuleIsEnabled("FBL-DECL-005", "decl") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DECL-022", "decl")) OrElse SemanticShadowValueRulesEnabled()
End Function

Function SemanticAggregateAccessRulesEnabled() As Integer
    Return (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-DECL-029", "decl")
End Function

Function SemanticCopyRulesEnabled() As Integer
    If ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-CTOR-001", "ctor") OrElse _
         RuleIsEnabled("FBL-CTOR-002", "ctor"))) Then Return -1
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-CTOR-003", "ctor"))
End Function

Function SemanticDispatchRulesEnabled() As Integer
    Return ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-METH-004", "method") OrElse _
         RuleIsEnabled("FBL-METH-005", "method") OrElse _
         RuleIsEnabled("FBL-DTOR-001", "method")))
End Function

Function SemanticLifecycleRulesEnabled() As Integer
    If (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-LIFE-002", "lifecycle") Then Return -1
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-LIFE-001", "lifecycle"))
End Function

Function SemanticSymbolPolicyRulesEnabled() As Integer
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-NAME-006", "naming") OrElse _
        RuleIsEnabled("FBL-API-005", "api") OrElse RuleIsEnabled("FBL-DECL-025", "decl")) Then Return -1
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-NAME-007", "naming") OrElse RuleIsEnabled("FBL-NAME-004", "naming") OrElse _
         RuleIsEnabled("FBL-NAME-005", "naming") OrElse RuleIsEnabled("FBL-NAME-008", "naming")))
End Function

Function SemanticDeclarationBudgetRulesEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso _
        (RuleIsEnabled("FBL-API-004", "api") OrElse _
         RuleIsEnabled("FBL-API-017", "api") OrElse _
         RuleIsEnabled("FBL-API-018", "api") OrElse _
         RuleIsEnabled("FBL-DESIGN-001", "design") OrElse _
         RuleIsEnabled("FBL-DESIGN-007", "design")))
End Function

Function SemanticDeniedApiRulesEnabled() As Integer
    If Options.Profile <> "style" AndAlso SelectedRuleCount = 0 Then Return 0
    Return ((Len(Options.DisallowedFields) > 0 AndAlso RuleIsEnabled("FBL-API-021", "api")) OrElse _
        (Len(Options.DisallowedMethods) > 0 AndAlso RuleIsEnabled("FBL-API-022", "api")))
End Function

Function SemanticDeniedMacroRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        Len(Options.DisallowedMacros) > 0 AndAlso RuleIsEnabled("FBL-PP-004", "preproc"))
End Function

Function SemanticVariadicRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-API-023", "api"))
End Function

Function SemanticNameRepetitionRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-NAME-010", "naming"))
End Function

Function SemanticEnumNameRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-ENUM-006", "enum"))
End Function

Function SemanticAcronymNameRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-NAME-011", "naming"))
End Function

Function SemanticTypedPointerRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-BOOL-037", "bool") OrElse RuleIsEnabled("FBL-PTR-036", "ptr"))
End Function

Function SemanticPointerCastPoliciesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-PTR-037", "ptr") OrElse RuleIsEnabled("FBL-PTR-038", "ptr")))
End Function

Function SemanticFieldNameRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-DECL-026", "decl"))
End Function

Function SemanticHardcodedCredentialRulesEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso _
        (RuleIsEnabled("FBL-SEC-016", "sec") OrElse _
         RuleIsEnabled("FBL-SEC-017", "sec") OrElse _
         RuleIsEnabled("FBL-SEC-018", "sec")))
End Function

Function SemanticCallApiRulesEnabled() As Integer
    Return ((SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-API-007", "api") OrElse _
        RuleIsEnabled("FBL-API-008", "api"))) OrElse _
        ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-API-011", "api")))
End Function

Function SemanticParameterApiRulesEnabled() As Integer
    If RuleIsEnabled("FBL-API-001", "api") Then Return -1
    Return (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-API-003", "api") OrElse _
        RuleIsEnabled("FBL-API-026", "api") OrElse _
        RuleIsEnabled("FBL-API-006", "api") OrElse RuleIsEnabled("FBL-API-009", "api") OrElse _
        RuleIsEnabled("FBL-API-010", "api")))
End Function

Function SemanticStringCastOutputRulesEnabled() As Integer
    Return ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-METH-007", "method"))
End Function

Function SemanticConsoleOutputRulesEnabled() As Integer
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-IO-021", "io") Then Return -1
    Return SemanticStringCastOutputRulesEnabled()
End Function

Function SemanticEmptyOutputRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-IO-019", "io")
End Function

Function SemanticLiteralSourceRulesEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-019", "str"))
End Function

Function SemanticQuoteEscapeRulesEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-020", "str"))
End Function

Function SemanticEscapeSpellingRulesEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-STR-021", "str") OrElse RuleIsEnabled("FBL-STR-022", "str")))
End Function

Function SemanticAssemblerPolicyEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PORT-001", "portability"))
End Function

Function SemanticUnconditionalPPEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PP-005", "preprocessor"))
End Function

Function SemanticRedundantPPEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PP-006", "preprocessor"))
End Function

Function SemanticConcisePPEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PP-007", "preprocessor"))
End Function

Function SemanticUnusedRoundingEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-041", "num"))
End Function

Function SemanticExplicitCastPolicyEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-047", "num"))
End Function

Function SemanticPrecedenceRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-STYLE-006", "style"))
End Function

Function SemanticMathGroupingRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-STYLE-012", "style"))
End Function

Function SemanticOperatorSpacingRulesEnabled() As Integer
    Return ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-ASSIGN-006", "assignment") OrElse RuleIsEnabled("FBL-FMT-022", "format")))
End Function

Function SemanticIntegerRoundingEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-042", "num"))
End Function

Function SemanticIntegerIdentityEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-028", "num"))
End Function

Function SemanticIntegerErasingEnabled() As Integer
    Return RuleIsEnabled("FBL-NUM-031", "num")
End Function

Function SemanticModuloOneEnabled() As Integer
    Return RuleIsEnabled("FBL-NUM-033", "num")
End Function

Function SemanticUnnecessaryCastEnabled() As Integer
    Return RuleIsEnabled("FBL-NUM-037", "num")
End Function

Function SemanticFunctionPointerCastEnabled() As Integer
    Return ((SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-029", "ptr")) OrElse _
        RuleIsEnabled("FBL-PTR-030", "ptr"))
End Function

Function SemanticIntegralComparisonsEnabled() As Integer
    Return (RuleIsEnabled("FBL-NUM-020", "num") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-043", "num")))
End Function

Function SemanticStringEmptinessEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-017", "str"))
End Function

Function SemanticTrimPatternsEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-016", "str"))
End Function

Function SemanticCloseOnExecEnabled() As Integer
    Return RuleIsEnabled("FBL-SEC-008", "sec")
End Function

Function SemanticCrtOpenModesEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-IO-022", "io"))
End Function

Function SemanticDefaultArgumentCallsEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-025", "api"))
End Function

Function SemanticNativeSecurityCallsEnabled() As Integer
    Return (RuleIsEnabled("FBL-SEC-009", "sec") OrElse RuleIsEnabled("FBL-SEC-011", "sec") OrElse _
        RuleIsEnabled("FBL-SEC-012", "sec") OrElse RuleIsEnabled("FBL-SEC-013", "sec") OrElse _
        RuleIsEnabled("FBL-SEC-019", "sec") OrElse RuleIsEnabled("FBL-SEC-020", "sec") OrElse _
        RuleIsEnabled("FBL-SEC-021", "sec") OrElse RuleIsEnabled("FBL-SEC-022", "sec") OrElse _
        RuleIsEnabled("FBL-THREAD-001", "thread") OrElse RuleIsEnabled("FBL-THREAD-002", "thread") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-045", "num")))
End Function

Function SemanticRuntimePlatformRulesEnabled() As Integer
    If PortableRulesEnabled() AndAlso RuleIsEnabled("FBL930", "bindings") Then Return -1
    If RuleIsEnabled("FBL602", "control-flow") OrElse RuleIsEnabled("FBL713", "threads") OrElse _
       RuleIsEnabled("FBL-PAIR-007", "pair") Then Return -1
    If RuleIsEnabled("FBL-ERR-004", "err") OrElse RuleIsEnabled("FBL-ERR-005", "err") OrElse _
       RuleIsEnabled("FBL-ERR-007", "err") OrElse RuleIsEnabled("FBL-ERR-008", "err") Then Return -1
    If TargetInList("embedded,nuttx") AndAlso RuleIsEnabled("FBL771", "embedded") Then Return -1
    Return (RuleIsEnabled("FBL102", "security") OrElse _
        (TargetInList("js,android,wii,xbox,dos,nuttx,embedded") AndAlso RuleIsEnabled("FBL754", "portability")) OrElse _
        (TargetInList("android,js") AndAlso (RuleIsEnabled("FBL780", "mobile-js") OrElse RuleIsEnabled("FBL781", "mobile-js"))) OrElse _
        (TargetInList("dos,wii,xbox") AndAlso RuleIsEnabled("FBL790", "retro-target")) OrElse _
        RuleIsEnabled("FBL702", "networking") OrElse RuleIsEnabled("FBL703", "networking") OrElse _
        (TargetLacksProcessSupport() AndAlso RuleIsEnabled("FBL700", "platform")) OrElse _
        (TargetLacksTcpSupport() AndAlso RuleIsEnabled("FBL701", "platform")) OrElse _
        (TargetLacksThreadSupport() AndAlso RuleIsEnabled("FBL710", "platform")) OrElse _
        (TargetHasLimitedFilesystem() AndAlso RuleIsEnabled("FBL720", "platform")) OrElse _
        (TargetIsNotDesktopGraphics() AndAlso (RuleIsEnabled("FBL730", "platform") OrElse RuleIsEnabled("FBL731", "platform"))) OrElse _
        RuleIsEnabled("FBL733", "graphics") OrElse RuleIsEnabled("FBL734", "graphics") OrElse _
        (TargetIsNotDesktopGraphics() AndAlso RuleIsEnabled("FBL737", "graphics")) OrElse _
        (EmbeddedRulesEnabled() AndAlso RuleIsEnabled("FBL740", "platform")) OrElse _
        (PortableRulesEnabled() AndAlso RuleIsEnabled("FBL750", "platform")))
End Function

Function SemanticArrayModuleRulesEnabled() As Integer
    Return (((Options.EnableQbCompat OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL520", "arrays")) OrElse _
        RuleIsEnabled("FBL521", "arrays"))
End Function

Function SemanticRoutinePolicyRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL110", "design") OrElse RuleIsEnabled("FBL111", "design") OrElse RuleIsEnabled("FBL113", "design") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-025", "design")))
End Function

Function SemanticFloatingComparisonsEnabled() As Integer
    Return (RuleIsEnabled("FBL-NUM-013", "num") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-044", "num")) OrElse _
        (RuleIsEnabled("FBL-NUM-013", "num") = 0 AndAlso RuleIsEnabled("FBL407", "numeric")))
End Function

Function SemanticFloatingArithmeticEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-022", "num"))
End Function

Function SemanticFloatingLoopCountersEnabled() As Integer
    Return RuleIsEnabled("FBL-LOOP-010", "loop")
End Function

Function SemanticAssertionRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-TEST-001", "test") OrElse RuleIsEnabled("FBL-TEST-002", "test") OrElse RuleIsEnabled("FBL-TEST-006", "test") OrElse _
        RuleIsEnabled("FBL-TEST-007", "test") OrElse RuleIsEnabled("FBL-TEST-008", "test") OrElse _
        (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-SEC-023", "sec") OrElse _
         RuleIsEnabled("FBL-TEST-009", "test"))))
End Function

Function SemanticBooleanApiRulesEnabled() As Integer
    Return (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-API-008", "api") OrElse _
        RuleIsEnabled("FBL-API-009", "api") OrElse RuleIsEnabled("FBL-API-010", "api")))
End Function

Function SemanticLockBalanceRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-PAIR-001", "pair") OrElse RuleIsEnabled("FBL-PAIR-002", "pair") OrElse _
        RuleIsEnabled("FBL-PAIR-004", "pair") OrElse RuleIsEnabled("FBL319", "resources") OrElse _
        RuleIsEnabled("FBL712", "threads") OrElse RuleIsEnabled("FBL732", "graphics")
End Function

Function SemanticThreadAccessRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-PAIR-003", "pair") OrElse RuleIsEnabled("FBL711", "threads")
End Function

Function SemanticPreprocessorPolicyRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-PP-002", "preproc") OrElse RuleIsEnabled("FBL-PP-003", "preproc") OrElse _
        RuleIsEnabled("FBL751", "portability") OrElse RuleIsEnabled("FBL953", "preprocessor") OrElse RuleIsEnabled("FBL972", "generated-c")
End Function

Function SemanticSecurityBoundaryRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-SEC-001", "sec") OrElse RuleIsEnabled("FBL-SEC-002", "sec") OrElse _
        RuleIsEnabled("FBL-SEC-003", "sec") OrElse RuleIsEnabled("FBL-SEC-005", "sec") OrElse _
        RuleIsEnabled("FBL-SEC-006", "sec") OrElse RuleIsEnabled("FBL-SEC-007", "sec") OrElse _
        RuleIsEnabled("FBL-BUILD-001", "build") OrElse RuleIsEnabled("FBL-BUILD-002", "build") OrElse _
        RuleIsEnabled("FBL-BUILD-003", "build") OrElse RuleIsEnabled("FBL-BUILD-004", "build") OrElse RuleIsEnabled("FBL-BUILD-005", "build")
End Function

Function SemanticManualLoopPolicyEnabled() As Integer
    ' A ban on event or polling loops must be requested independently, not
    ' silently enabled by strict, portable or the general style profile.
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-021", "manual-loop-policy")
End Function

Function SemanticEmptyCommentPoliciesEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DOC-EMPTY-001", "empty-comment-policy") OrElse _
        RuleIsEnabled("FBL-DOC-EMPTY-002", "empty-comment-policy"))
End Function

Function SemanticGlobalNamePolicyEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NAME-012", "naming")
End Function

Function SemanticLocalNamePolicyEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NAME-013", "naming")
End Function

Function SemanticMemberNamePolicyEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NAME-017", "naming")
End Function

Function SemanticDeclarationNamePoliciesEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-NAME-014", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-015", "naming") OrElse RuleIsEnabled("FBL-NAME-016", "naming"))
End Function

Function SemanticContractRulesEnabled() As Integer
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-VA-001", "api") OrElse _
       RuleIsEnabled("FBL-VA-002", "api")) Then Return -1
    If SelectedRuleCount > 0 AndAlso Options.DuplicateCodeMinStatements > 0 AndAlso RuleIsEnabled("FBL-DESIGN-022", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-029", "sec") Then Return -1
    If SelectedRuleCount > 0 AndAlso Len(Options.SignificantDropTypes) > 0 AndAlso RuleIsEnabled("FBL-LIFE-005", "lifecycle") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-THREAD-009", "threads") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-047", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-048", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-049", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-THREAD-007", "thread") OrElse RuleIsEnabled("FBL-THREAD-008", "thread")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DATA-012", "data-flow") Then Return -1
    If Len(Options.RequiredIncludePaths) > 0 AndAlso RuleIsEnabled("FBL-INC-017", "inc") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-050", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-051", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso Len(Options.DeprecatedArguments) AndAlso RuleIsEnabled("FBL-API-052", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso Len(Options.DeprecatedTypes) AndAlso RuleIsEnabled("FBL-API-053", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INC-024", "include") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-IO-028", "io") Then Return -1
    If SelectedRuleCount > 0 AndAlso Len(Options.IdentifierNamePatterns) AndAlso RuleIsEnabled("FBL-NAME-020", "naming") Then Return -1
    If SelectedRuleCount > 0 AndAlso Len(Options.PreferredIncludes) AndAlso RuleIsEnabled("FBL-INC-025", "include-policy") Then Return -1
    If SelectedRuleCount > 0 AndAlso Len(Options.DeclarationOrder) AndAlso RuleIsEnabled("FBL-ORDER-001", "declaration-order") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NAME-021", "namespace-style") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ASSIGN-015", "assignment") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INC-026", "include-policy") Then Return -1
    If SelectedRuleCount > 0 AndAlso Len(Options.RestrictedIncludeRoots) AndAlso RuleIsEnabled("FBL-INC-027", "include-policy") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CTOR-007", "ctor") Then Return -1
    If RuleIsEnabled("FBL-CF-005", "cf") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-042", "type-safety") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-038", "string") OrElse _
        RuleIsEnabled("FBL-STR-039", "string") OrElse _
        RuleIsEnabled("FBL-ARR-021", "array") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-045", "bool") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-BOOL-046", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-047", "bool")) Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-ARR-022", "array") OrElse _
        RuleIsEnabled("FBL-NUM-062", "num")) Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-NUM-058", "num") OrElse RuleIsEnabled("FBL-NUM-059", "num") OrElse RuleIsEnabled("FBL-NUM-060", "num") OrElse _
        RuleIsEnabled("FBL-NUM-061", "num")) Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-ARR-018", "arrays") OrElse _
        RuleIsEnabled("FBL-ARR-019", "arrays") OrElse RuleIsEnabled("FBL-ARR-020", "arrays") OrElse _
        RuleIsEnabled("FBL-STR-037", "string")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ERR-020", "err") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-STR-040", "string") OrElse _
        RuleIsEnabled("FBL-STR-041", "string")) Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DOC-029", "doc") OrElse _
        RuleIsEnabled("FBL-DOC-030", "doc")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DOC-028", "doc") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DOC-026", "doc") OrElse _
        RuleIsEnabled("FBL-DOC-027", "doc")) Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DOC-021", "doc") OrElse _
        RuleIsEnabled("FBL-DOC-022", "doc") OrElse RuleIsEnabled("FBL-DOC-023", "doc") OrElse RuleIsEnabled("FBL-DOC-024", "doc") OrElse _
        RuleIsEnabled("FBL-DOC-025", "doc")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CF-013", "control-flow") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DECL-035", "decl") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INC-023", "inc") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CTOR-004", "ctor") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CTOR-005", "ctor") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LINK-001", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-041", "type-safety") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DECL-034", "decl") OrElse _
       RuleIsEnabled("FBL-DECL-039", "decl")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-IO-025", "io") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-024", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-053", "num") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-049", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-013", "ret") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-014", "ret") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-046", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-039", "bool") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-040", "bool") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-CASE-013", "case") OrElse _
        RuleIsEnabled("FBL-CASE-014", "case")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ASSIGN-008", "assign") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ASSIGN-009", "assign") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-046", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-045", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-054", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-042", "string") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-027", "string") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-030", "sec") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-040", "api") Then Return -1
    If Len(Options.FacadeHeaderPaths) > 0 AndAlso RuleIsEnabled("FBL-INC-018", "inc") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DATA-013", "data-flow") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-033", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-METH-008", "method") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-039", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ENUM-008", "enum") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ASSIGN-014", "assignment") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-052", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-037", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-038", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-030", "str") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-053", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-051", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-055", "num") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-021", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-056", "num") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-ARR-016", "arr") OrElse _
       RuleIsEnabled("FBL-IO-026", "io") OrElse RuleIsEnabled("FBL-API-044", "api") OrElse _
       RuleIsEnabled("FBL-API-045", "api")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PERF-001", "performance") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PERF-002", "performance") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PERF-003", "performance") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PERF-004", "performance") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-023", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-METH-009", "method") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ARR-015", "arr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-THREAD-005", "threads") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-THREAD-006", "thread") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INIT-005", "init") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INIT-006", "init") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-ARR-017", "arr") OrElse _
       RuleIsEnabled("FBL-NAME-019", "naming")) Then Return -1
    ' Const results and nontrivial locals use ContractSymbols. Parameter
    ' typing and getter results instead query the validated native index.
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-RET-011", "ret") OrElse _
       RuleIsEnabled("FBL-DATA-011", "data-flow")) Then Return -1
    ' Local literal policies query the validated schema index directly.
    ' The separate symbol/call contract projection adds whole-model work
    ' without establishing any input they use. Regex arguments still
    ' need that projection for their actual call and formal ownership.
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-STR-033", "string") OrElse (RuleIsEnabled("FBL-STR-034", "string") OrElse (RuleIsEnabled("FBL-STR-035", "string") OrElse RuleIsEnabled("FBL-STR-036", "string")))) Then Return -1
    If (Len(Options.BannedApis) OrElse Len(Options.ExtendedBannedApis)) AndAlso RuleIsEnabled("FBL-API-043", "api") Then Return -1
    If Len(Options.BadBuiltins) AndAlso RuleIsEnabled("FBL-BUILTIN-001", "builtin-policy") Then Return -1
    If Len(Options.RequiredIncludes) AndAlso RuleIsEnabled("FBL-INC-021", "required-includes") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-INC-020", "header-guard-policy") OrElse _
        RuleIsEnabled("FBL-INC-022", "include-placement") OrElse RuleIsEnabled("FBL-FILE-NAME-002", "filename-policy") OrElse _
        RuleIsEnabled("FBL-SEC-035", "sec") OrElse RuleIsEnabled("FBL-SEC-036", "sec")) Then Return -1
    If Len(Options.DummyVariableRegex) AndAlso RuleIsEnabled("FBL-NAME-018", "naming") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-040", "format") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-041", "format") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-042", "format") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-043", "format") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-IO-027", "io") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CASE-015", "case") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-CF-016", "control-flow") Then Return -1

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
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LIFE-004", "life") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-034", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-032", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-SEC-034", "sec") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-050", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PTR-048", "ptr") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INIT-004", "init") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-UDT-002", "udt") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-UDT-003", "udt") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-020", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-PAIR-008", "pair") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-MEM-005", "mem") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-037", "format") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-038", "format") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-FMT-039", "format") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DBG-001", "debugger") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-026", "string") Then Return -1
    If Len(Options.DisallowedTypes) > 0 AndAlso RuleIsEnabled("FBL-API-030", "api") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DATA-010", "data-flow") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-015", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-022", "loop") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-016", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-017", "design") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-018", "design") Then Return -1
    If RuleIsEnabled("FBL-PTR-043", "ptr") Then Return -1
    If RuleIsEnabled("FBL-IO-023", "io") OrElse RuleIsEnabled("FBL-API-027", "api") OrElse _
       RuleIsEnabled("FBL-API-028", "api") OrElse RuleIsEnabled("FBL-API-029", "api") OrElse _
       RuleIsEnabled("FBL-STR-023", "string") OrElse RuleIsEnabled("FBL-MEM-004", "memory") OrElse _
       RuleIsEnabled("FBL-PTR-040", "ptr") OrElse RuleIsEnabled("FBL-PTR-041", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-042", "ptr") OrElse RuleIsEnabled("FBL-INIT-003", "init") Then Return -1
    If SemanticGlobalNamePolicyEnabled() Then Return -1
    If SemanticLocalNamePolicyEnabled() Then Return -1
    If SemanticMemberNamePolicyEnabled() Then Return -1
    If SemanticDeclarationNamePoliciesEnabled() Then Return -1
    If SemanticEmptyCommentPoliciesEnabled() Then Return -1
    If SemanticManualLoopPolicyEnabled() Then Return -1
    If SemanticPointerCastPoliciesEnabled() Then Return -1
    If SemanticTypedPointerRulesEnabled() Then Return -1
    If SemanticPreprocessorPolicyRulesEnabled() Then Return -1
    If SemanticThreadAccessRulesEnabled() Then Return -1
    If SemanticLockBalanceRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL-SEC-024", "sec") OrElse _
       RuleIsEnabled("FBL-SEC-025", "sec") OrElse _
       RuleIsEnabled("FBL-SEC-026", "sec") Then Return -1
    If SemanticSecurityBoundaryRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL-TEST-003", "test") Then Return -1
    If RuleIsEnabled("FBL-PP-001", "preproc") Then Return -1
    If RuleIsEnabled("FBL951", "preprocessor") Then Return -1
    If RuleIsEnabled("FBL310", "symbols") OrElse RuleIsEnabled("FBL314", "bindings") OrElse _
       RuleIsEnabled("FBL321", "type-safety") Then Return -1
    If RuleIsEnabled("FBL301", "symbols") OrElse RuleIsEnabled("FBL311", "data-flow") OrElse RuleIsEnabled("FBL316", "memory") Then Return -1
    If RuleIsEnabled("FBL-DOC-FILE-002", "doc-file") OrElse RuleIsEnabled("FBL-DOC-FILE-003", "doc-file") OrElse _
       RuleIsEnabled("FBL-DOC-FILE-004", "doc-file") OrElse RuleIsEnabled("FBL-DOC-FILE-008", "doc-file") Then Return -1
    If RuleIsEnabled("FBL613", "control-flow") OrElse RuleIsEnabled("FBL-ERR-003", "err") OrElse _
       RuleIsEnabled("FBL-ERR-010", "err") Then Return -1
    If RuleIsEnabled("FBL101", "control-flow") Then Return -1
    If RuleIsEnabled("FBL704", "networking") OrElse RuleIsEnabled("FBL705", "networking") Then Return -1
    If SemanticRoutinePolicyRulesEnabled() Then Return -1
    If SemanticArrayModuleRulesEnabled() Then Return -1
    If SemanticRuntimePlatformRulesEnabled() Then Return -1
    If SemanticCFormatRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL-METH-001", "method") Then Return -1
    If PortableRulesEnabled() AndAlso RuleIsEnabled("FBL007", "portability") Then Return -1
    If (TargetInList("embedded,nuttx") AndAlso RuleIsEnabled("FBL770", "embedded")) OrElse _
       (TargetInList("dos,wii,xbox") AndAlso RuleIsEnabled("FBL791", "retro-target")) Then Return -1
    If RuleIsEnabled("FBL-OPT-003", "opt") OrElse RuleIsEnabled("FBL-OPT-005", "opt") OrElse _
       RuleIsEnabled("FBL-OPT-006", "opt") Then Return -1
    If RuleIsEnabled("FBL-OPT-001", "opt") OrElse RuleIsEnabled("FBL-OPT-002", "opt") OrElse _
       RuleIsEnabled("FBL-OPT-007", "opt") OrElse RuleIsEnabled("FBL-OPT-008", "opt") Then Return -1
    If RuleIsEnabled("FBL-RET-007", "ret") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-010", "ret") Then Return -1
    If RuleIsEnabled("FBL-RET-001", "ret") OrElse RuleIsEnabled("FBL-RET-002", "ret") OrElse _
       RuleIsEnabled("FBL-RET-005", "ret") OrElse RuleIsEnabled("FBL-RET-006", "ret") OrElse _
       (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-009", "ret")) Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-NAME-001", "naming") OrElse RuleIsEnabled("FBL-NAME-002", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-003", "naming") OrElse RuleIsEnabled("FBL-DECL-020", "decl")) Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DESIGN-011", "design") OrElse _
       RuleIsEnabled("FBL-DESIGN-012", "design") OrElse RuleIsEnabled("FBL-DESIGN-013", "design") OrElse _
       RuleIsEnabled("FBL-NUM-040", "num")) Then Return -1
    If RuleIsEnabled("FBL-STYLE-002", "style") Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-STYLE-004", "style") OrElse RuleIsEnabled("FBL-API-013", "api") OrElse _
        RuleIsEnabled("FBL-API-015", "api") OrElse RuleIsEnabled("FBL-API-024", "api") OrElse _
        RuleIsEnabled("FBL-DECL-028", "decl") OrElse RuleIsEnabled("FBL-DECL-032", "decl") OrElse _
        RuleIsEnabled("FBL-METH-002", "method")) Then Return -1
    If RuleIsEnabled("FBL-ASSIGN-002", "assignment") Then Return -1
    If RuleIsEnabled("FBL-ASSIGN-007", "assignment") Then Return -1
    If RuleIsEnabled("FBL-DATA-008", "data-flow") Then Return -1
    If RuleIsEnabled("FBL-ERR-009", "err") OrElse RuleIsEnabled("FBL-RET-008", "ret") OrElse _
       RuleIsEnabled("FBL-PAIR-005", "pair") OrElse RuleIsEnabled("FBL-PAIR-006", "pair") Then Return -1
    If (Options.EnableLibrary OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL900", "preprocessor") Then Return -1
    If RuleIsEnabled("FBL-ABI-002", "abi") OrElse RuleIsEnabled("FBL-ABI-004", "abi") OrElse _
       RuleIsEnabled("FBL320", "bindings") OrElse RuleIsEnabled("FBL970", "generated-c") OrElse RuleIsEnabled("FBL971", "generated-c") OrElse _
       (PortableRulesEnabled() AndAlso RuleIsEnabled("FBL931", "bindings")) OrElse _
       (TargetInList("js,android,wii,xbox,dos,nuttx,embedded") AndAlso RuleIsEnabled("FBL932", "bindings")) Then Return -1
    For Number As Integer = 1 To 10
        If Number = 2 OrElse Number = 3 OrElse Number = 4 Then Continue For
        Dim As String IncludeRule = "FBL-INC-" + Right("00" + LTrim(Str(Number)), 3)
        If RuleIsEnabled(IncludeRule, "inc") Then Return -1
    Next Number
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DATA-006", "data-flow") Then Return -1
    If RuleIsEnabled("FBL-DATA-002", "data-flow") OrElse _
       (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DATA-003", "data-flow") OrElse _
        RuleIsEnabled("FBL-DATA-005", "data-flow"))) Then Return -1
    If SemanticAssemblerPolicyEnabled() OrElse SemanticAssertionRulesEnabled() OrElse _
       SemanticBooleanApiRulesEnabled() OrElse SemanticCloseOnExecEnabled() OrElse SemanticCrtOpenModesEnabled() OrElse _
       SemanticConsoleOutputRulesEnabled() OrElse SemanticEmptyOutputRulesEnabled() OrElse _
       SemanticFloatingArithmeticEnabled() OrElse SemanticFloatingComparisonsEnabled() OrElse _
       SemanticFloatingLoopCountersEnabled() OrElse SemanticFunctionPointerCastEnabled() OrElse _
       SemanticIntegerErasingEnabled() OrElse SemanticIntegerIdentityEnabled() OrElse _
       SemanticIntegerRoundingEnabled() OrElse SemanticIntegralComparisonsEnabled() OrElse _
       SemanticLiteralSourceRulesEnabled() OrElse SemanticQuoteEscapeRulesEnabled() OrElse SemanticEscapeSpellingRulesEnabled() OrElse SemanticModuloOneEnabled() OrElse _
       SemanticNativeSecurityCallsEnabled() OrElse SemanticDefaultArgumentCallsEnabled() OrElse SemanticRedundantPPEnabled() OrElse _
       SemanticStringCastOutputRulesEnabled() OrElse SemanticStringEmptinessEnabled() OrElse _
       SemanticTrimPatternsEnabled() OrElse SemanticUnconditionalPPEnabled() OrElse SemanticConcisePPEnabled() OrElse _
       SemanticUnnecessaryCastEnabled() OrElse SemanticUnusedRoundingEnabled() OrElse SemanticExplicitCastPolicyEnabled() OrElse SemanticPrecedenceRulesEnabled() OrElse SemanticOperatorSpacingRulesEnabled() OrElse SemanticMathGroupingRulesEnabled() Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-LOOP-019", "loop") Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-020", "loop") Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-INC-014", "include") Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-INC-015", "include") OrElse RuleIsEnabled("FBL-INC-016", "include")) Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-GLOB-011", "udt") Then Return -1
    If SemanticTemporaryConstructionEnabled() Then Return -1
    If SemanticExplicitConstructorEnabled() Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-DOC-NS-001", "documentation") Then Return -1
    If RuleIsEnabled("FBL-ASSIGN-003", "assignment") OrElse RuleIsEnabled("FBL-ASSIGN-004", "assignment") Then Return -1
    If RuleIsEnabled("FBL-ASSIGN-001", "assignment") OrElse RuleIsEnabled("FBL-ASSIGN-005", "assignment") Then Return -1
    If RuleIsEnabled("FBL-BOOL-009", "bool") Then Return -1
    If RuleIsEnabled("FBL-BOOL-016", "bool") Then Return -1
    If RuleIsEnabled("FBL-BOOL-018", "bool") OrElse RuleIsEnabled("FBL-BOOL-019", "bool") Then Return -1
    If RuleIsEnabled("FBL-BOOL-008", "bool") OrElse RuleIsEnabled("FBL-BOOL-010", "bool") OrElse RuleIsEnabled("FBL-BOOL-025", "bool") OrElse RuleIsEnabled("FBL-BOOL-022", "bool") Then Return -1
    If RuleIsEnabled("FBL-BOOL-001", "bool") OrElse RuleIsEnabled("FBL-BOOL-002", "bool") OrElse RuleIsEnabled("FBL-BOOL-003", "bool") OrElse RuleIsEnabled("FBL603", "control-flow") Then Return -1
    If RuleIsEnabled("FBL-ENUM-001", "style") Then Return -1
    If SemanticCallApiRulesEnabled() Then Return -1
    If SemanticParameterApiRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL-CF-003", "cf") Then Return -1
    If RuleIsEnabled("FBL-NUM-024", "num") OrElse RuleIsEnabled("FBL-NUM-037", "num") Then Return -1
    If RuleIsEnabled("FBL524", "arrays") OrElse RuleIsEnabled("FBL525", "arrays") Then Return -1
    If RuleIsEnabled("FBL522", "arrays") OrElse RuleIsEnabled("FBL523", "arrays") Then Return -1
    If RuleIsEnabled("FBL514", "strings") OrElse RuleIsEnabled("FBL513", "strings") OrElse RuleIsEnabled("FBL516", "strings") OrElse RuleIsEnabled("FBL517", "file-io") Then Return -1
    If RuleIsEnabled("FBL500", "strings") OrElse RuleIsEnabled("FBL510", "strings") Then Return -1
    If RuleIsEnabled("FBL760", "file-io") OrElse RuleIsEnabled("FBL761", "file-io") OrElse _
       RuleIsEnabled("FBL762", "file-io") OrElse RuleIsEnabled("FBL763", "file-io") Then Return -1
    If RuleIsEnabled("FBL014", "documentation") OrElse RuleIsEnabled("FBL-DOC-BIN-001", "doc-bin") OrElse _
       RuleIsEnabled("FBL-DOC-BIN-002", "doc-bin") OrElse RuleIsEnabled("FBL-DOC-BIN-003", "doc-bin") Then Return -1
    If RuleIsEnabled("FBL-IO-003", "io") OrElse RuleIsEnabled("FBL-IO-004", "io") OrElse RuleIsEnabled("FBL318", "resources") Then Return -1
    If RuleIsEnabled("FBL-IO-013", "io") Then Return -1
    If RuleIsEnabled("FBL-IO-016", "io") Then Return -1
    If RuleIsEnabled("FBL-IO-015", "io") Then Return -1
    If RuleIsEnabled("FBL-IO-010", "io") OrElse RuleIsEnabled("FBL-IO-011", "io") Then Return -1
    If RuleIsEnabled("FBL-IO-001", "io") OrElse RuleIsEnabled("FBL-IO-014", "io") OrElse RuleIsEnabled("FBL103", "reliability") Then Return -1
    If RuleIsEnabled("FBL-IO-012", "io") Then Return -1
    If RuleIsEnabled("FBL-IO-017", "io") OrElse RuleIsEnabled("FBL-IO-018", "io") Then Return -1
    If RuleIsEnabled("FBL-IO-002", "io") OrElse RuleIsEnabled("FBL-IO-005", "io") OrElse _
       RuleIsEnabled("FBL-IO-019", "io") OrElse RuleIsEnabled("FBL-IO-020", "io") Then Return -1
    If RuleIsEnabled("FBL-ARR-013", "arrays") Then Return -1
    If RuleIsEnabled("FBL-ARR-012", "arrays") Then Return -1
    If RuleIsEnabled("FBL-ARR-002", "arrays") OrElse RuleIsEnabled("FBL-ARR-003", "arrays") OrElse _
       RuleIsEnabled("FBL-ARR-009", "arr") OrElse RuleIsEnabled("FBL-ARR-004", "arr") OrElse _
       RuleIsEnabled("FBL-ARR-007", "arr") Then Return -1
    If RuleIsEnabled("FBL-ARR-005", "arr") OrElse RuleIsEnabled("FBL-ARR-006", "arr") Then Return -1
    If RuleIsEnabled("FBL-ARR-010", "arr") Then Return -1
    If RuleIsEnabled("FBL-LOOP-009", "loop") OrElse RuleIsEnabled("FBL-ARR-008", "arr") Then Return -1
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-LOOP-016", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-017", "loop")) Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-STR-014", "str") Then Return -1
    If RuleIsEnabled("FBL-STR-008", "str") OrElse RuleIsEnabled("FBL-STR-015", "str") OrElse _
       RuleIsEnabled("FBL503", "strings") Then Return -1
    If RuleIsEnabled("FBL-STR-002", "str") OrElse RuleIsEnabled("FBL-STR-011", "str") Then Return -1
    If RuleIsEnabled("FBL-PTR-019", "ptr") OrElse RuleIsEnabled("FBL-PTR-020", "ptr") OrElse RuleIsEnabled("FBL-PTR-021", "ptr") Then Return -1
    If RuleIsEnabled("FBL-IO-006", "io") OrElse RuleIsEnabled("FBL-IO-007", "io") OrElse _
       RuleIsEnabled("FBL-IO-008", "io") OrElse RuleIsEnabled("FBL-STR-009", "str") OrElse _
       RuleIsEnabled("FBL-STR-006", "str") Then Return -1
    If RuleIsEnabled("FBL-LOOP-004", "loop") OrElse RuleIsEnabled("FBL-LOOP-008", "loop") OrElse RuleIsEnabled("FBL-LOOP-018", "loop") Then Return -1
    If RuleIsEnabled("FBL-LOOP-003", "loop") OrElse RuleIsEnabled("FBL-LOOP-011", "loop") Then Return -1
    If RuleIsEnabled("FBL-LOOP-001", "loop") OrElse RuleIsEnabled("FBL-LOOP-002", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-010", "loop") OrElse RuleIsEnabled("FBL-LOOP-014", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-015", "loop-step-style") Then Return -1
    If RuleIsEnabled("FBL422", "binary-layout") OrElse RuleIsEnabled("FBL910", "binary-layout") OrElse _
       RuleIsEnabled("FBL911", "binary-layout") OrElse RuleIsEnabled("FBL912", "binary-layout") OrElse _
       RuleIsEnabled("FBL913", "binary-layout") OrElse RuleIsEnabled("FBL914", "binary-layout") Then Return -1
    If RuleIsEnabled("FBL752", "portability") Then Return -1
    If RuleIsEnabled("FBL425", "type-safety") OrElse RuleIsEnabled("FBL434", "numeric") Then Return -1
    If RuleIsEnabled("FBL421", "type-safety") Then Return -1
    If RuleIsEnabled("FBL428", "type-safety") Then Return -1
    If RuleIsEnabled("FBL430", "numeric") Then Return -1
    If RuleIsEnabled("FBL-NUM-046", "num") OrElse RuleIsEnabled("FBL-NUM-048", "num") Then Return -1
    If RuleIsEnabled("FBL-NUM-050", "num") Then Return -1
    If SemanticFloatLiteralRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL-INIT-001", "init") OrElse RuleIsEnabled("FBL-INIT-002", "init") OrElse _
       RuleIsEnabled("FBL312", "data-flow") Then Return -1
    If RuleIsEnabled("FBL429", "binary-layout") Then Return -1
    If RuleIsEnabled("FBL-PTR-017", "ptr") OrElse RuleIsEnabled("FBL-NUM-038", "num") Then Return -1
    If RuleIsEnabled("FBL-PTR-031", "ptr") OrElse RuleIsEnabled("FBL-PTR-033", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-039", "ptr") Then Return -1
    If RuleIsEnabled("FBL403", "numeric") OrElse RuleIsEnabled("FBL432", "numeric") OrElse _
       RuleIsEnabled("FBL-NUM-011", "num") OrElse RuleIsEnabled("FBL-NUM-012", "num") OrElse _
       RuleIsEnabled("FBL-NUM-034", "num") Then Return -1
    If RuleIsEnabled("FBL-NUM-004", "num") OrElse RuleIsEnabled("FBL-NUM-006", "num") OrElse _
       RuleIsEnabled("FBL-NUM-008", "num") OrElse RuleIsEnabled("FBL-NUM-019", "num") OrElse _
       RuleIsEnabled("FBL-NUM-020", "num") OrElse RuleIsEnabled("FBL-NUM-021", "num") OrElse _
       RuleIsEnabled("FBL-NUM-035", "num") Then Return -1
    If RuleIsEnabled("FBL-PTR-010", "ptr") OrElse RuleIsEnabled("FBL-PTR-022", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-032", "ptr") OrElse RuleIsEnabled("FBL-PTR-034", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-023", "ptr") Then Return -1
    If RuleIsEnabled("FBL-PTR-013", "ptr") OrElse RuleIsEnabled("FBL-PTR-014", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-015", "ptr") OrElse RuleIsEnabled("FBL-PTR-016", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-018", "ptr") OrElse RuleIsEnabled("FBL-PTR-025", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-026", "ptr") OrElse RuleIsEnabled("FBL-PTR-029", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-030", "ptr") Then Return -1
    If RuleIsEnabled("FBL800", "memory") OrElse RuleIsEnabled("FBL-PTR-001", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-002", "ptr") OrElse RuleIsEnabled("FBL-PTR-003", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-035", "ptr") Then Return -1
    If RuleIsEnabled("FBL-PTR-011", "ptr") OrElse RuleIsEnabled("FBL-PTR-012", "ptr") OrElse _
       RuleIsEnabled("FBL427", "lifetime") Then Return -1
    If RuleIsEnabled("FBL804", "memory") OrElse RuleIsEnabled("FBL808", "memory") OrElse _
       RuleIsEnabled("FBL-MEM-003", "mem") OrElse RuleIsEnabled("FBL-PTR-024", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-027", "ptr") OrElse RuleIsEnabled("FBL-PTR-028", "ptr") Then Return -1
    If RuleIsEnabled("FBL805", "memory") OrElse RuleIsEnabled("FBL806", "memory") OrElse _
       RuleIsEnabled("FBL-PTR-009", "ptr") Then Return -1
    If RuleIsEnabled("FBL802", "memory") OrElse RuleIsEnabled("FBL-PTR-004", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-005", "ptr") OrElse RuleIsEnabled("FBL-PTR-006", "ptr") OrElse _
       RuleIsEnabled("FBL-PTR-007", "ptr") OrElse RuleIsEnabled("FBL-PTR-008", "ptr") Then Return -1
    If SemanticPointerCastPoliciesEnabled() Then Return -1
    If SemanticFieldNameRulesEnabled() Then Return -1
    If SemanticHardcodedCredentialRulesEnabled() Then Return -1
    If SemanticEnumNameRulesEnabled() Then Return -1
    If SemanticAcronymNameRulesEnabled() Then Return -1
    If SemanticTypedPointerRulesEnabled() Then Return -1
    If SemanticNameRepetitionRulesEnabled() Then Return -1
    If SemanticVariadicRulesEnabled() Then Return -1
    If SemanticDeniedMacroRulesEnabled() Then Return -1
    If SemanticDeniedApiRulesEnabled() Then Return -1
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DATA-001", "data-flow") Then Return -1
    If SemanticDeclarationBudgetRulesEnabled() Then Return -1
    If SemanticSymbolPolicyRulesEnabled() Then Return -1
    If SemanticLifecycleRulesEnabled() Then Return -1
    If SemanticDispatchRulesEnabled() Then Return -1
    If SemanticDeclarationPolicyRulesEnabled() Then Return -1
    If SemanticCallbackRulesEnabled() Then Return -1
    If SemanticProcedureDocumentationRulesEnabled() Then Return -1
    If SemanticStringDeclarationRulesEnabled() Then Return -1
    If SemanticFieldInitializationRulesEnabled() Then Return -1
    If SemanticBindingScopeRulesEnabled() Then Return -1
    If SemanticCopyRulesEnabled() Then Return -1
    If RuleIsEnabled("FBL-CASE-002", "case") Then Return -1
    If Options.Profile = "strict" OrElse SelectedRuleCount > 0 Then
        If RuleIsEnabled("FBL-METH-003", "method") OrElse _
           RuleIsEnabled("FBL-API-012", "api") OrElse _
           RuleIsEnabled("FBL-API-014", "api") OrElse _
           RuleIsEnabled("FBL-DECL-027", "decl") OrElse _
           RuleIsEnabled("FBL-ENUM-004", "enum") OrElse _
           RuleIsEnabled("FBL-ENUM-005", "enum") Then Return -1
    End If
    If Options.Profile = "style" OrElse SelectedRuleCount > 0 Then
        If RuleIsEnabled("FBL-API-013", "api") OrElse _
           RuleIsEnabled("FBL-API-015", "api") OrElse _
           RuleIsEnabled("FBL-API-016", "api") OrElse _
           RuleIsEnabled("FBL-API-019", "api") OrElse _
           RuleIsEnabled("FBL-API-020", "api") OrElse _
           RuleIsEnabled("FBL-NAME-009", "naming") OrElse _
           RuleIsEnabled("FBL-DECL-028", "decl") OrElse _
           RuleIsEnabled("FBL-METH-002", "method") OrElse _
           RuleIsEnabled("FBL-METH-006", "method") OrElse _
           RuleIsEnabled("FBL-DESIGN-004", "design") OrElse _
           RuleIsEnabled("FBL-DESIGN-006", "design") OrElse _
           RuleIsEnabled("FBL-DESIGN-010", "design") OrElse _
           RuleIsEnabled("FBL-ENUM-003", "enum") Then Return -1
    End If
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ENUM-002", "enum") Then Return -1
    Return 0
End Function

Function SemanticEnumRulesEnabled() As Integer
    If RuleIsEnabled("FBL-CASE-002", "case") Then Return -1
    If (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-ENUM-004", "enum") OrElse _
        RuleIsEnabled("FBL-ENUM-005", "enum")) Then Return -1
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-ENUM-003", "enum") Then Return -1
    Return (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-ENUM-002", "enum"))
End Function

Sub ResetSemanticContracts()
    ContractFactsComplete = 0
    ContractTargetText = ""
    ContractLanguageText = ""
    ContractParameterCount = 0
    ContractDeclarationCount = 0
    ContractSourceReferenceCount = 0
    ContractEnumBytes = 0
    Erase ContractSymbols
    Erase ContractParameters
    Erase ContractDeclarations
    Erase ContractNodes
    Erase ContractSourceReferences
End Sub

Function ContractCanonicalId(ByRef ValueText As String, _
    CanonicalIds() As LongInt) As LongInt

    Dim As LongInt SymbolId
    If FblintParseSemanticInteger(ValueText, SymbolId) = 0 OrElse _
       SymbolId < 1 OrElse SymbolId > UBound(CanonicalIds) Then Return 0
    Dim As LongInt CanonicalId = CanonicalIds(SymbolId)
    If CanonicalId < 1 OrElse CanonicalId > UBound(CanonicalIds) Then
        TraceLog "semantic contract canonical identity outside symbol table: " + ValueText + _
            " -> " + LTrim(Str(CanonicalId))
        Return 0
    End If
    Return CanonicalId
End Function

Function ContractParameterAt(ByVal ProcedureId As LongInt, _
    ByVal Ordinal As LongInt) As LongInt

    Dim As LongInt ParameterIndex
    Dim As LongInt VisitedCount

    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return -1
    ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Do While ParameterIndex >= 0
        If ParameterIndex >= ContractParameterCount Then Return -1
        VisitedCount += 1
        If VisitedCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then Return -1
        If ContractParameters(ParameterIndex).Ordinal = Ordinal Then Return ParameterIndex
        ParameterIndex = ContractParameters(ParameterIndex).NextParameter - 1
    Loop
    Return -1
End Function

Function ContractRememberParameter(Fields() As String, _
    CanonicalIds() As LongInt) As Integer

    Dim As LongInt ProcedureId = ContractCanonicalId(Fields(1), CanonicalIds())
    Dim As LongInt ParameterId = ContractCanonicalId(Fields(2), CanonicalIds())
    Dim As LongInt Ordinal
    Dim As LongInt ParameterIndex

    If ProcedureId = 0 OrElse ParameterId = 0 Then Return 0
    ' The receiver is not a caller-supplied slot. Its exact body variable
    ' distinguishes This from parameters and locals containing other objects.
    If Fields(8) = "1" Then
        ContractSymbols(ProcedureId).ReceiverParameterId = ParameterId
        ContractSymbols(ProcedureId).ReceiverVariableId = ContractCanonicalId(Fields(7), CanonicalIds())
        Return -1
    End If
    If FblintParseSemanticInteger(Fields(3), Ordinal) = 0 Then Return 0
    ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
    If ParameterIndex < 0 Then
        If ContractParameterCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then Return 0
        If ContractParameterCount > UBound(ContractParameters) Then
            ReDim Preserve ContractParameters(0 To _
                (UBound(ContractParameters) * 2) + 1) As SemanticContractParameter
        End If
        ParameterIndex = ContractParameterCount
        ContractParameterCount += 1
        ContractParameters(ParameterIndex).NextParameter = _
            ContractSymbols(ProcedureId).FirstParameter
        ContractSymbols(ProcedureId).FirstParameter = ParameterIndex + 1
    End If
    With ContractParameters(ParameterIndex)
        .SymbolId = ParameterId
        ' Prototype snapshots have no body variable. A later zero must not
        ' erase the actual variable exported with the accepted definition.
        If ContractCanonicalId(Fields(7), CanonicalIds()) > 0 Then _
            .VariableId = ContractCanonicalId(Fields(7), CanonicalIds())
        .Ordinal = Ordinal
        .OptionalFlag = (Fields(5) = "1")
        .ModeText = Fields(4)
        .DescriptorRank = ValLng(Fields(6))
    End With
    Return -1
End Function

Function ContractEnsureNode(ByVal NodeId As LongInt) As Integer
    Dim As LongInt NewCapacity
    ' AST node identities have their own ceiling. A large unit can have many
    ' more nodes than symbols without exceeding the accepted model budget.
    If NodeId < 1 OrElse NodeId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then Return 0
    If NodeId <= UBound(ContractNodes) Then Return -1
    NewCapacity = UBound(ContractNodes)
    Do While NewCapacity < NodeId
        NewCapacity = (NewCapacity * 2) + 1
        If NewCapacity > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then _
            NewCapacity = FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
    Loop
    ReDim Preserve ContractNodes(0 To NewCapacity) As SemanticContractNode
    Return -1
End Function


' -------------------------------------------------------------------------
' Selective retention after complete schema validation
' -------------------------------------------------------------------------

Function CaptureSemanticContracts(ByRef ModelPath As String, _
    LatestTypes() As String, CanonicalIds() As LongInt, _
    ByVal SchemaVersion As String = "20") As Integer

    Dim As FblintModelCursor ModelCursor
    Dim As Integer FileNumber
    Dim As Integer Valid = -1
    Dim As LongInt SymbolId
    Dim As LongInt OwnerId
    Dim As LongInt NodeId
    Dim As LongInt ParentId
    Dim As LongInt DeclarationIndex
    Dim As LongInt BindingOrdinal
    Dim As String LineText
    Dim As String Fields(0 To 18)

    ResetSemanticContracts
    If UBound(CanonicalIds) < 1 OrElse _
       UBound(CanonicalIds) > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then Return 0
    ReDim ContractSymbols(0 To UBound(CanonicalIds)) As SemanticContractSymbol
    ReDim ContractParameters(0 To INITIAL_ARRAY_CAPACITY - 1) As SemanticContractParameter
    ReDim ContractDeclarations(0 To INITIAL_ARRAY_CAPACITY - 1) As SemanticContractDeclaration
    ReDim ContractNodes(0 To INITIAL_ARRAY_CAPACITY - 1) As SemanticContractNode
    ReDim ContractSourceReferences(0 To INITIAL_ARRAY_CAPACITY - 1) As SemanticContractReference

    For SymbolId = 1 To UBound(LatestTypes)
        If SymbolId > UBound(ContractSymbols) Then Exit For
        ContractSymbols(SymbolId).CanonicalId = CanonicalIds(SymbolId)
        If Len(LatestTypes(SymbolId)) = 0 OrElse CanonicalIds(SymbolId) <> SymbolId Then Continue For
        LineText = LatestTypes(SymbolId)
        If Schema20Fields(LineText, Fields(), SchemaVersion) = 0 Then
            Valid = 0
            Exit For
        End If
        With ContractSymbols(SymbolId)
            .ClassId = Schema20ClassId(Fields(3))
            .NameText = UCase(Fields(2))
            .TypeText = Fields(5)
            .DataTypeId = ValLng(Fields(6))
            .SubTypeId = ContractCanonicalId(Fields(7), CanonicalIds())
            .OwnerId = ContractCanonicalId(Fields(8), CanonicalIds())
            .Attributes = ValLng(Fields(10))
            .StatusFlags = ValLng(Fields(12))
            .ElementBytes = ValLng(Fields(13))
            .StorageText = Fields(17)
            .ProcedureAttributes = ValLng(Fields(11))
            .VisibilityText = Fields(16)
            .OriginText = Fields(18)
            .AliasText = Fields(15)
            .IsUnion = (Fields(3) = "union")
        End With
    Next SymbolId
    FileNumber = FreeFile
    If Valid = 0 OrElse FblintCursorOpen(ModelCursor, ModelPath) = 0 Then
        ResetSemanticContracts
        Return 0
    End If
    Do While FblintCursorNext(ModelCursor, LineText) <> 0
        If Schema20Fields(LineText, Fields(), SchemaVersion) = 0 Then
            Valid = 0
            Exit Do
        End If
        Select Case Fields(0)
        Case "DCL"
            If SchemaVersion = "27" AndAlso Fields(3) = "procedure-prototype" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                If SymbolId > 0 AndAlso ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
                   ContractSymbols(SymbolId).ProcedurePrototypeRowId = 0 Then _
                    ContractSymbols(SymbolId).ProcedurePrototypeRowId = ValLng(Fields(1))
            End If
            If SchemaVersion = "27" AndAlso Fields(3) = "parameter-definition" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                If SymbolId > 0 AndAlso ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then _
                    ContractSymbols(SymbolId).ParameterDefinitionRowId = ValLng(Fields(1))
            End If
        Case "Q"
            ContractTargetText = Fields(2)
            ContractLanguageText = Fields(4)
        Case "F"
            SymbolId = ContractCanonicalId(Fields(1), CanonicalIds())
            If SymbolId = 0 Then
                Valid = 0
                Exit Do
            End If
            With ContractSymbols(SymbolId)
                .ProcedureKind = Fields(2)
                .CallingConvention = Fields(3)
                .ReturnByRef = (Fields(6) = "1")
                .OperatorText = Fields(10)
                .ExplicitCount = ValLng(Fields(4))
                .OverrideId = ContractCanonicalId(Fields(11), CanonicalIds())
                .VirtualSlot = ValLng(Fields(12))
            End With
        Case "G"
            If ContractRememberParameter(Fields(), CanonicalIds()) = 0 Then
                Valid = 0
                Exit Do
            End If
        Case "U"
            SymbolId = ContractCanonicalId(Fields(1), CanonicalIds())
            If SymbolId > 0 Then
                ContractSymbols(SymbolId).BaseTypeId = ContractCanonicalId(Fields(3), CanonicalIds())
                ContractSymbols(SymbolId).EnumElementCount = ValLng(Fields(9))
            End If
        Case "A"
            SymbolId = ContractCanonicalId(Fields(1), CanonicalIds())
            If SymbolId > 0 Then
                ContractSymbols(SymbolId).ArrayRank = ValLng(Fields(2))
                ContractSymbols(SymbolId).ArrayIsRuntime = (Fields(4) = "runtime")
            End If
        Case "Y"
            If Fields(1) = "10" Then ContractEnumBytes = ValLng(Fields(4))
        Case "B"
            BindingOrdinal += 1
            SymbolId = ContractCanonicalId(Fields(1), CanonicalIds())
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                TraceLog "semantic contract binding outside retained symbol table: " + _
                    Fields(1) + " -> " + LTrim(Str(SymbolId))
                Valid = 0: Exit Do
            End If
            If Fields(2) = "reference" Then
                If SymbolId > 0 Then ContractSymbols(SymbolId).HasBindingReference = -1
                ' First physical uses retain real spelling for implicit legacy
                ' bindings without pretending that a use was a declaration.
                If SymbolId > 0 AndAlso Fields(3) = "1" AndAlso Fields(5) = Fields(7) AndAlso _
                   ContractSymbols(SymbolId).FirstSourceReference = 0 Then
                    If ContractSourceReferenceCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
                        Valid = 0
                        Exit Do
                    End If
                    If ContractSourceReferenceCount > UBound(ContractSourceReferences) Then
                        ReDim Preserve ContractSourceReferences(0 To _
                            (UBound(ContractSourceReferences) * 2) + 1) As SemanticContractReference
                    End If
                    With ContractSourceReferences(ContractSourceReferenceCount)
                        .SymbolId = SymbolId
                        .SourcePath = Fields(4)
                        .LineNumber = ValLng(Fields(5))
                        .StartColumn = ValLng(Fields(6))
                        .EndColumn = ValLng(Fields(8))
                    End With
                    ContractSymbols(SymbolId).FirstSourceReference = ContractSourceReferenceCount + 1
                    ContractSourceReferenceCount += 1
                End If
                Continue Do
            End If
            If Fields(2) <> "declaration" OrElse Fields(3) <> "1" OrElse _
               Fields(5) <> Fields(7) Then Continue Do
            Select Case ContractSymbols(SymbolId).ClassId
            Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC, FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM, _
                 FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD, FBLINT_SEMANTIC_SYMBOL_CLASS_VAR, _
                 FBLINT_SEMANTIC_SYMBOL_CLASS_CONST, FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM, _
                 FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS, _
                 CONTRACT_SYMBOL_TYPEDEF, 8, 5
                If ContractDeclarationCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
                    Valid = 0
                    Exit Do
                End If
                If ContractDeclarationCount > UBound(ContractDeclarations) Then
                    ReDim Preserve ContractDeclarations(0 To _
                        (UBound(ContractDeclarations) * 2) + 1) As SemanticContractDeclaration
                End If
                DeclarationIndex = ContractDeclarationCount
                ContractDeclarationCount += 1
                With ContractDeclarations(DeclarationIndex)
                    .SymbolId = SymbolId
                    .BindingOrdinal = BindingOrdinal
                    If SchemaVersion = "27" Then .StatementId = Schema27Number( _
                        Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal))), 3)
                    .SourcePath = Fields(4)
                    .LineNumber = ValLng(Fields(5))
                    .StartColumn = ValLng(Fields(6))
                    .EndColumn = ValLng(Fields(8))
                    .NextDeclaration = ContractSymbols(SymbolId).FirstDeclaration
                End With
                ContractSymbols(SymbolId).FirstDeclaration = DeclarationIndex + 1
            End Select
        Case "P"
            SymbolId = ContractCanonicalId(Fields(1), CanonicalIds())
            If SymbolId > 0 Then
                With ContractSymbols(SymbolId)
                    .BodySourcePath = Fields(8)
                    .BodyStartLine = ValLng(Fields(6))
                    .BodyEndLine = ValLng(Fields(7))
                End With
            End If
        Case "N"
            NodeId = ValLng(Fields(1))
            If ContractEnsureNode(NodeId) = 0 Then
                Valid = 0
                Exit Do
            End If
            ContractNodes(NodeId).ClassId = ValLng(Fields(4))
            ContractNodes(NodeId).OperatorText = Fields(6)
            ContractNodes(NodeId).DataTypeId = ValLng(Fields(8))
            ContractNodes(NodeId).SymbolId = ContractCanonicalId(Fields(9), CanonicalIds())
            ContractNodes(NodeId).SubTypeId = ContractCanonicalId(Fields(10), CanonicalIds())
            If Fields(3) = "root" Then
                ContractNodes(NodeId).OwnerId = ContractCanonicalId(Fields(2), CanonicalIds())
                ContractNodes(NodeId).RootId = NodeId
            Else
                ParentId = ValLng(Fields(2))
                If ContractEnsureNode(ParentId) = 0 Then
                    Valid = 0
                    Exit Do
                End If
                ContractNodes(NodeId).OwnerId = ContractNodes(ParentId).OwnerId
                ContractNodes(NodeId).RootId = ContractNodes(ParentId).RootId
                ContractNodes(NodeId).ParentId = ParentId
                ContractNodes(NodeId).BodyScaffold = ContractNodes(ParentId).BodyScaffold
                If Fields(3) = "left" Then
                    ContractNodes(ParentId).LeftId = NodeId
                ElseIf Fields(3) = "right" Then
                    ContractNodes(ParentId).RightId = NodeId
                End If
            End If
            If ContractNodes(NodeId).ClassId = 24 Then
                SymbolId = ContractNodes(NodeId).SymbolId
                If SymbolId > 0 Then ContractSymbols(SymbolId).DeclarationRootId = ContractNodes(NodeId).RootId
            End If
            ' The default result initialization and final result load exist
            ' even in an empty Function. They do not prove a user body.
            If ContractNodes(NodeId).ClassId = 1 AndAlso Fields(3) = "root" Then
                ContractNodes(NodeId).BodyScaffold = -1
            ElseIf ContractNodes(NodeId).ClassId = 24 Then
                SymbolId = ContractCanonicalId(Fields(9), CanonicalIds())
                If SymbolId > 0 AndAlso ContractSymbols(SymbolId).OriginText = "compiler" Then
                    ContractNodes(NodeId).BodyScaffold = -1
                End If
            End If
            ' A declaration of the lowered receiver is not a receiver use.
            ' VAR nodes are actual values; B also covers unevaluated queries.
            If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                SymbolId = ContractCanonicalId(Fields(9), CanonicalIds())
                If SymbolId > 0 Then ContractSymbols(SymbolId).HasAstValueReference = -1
            End If
            OwnerId = ContractNodes(NodeId).OwnerId
            If OwnerId > 0 AndAlso ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                Select Case ContractNodes(NodeId).ClassId
                Case 0, 15, 21, 24, 30, 33, 34, 35, 43
                    ' NOP, LINK, LABEL, DECL, DBG, SCOPE and PROC are scaffolding.
                Case 27, 28
                    ' Literal backend text and assembly can use unnamed ABI registers.
                    ContractSymbols(OwnerId).BodyHasOpaqueCode = -1
                Case Else
                    If ContractNodes(NodeId).BodyScaffold = 0 Then
                        ContractSymbols(OwnerId).BodyHasOperations = -1
                    End If
                End Select
            End If
        Case "C"
            Select Case Fields(1)
            Case "symbol"
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                If SymbolId > 0 Then ContractSymbols(SymbolId).ConstantKey = Fields(3) + ":" + Fields(4)
            Case "node"
                NodeId = ValLng(Fields(2))
                If ContractEnsureNode(NodeId) = 0 Then
                    Valid = 0
                    Exit Do
                End If
                ContractNodes(NodeId).ConstantKey = Fields(3) + ":" + Fields(4)
            End Select
        Case "K"
            If Fields(3) = "written-override" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                If Fields(1) <> "symbol" OrElse SymbolId = 0 OrElse _
                   ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
                   (Fields(4) <> "0" AndAlso Fields(4) <> "1") Then
                    Valid = 0
                    Exit Do
                End If
                With ContractSymbols(SymbolId)
                    If .HasWrittenOverrideReceipt AndAlso .WrittenOverride <> (Fields(4) = "1") Then
                        Valid = 0
                        Exit Do
                    End If
                    .HasWrittenOverrideReceipt = -1
                    .WrittenOverride = (Fields(4) = "1")
                End With
                Continue Do
            End If
            If Fields(1) = "symbol" AndAlso Fields(3) = "declaration-name" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                If SymbolId > 0 AndAlso ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
                    ContractSymbols(SymbolId).DeclaredParameterName = Fields(4)
                    ContractSymbols(SymbolId).HasDeclaredParameterName = -1
                End If
                Continue Do
            End If
            If Fields(1) = "symbol" AndAlso Fields(3) = "declared-field-count" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                Dim As LongInt FieldCount
                If SymbolId = 0 OrElse ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
                   FblintParseSemanticInteger(Fields(4), FieldCount) = 0 OrElse _
                   FieldCount < 0 OrElse FieldCount > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
                    Valid = 0: Exit Do
                End If
                With ContractSymbols(SymbolId)
                    If .HasDeclaredFieldCount AndAlso .DeclaredFieldCount <> FieldCount Then Valid = 0: Exit Do
                    .DeclaredFieldCount = FieldCount: .HasDeclaredFieldCount = -1
                End With
                Continue Do
            End If
            If Fields(1) = "symbol" AndAlso Fields(3) = "field-array-rank" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                Dim As LongInt FieldRank
                If SymbolId = 0 OrElse ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
                   FblintParseSemanticInteger(Fields(4), FieldRank) = 0 OrElse FieldRank < -1 OrElse FieldRank > 8 Then
                    Valid = 0: Exit Do
                End If
                ContractSymbols(SymbolId).FieldArrayRank = FieldRank
                ContractSymbols(SymbolId).HasFieldArrayRank = -1
                Continue Do
            End If
            If Fields(1) = "symbol" AndAlso Fields(3) = "packing-alignment" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                If SymbolId > 0 Then ContractSymbols(SymbolId).PackingAlignment = ValLng(Fields(4))
            End If
            If Fields(1) = "symbol" AndAlso Fields(3) = "virtual-table-elements" Then
                SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
                If SymbolId > 0 Then ContractSymbols(SymbolId).VirtualTableElements = ValLng(Fields(4))
                Continue Do
            End If
            If Fields(1) <> "node" Then Continue Do
            NodeId = ValLng(Fields(2))
            If ContractEnsureNode(NodeId) = 0 Then
                Valid = 0
                Exit Do
            End If
            If Fields(3) = "initialization" Then ContractNodes(NodeId).InitializationFlag = (Fields(4) = "1")
            If Fields(3) = "memory-operation" Then ContractNodes(NodeId).IsZeroFill = (Fields(4) = "fill")
            If Fields(3) = "fill-byte" Then ContractNodes(NodeId).FillByte = ValLng(Fields(4))
            If Fields(3) = "memory-operation" Then ContractNodes(NodeId).MemoryOperation = Fields(4)
            If Fields(3) = "call-kind" Then ContractNodes(NodeId).CallKind = Fields(4)
            If Fields(3) = "bytes" Then ContractNodes(NodeId).MemoryBytes = ValLng(Fields(4))
            If Fields(3) = "result-edge" Then ContractNodes(NodeId).ResultEdge = Fields(4)
            If Fields(3) = "stack-operation" Then ContractNodes(NodeId).StackOperation = Fields(4)
            If Fields(3) = "branch-kind" Then ContractNodes(NodeId).BranchKind = Fields(4)
            If Fields(3) = "inverse-branch" Then ContractNodes(NodeId).InverseBranch = (Fields(4) = "1")
            If Fields(3) = "byte-offset" Then ContractNodes(NodeId).ByteOffset = ValLng(Fields(4))
            If Fields(3) = "passing-mode" Then ContractNodes(NodeId).ArgumentMode = Fields(4)
            If Fields(3) = "operator-options" Then
                ContractNodes(NodeId).OperatorOptions = ValLng(Fields(4))
                ContractNodes(NodeId).OperatorOptionsKnown = -1
            End If
        Case "H"
            If Fields(1) = "node" AndAlso Fields(3) = "symbol" AndAlso _
               (Fields(5) = "static-target" OrElse Fields(5) = "branch-target" OrElse Fields(5) = "false-target") Then
                NodeId = ValLng(Fields(2))
                If ContractEnsureNode(NodeId) = 0 Then
                    Valid = 0
                    Exit Do
                End If
                If Fields(5) = "static-target" Then
                    ContractNodes(NodeId).StaticTargetId = ContractCanonicalId(Fields(4), CanonicalIds())
                ElseIf Fields(5) = "false-target" Then
                    ContractNodes(NodeId).ConditionalFalseTargetId = ContractCanonicalId(Fields(4), CanonicalIds())
                Else
                    ContractNodes(NodeId).BranchTargetId = ContractCanonicalId(Fields(4), CanonicalIds())
                End If
                Continue Do
            End If
            If Fields(1) <> "symbol" Then Continue Do
            SymbolId = ContractCanonicalId(Fields(2), CanonicalIds())
            If SymbolId = 0 Then Continue Do
            If Fields(3) = "node" Then
                If Fields(5) = "default-initializer" Then ContractSymbols(SymbolId).DefaultNodeId = ValLng(Fields(4))
                If Fields(5) = "initializer" Then ContractSymbols(SymbolId).InitializerNodeId = ValLng(Fields(4))
            ElseIf Fields(3) = "symbol" Then
                Select Case Fields(5)
                Case "default-constructor"
                    ContractSymbols(SymbolId).DefaultConstructorId = ContractCanonicalId(Fields(4), CanonicalIds())
                Case "destructor"
                    ContractSymbols(SymbolId).DestructorId = ContractCanonicalId(Fields(4), CanonicalIds())
                Case "virtual-table"
                    ContractSymbols(SymbolId).VirtualTableId = ContractCanonicalId(Fields(4), CanonicalIds())
                Case "copy-constructor"
                    ContractSymbols(SymbolId).CopyConstructorId = ContractCanonicalId(Fields(4), CanonicalIds())
                Case "const-copy-constructor"
                    ContractSymbols(SymbolId).ConstCopyConstructorId = ContractCanonicalId(Fields(4), CanonicalIds())
                Case "copy-assignment"
                    ContractSymbols(SymbolId).CopyAssignmentId = ContractCanonicalId(Fields(4), CanonicalIds())
                Case "const-copy-assignment"
                    ContractSymbols(SymbolId).ConstCopyAssignmentId = ContractCanonicalId(Fields(4), CanonicalIds())
                End Select
            End If
        End Select
    Loop
    FblintCursorClose ModelCursor
    If Valid = 0 Then
        ResetSemanticContracts
        Return 0
    End If
    For SymbolId = 1 To UBound(ContractSymbols)
        With ContractSymbols(SymbolId)
            If .HasWrittenOverrideReceipt Then
                OwnerId = .OwnerId
                If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then
                    ResetSemanticContracts
                    Return 0
                End If
                If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
                   (.WrittenOverride AndAlso .OverrideId = 0) Then
                    ResetSemanticContracts
                    Return 0
                End If
            End If
        End With
        If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
           ContractSymbols(SymbolId).OriginText = "source" AndAlso _
           (ContractSymbols(SymbolId).ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0 Then
            OwnerId = ContractSymbols(SymbolId).OwnerId
            If OwnerId > 0 Then ContractSymbols(OwnerId).HasUserInstanceMethod = -1
        End If
        If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Continue For
        OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Continue For
        ContractSymbols(SymbolId).NextField = ContractSymbols(OwnerId).FirstField
        ContractSymbols(OwnerId).FirstField = SymbolId
    Next SymbolId
    ' Initializing assignments carry an explicit K flag. Ordinary later writes
    ' are not initializers and cannot be assigned to a declaration by spelling.
    For NodeId = 1 To UBound(ContractNodes)
        If ContractNodes(NodeId).ClassId <> 2 OrElse ContractNodes(NodeId).InitializationFlag = 0 Then Continue For
        ParentId = ContractNodes(NodeId).LeftId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Continue For
        If ContractNodes(ParentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        SymbolId = ContractNodes(ParentId).SymbolId
        If SymbolId > 0 Then ContractSymbols(SymbolId).InitializerAssignmentId = NodeId
    Next NodeId
    ContractFactsComplete = -1
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_contracts.bi
