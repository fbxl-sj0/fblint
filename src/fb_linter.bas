'
' Project: fb-linter
' -----------------
'
' File: fb_linter.bas
'
' Purpose:
'
'     Provide a FreeBASIC-native source linter for this repository.
'
' Responsibilities:
'
'     - validate command-line options and input paths
'     - discover FreeBASIC .bas and .bi source files
'     - coordinate physical-source, semantic and data-flow rule passes
'     - apply explicitly requested, deterministic source repairs
'     - emit stable diagnostic IDs with severity and category
'     - write text, JSONL, GitHub annotation, or CSV automation output
'     - load project policy and expose stable product command-line contracts
'     - overlap bounded compiler queries with main-thread rule analysis
'     - provide CLI help and diagnostic output
'
' Resource ownership:
'
'     - the source cache owns immutable line strings until process exit
'     - the main thread owns semantic models, findings and suppression state
'     - one joined worker may own a compiler query and its temporary outputs
'     - the program entry point closes the optional primary output handle
'     - stdin staging and repair helpers remove files they successfully own
'
' This file intentionally does NOT contain:
'
'     - application-specific source parsing
'     - whole-program source formatting
'     - compiler replacement logic
'
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: CLI executable boundary; owns options, rule dispatch and report output.

#lang "fb"

#Include Once "dir.bi"
#Include Once "file.bi"
#Include Once "fbthread.bi"
#Include Once "crt/stdio.bi"
#Include Once "crt/string.bi"
#Include Once "tre/regex.bi"
#Include Once "fb_linter_rule_catalog.bi"
#Ifdef __FB_WIN32__
#Include Once "windows.bi"
#Endif

Const SEVERITY_INFO As Integer = 0
Const SEVERITY_WARNING As Integer = 1
Const FBLINT_SEVERITY_ERROR As Integer = 2

Const FBLINT_VERSION As String = "1.0.0"
Const FBLINT_RULESET_VERSION As String = "2026.12.342"
Const FBLINT_CONFIG_FILE_NAME As String = "fblint.toml"
Const MAX_COPYRIGHT_SCAN_BYTES As Integer = 4096

Const LINTER_DIR_ALL_ATTRIBUTES As Integer = -1

' These limits define scan storage and reporting policy, not source semantics.
Const MAX_HEADER_SCAN_LINES As Integer = 60
Const MAX_TODO_DESCRIPTION_LEN As Integer = 120
Const PERFECT_BANNER_DASH_COUNT As Integer = 73
Const INITIAL_ARRAY_CAPACITY As Integer = 64
Const LARGE_FILE_THRESHOLD As Integer = 500
Const MAX_STACK_DEPTH As Integer = 64
Const ASCII_HORIZONTAL_TAB As Integer = 9
Const ASCII_DOUBLE_QUOTE As Integer = 34
Const PROJECT_INDEX_INITIAL_CAPACITY As Integer = 256
Const MAX_TEXT_SEARCH_SCAN_LINES As Integer = 120
Const MAX_APPEND_TARGET_DISPLAY_LEN As Integer = 48
Const INITIAL_MACRO_PARAM_CAPACITY As Integer = 32
Const INITIAL_PARSER_TOKEN_CAPACITY As Integer = 32
Const EMIT_GET_RESULT_REG_FIRST_WRITTEN_ARG As Integer = 3
Const EMIT_GET_RESULT_REG_SECOND_WRITTEN_ARG As Integer = 4
Const GET_VREG_WRITTEN_ARG As Integer = 3
Const HGETID_WRITTEN_ARG As Integer = 3
Const HEX_DIGIT_MAX As Integer = 9
Const WINDOWS_DRIVE_PATH_PREFIX_LEN As Integer = 3
Const PARSER_INITIAL_SYMBOL_CAPACITY As Integer = 64
Const PARSER_INITIAL_DECL_CAPACITY As Integer = 32
Const COMPREHENSIVE_SEEN_RULE_CAPACITY As Integer = 256
Const MIN_RESOURCE_TOUCHES_BEFORE_CLEANUP As Integer = 3
Const MIN_USEFUL_HEADER_TEXT_LEN As Integer = 24
Const TRACE_PROGRESS_INTERVAL As Integer = 1000
Const MAX_HEADER_SUMMARY_LEN As Integer = 80
Const MAX_DOC_EXAMPLE_SCAN_LINES As Integer = 12
Const DEFAULT_LINTER_JOBS As Integer = 4
Const MAX_LINTER_JOBS As Integer = 4
Const PROPOSED_INITIAL_LOCAL_VAR_CAPACITY As Integer = 64
Const UTF8_BOM_BYTE_COUNT As Integer = 3
Const UTF8_BOM_FIRST_BYTE As Integer = 239
Const UTF8_BOM_SECOND_BYTE As Integer = 187
Const UTF8_BOM_THIRD_BYTE As Integer = 191
Const MIN_HEADER_LINE_FOR_LATE_DOC_CHECK As Integer = 40
Const MIN_SECTION_HEADINGS_FOR_LARGE_FILE As Integer = 3
Const MIN_TICKET_PROJECT_CODE_LENGTH As Integer = 3
Const DECIMAL_RADIX As Integer = 10
/' FreeBASIC declarations remain readable up to this width when wrapped visually. '/
Const DEFAULT_MAX_LINE_LENGTH As Integer = 400
/' 280 lines and 32 decisions keep the default useful for UI coordinators. '/
Const DEFAULT_MAX_ROUTINE_LENGTH As Integer = 280
/' Match Pylint's module-size default; zero disables this opt-in check. '/
Const DEFAULT_MAX_MODULE_LINES As Integer = 1000
' Mirror Pylint's default; zero disables this semantic design check.
Const DEFAULT_MAX_INSTANCE_FIELDS As Integer = 7
' Match Pylint's ancestor limit; compiler-provided roots do not count.
Const DEFAULT_MAX_ANCESTORS As Integer = 7
' Public callable entries, not inherited APIs or compiler-generated helpers.
Const DEFAULT_MAX_PUBLIC_METHODS As Integer = 20
Const DEFAULT_VIRTUAL_NEAR_MISS_DISTANCE As Integer = 1
' FreeBASIC source identifiers have at most 128 characters.
Const MAX_VIRTUAL_NEAR_MISS_DISTANCE As Integer = 128
Const DEFAULT_MAX_ROUTINE_COMPLEXITY As Integer = 32
' Clippy's written-type score threshold; aliases remain unexpanded leaves.
Const DEFAULT_MAX_TYPE_COMPLEXITY As Integer = 250
' clang-tidy cognitive complexity defaults to a score of 25.
Const DEFAULT_MAX_COGNITIVE_COMPLEXITY As Integer = 25
' Match Pylint and Ruff's default explicit-exit limit.
Const DEFAULT_MAX_RETURNS As Integer = 6
' Use the common 50-statement design budget; zero disables this opt-in rule.
Const DEFAULT_MAX_STATEMENTS As Integer = 50
Const DEFAULT_MIN_DUPLICATE_STATEMENTS As Integer = 4
' Match Pylint and Ruff's branch-arm limit; zero reports any branch.
Const DEFAULT_MAX_BRANCHES As Integer = 12
' Match Clippy's opt-in contract: zero leaves the nesting rule disabled.
Const DEFAULT_MAX_ROUTINE_NESTING As Integer = 0
Const DEFAULT_MAX_CASE_FANOUT As Integer = 32
' Seven mirrors Clippy's default while keeping the threshold configurable.
Const DEFAULT_MAX_PROCEDURE_PARAMETERS As Integer = 7
' Argument and positional policies are independent of Clippy's limit.
Const DEFAULT_MAX_ARGUMENTS As Integer = 5
Const DEFAULT_MAX_POSITIONAL_ARGUMENTS As Integer = 5
' Ruff counts body-local bindings; Pylint also includes non-ignored formals.
Const DEFAULT_MAX_PROCEDURE_LOCALS As Integer = 15
Const DEFAULT_MAX_PROCEDURE_BINDINGS As Integer = 15
' Pylint and Ruff default to five Boolean expressions per condition.
Const DEFAULT_MAX_BOOLEAN_EXPRESSIONS As Integer = 5
' Clippy defaults to three scalar Boolean parameters per procedure.
Const DEFAULT_MAX_BOOLEAN_PARAMETERS As Integer = 3
Const DEFAULT_MAX_BOOLEAN_FIELDS As Integer = 3
Const DEFAULT_MIN_IDENT_CHARS As Integer = 1
Const DEFAULT_MAX_SINGLE_CHAR_NAMES As Integer = 4
Const DEFAULT_INDENT_WIDTH As Integer = 4
Const MAX_INDENT_WIDTH As Integer = 16
Const MIN_AUTOMATIC_INDENT_WIDTH As Integer = 2
Const MIN_COMPLEX_CASE_FANOUT_SCORE As Integer = 5
Const MAX_CONFIG_SEARCH_DEPTH As Integer = 64
Const OUTPUT_FORMAT_TEXT As String = "text"
Const OUTPUT_FORMAT_JSONL As String = "jsonl"
Const OUTPUT_FORMAT_GITHUB As String = "github"

Type LintFinding
    Path As String
    Line As Integer
    Column As Integer
    RuleId As String
    Severity As Integer
    Category As String
    Message As String
End Type

Type LintOptions
    Quiet As Integer
    FixSources As Integer
    FixDryRun As Integer
    ShowFixes As Integer
    UnsafeFixes As Integer
    FixType As String
    CsvPath As String
    OutputFormat As String
    OutputPath As String
    Target As String
    Profile As String
    Engine As String
    FailOnWarning As Integer
    MaxWarnings As Integer
    HonorSuppressions As Integer
    SuppressionOptionSeen As Integer
    ReportUnusedSuppressions As Integer
    StrictHeaders As Integer
    StrictTabs As Integer
    ShowSettings As Integer
    ShowTimings As Integer
    CheckProfile As Integer
    SemanticCallCache As Integer
    Progress As Integer
    Jobs As Integer
    ListRules As Integer
    ListChecks As Integer
    ExplainRule As String
    StdinMode As Integer
    StdinFilename As String
    ConfigPath As String
    CompilerPath As String
    SemanticRoot As String
    SemanticBundle As String
    CompilerIncludes As String
    CompilerDefines As String
    CompilerTarget As String
    CompilerBackend As String
    CompilerMain As String
    CompilerPrefix As String
    CompilerErrorCheck As Integer
    CompilerMultithreaded As Integer
    CompilerLink As Integer
    CompilerObjects As String
    CompilerLibraries As String
    CompilerLibraryPaths As String
    SemanticAnalysis As Integer
    AssertionMutableInputsOnly As Integer
    AllowModuloComparisonToZero As Integer
    EnumAllowZeroFirst As Integer
    EnumAllowSequential As Integer
    EnumAllowReferences As Integer
    CheckImplicitWideningCasts As Integer
    ContextRuleCache As Integer
    SemanticCoreCache As Integer
    SemanticDiskCache As Integer
    SemanticResultCache As Integer
    SemanticCachePath As String
    RequireSemantic As Integer
    ShowSemantic As Integer
    NoConfig As Integer
    IndentWidth As Integer
    AutoIndentWidth As Integer
    EnablePortable As Integer
    EnableEmbedded As Integer
    EnableQbCompat As Integer
    EnableLibrary As Integer
    EnableStrict As Integer
    MaxLineLength As Integer
    MaxDisplayLineLength As Integer
    MaxDocLineLength As Integer
    LineTabWidth As Integer
    IgnoreLongLines As String
    IgnorePatternInLongLines As String
    IgnoreOverlongTaskComments As Integer
    LineLengthTaskTags As String
    ExpectedLineEnding As String
    MaxRoutineLength As Integer
    MaxModuleLines As Integer
    MaxRoutineComplexity As Integer
    MaxTypeComplexity As Integer
    MaxReturns As Integer
    MaxStatements As Integer
    DuplicateCodeMinStatements As Integer
    MaxBranches As Integer
    MaxRoutineNesting As Integer
    MaxCaseFanout As Integer
    MaxProcedureParameters As Integer
    MaxProcedureLocals As Integer
    MaxArguments As Integer
    MaxPositionalArguments As Integer
    MaxProcedureBindings As Integer
    IgnoredArgumentNames As String
    MaxBooleanExpressions As Integer
    MaxBooleanParameters As Integer
    MaxBooleanFields As Integer
    MagicAllowedTypes As String
    MagicAllowedValues As String
    MagicExtendedValues As String
    MinIdentChars As Integer
    AllowedShortIdentifiers As String
    DisallowedNames As String
    DisallowedNamePatterns As String
    AllowedNames As String
    AllowedNamePatterns As String
    DisallowedTypes As String
    UnusedNontrivialIncludeTypes As String
    UnusedNontrivialExcludeTypes As String
    SignificantDropTypes As String
    DisallowedFields As String
    DisallowedMethods As String
    BannedApis As String
    ExtendedBannedApis As String
    BadBuiltins As String
    RequiredIncludes As String
    NestedIncludeAllowlist As String
    HeaderGuardExtensions As String
    HeaderGuardRoot As String
    LiteralTempPrefixes As String
    LiteralTempExtendPrefixes As String
    LiteralTempPrefixesSet As Integer
    LiteralTempCliSeen As Integer
    LiteralTempExtendCliSeen As Integer
    DummyVariableRegex As String
    DisallowedMacros As String
    DisallowedTemporaryTypes As String
    AllowedNamePrefixes As String
    AllowExactNameRepetitions As Integer
    EnumVariantNameThreshold As Integer
    StructFieldNameThreshold As Integer
    AvoidBreakingExportedApi As Integer
    UpperCaseAcronymsAggressive As Integer
    IgnoreInheritedVirtualFunctions As Integer
    DowncastStrictMode As Integer
    SpecialMembersIgnoreMacros As Integer
    MinIdentCharsCheckOverrides As Integer
    MaxSingleCharNames As Integer
    MaxInstanceFields As Integer
    MaxAncestors As Integer
    IgnoredParents As String
    IgnoredUnnamedParameterTypes As String
    MaxPublicMethods As Integer
    ConstLiteralDigitsThreshold As Integer
    VirtualNearMissDistance As Integer
    OverrideVisibilityChange As String
    OverrideCheckDestructors As Integer
    OverrideIgnoreDestructors As Integer
    OverrideCheckOperators As Integer
    OverrideIgnoredFunctions As String
    PostTestLoopIgnoreMacros As Integer
    TrivialSelectIgnoreMacros As Integer
    MaxCognitiveComplexity As Integer
    CognitiveComplexityIgnoreMacros As Integer
    AnonymousHeaderExtensions As String
    GlobalImportHeaderExtensions As String
    NamespaceShortLines As Integer
    NamespaceCommentSpaces As Integer
    AllowOmittingNamespaceComments As Integer
    AllowedConfusables As String
    UnicodeConfusables As Integer
    CopyrightNoticeRegex As String
    CopyrightPatternConfigured As Integer
    CopyrightAuthor As String
    CopyrightMinFileSize As LongInt
    NumericSuffixes As String
    NumericSuffixIgnoreMacros As Integer
    BooleanAllowedCalls As String
    MethodStaticCheckEmpty As Integer
    ExposedFieldsIgnoreAllPublic As Integer
    ExposedFieldsIgnorePublic As Integer
    DeclarationNamesStrict As Integer
    DeclarationNamesIgnoreMacros As Integer
    RedundantDeclarationsIgnoreMacros As Integer
    SignedByteComparisons As Integer
    SignedByteIgnoredTypes As String
    SuspiciousEnumStrict As Integer
    TaggedUnionStrict As Integer
    TaggedUnionCountingEnumHeuristic As Integer
    TaggedUnionCountingPrefixes As String
    TaggedUnionCountingSuffixes As String
    TaggedUnionCountingPrefixesSet As Integer
    TaggedUnionCountingSuffixesSet As Integer
    UnhandledSelfAssignmentSuspiciousOnly As Integer
    SignalHandlerSafeSet As String
    MtUnsafeFunctionSet As String
    UnsafeFunctionsDefaults As Integer
    UnsafeFunctionsMore As Integer
    UnsafeFunctionsAnnexK As String
    UnsafeFunctionsCustom As String
    DeprecatedArguments As String
    DeprecatedTypes As String
    IdentifierNamePatterns As String
    PreferredIncludes As String
    IncludeOrderGroups As String
    RestrictedIncludeRoots As String
    AllowedSdkIncludes As String
    DeclarationOrder As String
    AllowedUsingNamespaces As String
    QualifiedPathMaxSegments As Integer
    QualifiedPathExemptNamespaces As String
    ImplicitBoolAllowIntegerConditions As Integer
    ImplicitBoolAllowPointerConditions As Integer
    ImplicitBoolAllowLogicalResults As Integer
    BoolLiteralsIgnoreMacros As Integer
    TrivialCopySizeLimit As LongInt
    PassByValueSizeLimit As LongInt
    ConstReturnIgnoreMacros As Integer
    IgnoredIncludeFilesRegex As String
    RequiredIncludePaths As String
    FacadeHeaderPaths As String
    StrictFacadeHeaders As Integer
    OverrideDummyNamesRegex As String
    ParameterTypesSuppressDummyArgs As Integer
    ParameterTypesIgnoreFullyUntyped As Integer
    ParameterTypesDummyNamesRegex As String
    RawMemorySetNames As String
    RawMemoryCopyNames As String
    RawMemoryCompareNames As String
    SuspiciousCompareImplicit As Integer
    SuspiciousCompareLogicalNot As Integer
    DecimalStringTypes As String
    SizeEmptyEquivalentTypes As String
    DefaultEmptyEquivalentTypes As String
    EmptyStringEquivalentTypes As String
    SignOnlyCompareFunctions As String
    CompareEqualityEquivalentTypes As String
    DataSubscriptEquivalentTypes As String
    NoteTags As String
    NotesRegex As String
End Type

Type LintSuppression
    LineNumber As Integer
    DirectiveLineNumber As Integer
    Rules As String
    Used As Integer
    UsedRules As String
End Type

Type SourceCacheFile
    PathKey As String
    FirstLineIndex As Integer
    LineCount As Integer
    HasUnicodeBom As Integer
    HasNulBytes As Integer
    HasWideEncoding As Integer
    FirstUnicodeLineIndex As Integer
    UnicodeLineCount As Integer
    UnicodeByteLength As Integer
    UnicodeHasFinalNewline As Integer
    UnicodeMixedLineEndings As Integer
    UnicodeMixedLineEndingLine As Integer
    UnicodeError As String
    UnicodeErrorReported As Integer
    EndingStyleFactsValid As Integer
    HasFinalNewline As Integer
    MixedLineEndings As Integer
    MixedLineEndingLine As Integer
    PhysicalEndingStyles As String
    RawByteLength As LongInt
    RawDigest As String
    CopyrightWindow As String
    CopyrightSourceBytes As LongInt
    CopyrightError As String
    Valid As Integer
End Type

Type SourceTextReader
    CacheIndex As Integer
    NextLineIndex As Integer
    IsOpen As Integer
End Type

'
' Shared state boundary
'
' The main thread exclusively owns these process-wide arrays. The bounded
' compiler workers never publish to them directly. Source workers retain
' bounded findings until ThreadWait returns them to this main-thread owner.
'
ReDim Shared Findings(0 To INITIAL_ARRAY_CAPACITY - 1) As LintFinding
Dim Shared As Integer FindingCount
' Exact-finding lookup keeps compiler-backed batch publication proportional to
' the occupied hash bucket instead of every finding already reported.
Const FINDING_HASH_SIZE As Integer = 65536
Const FINDING_HASH_FNV_OFFSET As ULong = 2166136261
Const FINDING_HASH_FNV_PRIME As ULong = 16777619
ReDim Shared FindingHashNext(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
ReDim Shared FindingHashHeads(0 To FINDING_HASH_SIZE - 1) As Integer
ReDim Shared FindingHashBucketCounts(0 To FINDING_HASH_SIZE - 1) As Integer
Dim Shared As Integer FindingHashMaximumBucketCount
' Batch rules stage findings so an exhausted work budget cannot publish a
' partial result. This scratch index calculates the real upper bound for the
' hash chains that a staged batch will visit. It replaces the quadratic
' assumption that every staged finding collides with every other finding.
ReDim Shared FindingPublicationBucketCounts(0 To FINDING_HASH_SIZE - 1) As Integer
Dim Shared As LongInt FindingPublicationWorkLeft
Dim Shared As Integer FindingPublicationPlanActive
Dim Shared As Integer FindingPublicationPlanOverflow


ReDim Shared SourcePaths(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer SourcePathCount
' Collection owns this single-threaded set for the process lifetime. Keep the
' first supplied spelling for reports, but compare normalized host path keys.
' Prime-sized buckets keep overlapping directory roots from quadratic scans.
Const SOURCE_PATH_HASH_SIZE As Integer = 65521
ReDim Shared SourcePathKeys(0 To INITIAL_ARRAY_CAPACITY - 1) As String
ReDim Shared SourcePathHashNext(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
ReDim Shared SourcePathHashHeads(0 To SOURCE_PATH_HASH_SIZE - 1) As Integer
Dim Shared As Integer OperationalErrorCount

#Include Once "fb_linter_magic_value_options.bi"

Dim Shared Options As LintOptions

ReDim Shared SelectedRules(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer SelectedRuleCount
ReDim Shared IgnoredRules(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer IgnoredRuleCount
#Include Once "fb_linter_engines.bi"
ReDim Shared ExcludePatterns(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer ExcludePatternCount
' Explicit project policy for deliberately repeatable headers. Like the other
' CLI/config lists, this storage is immutable during the single-threaded scan.
ReDim Shared RepeatableIncludePatterns(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer RepeatableIncludePatternCount

Dim Shared As String LoadedConfigPath
Dim Shared As String StdinLogicalPath
Dim Shared As String StdinBackingPath

Dim Shared As Double TimingStartedAt
Dim Shared As Double TimingConfigSeconds
Dim Shared As Double TimingFixSeconds
Dim Shared As Double TimingProjectIndexSeconds
Dim Shared As Double TimingMainScanSeconds
Dim Shared As Double TimingSemanticSeconds
Dim Shared As Double TimingSemanticFullModelSeconds
Dim Shared As Double TimingSemanticSourceReplaySeconds
Dim Shared As Double TimingSemanticSchemaLoadSeconds
Dim Shared As Double TimingSemanticTokenizeSeconds
Dim Shared As Double TimingSemanticSchemaGraphSeconds
Dim Shared As Double TimingSemanticIdentitySeconds
Dim Shared As Double TimingSemanticCoreImportSeconds
Dim Shared As Double TimingSemanticPostIndexSeconds
Dim Shared As Double TimingSemanticGraphReferencesSeconds
Dim Shared As Double TimingSemanticGraphNodesSeconds
Dim Shared As Double TimingSemanticGraphFlowSeconds
Dim Shared As LongInt FblintSemanticLastModelBytes
Dim Shared As LongInt FblintSemanticModelBytes
Dim Shared As LongInt FblintSemanticMaximumModelBytes
Dim Shared As Double TimingParserSeconds
Dim Shared As Double TimingProposedSeconds
Dim Shared As Double TimingComprehensiveSeconds
Dim Shared As Double TimingRecurringSeconds
Dim Shared As Double TimingStyleSeconds
Dim Shared As Double TimingSourceRuleSeconds

ReDim Shared SourceCacheFiles(0 To INITIAL_ARRAY_CAPACITY - 1) As SourceCacheFile
Dim Shared As Integer SourceCacheFileCount
ReDim Shared SourceCacheLines(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer SourceCacheLineCount
Dim Shared As Integer SourceCacheHitCount
Dim Shared As Integer SourceCacheMissCount

' Security views share the same raw snapshot, but not compiler byte ranges.
' The cache owns their bounded, single-threaded lifetime until invalidation.
ReDim Shared SourceCacheUnicodeLines(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer SourceCacheUnicodeLineCount
Dim Shared As LongInt SourceCacheUnicodeByteCount

/'
    The style pass uses this narrow interface while a requested repair pass is
    collecting exact edits. The edit storage and file replacement machinery
    remain in fb_linter_fix_rules.bi so analysis code does not own file writes.
'/
Dim Shared As Integer FixCollectionMode
Declare Sub RecordSourceFix(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal StartColumn As Integer, _
    ByVal RemoveLength As Integer, ByRef ReplacementText As String, _
    ByRef RuleId As String)

ReDim Shared LineSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As LintSuppression
ReDim Shared ExternalSuppressionPrefixes(0 To INITIAL_ARRAY_CAPACITY - 1) As String
Dim Shared As Integer ExternalSuppressionPrefixCount
Dim Shared As Integer LineSuppressionCount
Dim Shared As String SuppressionFilePath

Declare Function ParseLargeByvalLimit(ByRef OptionName As String, ByRef TextValue As String) As LongInt
Declare Function ParseSmallRefLimit(ByRef OptionName As String, ByRef TextValue As String) As LongInt
Declare Function PathIsDirectory(ByRef PathIn As String) As Integer
Declare Function PathExists(ByRef PathIn As String) As Integer
Declare Function ConfigDiscoveryDirectory(ByRef FirstInputPath As String) _
    As String
Declare Function fbGetAttr(ByRef PathIn As String) As Integer
Declare Function SourceReadPath(ByRef FilePath As String) As String
Declare Function SourceReaderOpen(ByRef FilePath As String, _
    ByRef Reader As SourceTextReader) As Integer
Declare Function SourceReaderEof(ByRef Reader As SourceTextReader) As Integer
Declare Sub SourceReaderLineInput(ByRef Reader As SourceTextReader, _
    ByRef LineText As String)
Declare Sub SourceReaderClose(ByRef Reader As SourceTextReader)
Declare Function SourceCacheLoad(ByRef FilePath As String) As Integer
Declare Sub SourceCacheInvalidate(ByRef FilePath As String)
Declare Function RuleIsEnabled(ByRef RuleId As String, _
    ByRef Category As String) As Integer
Declare Function CopyrightRegexSettings(ByRef RequestedPattern As String, _
    ByRef CompiledPattern As String) As Integer
Declare Function RuleCatalogContains(ByRef RuleId As String) As Integer
Declare Function IsBannerDashLine(ByRef LineIn As String) As Integer
Declare Function IsPerfectBannerDashLine(ByRef LineIn As String) As Integer
Declare Function IsCompilerBannerDashLine(ByRef LineIn As String) As Integer
Declare Function IsSimpleSectionHeading(ByRef LineIn As String) As Integer
Declare Function AllocationTargetFromDeclaration(ByRef LeftText As String) As String
Declare Function TrimUpperCode(ByRef LineIn As String) As String
Declare Function StripStringsAndComments(ByRef LineIn As String) As String
Declare Function StringLiteralQuotedEnd(ByRef SourceLine As String, _
    ByVal OpenPosition As Integer, ByVal EscapesActive As Integer) As Integer
Declare Function StringLiteralEndPosition(ByRef SourceLine As String, _
    ByVal StartPosition As Integer, ByVal OptionEscapeActive As Integer) As Integer
Declare Function ParserIsIdentStart(ByRef Ch As String) As Integer
Declare Function ParserIsIdentChar(ByRef Ch As String) As Integer
Declare Sub AppendFindingUnchecked(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String)
Declare Function FindingExistsExact(ByRef PathKey As String, _
    ByVal LineNumber As LongInt, ByVal ColumnNumber As LongInt, _
    ByRef RuleId As String, ByRef Message As String) As Integer
Declare Sub BeginFindingPublicationPlan(ByVal WorkLeft As LongInt)
Declare Function PlanFindingPublication(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByVal ColumnNumber As LongInt, _
    ByRef RuleId As String, ByRef Message As String) As Integer
Declare Function FinishFindingPublicationPlan() As Integer
Declare Sub AddFinding(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByVal ColumnNumber As Integer, ByRef RuleId As String, _
    ByVal Severity As Integer, ByRef Category As String, _
    ByRef Message As String)
Declare Function FblintCaptureContextFinding(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String) As Integer
Declare Function FblintCaptureSourceRuleFinding(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String) As Integer
Declare Function FblintCaptureSourceRuleFailure( _
    ByRef MessageText As String) As Integer
Declare Sub FblintRunSourceRuleChecks(ByRef FilePath As String, _
    ByVal CacheIndex As Integer)
Declare Sub RunParserBackedChecks(ByRef FilePath As String)
Declare Function Schema27CurrentProducerAvailable() As Integer
Declare Function FblintAnalyzeSemantics(ByRef FilePath As String, _
    ByVal DeferNameFindings As Integer) As Integer
Declare Sub FblintSetSemanticStatus(ByRef FilePath As String, _
    ByRef StateText As String, ByRef ReasonText As String)
Declare Function FblintCompilerIsAuthoritative() As Integer
Declare Function FblintSemanticVariableKind(ByRef ProcedureName As String, _
    ByRef VariableName As String) As String
Declare Function FblintSemanticVariableInfoForScope( _
    ByRef ProcedureName As String, ByRef VariableName As String, _
    ByRef SymbolIdOut As LongInt, ByRef DataTypeIdOut As LongInt, _
    ByRef SubTypeIdOut As LongInt, ByRef TypeKindOut As String) As Integer
Declare Function FblintSemanticLocalVariableKind( _
    ByRef ProcedureName As String, ByRef VariableName As String) As String
Declare Function FblintSemanticVariableTypeIdentity( _
    ByRef ProcedureName As String, ByRef VariableName As String) As String
Declare Function FblintSemanticProcedureNameAtLine(ByRef FilePath As String, _
    ByVal LineNumber As LongInt) As String
Declare Function FblintSemanticProcedureSymbolIdAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As LongInt
Declare Function FblintSemanticProcedureParameterCountAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef ParameterCountOut As LongInt) As Integer
Declare Function FblintSemanticProcedureBooleanParameterCountAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef BooleanParameterCountOut As LongInt) As Integer
Declare Function FblintSemanticProcedureAnyPointerFactsAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef AnyPointerParameterCountOut As LongInt, _
    ByRef AnyPointerResultOut As Integer) As Integer
Declare Function FblintSemanticProcedureLocalCountAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef LocalCountOut As LongInt, _
    ByRef HeaderStartLineOut As LongInt) As Integer
Declare Function FblintSemanticProcedureExistsAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As Integer
Declare Function FblintSemanticPrivateProcedureForByRefRule( _
    ByVal ProcedureSymbolId As LongInt) As Integer
Declare Function FblintSemanticByRefParameterReadsOnly( _
    ByVal ProcedureSymbolId As LongInt, _
    ByVal ParameterSymbolId As LongInt) As Integer
Declare Function FblintSemanticBindingSymbolIdAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As LongInt
Declare Function FblintSemanticBindingReferenceSymbolIdAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As LongInt
Declare Function FblintSemanticBindingReferenceIsLastUseAtRange( _
    ByRef FilePath As String, ByVal SymbolId As LongInt, _
    ByVal LineNumber As LongInt, ByVal StartColumn As LongInt, _
    ByVal EndColumn As LongInt, _
    ByRef ReferenceCountOut As LongInt) As Integer
Declare Function FblintSemanticBindingDeclarationCountOnLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As LongInt
Declare Function FblintSemanticNextNameStyleDeclarationOnLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef LineText As String, ByRef Cursor As LongInt, _
    ByRef RuleIdOut As String, ByRef NameOut As String, _
    ByRef ColumnOut As LongInt) As Integer
Declare Function FblintSemanticParameterHasDuplicateUnderscorePeer( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal ParameterSymbolId As LongInt, _
    ByRef CandidateName As String) As Integer
Declare Function FblintSemanticProcedureReferenceState( _
    ByVal SymbolId As LongInt) As Integer
Declare Function FblintSemanticDiscardedFunctionResultState( _
    ByVal SymbolId As LongInt) As Integer
Declare Function FblintSemanticVariableIsBooleanAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef VariableName As String) As Integer
Declare Function FblintSemanticVariableIsFloatingAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef VariableName As String) As Integer
Declare Function FblintSemanticVariableNumericTypeCodeAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef VariableName As String) As Integer
Declare Function FblintSemanticCompilerPointerTypeInfo( _
    ByVal DataTypeId As LongInt, _
    ByRef BaseTypeCodeOut As LongInt, _
    ByRef PointerDepthOut As Integer) As Integer
Declare Function FblintSemanticExpressionNumericTypeCodeAtStart( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, _
    ByRef HasVariableReferenceOut As Integer) As Integer
Declare Function FblintSemanticExpressionHasNarrowIntegerMultiplicationInRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal TargetWidth As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer
Declare Function FblintSemanticExpressionRangeIsBoolean( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As Integer
Declare Function FblintSemanticNextComparisonExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt, ByRef OperatorCodeOut As LongInt) _
    As Integer
Declare Function FblintSemanticNextConstantExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer
Declare Function FblintSemanticExpressionBinaryOperatorAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByRef SourceTypeCodeOut As Integer) As LongInt
Declare Function FblintSemanticNextIntegerDivisionExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer
Declare Function FblintSemanticNextBinaryExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt, ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer) As Integer
Declare Function FblintSemanticNextExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt, ByRef NodeClassOut As LongInt, _
    ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer) As Integer
Declare Function CompNumIntegerExpressionTypeAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef SourceLine As String, ByVal StartPosition As Integer, _
    ByVal EndPosition As Integer, _
    ByRef SourceTypeCodeOut As Integer) As Integer
Declare Function FblintSemanticIntegerDivisionNodeAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As Integer
Declare Sub RunProposedRuleChecks(ByRef FilePath As String)

Declare Sub RunComprehensiveRuleChecks(ByRef FilePath As String)
Declare Function RoutineNestingKnownMacroAppears( _
    ByRef StatementText As String) As Integer
Declare Sub TraceLog(ByRef Message As String)
' -------------------------------------------------------------------------
' String helpers
' -------------------------------------------------------------------------

Function TraceEnabled() As Integer
    Static As Integer Initialized
    Static As Integer Enabled

    If Initialized = 0 Then
        If Len(Environ("FBLINTER_TRACE")) <> 0 Then
            Enabled = -1
        End If

        Initialized = -1
    End If

    Return Enabled
End Function

Sub TraceLog(ByRef Message As String)
    If TraceEnabled() = 0 Then Exit Sub

    Print "fb-linter trace: "; Message
End Sub

Function ElapsedTimerSeconds(ByVal StartedAt As Double) As Double
    Dim As Double Result

    Result = Timer - StartedAt

    ' x87 can retain fractional bits that round when StartedAt is stored.
    ' Sub-millisecond negative noise is not a midnight wrap.
    If Result < 0.0 Then
        If Result > -0.001 Then Return 0.0
        Result += 86400.0
    End If
    Return Result
End Function

' -------------------------------------------------------------------------
' Live progress output
' -------------------------------------------------------------------------

Dim Shared As Integer ProgressOutputFileNumber
Dim Shared As Integer ProgressOutputIsOpen

Function ProgressQuotedPath(ByRef FilePath As String) As String
    Dim As String Result = Chr(34)
    For Position As Integer = 1 To Len(FilePath)
        Dim As Integer ByteValue = Asc(FilePath, Position)
        Select Case ByteValue
        Case 10, 13
            Result += " "
        Case 34
            Result += Chr(34) + Chr(34)
        Case Else
            Result += Chr(ByteValue)
        End Select
    Next Position
    Return Result + Chr(34)
End Function

Function OpenProgressOutput() As Integer
    Dim As Integer OpenError

    If Options.Progress = 0 Then Return -1
    ProgressOutputFileNumber = FreeFile
    Open Err For Output As #ProgressOutputFileNumber
    OpenError = Err
    If OpenError <> 0 Then
        Print "fb-linter: could not open standard error for progress output"
        Return 0
    End If
    ProgressOutputIsOpen = -1
    Return -1
End Function

Sub CloseProgressOutput()
    If ProgressOutputIsOpen = 0 Then Exit Sub
    FileFlush ProgressOutputFileNumber
    Close #ProgressOutputFileNumber
    ProgressOutputIsOpen = 0
End Sub

Sub EmitProgress(ByRef PhaseText As String, ByRef StatusText As String, _
    ByVal FileIndex As Integer = 0, ByVal FileTotal As Integer = 0, _
    ByRef FilePath As String = "", ByRef RuleName As String = "")

    If ProgressOutputIsOpen = 0 Then Exit Sub
    Dim As String LineText = "FB-LINTER PROGRESS phase=" + PhaseText + _
        " status=" + StatusText + " elapsed_ms=" + _
        LTrim(Str(CLng(ElapsedTimerSeconds(TimingStartedAt) * 1000.0)))
    If FileIndex > 0 AndAlso FileTotal > 0 Then _
        LineText += " file=" + LTrim(Str(FileIndex)) + "/" + LTrim(Str(FileTotal))
    If Len(FilePath) > 0 Then LineText += " path=" + ProgressQuotedPath(FilePath)
    If Len(RuleName) > 0 Then LineText += " rule=" + ProgressQuotedPath(RuleName)
    Print #ProgressOutputFileNumber, LineText
    If FileFlush(ProgressOutputFileNumber) <> 0 Then
        Close #ProgressOutputFileNumber
        ProgressOutputIsOpen = 0
    End If
End Sub

Function EndsWithText(ByRef TextIn As String, ByRef Suffix As String) As Integer
    If Len(TextIn) < Len(Suffix) Then
        Return 0
    End If

    If Right(TextIn, Len(Suffix)) = Suffix Then
        Return -1
    End If

    Return 0
End Function

Function IsBannerDashLine(ByRef LineIn As String) As Integer
    Dim As String Work

    Work = Trim(LineIn)

    /'
        FreeBASIC supports both apostrophe comments and multi-line block
        comments.  The latter is commonly used for file and section banners
        because its matching delimiters make copied source easier to audit.
        Normalize it here so documented block-comment banners count exactly
        like the apostrophe form.
    '/
    If Left(Work, 2) = "/'" Then
        Work = Trim(Mid(Work, 3))
        If Right(Work, 2) = "'/" Then Work = Trim(Left(Work, Len(Work) - 2))
        Work = "' " + Work
    End If

    If Left(Work, 3) <> "' -" Then Return 0
    If InStr(Work, "----------") = 0 Then Return 0
    Return -1
End Function

Function IsPerfectBannerDashLine(ByRef LineIn As String) As Integer
    Dim As String Work

    Work = Trim(LineIn)
    If Left(Work, 2) = "/'" Then
        Work = Trim(Mid(Work, 3))
        If Right(Work, 2) = "'/" Then Work = Trim(Left(Work, Len(Work) - 2))
        Work = "' " + Work
    End If

    If Work = "' " + String(PERFECT_BANNER_DASH_COUNT, "-") Then Return -1
    Return 0
End Function

Function IsCompilerBannerDashLine(ByRef LineIn As String) As Integer
    Dim As String Work

    Work = Trim(LineIn)
    If Left(Work, 4) <> "'' -" And Left(Work, 4) <> "'' =" Then Return 0
    If InStr(Work, "----------") = 0 And InStr(Work, "==========") = 0 Then Return 0
    Return -1
End Function

Function IsSimpleSectionHeading(ByRef LineIn As String) As Integer
    Dim As String Work

    Work = Trim(LineIn)
    If Left(Work, 3) <> "'' " Then Return 0

    Work = Trim(Mid(Work, 4))
    If Len(Work) < 4 Or Len(Work) > 64 Then Return 0
    If InStr(Work, ":") <> 0 Or InStr(Work, "(") <> 0 Then Return 0
    If InStr(Work, "TODO") <> 0 Or InStr(Work, "FIXME") <> 0 Then Return 0
    Return -1
End Function

Function IsLegacySectionMarker(ByRef LineIn As String) As Integer
    Dim As String Work

    Work = Trim(LineIn)

    /'
        FreeBASIC compiler sources traditionally use a short ''::::: divider
        before each helper or subsystem section.  It has the same navigation
        purpose as the newer three-line dash banner, so large established
        compiler files should not be reported merely for preserving it.
    '/
    If Left(Work, 5) = "'':::" Then Return -1

    Return 0
End Function

Function TrimLeadingCodeWhitespace(ByRef TextIn As String) As String
    Dim As Integer I
    Dim As String Ch

    I = 1

    Do While I <= Len(TextIn)
        Ch = Mid(TextIn, I, 1)

        If Ch <> " " And Ch <> Chr(ASCII_HORIZONTAL_TAB) Then Exit Do
        I += 1
    Loop

    Return Mid(TextIn, I)
End Function

Function StartsWithText(ByRef TextIn As String, ByRef Prefix As String) As Integer
    Dim As String Work

    Work = TrimLeadingCodeWhitespace(TextIn)

    If Len(Work) < Len(Prefix) Then
        Return 0
    End If

    If Left(Work, Len(Prefix)) = Prefix Then
        Return -1
    End If

    Return 0
End Function

Function IsCodeIdentifierChar(ByRef Ch As String) As Integer
    If (Ch >= "A") And (Ch <= "Z") Then Return -1
    If (Ch >= "a") And (Ch <= "z") Then Return -1
    If (Ch >= "0") And (Ch <= "9") Then Return -1
    If Ch = "_" Then Return -1

    Return 0
End Function

Function ContainsCodeToken(ByRef CodeUpper As String, ByRef TokenText As String) As Integer
    Dim As Integer TokenPos
    Dim As Integer BeforePos
    Dim As Integer AfterPos
    Dim As String BeforeChar
    Dim As String AfterChar
    Dim As String TokenUpper

    TokenUpper = UCase(TokenText)
    TokenPos = InStr(CodeUpper, TokenUpper)

    Do While TokenPos <> 0
        BeforePos = TokenPos - 1
        AfterPos = TokenPos + Len(TokenUpper)
        BeforeChar = ""
        AfterChar = ""

        If BeforePos >= 1 Then BeforeChar = Mid(CodeUpper, BeforePos, 1)
        If AfterPos <= Len(CodeUpper) Then AfterChar = Mid(CodeUpper, AfterPos, 1)

        If (Len(BeforeChar) = 0 Or IsCodeIdentifierChar(BeforeChar) = 0) And _
           (Len(AfterChar) = 0 Or IsCodeIdentifierChar(AfterChar) = 0) Then
            Return -1
        End If

        TokenPos = InStr(TokenPos + Len(TokenUpper), CodeUpper, TokenUpper)
    Loop

    Return 0
End Function

Function ContainsCallToken(ByRef CodeUpper As String, ByRef TokenText As String) As Integer
    Dim As Integer TokenPos
    Dim As Integer BeforePos
    Dim As Integer ScanPos
    Dim As String TokenUpper
    Dim As String BeforeChar
    Dim As String ScanChar

    If Len(TokenText) = 0 Then
        Return 0
    End If

    TokenUpper = UCase(TokenText)
    TokenPos = InStr(CodeUpper, TokenUpper)

    Do While TokenPos > 0
        BeforeChar = ""
        BeforePos = TokenPos - 1

        If BeforePos >= 1 Then
            BeforeChar = Mid(CodeUpper, BeforePos, 1)
        End If

        If Len(BeforeChar) = 0 Or IsCodeIdentifierChar(BeforeChar) = 0 Then
            ScanPos = TokenPos + Len(TokenUpper)

            Do While ScanPos <= Len(CodeUpper)
                ScanChar = Mid(CodeUpper, ScanPos, 1)

                If ScanChar <> " " And ScanChar <> Chr(ASCII_HORIZONTAL_TAB) Then
                    Exit Do
                End If

                ScanPos += 1
            Loop

            If ScanPos <= Len(CodeUpper) Then
                If Mid(CodeUpper, ScanPos, 1) = "(" Then
                    Return -1
                End If
            End If
        End If

        TokenPos = InStr(TokenPos + Len(TokenUpper), CodeUpper, TokenUpper)
    Loop

    Return 0
End Function

Function LastIdentifierToken(ByRef TextIn As String) As String
    Dim As Integer I
    Dim As Integer TokenEnd

    I = Len(TextIn)

    Do While I > 0
        If IsCodeIdentifierChar(Mid(TextIn, I, 1)) Then Exit Do
        I -= 1
    Loop

    TokenEnd = I

    Do While I > 0
        If IsCodeIdentifierChar(Mid(TextIn, I, 1)) = 0 Then Exit Do
        I -= 1
    Loop

    If TokenEnd <= I Then Return ""
    Return Mid(TextIn, I + 1, TokenEnd - I)
End Function

Function MaintenanceMarkerHasActionText(ByRef TextIn As String) As Integer
    Dim As String Work
    Dim As Integer I
    Dim As String Ch
    Dim As String ThreeChars
    Dim As String FourChars
    Dim As String FiveChars

    /'
        A marker that has no text after it is still maintenance debt, but it
        does not explain the work.  Remove every recognized marker before
        deciding whether any actionable text remains.
    '/

    Work = UCase(TextIn)

    For I = 1 To Len(Work)
        ThreeChars = Mid(Work, I, 3)
        FourChars = Mid(Work, I, 4)
        FiveChars = Mid(Work, I, 5)

        If FourChars = "TODO" OrElse FourChars = "HACK" Then
            I += 3
            Continue For
        End If

        If FiveChars = "FIXME" Then
            I += 4
            Continue For
        End If

        If ThreeChars = "XXX" Then
            I += 2
            Continue For
        End If

        Ch = Mid(Work, I, 1)

        If IsCodeIdentifierChar(Ch) Then
            Return -1
        End If
    Next I

    Return 0
End Function

Function MaintenanceMarkerHasTrackerReference(ByRef TextIn As String) As Integer
    Dim As String Work
    Dim As String Ticket
    Dim As String ProjectPart
    Dim As String NumberPart
    Dim As String Ch
    Dim As Integer OpenPos
    Dim As Integer ClosePos
    Dim As Integer DashPos
    Dim As Integer I
    Dim As Integer ValidProject
    Dim As Integer ValidNumber

    /'
        FBL006 asks maintainers to resolve or track debt.  A URL or a
        conventional bracketed ticket such as [FBC-123] is direct evidence
        that the work is tracked elsewhere.  The brackets keep ordinary
        hyphenated prose from being mistaken for a ticket reference.
    '/
    Work = UCase(TextIn)

    If InStr(Work, "HTTP://") <> 0 Then Return -1
    If InStr(Work, "HTTPS://") <> 0 Then Return -1

    OpenPos = InStr(Work, "[")

    Do While OpenPos <> 0
        ClosePos = InStr(OpenPos + 1, Work, "]")
        If ClosePos = 0 Then Exit Do

        Ticket = Mid(Work, OpenPos + 1, ClosePos - OpenPos - 1)
        DashPos = InStr(Ticket, "-")

        If (DashPos >= MIN_TICKET_PROJECT_CODE_LENGTH) And _
           (DashPos < Len(Ticket)) Then
            ProjectPart = Left(Ticket, DashPos - 1)
            NumberPart = Mid(Ticket, DashPos + 1)
            ValidProject = -1
            ValidNumber = -1

            For I = 1 To Len(ProjectPart)
                Ch = Mid(ProjectPart, I, 1)

                If ((Ch < "A") Or (Ch > "Z")) And _
                   ((I = 1) Or (Ch < "0") Or (Ch > "9")) Then
                    ValidProject = 0
                    Exit For
                End If
            Next I

            For I = 1 To Len(NumberPart)
                Ch = Mid(NumberPart, I, 1)

                If (Ch < "0") Or (Ch > "9") Then
                    ValidNumber = 0
                    Exit For
                End If
            Next I

            If ValidProject And ValidNumber Then Return -1
        End If

        OpenPos = InStr(ClosePos + 1, Work, "[")
    Loop

    Return 0
End Function

Function StripLeadingHorizontalSpace(ByRef TextIn As String) As String
    Dim As Integer I

    /'
        FreeBASIC's Trim() is deliberately conservative and does not cover
        every whitespace case we see in old compiler sources.  Debt-marker
        headings in fbc are often indented with tabs, so the maintenance
        marker parser strips spaces and tabs before checking the comment.
    '/

    I = 1

    Do While I <= Len(TextIn)
        If Mid(TextIn, I, 1) = " " OrElse Mid(TextIn, I, 1) = Chr(9) Then
            I += 1
        Else
            Exit Do
        End If
    Loop

    Return Mid(TextIn, I)
End Function

Function ContainsMaintenanceMarker(ByRef TextIn As String) As Integer
    Dim As String Work
    Dim As Integer I
    Dim As Integer J
    Dim As String Token
    Dim As Integer TokenLen
    Dim As String PrevChar
    Dim As String NextChar
    Dim As Integer PrevOk
    Dim As Integer NextOk
    Dim As String PrevNonSpace
    Dim As String NextNonSpace
    Dim As Integer MarkerContext

    /'
        Match debt markers only when they are real maintenance notes, not as
        substrings inside names such as good_todo_blocks.bas or METHODTODOFLAG.
        This keeps the rule useful on source trees where identifiers may
        contain those letters incidentally.
    '/

    Work = UCase(TextIn)

    For I = 1 To Len(Work)
        Token = ""
        TokenLen = 0

        If Mid(Work, I, 4) = "TODO" Then
            Token = "TODO"
            TokenLen = 4
        Elseif Mid(Work, I, 5) = "FIXME" Then
            Token = "FIXME"
            TokenLen = Len("FIXME")
        Elseif Mid(Work, I, 3) = "XXX" Then
            Token = "XXX"
            TokenLen = 3
        Elseif Mid(Work, I, 4) = "HACK" Then
            Token = "HACK"
            TokenLen = 4
        End If

        If TokenLen <> 0 Then
            PrevOk = -1
            NextOk = -1
            MarkerContext = 0
            PrevNonSpace = ""
            NextNonSpace = ""

            If I > 1 Then
                PrevChar = Mid(Work, I - 1, 1)
                If IsCodeIdentifierChar(PrevChar) OrElse PrevChar = "-" Then
                    PrevOk = 0
                End If
            End If

            If I + TokenLen <= Len(Work) Then
                NextChar = Mid(Work, I + TokenLen, 1)
                If IsCodeIdentifierChar(NextChar) OrElse NextChar = "-" Then
                    NextOk = 0
                End If
            End If

            For J = I - 1 To 1 Step -1
                PrevNonSpace = Mid(Work, J, 1)
                If PrevNonSpace <> " " AndAlso PrevNonSpace <> Chr(9) Then
                    Exit For
                End If

                PrevNonSpace = ""
            Next J

            For J = I + TokenLen To Len(Work)
                NextNonSpace = Mid(Work, J, 1)
                If NextNonSpace <> " " AndAlso NextNonSpace <> Chr(9) Then
                    Exit For
                End If

                NextNonSpace = ""
            Next J

            /'
                A marker word inside prose is not debt by itself.  Treat it as a
                maintenance marker when it is introduced by comment/punctuation
                syntax or when it is followed by marker punctuation.  This
                catches the common forms:

                    '' TODO:
                    '' FIXME: describe the bug
                    code() '' HACK handle the edge case
                    existing note: XXX
            '/
            If Len(PrevNonSpace) = 0 Then MarkerContext = -1
            If Len(PrevNonSpace) <> 0 AndAlso _
                InStr("'!([{-:./", PrevNonSpace) <> 0 Then MarkerContext = -1
            If Len(NextNonSpace) = 0 Then MarkerContext = -1
            If Len(NextNonSpace) <> 0 AndAlso _
                InStr(":!)-?", NextNonSpace) <> 0 Then MarkerContext = -1

            If PrevOk AndAlso NextOk AndAlso MarkerContext Then
                Return -1
            End If
        End If
    Next I

    Return 0
End Function

Function MaintenanceContinuationHasActionText(ByRef CommentText As String) As Integer
    Dim As String Work
    Dim As String Ch
    Dim As Integer I

    /'
        Multi-line maintenance headings are common:

            '' FIXME:
            '' - tighten this parser path

        The caller supplies text extracted from an actual source comment, so
        code following a marker cannot accidentally become its description.
    '/

    Work = StripLeadingHorizontalSpace(CommentText)

    If Len(Work) = 0 Then Return 0
    If StartsWithText(UCase(Work), "END OF ") Then Return 0
    If ContainsMaintenanceMarker(Work) Then Return 0

    For I = 1 To Len(Work)
        If IsCodeIdentifierChar(Mid(Work, I, 1)) Then
            Return -1
        End If
    Next I

    Return 0
End Function

Function MaintenanceContinuationIsBlankComment(ByRef TextIn As String) As Integer
    Dim As String Work
    Dim As String Ch
    Dim As String MarkerChar

    /'
        A bare apostrophe or REM comment can be part of a maintenance-note
        explanation block:

            '' TODO:
            ''
            '' Linux needs a different section here.

        Keep the pending marker open across that spacer.  If the next useful
        line is still missing, the rule will report the original marker.
    '/

    Work = StripLeadingHorizontalSpace(TextIn)

    If Len(Work) = 0 Then Return -1

    If UCase(Left(Work, 3)) = "REM" Then
        MarkerChar = Mid(Work, 4, 1)

        If MarkerChar = "" OrElse MarkerChar = " " OrElse _
           MarkerChar = Chr(9) Then
            If Len(Trim(Mid(Work, 4))) = 0 Then Return -1
        End If
    End If

    If Left(Work, 1) <> "'" Then Return 0

    Do While Len(Work) > 0
        Ch = Left(Work, 1)

        If Ch <> "'" AndAlso Ch <> " " AndAlso Ch <> Chr(9) Then
            Return 0
        End If

        Work = Mid(Work, 2)
    Loop

    Return -1
End Function

Function CodeStartsWithKeyword(ByRef CodeUpper As String, ByRef KeywordText As String) As Integer
    Dim As String Work
    Dim As String KeywordUpper
    Dim As String NextChar

    Work = Trim(CodeUpper)
    KeywordUpper = UCase(KeywordText)

    If Len(KeywordUpper) = 0 Then Return 0
    If Len(Work) < Len(KeywordUpper) Then Return 0
    If Left(Work, Len(KeywordUpper)) <> KeywordUpper Then Return 0
    If Len(Work) = Len(KeywordUpper) Then Return -1

    NextChar = Mid(Work, Len(KeywordUpper) + 1, 1)

    If IsCodeIdentifierChar(NextChar) = 0 Then
        Return -1
    End If

    Return 0
End Function

Function CodeLineEndsWithContinuation(ByRef CodeUpper As String) As Integer
    Dim As String Work = RTrim(CodeUpper)
    Dim As Integer TokenStart = Len(Work)
    If Right(Work, 1) <> "_" Then Return 0
    Do While TokenStart > 1
        If ParserIsIdentChar(Mid(Work, TokenStart - 1, 1)) = 0 Then Exit Do
        TokenStart -= 1
    Loop
    If TokenStart < Len(Work) AndAlso ParserIsIdentStart(Mid(Work, TokenStart, 1)) Then
        ' The lexer consumes a name's trailing underscore as part of that
        ' identifier. Only an independent underscore joins physical lines.
        ' Base-prefixed numbers are separate numeric tokens, not identifiers.
        If TokenStart > 1 AndAlso Mid(Work, TokenStart - 1, 1) = "&" Then
            Select Case UCase(Mid(Work, TokenStart, 1))
            Case "H", "O", "B": Return -1
            End Select
        End If
        Return 0
    End If
    Return -1
End Function

' Reason: this keyword boundary helper is intentionally explicit so new tokens are easy to audit.
' FB-LINTER: DISABLE-NEXT-LINE FBL111
Function CodeLineIsTerminatorBoundary(ByRef CodeUpper As String) As Integer
    Dim As String Work

    Work = Trim(CodeUpper)

    If Len(Work) = 0 Then Return -1
    If Left(Work, 1) = "#" Then Return -1
    If Left(Work, 1) = "}" Then Return -1
    If Right(Work, 1) = ":" Then Return -1

    If CodeStartsWithKeyword(Work, "CASE") Then Return -1
    If CodeStartsWithKeyword(Work, "ELSEIF") Then Return -1
    If CodeStartsWithKeyword(Work, "ELSE") Then Return -1
    If CodeStartsWithKeyword(Work, "END") Then Return -1
    If CodeStartsWithKeyword(Work, "ENDIF") Then Return -1
    If CodeStartsWithKeyword(Work, "ENDSELECT") Then Return -1
    If CodeStartsWithKeyword(Work, "LOOP") Then Return -1
    If CodeStartsWithKeyword(Work, "NEXT") Then Return -1
    If CodeStartsWithKeyword(Work, "WEND") Then Return -1
    If CodeStartsWithKeyword(Work, "SUB") Then Return -1
    If CodeStartsWithKeyword(Work, "FUNCTION") Then Return -1
    If StartsWithText(Work, "PRIVATE SUB ") Then Return -1
    If StartsWithText(Work, "PRIVATE FUNCTION ") Then Return -1
    If StartsWithText(Work, "PUBLIC SUB ") Then Return -1
    If StartsWithText(Work, "PUBLIC FUNCTION ") Then Return -1
    If StartsWithText(Work, "STATIC SUB ") Then Return -1
    If StartsWithText(Work, "STATIC FUNCTION ") Then Return -1

    Return 0
End Function

Function StripBlockCommentsWithState(ByRef LineIn As String, _
    ByRef BlockCommentDepth As Integer) As String

    Dim As Integer I
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As String Result
    Dim As String PairText
    Dim As String Ch

    I = 1
    InString = 0
    EscapedString = 0

    Do While I <= Len(LineIn)
        PairText = ""
        Ch = Mid(LineIn, I, 1)

        If I < Len(LineIn) Then
            PairText = Mid(LineIn, I, 2)
        End If

        If BlockCommentDepth > 0 Then
            If PairText = "/'" Then
                BlockCommentDepth += 1
                I += 2
            ElseIf PairText = "'/" Then
                BlockCommentDepth -= 1
                I += 2
            Else
                I += 1
            End If
        Else
            If InString <> 0 Then
                If EscapedString <> 0 And Ch = "\" Then
                    Result += Ch
                    I += 1
                    If I <= Len(LineIn) Then
                        Result += Mid(LineIn, I, 1)
                        I += 1
                    End If
                ElseIf Ch = """" Then
                    If I < Len(LineIn) AndAlso Mid(LineIn, I + 1, 1) = """" AndAlso EscapedString = 0 Then
                        ' The quote scanner consumes one source line at a time. FB-LINTER: DISABLE-NEXT-LINE FBL503
                        Result += """"
                        Result += """"
                        I += 2
                    Else
                        InString = 0
                        EscapedString = 0
                        Result += """"
                        I += 1
                    End If
                Else
                    Result += Ch
                    I += 1
                End If
            Else
                If Ch = """" Then
                    InString = -1
                    EscapedString = 0
                    If I > 1 Then
                        If Mid(LineIn, I - 1, 1) = "!" Then EscapedString = -1
                    End If
                    Result += Ch
                    I += 1
                ElseIf Ch = "'" Then
                    Result += Mid(LineIn, I)
                    Exit Do
                ElseIf PairText = "/'" Then
                    BlockCommentDepth += 1
                    I += 2
                Else
                    Result += Ch
                    I += 1
                End If
            End If
        End If
    Loop

    Return Result
End Function

Function LineHasDecimalNumericLiteral(ByRef CodeUpper As String) As Integer
    Dim As Integer I
    Dim As String BeforeChar
    Dim As String AfterChar

    ' Member access in FreeBASIC often uses dots, for example l->val.i.
    ' Numeric rules should not treat those dots as floating point operands.
    ' This helper only accepts a period that is surrounded by digits.

    For I = 2 To Len(CodeUpper) - 1
        If Mid(CodeUpper, I, 1) = "." Then
            BeforeChar = Mid(CodeUpper, I - 1, 1)
            AfterChar = Mid(CodeUpper, I + 1, 1)

            If BeforeChar >= "0" And BeforeChar <= "9" And _
               AfterChar >= "0" And AfterChar <= "9" Then
                Return -1
            End If
        End If
    Next I

    Return 0
End Function

Declare Function CompSecCallArgument(ByRef SourceLine As String, _
    ByVal OpenPosition As Integer, ByVal WantedArgument As Integer, _
    ByRef ArgumentText As String) As Integer

Function ReallocateLosesOriginalPointer(ByRef CodeUpper As String) As Integer
    Dim As Integer EqPos
    Dim As Integer CallPos
    Dim As Integer BeforePos
    Dim As Integer AfterPos
    Dim As Integer CallOpenPos
    Dim As String BeforeChar
    Dim As String AfterChar
    Dim As String TargetText
    Dim As String ArgText
    Dim As String SizeText

    EqPos = InStr(CodeUpper, "=")
    If EqPos = 0 Then Return 0

    CallPos = InStr(CodeUpper, "REALLOCATE")
    Do While CallPos <> 0
        BeforePos = CallPos - 1
        BeforeChar = ""
        If BeforePos >= 1 Then BeforeChar = Mid(CodeUpper, BeforePos, 1)

        AfterPos = CallPos + Len("REALLOCATE")
        AfterChar = ""
        If AfterPos <= Len(CodeUpper) Then
            AfterChar = Mid(CodeUpper, AfterPos, 1)
        End If

        If (Len(BeforeChar) = 0 OrElse _
            IsCodeIdentifierChar(BeforeChar) = 0) AndAlso _
           (BeforeChar <> "." AndAlso BeforeChar <> ">" AndAlso _
            BeforeChar <> ":") AndAlso _
           (Len(AfterChar) = 0 OrElse _
            IsCodeIdentifierChar(AfterChar) = 0) Then
            Do While AfterPos <= Len(CodeUpper) AndAlso _
                     (Mid(CodeUpper, AfterPos, 1) = " " OrElse _
                      Mid(CodeUpper, AfterPos, 1) = _
                          Chr(ASCII_HORIZONTAL_TAB))
                AfterPos += 1
            Loop

            CallOpenPos = AfterPos
            If CallOpenPos <= Len(CodeUpper) AndAlso _
               Mid(CodeUpper, CallOpenPos, 1) = "(" AndAlso _
               CompSecCallArgument(CodeUpper, CallOpenPos, 1, ArgText) AndAlso _
               CompSecCallArgument(CodeUpper, CallOpenPos, 2, SizeText) Then
                TargetText = Trim(Left(CodeUpper, EqPos - 1))
                If StartsWithText(TargetText, "LET ") Then
                    TargetText = Trim(Mid(TargetText, 5))
                End If

                If TargetText = ArgText Then
                    ' A zero-size ReAllocate releases the block, so its null result does not lose the allocation.
                    If Trim(SizeText) <> "0" Then Return -1
                End If
            End If
        End If

        CallPos = InStr(CallPos + Len("REALLOCATE"), CodeUpper, _
            "REALLOCATE")
    Loop

    Return 0
End Function

Function ReplaceAll(ByRef TextIn As String, ByRef OldText As String, _
    ByRef NewText As String) As String

    Dim As String Result
    Dim As Integer MatchPos
    Dim As Integer StartPos

    If Len(OldText) = 0 Then
        Return TextIn
    End If

    Result = ""
    StartPos = 1

    Do
        MatchPos = InStr(StartPos, TextIn, OldText)
        If MatchPos = 0 Then
            Result += Mid(TextIn, StartPos)
            Exit Do
        End If

        Result += Mid(TextIn, StartPos, MatchPos - StartPos)
        Result += NewText
        StartPos = MatchPos + Len(OldText)
    Loop

    Return Result
End Function

Function CsvEscape(ByRef TextIn As String) As String
    Dim As String Quote

    Quote = Chr(34)
    Return Quote + ReplaceAll(TextIn, Quote, Quote + Quote) + Quote
End Function

Function SeverityName(ByVal Severity As Integer) As String
    Select Case Severity
        Case FBLINT_SEVERITY_ERROR
            Return "error"

        Case SEVERITY_WARNING
            Return "warning"

        Case Else
            Return "info"
    End Select
End Function

Function FileNameOnly(ByRef PathIn As String) As String
    Dim As Integer I

    For I = Len(PathIn) To 1 Step -1
        Select Case Mid(PathIn, I, 1)
            Case "\", "/"
                Return Mid(PathIn, I + 1)
        End Select
    Next I

    Return PathIn
End Function

Function FileExtensionLower(ByRef PathIn As String) As String
    Dim As Integer I

    For I = Len(PathIn) To 1 Step -1
        Select Case Mid(PathIn, I, 1)
            Case "."
                Return LCase(Mid(PathIn, I))

            Case "\", "/"
                Exit For
        End Select
    Next I

    Return ""
End Function

Function JoinPath(ByRef BasePath As String, ByRef NamePart As String) As String
    If Len(BasePath) = 0 Then
        Return NamePart
    End If

    If EndsWithText(BasePath, "\") Or EndsWithText(BasePath, "/") Then
        Return BasePath + NamePart
    End If

#Ifdef __FB_WIN32__
    ' Native Windows paths use backslashes; non-Windows targets use slashes. FB-LINTER: DISABLE-NEXT-LINE FBL-IO-012
    Return BasePath + "\" + NamePart
#Else
    ' Native POSIX paths use slashes; Windows uses backslashes above. FB-LINTER: DISABLE-NEXT-LINE FBL-IO-012
    Return BasePath + "/" + NamePart
#Endif
End Function

Function ParentDirectory(ByRef FilePath As String) As String
    Dim As Integer I

    For I = Len(FilePath) To 1 Step -1
        Select Case Mid(FilePath, I, 1)
            Case "\", "/"
                Return Left(FilePath, I - 1)
        End Select
    Next I

    Return ""
End Function

Function SourceReadPath(ByRef FilePath As String) As String
    If Options.StdinMode <> 0 AndAlso FilePath = StdinLogicalPath AndAlso _
       Len(StdinBackingPath) <> 0 Then
        Return StdinBackingPath
    End If

    Return FilePath
End Function

Function ComparablePath(ByRef PathIn As String) As String
    Dim As Integer I
    Dim As Integer PartCount
    Dim As String Ch
    Dim As String PartText
    Dim As String Prefix
    Dim As String Result
    Dim As String Work
    ReDim As String Parts(0 To INITIAL_ARRAY_CAPACITY - 1)

    Work = ReplaceAll(Trim(PathIn), "/", "\")
    If Len(Work) = 0 Then Return ""

    If Len(Work) >= 2 AndAlso Mid(Work, 2, 1) = ":" Then
        Prefix = Left(Work, 2) + "\"
        Work = Mid(Work, 3)
    ElseIf Left(Work, 2) = "\\" Then
        Prefix = "\\"
        Work = Mid(Work, 3)
    ElseIf Left(Work, 1) = "\" Then
        Prefix = "\"
        Work = Mid(Work, 2)
    Else
        Work = JoinPath(CurDir, Work)
        Return ComparablePath(Work)
    End If

    PartText = ""

    For I = 1 To Len(Work) + 1
        If I <= Len(Work) Then
            Ch = Mid(Work, I, 1)
        Else
            Ch = "\"
        End If

        If Ch = "\" Then
            Select Case PartText
                Case "", "."
                    ' Repeated separators and current-directory markers vanish.

                Case ".."
                    If PartCount > 0 Then PartCount -= 1

                Case Else
                    If PartCount > UBound(Parts) Then
                        ' Capacity doubles, so path parsing performs only logarithmic reallocations. FB-LINTER: DISABLE-NEXT-LINE FBL523
                        ReDim Preserve Parts( _
                            0 To (UBound(Parts) * 2) + 16) As String
                    End If

                    Parts(PartCount) = PartText
                    PartCount += 1
            End Select

            PartText = ""
        Else
            PartText += Ch
        End If
    Next I

    Result = Prefix

    For I = 0 To PartCount - 1
        If Len(Result) <> 0 AndAlso Right(Result, 1) <> "\" Then
            ' Operating-system paths bound this loop to a small input string. FB-LINTER: DISABLE-NEXT-LINE FBL503
            Result += "\"
        End If

        ' Operating-system paths bound this loop to a small input string. FB-LINTER: DISABLE-NEXT-LINE FBL503
        Result += Parts(I)
    Next I

#If Defined(__FB_WIN32__) Or Defined(__FB_DOS__)
    Result = UCase(Result)
#Else
    Result = ReplaceAll(Result, "\", "/")
#EndIf

    Return Result
End Function

Function ReportPathConflictsWithSource(ByRef ReportPath As String) As Integer
    Dim As Integer I
    Dim As String ReportKey

    ReportKey = ComparablePath(ReportPath)

    For I = 0 To SourcePathCount - 1
        If ReportKey = ComparablePath(SourceReadPath(SourcePaths(I))) Then Return -1
    Next I

    Return 0
End Function

Sub AddStringListItem(Items() As String, ByRef ItemCount As Integer, _
    ByRef ItemText As String)

    Dim As String Work

    Work = Trim(ItemText)
    If Len(Work) = 0 Then Exit Sub

    If ItemCount > UBound(Items) Then
        ReDim Preserve Items(0 To (UBound(Items) * 2) + 16) As String
    End If

    Items(ItemCount) = Work
    ItemCount += 1
End Sub

Sub AddCommaSeparatedItems(Items() As String, ByRef ItemCount As Integer, _
    ByRef ValuesText As String)

    Dim As Integer I
    Dim As String Ch
    Dim As String ItemText

    ItemText = ""

    For I = 1 To Len(ValuesText) + 1
        If I <= Len(ValuesText) Then
            Ch = Mid(ValuesText, I, 1)
        Else
            Ch = ","
        End If

        If Ch = "," Then
            AddStringListItem Items(), ItemCount, ItemText
            ItemText = ""
        Else
            ItemText += Ch
        End If
    Next I
End Sub

Function RuleMatchesSelector(ByRef SelectorText As String, _
    ByRef RuleId As String, ByRef Category As String) As Integer

    Dim As String SelectorUpper
    Dim As String RuleUpper
    Dim As String CategoryUpper

    SelectorUpper = UCase(Trim(SelectorText))
    RuleUpper = UCase(RuleId)
    CategoryUpper = UCase(Category)

    If SelectorUpper = "ALL" OrElse SelectorUpper = "*" Then Return -1
    If SelectorUpper = CategoryUpper Then Return -1

    If Right(SelectorUpper, 1) = "*" Then
        SelectorUpper = Left(SelectorUpper, Len(SelectorUpper) - 1)
    End If

    If Len(SelectorUpper) <> 0 AndAlso _
       Left(RuleUpper, Len(SelectorUpper)) = SelectorUpper Then
        Return -1
    End If

    Return 0
End Function

Function RuleIsEnabled(ByRef RuleId As String, _
    ByRef Category As String) As Integer

    If FblintEngineAllowsRule(RuleId) = 0 Then Return 0
    If SelectedRuleCount = 0 AndAlso FblintRuleRequiresSelection(RuleId) Then Return 0
    Dim As Integer I
    Dim As Integer Selected

    Selected = IIf(SelectedRuleCount = 0, -1, 0)

    For I = 0 To SelectedRuleCount - 1
        If RuleMatchesSelector(SelectedRules(I), RuleId, Category) Then
            Selected = -1
            Exit For
        End If
    Next I

    If Selected = 0 Then Return 0

    For I = 0 To IgnoredRuleCount - 1
        If RuleMatchesSelector(IgnoredRules(I), RuleId, Category) Then
            Return 0
        End If
    Next I

    Return -1
End Function

#Include Once "fb_linter_input_requirements.bi"

Function GlobMatches(ByRef PatternText As String, _
    ByRef CandidateText As String) As Integer

    Dim As Integer PatternIndex
    Dim As Integer CandidateIndex
    Dim As Integer StarIndex
    Dim As Integer RetryIndex
    Dim As String PatternWork
    Dim As String CandidateWork
    Dim As String PatternChar

    PatternWork = LCase(ReplaceAll(PatternText, "\", "/"))
    CandidateWork = LCase(ReplaceAll(CandidateText, "\", "/"))
    PatternIndex = 1
    CandidateIndex = 1
    StarIndex = 0
    RetryIndex = 0

    Do While CandidateIndex <= Len(CandidateWork)
        If PatternIndex <= Len(PatternWork) Then
            PatternChar = Mid(PatternWork, PatternIndex, 1)

            If PatternChar = "?" OrElse _
               PatternChar = Mid(CandidateWork, CandidateIndex, 1) Then
                PatternIndex += 1
                CandidateIndex += 1
                Continue Do
            End If

            If PatternChar = "*" Then
                Do While PatternIndex <= Len(PatternWork) AndAlso _
                    Mid(PatternWork, PatternIndex, 1) = "*"
                    PatternIndex += 1
                Loop

                StarIndex = PatternIndex
                RetryIndex = CandidateIndex
                Continue Do
            End If
        End If

        If StarIndex <> 0 Then
            RetryIndex += 1
            CandidateIndex = RetryIndex
            PatternIndex = StarIndex
        Else
            Return 0
        End If
    Loop

    Do While PatternIndex <= Len(PatternWork) AndAlso _
        Mid(PatternWork, PatternIndex, 1) = "*"
        PatternIndex += 1
    Loop

    Return IIf(PatternIndex > Len(PatternWork), -1, 0)
End Function

Function PathMatchesExclude(ByRef PathIn As String, _
    ByRef PatternText As String) As Integer

    Dim As Integer SlashPosition
    Dim As String Candidate
    Dim As String PatternWork

    Candidate = ReplaceAll(PathIn, "\", "/")
    PatternWork = ReplaceAll(Trim(PatternText), "\", "/")
    If Len(PatternWork) = 0 Then Return 0

    If GlobMatches(PatternWork, Candidate) Then Return -1
    If GlobMatches(PatternWork, FileNameOnly(Candidate)) Then Return -1

    SlashPosition = InStr(Candidate, "/")

    Do While SlashPosition <> 0
        Candidate = Mid(Candidate, SlashPosition + 1)
        If GlobMatches(PatternWork, Candidate) Then Return -1
        SlashPosition = InStr(Candidate, "/")
    Loop

    Return 0
End Function

Function PathIsExcluded(ByRef PathIn As String) As Integer
    Dim As Integer I

    For I = 0 To ExcludePatternCount - 1
        If PathMatchesExclude(PathIn, ExcludePatterns(I)) Then Return -1
    Next I

    Return 0
End Function

Sub EnsureDirectoryTree(ByRef DirectoryPath As String)
    Dim As String WorkPath
    Dim As String PartialPath
    Dim As Integer I
    Dim As Integer StartIndex

    WorkPath = ReplaceAll(DirectoryPath, "/", "\")

    If Len(WorkPath) = 0 Then
        Exit Sub
    End If

    If PathIsDirectory(WorkPath) Then
        Exit Sub
    End If

    StartIndex = 1

    If Len(WorkPath) >= WINDOWS_DRIVE_PATH_PREFIX_LEN Then
        If Mid(WorkPath, 2, 1) = ":" Then
            StartIndex = 4
        End If
    End If

    For I = StartIndex To Len(WorkPath)
        If Mid(WorkPath, I, 1) = "\" Then
            PartialPath = Left(WorkPath, I - 1)

            If Len(PartialPath) <> 0 Then
                If PathIsDirectory(PartialPath) = 0 Then
                    MkDir PartialPath
                End If
            End If
        End If
    Next I

    If PathIsDirectory(WorkPath) = 0 Then
        MkDir WorkPath
    End If
End Sub

Function StripStringsAndComments(ByRef LineIn As String) As String
    Dim As String Result
    Dim As Integer I
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As String Ch

    Result = ""
    InString = 0
    EscapedString = 0
    I = 1

    Do While I <= Len(LineIn)
        Ch = Mid(LineIn, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 And Ch = "\" Then
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                Result += " " ' bounded source-line display token. FB-LINTER: DISABLE-LINE FBL503
                I += 1

                If I <= Len(LineIn) Then Result += " "
            ElseIf Ch = Chr(34) Then
                If I < Len(LineIn) Then
                    If Mid(LineIn, I + 1, 1) = Chr(34) Then
                        Result += "  "
                        I += 1
                    Else
                        InString = 0
                        EscapedString = 0
                        Result += " "
                    End If
                Else
                    InString = 0
                    EscapedString = 0
                    Result += " "
                End If
            Else
                ' This display token is bounded by the current source line. FB-LINTER: DISABLE-NEXT-LINE FBL503
                Result += " " ' bounded source-line display token. FB-LINTER: DISABLE-LINE FBL503
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
            EscapedString = 0
            If I > 1 Then
                If Mid(LineIn, I - 1, 1) = "!" Then EscapedString = -1
            End If
            Result += " "
        ElseIf Ch = "'" Then
            Exit Do
        Else
            Result += Ch
        End If

        I += 1
    Loop

    Return Result
End Function

Function StripStringLiterals(ByRef LineIn As String) As String
    Dim As String Result
    Dim As Integer I
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As String Ch

    Result = ""
    InString = 0
    EscapedString = 0
    I = 1

    Do While I <= Len(LineIn)
        Ch = Mid(LineIn, I, 1)

        If InString <> 0 Then
            If EscapedString <> 0 And Ch = "\" Then
                Result += " " ' bounded source-line display token. FB-LINTER: DISABLE-LINE FBL503
                I += 1

                If I <= Len(LineIn) Then Result += " "
            ElseIf Ch = Chr(34) Then
                If I < Len(LineIn) Then
                    If Mid(LineIn, I + 1, 1) = Chr(34) Then
                        Result += "  "
                        I += 1
                    Else
                        InString = 0
                        EscapedString = 0
                        Result += " "
                    End If
                Else
                    InString = 0
                    EscapedString = 0
                    Result += " "
                End If
            Else
                Result += " "
            End If
        ElseIf Ch = Chr(34) Then
            InString = -1
            EscapedString = 0
            If I > 1 Then
                If Mid(LineIn, I - 1, 1) = "!" Then EscapedString = -1
            End If
            Result += " "
        ElseIf InString <> 0 Then
            Result += " "
        Else
            Result += Ch
        End If

        I += 1
    Loop

    Return Result
End Function

Function TrimCodeWhitespace(ByRef TextIn As String) As String
    Dim As String Work
    Dim As String Ch

    Work = Trim(TextIn)

    '
    ' FreeBASIC source in the wild is often tab-indented.  The linter works
    ' on logical source lines, so leading or trailing tabs must be treated the
    ' same way as spaces before keyword and declaration checks run.
    '
    Do While Len(Work) <> 0
        Ch = Left(Work, 1)
        If Ch <> " " And Ch <> Chr(9) Then Exit Do
        Work = Mid(Work, 2)
    Loop

    Do While Len(Work) <> 0
        Ch = Right(Work, 1)
        If Ch <> " " And Ch <> Chr(9) Then Exit Do
        Work = Left(Work, Len(Work) - 1)
    Loop

    Return Work
End Function



Function HasMixedIndent(ByRef LineIn As String) As Integer
    Dim As Integer I
    Dim As Integer SawSpace
    Dim As String Ch

    SawSpace = 0

    For I = 1 To Len(LineIn)
        Ch = Mid(LineIn, I, 1)

        If Ch = " " Then
            SawSpace = -1
        ElseIf Ch = Chr(9) Then
            If SawSpace <> 0 Then
                Return -1
            End If
        Else
            Exit For
        End If
    Next I

    Return 0
End Function

Function HasFloatLiteral(ByRef CodeUpper As String) As Integer
    Dim As Integer I
    Dim As String BeforeDot
    Dim As String AfterDot

    For I = 2 To Len(CodeUpper) - 1
        If Mid(CodeUpper, I, 1) = "." Then
            BeforeDot = Mid(CodeUpper, I - 1, 1)
            AfterDot = Mid(CodeUpper, I + 1, 1)

            If (BeforeDot >= "0") And (BeforeDot <= "9") And _
               (AfterDot >= "0") And (AfterDot <= "9") Then
                Return -1
            End If
        End If
    Next I

    Return 0
End Function

Function ExactEqualityTermUsesFloatLiteral(ByRef CodeUpper As String) As Integer
    Dim As Integer EqualityPos
    Dim As Integer TermStart
    Dim As Integer TermEnd
    Dim As Integer BoundaryPos
    Dim As Integer ConditionEnd
    Dim As String PrevEqualityChar
    Dim As String NextEqualityChar
    Dim As String LeftText
    Dim As String TermText

    ConditionEnd = InStr(CodeUpper, " THEN")

    For EqualityPos = 1 To Len(CodeUpper)
        If Mid(CodeUpper, EqualityPos, 1) = "=" Then
            If ConditionEnd <> 0 And EqualityPos >= ConditionEnd Then
                Continue For
            End If

            PrevEqualityChar = ""
            NextEqualityChar = ""

            If EqualityPos > 1 Then
                PrevEqualityChar = Mid(CodeUpper, EqualityPos - 1, 1)
            End If

            If EqualityPos < Len(CodeUpper) Then
                NextEqualityChar = Mid(CodeUpper, EqualityPos + 1, 1)
            End If

            If PrevEqualityChar = "<" Or PrevEqualityChar = ">" Or _
               NextEqualityChar = "<" Or NextEqualityChar = ">" Then

                Continue For
            End If

            TermStart = 1
            LeftText = Left(CodeUpper, EqualityPos - 1)

            BoundaryPos = InStrRev(LeftText, " AND ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" AND ") > TermStart Then
                TermStart = BoundaryPos + Len(" AND ")
            End If

            BoundaryPos = InStrRev(LeftText, " ANDALSO ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" ANDALSO ") > TermStart Then
                TermStart = BoundaryPos + Len(" ANDALSO ")
            End If

            BoundaryPos = InStrRev(LeftText, " OR ")
            If BoundaryPos <> 0 And BoundaryPos + 4 > TermStart Then
                TermStart = BoundaryPos + 4
            End If

            BoundaryPos = InStrRev(LeftText, " ORELSE ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" ORELSE ") > TermStart Then
                TermStart = BoundaryPos + Len(" ORELSE ")
            End If

            BoundaryPos = InStrRev(LeftText, " THEN ")
            If BoundaryPos <> 0 And BoundaryPos + Len(" THEN ") > TermStart Then
                TermStart = BoundaryPos + Len(" THEN ")
            End If

            TermEnd = Len(CodeUpper)

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " AND ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " ANDALSO ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " OR ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " ORELSE ")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            BoundaryPos = InStr(EqualityPos + 1, CodeUpper, " THEN")
            If BoundaryPos <> 0 And BoundaryPos - 1 < TermEnd Then
                TermEnd = BoundaryPos - 1
            End If

            If TermEnd >= TermStart Then
                TermText = Mid(CodeUpper, TermStart, TermEnd - TermStart + 1)

                If HasFloatLiteral(TermText) Then
                    Return -1
                End If
            End If
        End If
    Next EqualityPos

    Return 0
End Function







Function TrimUpperCode(ByRef LineIn As String) As String
    Return UCase(TrimCodeWhitespace(StripStringsAndComments(LineIn)))
End Function



Function CredentialLineLooksDeclarationOnly(ByRef CodeUpper As String) As Integer
    If StartsWithText(CodeUpper, "DECLARE ") Then Return -1
    If StartsWithText(CodeUpper, "TYPE ") Then Return -1
    If StartsWithText(CodeUpper, "ENUM ") Or CodeUpper = "ENUM" Then Return -1
    If StartsWithText(CodeUpper, "CONST ") Then Return -1
    If StartsWithText(CodeUpper, "#DEFINE ") Then Return -1

    If InStr(CodeUpper, " AS ") <> 0 And InStr(CodeUpper, "=") = 0 Then
        Return -1
    End If

    Return 0
End Function

Function CredentialNameLooksMacroConstant(ByRef NameText As String) As Integer
    Dim As Integer I
    Dim As String Ch
    Dim As Integer LetterSeen

    NameText = TrimCodeWhitespace(NameText)
    If Len(NameText) = 0 Then Return 0
    If InStr(NameText, "_") = 0 Then Return 0

    For I = 1 To Len(NameText)
        Ch = Mid(NameText, I, 1)

        If Ch >= "A" And Ch <= "Z" Then
            LetterSeen = -1
        ElseIf (Ch < "0" Or Ch > "9") And Ch <> "_" Then
            Return 0
        End If
    Next I

    Return LetterSeen
End Function

Function CredentialLineLooksConstantAssignment(ByRef LineText As String) As Integer
    Dim As Integer EqPos
    Dim As String LeftText

    If InStr(LineText, Chr(34)) <> 0 Then Return 0

    EqPos = InStr(LineText, "=")
    If EqPos <> 0 Then
        LeftText = Left(LineText, EqPos - 1)
    Else
        LeftText = TrimCodeWhitespace(LineText)
        If InStr(LeftText, " ") <> 0 Or InStr(LeftText, Chr(9)) <> 0 Then
            Return 0
        End If
    End If

    Return CredentialNameLooksMacroConstant(LeftText)
End Function

Function CredentialLineShouldWarn(ByRef LineText As String, _
    ByRef CodeUpper As String) As Integer

    Dim As String Work

    If CredentialLineLooksDeclarationOnly(CodeUpper) Then Return 0
    If CredentialLineLooksConstantAssignment(LineText) Then Return 0

    /'
        Imported COM type libraries preserve their source declarations as
        comments such as "' Declare Function Get_Password()".  Those comments
        describe an external API surface; they neither contain a credential
        value nor execute locally.  Keep FBL008 focused on live source while
        leaving ordinary comments and executable credential vocabulary under
        review.
    '/
    Work = UCase(TrimCodeWhitespace(LineText))
    If StartsWithText(Work, "' DECLARE ") Then Return 0

    Work = UCase(StripStringLiterals(LineText))

    ' This helper recognizes credential vocabulary; it does not handle credentials. FB-LINTER: DISABLE-NEXT-LINE FBL-BUILD-003 FBL-SEC-004
    If InStr(Work, "PASSWORD") <> 0 OrElse InStr(Work, "SECRET") <> 0 OrElse InStr(Work, "API_KEY") <> 0 Then Return -1

    Return 0
End Function

Function TargetIs(ByRef NameIn As String) As Integer
    If LCase(Options.Target) = LCase(NameIn) Then
        Return -1
    End If

    Return 0
End Function

Function TargetInList(ByRef ListIn As String) As Integer
    If InStr("," + LCase(ListIn) + ",", "," + LCase(Options.Target) + ",") <> 0 Then
        Return -1
    End If

    Return 0
End Function

Function PortableRulesEnabled() As Integer
    If Options.EnablePortable <> 0 Then Return -1
    If Options.EnableEmbedded <> 0 Then Return -1
    If TargetInList("linux,haiku,bsd,cygwin,android,js,dos,wii,xbox,nuttx,embedded") Then Return -1

    Return 0
End Function

Function EmbeddedRulesEnabled() As Integer
    If Options.EnableEmbedded <> 0 Then Return -1
    If TargetInList("embedded,nuttx,wii,xbox,dos,js,android") Then Return -1

    Return 0
End Function

Function TargetLacksProcessSupport() As Integer
    If TargetInList("embedded,nuttx,js,android,wii,xbox,dos") Then Return -1

    Return 0
End Function

Function TargetLacksTcpSupport() As Integer
    If TargetInList("embedded,nuttx,js,dos,wii,xbox") Then Return -1

    Return 0
End Function

Function TargetLacksThreadSupport() As Integer
    If TargetInList("embedded,nuttx,js,dos") Then Return -1

    Return 0
End Function

Function TargetIsNotDesktopGraphics() As Integer
    If TargetInList("embedded,nuttx,js,android,wii,xbox,dos") Then Return -1

    Return 0
End Function

Function TargetHasLimitedFilesystem() As Integer
    If TargetInList("embedded,nuttx,js,android,wii,xbox,dos") Then Return -1

    Return 0
End Function

Function LineContainsAny(ByRef CodeUpper As String, ByRef Terms As String) As Integer
    Dim As String Work
    Dim As Integer CommaPos
    Dim As String Term

    Work = Terms

    Do While Len(Work) <> 0
        CommaPos = InStr(Work, ",")

        If CommaPos = 0 Then
            Term = Work
            Work = ""
        Else
            Term = Left(Work, CommaPos - 1)
            Work = Mid(Work, CommaPos + 1)
        End If

        If Len(Term) <> 0 Then
            If InStr(CodeUpper, UCase(Term)) <> 0 Then
                Return -1
            End If
        End If
    Loop

    Return 0
End Function

' -------------------------------------------------------------------------
' Suppression comments
' -------------------------------------------------------------------------

#Include Once "fb_linter_suppression_syntax.bi"

Function SuppressionTokenChar(ByRef Ch As String) As Integer
    If (Ch >= "A") And (Ch <= "Z") Then Return -1
    If (Ch >= "0") And (Ch <= "9") Then Return -1
    If Ch = "-" Or Ch = "_" Or Ch = "*" Then Return -1

    Return 0
End Function

Function SuppressionAddRule(ByRef RulesText As String, ByRef RuleText As String) As String
    Dim As String CleanRule
    Dim As String Work

    CleanRule = UCase(Trim(RuleText))
    If Len(CleanRule) = 0 Then Return RulesText
    If CleanRule = "*" Then CleanRule = "ALL"

    If CleanRule <> "ALL" And Left(CleanRule, 3) <> "FBL" Then
        Return RulesText
    End If

    Work = RulesText
    If Len(Work) = 0 Then Work = "|"

    If InStr(Work, "|" + CleanRule + "|") = 0 Then
        Work += CleanRule + "|"
    End If

    Return Work
End Function

Function SuppressionNormalizeRules(ByRef TextIn As String) As String
    Dim As String Work
    Dim As String Ch
    Dim As String TokenText
    Dim As String RulesText
    Dim As Integer I

    Work = UCase(TextIn)
    TokenText = ""
    RulesText = "|"

    For I = 1 To Len(Work) + 1
        If I <= Len(Work) Then
            Ch = Mid(Work, I, 1)
        Else
            Ch = " "
        End If

        If SuppressionTokenChar(Ch) Then
            TokenText += Ch
        Else
            If Len(TokenText) <> 0 Then
                RulesText = SuppressionAddRule(RulesText, TokenText)
                TokenText = ""
            End If
        End If
    Next I

    If RulesText = "|" And Len(Trim(TextIn)) = 0 Then
        RulesText = "|ALL|"
    End If

    Return RulesText
End Function

Function SuppressionRulesMatch(ByRef RulesText As String, ByRef RuleId As String) As Integer
    Dim As String Work
    Dim As String RuleUpper

    Work = UCase(RulesText)
    RuleUpper = UCase(Trim(RuleId))

    If InStr(Work, "|ALL|") <> 0 Then Return -1
    If InStr(Work, "|" + RuleUpper + "|") <> 0 Then Return -1

    Return 0
End Function

Function SuppressionMergeRules(ByRef LeftRules As String, ByRef RightRules As String) As String
    Dim As String Work
    Dim As String TokenText
    Dim As String Ch
    Dim As String MergedRules
    Dim As Integer I

    If InStr(UCase(LeftRules), "|ALL|") <> 0 Then Return "|ALL|"
    If InStr(UCase(RightRules), "|ALL|") <> 0 Then Return "|ALL|"

    Work = UCase(LeftRules + " " + RightRules)
    TokenText = ""
    MergedRules = "|"

    For I = 1 To Len(Work) + 1
        If I <= Len(Work) Then
            Ch = Mid(Work, I, 1)
        Else
            Ch = " "
        End If

        If SuppressionTokenChar(Ch) Then
            TokenText += Ch
        Else
            If Len(TokenText) <> 0 Then
                MergedRules = SuppressionAddRule(MergedRules, TokenText)
                TokenText = ""
            End If
        End If
    Next I

    Return MergedRules
End Function

Sub ResetLintSuppressions(ByRef FilePath As String)
    SuppressionFilePath = FilePath
    LineSuppressionCount = 0
End Sub

Sub AddLineSuppression(ByVal LineNumber As Integer, _
    ByVal DirectiveLineNumber As Integer, ByRef RulesText As String)

    If LineNumber <= 0 Then Exit Sub

    If LineSuppressionCount > UBound(LineSuppressions) Then
        ReDim Preserve LineSuppressions(0 To (UBound(LineSuppressions) * 2) + 16) _
            As LintSuppression
    End If

    LineSuppressions(LineSuppressionCount).LineNumber = LineNumber
    LineSuppressions(LineSuppressionCount).DirectiveLineNumber = _
        DirectiveLineNumber
    LineSuppressions(LineSuppressionCount).Rules = RulesText
    LineSuppressions(LineSuppressionCount).Used = 0
    LineSuppressions(LineSuppressionCount).UsedRules = "|"
    LineSuppressionCount += 1
End Sub

' Reason text must stay outside the rule list; a word such as ALL in the
' explanation must not silently widen the suppression.
Sub SuppressionSplitReason(ByRef RulesTail As String, _
    ByRef HasReason As Integer)

    Dim As String Work
    Dim As String Ch
    Dim As String ReasonText
    Dim As Integer MarkerPos
    Dim As Integer MarkerLen
    Dim As Integer I

    HasReason = 0
    MarkerPos = 0
    MarkerLen = Len("REASON:")
    Work = UCase(RulesTail)

    If Len(Work) < MarkerLen Then Exit Sub

    For I = 1 To Len(Work) - MarkerLen + 1
        If Mid(Work, I, MarkerLen) = "REASON:" Then
            If I = 1 Then
                MarkerPos = I
            Else
                Ch = Mid(Work, I - 1, 1)
                If Ch = " " Or Ch = Chr(9) Or Ch = "," Or _
                   Ch = ")" Or Ch = ";" Then
                    MarkerPos = I
                End If
            End If

            If MarkerPos <> 0 Then Exit For
        End If
    Next I

    If MarkerPos = 0 Then Exit Sub

    ReasonText = Trim(Mid(RulesTail, MarkerPos + MarkerLen))
    RulesTail = RTrim(Left(RulesTail, MarkerPos - 1))

    If Len(ReasonText) <> 0 Then HasReason = -1
End Sub

Function SuppressionNolintRuleListIsValid(ByRef RulesTail As String) As Integer
    Dim As String Work
    Dim As String TokenText
    Dim As String Ch
    Dim As Integer I
    Dim As Integer TokenLength

    Work = UCase(Trim(RulesTail))

    If Len(Work) = 0 OrElse Left(Work, 1) = ")" OrElse _
       Left(Work, 1) = "*" OrElse StartsWithText(Work, "REASON:") Then
        Return -1
    End If

    TokenLength = Len(Work)

    For I = 1 To Len(Work)
        Ch = Mid(Work, I, 1)

        If Ch = " " Or Ch = Chr(9) Or Ch = "," Or _
           Ch = ")" Or Ch = ";" Then
            TokenLength = I - 1
            Exit For
        End If
    Next I

    TokenText = Left(Work, TokenLength)

    If TokenText = "ALL" OrElse StartsWithText(TokenText, "FBL") Then
        Return -1
    End If

    Return 0
End Function

#Include Once "fb_linter_source_lexing.bi"

Function SuppressionCommentText(ByRef LineText As String, _
    ByVal BlockCommentDepth As Integer) As String

    Dim As String MaskText, CommentTags
    Dim As Integer CommentDepth = BlockCommentDepth, EscapeActive, MarkerByte
    ' The shared lexer marks real apostrophe and REM comments before masking
    ' their text. Looking for REM in already stripped code loses the marker.
    ' Strings, nested block comments and discarded continuation tails must
    ' never acquire a suppression directive merely from their spelling.
    If SourceMaskLine(LineText, CommentDepth, EscapeActive, MaskText, _
        0, 0, @CommentTags, -1, -1) = 0 Then Return ""
    MarkerByte = InStr(CommentTags, Chr(SOURCE_COMMENT_LINE_FIRST))
    If MarkerByte = 0 Then Return ""
    If UCase(Mid(LineText, MarkerByte, 3)) = "REM" Then Return Mid(LineText, MarkerByte + 3)
    Return Mid(LineText, MarkerByte + 1)
End Function

Function MaintenanceCommentText(ByRef LineText As String) As String

    Dim As String TextWithoutStrings
    Dim As String CodeText
    Dim As Integer CommentStart

    /'
        Maintenance markers belong to comments, not executable tokens or
        string values. Block comments have already been removed by the caller;
        this helper extracts only apostrophe or REM comment text.
    '/

    TextWithoutStrings = StripStringLiterals(LineText)
    CodeText = StripStringsAndComments(TextWithoutStrings)

    If Len(CodeText) < Len(TextWithoutStrings) Then
        CommentStart = Len(CodeText) + 1

        If Mid(TextWithoutStrings, CommentStart, 1) = "'" Then
            Return Mid(TextWithoutStrings, CommentStart + 1)
        End If
    End If

    Return SuppressionCommentText(TextWithoutStrings, 0)
End Function

Function ExtractLintSuppression(ByRef LineText As String, _
    ByRef CommandText As String, ByRef RulesText As String, _
    ByRef HasReason As Integer) As Integer

    Dim As SuppressionParsedDirective Parsed
    CommandText = "": RulesText = "|": HasReason = 0
    If SuppressionSyntaxParse(LineText, Parsed) <> SUPPRESSION_PARSE_FOUND Then Return 0
    If Len(Parsed.SyntaxError) > 0 Then Return 0
    CommandText = Parsed.CommandText: HasReason = Parsed.HasReason
    RulesText = SuppressionSyntaxResolvedRules(Parsed, FBLINT_RULE_CATALOG)
    Return -1
End Function

Function SuppressionCommandLooksLikeDirective(ByRef CommandText As String) _
    As Integer

    Dim As String Work

    Work = UCase(Trim(CommandText))

    If StartsWithText(Work, "DIS") OrElse _
       StartsWithText(Work, "IGN") OrElse _
       StartsWithText(Work, "ALLOW") OrElse _
       StartsWithText(Work, "NOQ") OrElse _
       StartsWithText(Work, "FBL") Then
        Return -1
    End If

    If InStr(Work, "-LINE") <> 0 OrElse _
       InStr(Work, "-FILE") <> 0 Then
        Return -1
    End If

    Return 0
End Function

Sub AddExternalSuppressionPrefix(ByRef ValueText As String, ByRef OptionName As String)
    Dim As String PrefixText = UCase(Trim(ValueText))
    If SuppressionSyntaxExternalPrefixValid(PrefixText) = 0 OrElse _
       ExternalSuppressionPrefixCount >= SUPPRESSION_SELECTOR_LIMIT Then
        Print "fb-linter: "; OptionName; " requires a nonempty literal code prefix of at most 128 ASCII name bytes"
        End 2
    End If
    AddStringListItem ExternalSuppressionPrefixes(), ExternalSuppressionPrefixCount, PrefixText
End Sub

Sub ReportSuppressionMissingReason(ByVal LineNumber As Integer)
    Dim As String RuleId
    Dim As String Category
    Dim As String Message

    RuleId = "FBL-DOC-SUP-005"
    Category = "doc-sup"

    If SelectedRuleCount = 0 Then Exit Sub
    If RuleIsEnabled(RuleId, Category) = 0 Then Exit Sub

    Message = "Line-level lint suppression needs a non-empty REASON: explanation."
    AppendFindingUnchecked SuppressionFilePath, LineNumber, 1, RuleId, _
        SEVERITY_WARNING, Category, Message
End Sub

Sub ReportSuppressionUnknownCommand(ByVal LineNumber As Integer, _
    ByRef CommandText As String)

    Dim As String RuleId
    Dim As String Category
    Dim As String Message

    RuleId = "FBL-DOC-SUP-006"
    Category = "doc-sup"

    If SelectedRuleCount = 0 Then Exit Sub
    If RuleIsEnabled(RuleId, Category) = 0 Then Exit Sub

    Message = "Unrecognized lint suppression command '" + _
        CommandText + "'."
    AppendFindingUnchecked SuppressionFilePath, LineNumber, 1, RuleId, _
        SEVERITY_WARNING, Category, Message
End Sub

Sub ReportSuppressionUnknownRule(ByVal LineNumber As Integer, _
    ByRef RuleText As String)

    Dim As String RuleId
    Dim As String Category
    Dim As String Message

    RuleId = "FBL-DOC-SUP-007"
    Category = "doc-sup"

    If SelectedRuleCount = 0 Then Exit Sub
    If RuleIsEnabled(RuleId, Category) = 0 Then Exit Sub

    Message = "Lint suppression names unknown rule '" + RuleText + "'."
    AppendFindingUnchecked SuppressionFilePath, LineNumber, 1, RuleId, _
        SEVERITY_WARNING, Category, Message
End Sub

Sub ReportUnknownSuppressionRules(ByVal LineNumber As Integer, _
    ByRef RulesText As String)

    Dim As Integer DelimiterPosition
    Dim As Integer StartPosition
    Dim As String RuleText

    StartPosition = 2

    Do While StartPosition <= Len(RulesText)
        DelimiterPosition = InStr(StartPosition, RulesText, "|")
        If DelimiterPosition = 0 Then Exit Do

        RuleText = Mid(RulesText, StartPosition, _
            DelimiterPosition - StartPosition)

        If Len(RuleText) <> 0 AndAlso RuleText <> "ALL" Then
            If RuleCatalogContains(RuleText) = 0 Then
                ReportSuppressionUnknownRule LineNumber, RuleText
            End If
        End If

        StartPosition = DelimiterPosition + 1
    Loop
End Sub



Sub RecordLintSuppression(ByVal LineNumber As Integer, ByRef LineText As String, _
    ByVal BlockCommentDepth As Integer)

    Dim As String CommandText
    Dim As String CommentText
    Dim As String RulesText
    Dim As Integer HasReason

    CommentText = SuppressionCommentText(LineText, BlockCommentDepth)
    If Len(CommentText) = 0 Then Exit Sub

    If ExtractLintSuppression(CommentText, CommandText, RulesText, _
       HasReason) = 0 Then Exit Sub

    Select Case UCase(CommandText)
        Case "DISABLE-LINE", "IGNORE-LINE", "ALLOW-LINE", "NOQA"
            AddLineSuppression LineNumber, LineNumber, RulesText
            If HasReason = 0 Then ReportSuppressionMissingReason LineNumber

        Case "DISABLE-NEXT-LINE", "IGNORE-NEXT-LINE", "ALLOW-NEXT-LINE"
            AddLineSuppression LineNumber + 1, LineNumber, RulesText
            If HasReason = 0 Then ReportSuppressionMissingReason LineNumber

        Case "DISABLE-FILE", "IGNORE-FILE", "ALLOW-FILE"
            If FixCollectionMode = 0 Then
                AddFinding SuppressionFilePath, LineNumber, 1, _
                    "FBL-DOC-SUP-002", SEVERITY_WARNING, "doc-sup", _
                    "File-level lint suppressions are not supported; mark each accepted line."
            End If

        ' Command and selector validation uses the complete decoded source
        ' pass, rather than publishing guesses during suppression collection.
    End Select
End Sub

Function FindingIsSuppressed(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByRef RuleId As String) As Integer

    Dim As Integer I

    If Options.HonorSuppressions = 0 Then Return 0
    If FilePath <> SuppressionFilePath Then Return 0

    If LineNumber <= 0 Then Return 0

    For I = 0 To LineSuppressionCount - 1
        If LineSuppressions(I).LineNumber = LineNumber Then
            If SuppressionRulesMatch(LineSuppressions(I).Rules, RuleId) Then
                LineSuppressions(I).Used = -1
                Dim As String UsedToken = "|" + UCase(RuleId) + "|"
                If InStr(LineSuppressions(I).UsedRules, UsedToken) = 0 Then _
                    LineSuppressions(I).UsedRules += UCase(RuleId) + "|"
                Return -1
            End If
        End If
    Next I

    Return 0
End Function

' -------------------------------------------------------------------------
' Finding and path collection
' -------------------------------------------------------------------------

Sub FblintFindingHashText(ByRef TextValue As String, _
    ByRef HashValue As ULong)

    For ByteIndex As Integer = 1 To Len(TextValue)
        HashValue = (HashValue Xor CULng(Asc(TextValue, ByteIndex))) * _
            FINDING_HASH_FNV_PRIME
    Next ByteIndex
    HashValue = (HashValue Xor 255UL) * FINDING_HASH_FNV_PRIME
End Sub

Function FblintFindingHashBucket(ByRef PathKey As String, _
    ByVal LineNumber As LongInt, ByVal ColumnNumber As LongInt, _
    ByRef RuleId As String, ByRef Message As String) As Integer

    Dim As ULong HashValue = FINDING_HASH_FNV_OFFSET
    FblintFindingHashText PathKey, HashValue
    FblintFindingHashText RuleId, HashValue
    FblintFindingHashText Message, HashValue
    HashValue = (HashValue Xor CULng(LineNumber)) * FINDING_HASH_FNV_PRIME
    HashValue = (HashValue Xor CULng(ColumnNumber)) * FINDING_HASH_FNV_PRIME
    Return CInt(HashValue And (FINDING_HASH_SIZE - 1))
End Function

Function FindingExistsExact(ByRef PathKey As String, _
    ByVal LineNumber As LongInt, ByVal ColumnNumber As LongInt, _
    ByRef RuleId As String, ByRef Message As String) As Integer

    Dim As Integer Bucket = FblintFindingHashBucket( _
        PathKey, LineNumber, ColumnNumber, RuleId, Message)
    Dim As Integer Entry = FindingHashHeads(Bucket) - 1
    Do While Entry >= 0
        With Findings(Entry)
            If .RuleId = RuleId AndAlso .Line = LineNumber AndAlso _
               .Column = ColumnNumber AndAlso .Message = Message AndAlso _
               ComparablePath(.Path) = PathKey Then Return -1
        End With
        Entry = FindingHashNext(Entry) - 1
    Loop
    Return 0
End Function

Sub BeginFindingPublicationPlan(ByVal WorkLeft As LongInt)
    ' Rules call this only after all source and semantic validation has
    ' succeeded. Clearing 256 KiB is bounded and avoids retaining generations
    ' or stale ownership state between independent rule batches.
    For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
        FindingPublicationBucketCounts(Bucket) = 0
    Next Bucket
    FindingPublicationWorkLeft = WorkLeft
    FindingPublicationPlanActive = -1
    FindingPublicationPlanOverflow = IIf(WorkLeft < 0, -1, 0)
End Sub

Function PlanFindingPublication(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByVal ColumnNumber As LongInt, _
    ByRef RuleId As String, ByRef Message As String) As Integer

    If FindingPublicationPlanActive = 0 OrElse _
       FindingPublicationPlanOverflow <> 0 Then Return 0

    Dim As String PathKey = ComparablePath(FilePath)
    Dim As Integer Bucket = FblintFindingHashBucket( _
        PathKey, LineNumber, ColumnNumber, RuleId, Message)
    Dim As LongInt VisitCount = _
        CLngInt(FindingHashBucketCounts(Bucket)) + _
        FindingPublicationBucketCounts(Bucket) + 1

    ' Existing entries and earlier staged entries in this exact bucket are the
    ' complete worst case for the chained lookup. Exact duplicates and
    ' suppressed findings only make the real publication cheaper.
    If VisitCount > FindingPublicationWorkLeft OrElse _
       FindingPublicationBucketCounts(Bucket) = &h7FFFFFFF Then
        FindingPublicationPlanOverflow = -1
        Return 0
    End If
    FindingPublicationWorkLeft -= VisitCount
    FindingPublicationBucketCounts(Bucket) += 1
    Return -1
End Function

Function FinishFindingPublicationPlan() As Integer
    Dim As Integer Complete = _
        (FindingPublicationPlanActive <> 0 AndAlso _
         FindingPublicationPlanOverflow = 0)
    FindingPublicationPlanActive = 0
    FindingPublicationPlanOverflow = 0
    FindingPublicationWorkLeft = 0
    Return Complete
End Function

Sub AppendFindingUnchecked(ByRef FilePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnNumber As Integer, _
    ByRef RuleId As String, ByVal Severity As Integer, _
    ByRef Category As String, ByRef Message As String)

    ' Direct suppression audits and cache replay use this publication path too.
    ' Ownership is immutable for the invocation, including worker replays.
    If FblintEngineAllowsRule(RuleId) = 0 Then Exit Sub
    If SelectedRuleCount = 0 AndAlso FblintRuleRequiresSelection(RuleId) Then Exit Sub
    If FindingCount > UBound(Findings) Then
        ReDim Preserve Findings(0 To (UBound(Findings) * 2) + 16) _
            As LintFinding
        ReDim Preserve FindingHashNext(0 To UBound(Findings)) As Integer
    End If

    Findings(FindingCount).Path = FilePath
    Findings(FindingCount).Line = LineNumber
    Findings(FindingCount).Column = ColumnNumber
    Findings(FindingCount).RuleId = RuleId
    Findings(FindingCount).Severity = Severity
    Findings(FindingCount).Category = Category
    Findings(FindingCount).Message = Message

    Dim As String PathKey = ComparablePath(FilePath)
    Dim As Integer Bucket = FblintFindingHashBucket( _
        PathKey, LineNumber, ColumnNumber, RuleId, Message)
    FindingHashNext(FindingCount) = FindingHashHeads(Bucket)
    FindingHashHeads(Bucket) = FindingCount + 1
    FindingHashBucketCounts(Bucket) += 1
    If FindingHashBucketCounts(Bucket) > _
       FindingHashMaximumBucketCount Then _
        FindingHashMaximumBucketCount = FindingHashBucketCounts(Bucket)

    FindingCount += 1
End Sub

Sub AddFinding(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByVal ColumnNumber As Integer, ByRef RuleId As String, _
    ByVal Severity As Integer, ByRef Category As String, _
    ByRef Message As String)

    If RuleIsEnabled(RuleId, Category) = 0 Then Exit Sub
    If FblintCaptureSourceRuleFinding(FilePath, LineNumber, ColumnNumber, _
       RuleId, Severity, Category, Message) <> 0 Then Exit Sub
    If FblintCaptureContextFinding(FilePath, LineNumber, ColumnNumber, _
       RuleId, Severity, Category, Message) <> 0 Then Exit Sub
    If FindingIsSuppressed(FilePath, LineNumber, RuleId) Then Exit Sub

    AppendFindingUnchecked FilePath, LineNumber, ColumnNumber, RuleId, _
        Severity, Category, Message
End Sub

Sub ReportUnusedSuppressions(ByRef FilePath As String)
    Dim As Integer I
    Dim As String RuleId
    Dim As String Category
    Dim As String Message

    If Options.ReportUnusedSuppressions = 0 OrElse _
       Options.HonorSuppressions = 0 Then
        Exit Sub
    End If

    RuleId = "FBL-DOC-SUP-004"
    Category = "doc-sup"

    If RuleIsEnabled(RuleId, Category) = 0 Then Exit Sub

    For I = 0 To LineSuppressionCount - 1
        Dim As Integer TokenPosition = 2, DelimiterPosition
        Do While TokenPosition <= Len(LineSuppressions(I).Rules)
            DelimiterPosition = InStr(TokenPosition, LineSuppressions(I).Rules, "|")
            If DelimiterPosition = 0 Then Exit Do
            Dim As String SelectorText = Mid(LineSuppressions(I).Rules, TokenPosition, DelimiterPosition - TokenPosition)
            Dim As Integer SelectorUsed
            If SelectorText = "ALL" Then
                SelectorUsed = LineSuppressions(I).Used
            Else
                SelectorUsed = (InStr(LineSuppressions(I).UsedRules, "|" + SelectorText + "|") > 0)
            End If
            Dim As Integer SelectorAuditable = -1
            If Options.Engine <> "all" Then
                ' Another product can consume an explicit selector or ALL.
                ' Only the combined command can audit those global effects;
                ' do not recommend removing a valid analyzer suppression.
                If SelectorText = "ALL" Then
                    SelectorAuditable = 0
                ElseIf RuleCatalogContains(SelectorText) <> 0 Then
                    SelectorAuditable = FblintEngineAllowsRule(SelectorText)
                End If
            End If
            If Len(SelectorText) > 0 AndAlso SelectorUsed = 0 AndAlso SelectorAuditable <> 0 Then
                Message = "Lint suppression selector '" + SelectorText + "' did not hide any enabled finding."
                AppendFindingUnchecked FilePath, _
                    LineSuppressions(I).DirectiveLineNumber, 1, RuleId, _
                    SEVERITY_WARNING, Category, Message
            End If
            TokenPosition = DelimiterPosition + 1
        Loop
    Next I
End Sub

Sub AddSourcePath(ByRef FilePath As String)
    Dim As String PathKey
    Dim As ULong HashValue
    Dim As Integer HashEntry, HashSlot
    If PathIsExcluded(FilePath) Then Exit Sub

    PathKey = ComparablePath(FilePath)
    ' Reduce each step so the polynomial also fits a 32-bit unsigned value.
    For ByteIndex As Integer = 1 To Len(PathKey)
        HashValue = ((HashValue * 131UL) + CULng(Asc(PathKey, ByteIndex))) Mod SOURCE_PATH_HASH_SIZE
    Next ByteIndex
    HashSlot = CInt(HashValue)
    HashEntry = SourcePathHashHeads(HashSlot)
    Do While HashEntry <> 0
        If SourcePathKeys(HashEntry - 1) = PathKey Then Exit Sub
        HashEntry = SourcePathHashNext(HashEntry - 1)
    Loop

    If SourcePathCount > UBound(SourcePaths) Then
        ReDim Preserve SourcePaths(0 To (UBound(SourcePaths) * 2) + 16) _
            As String
        ReDim Preserve SourcePathKeys(0 To UBound(SourcePaths)) As String
        ReDim Preserve SourcePathHashNext(0 To UBound(SourcePaths)) As Integer
    End If

    SourcePaths(SourcePathCount) = FilePath
    SourcePathKeys(SourcePathCount) = PathKey
    SourcePathHashNext(SourcePathCount) = SourcePathHashHeads(HashSlot)
    SourcePathHashHeads(HashSlot) = SourcePathCount + 1
    SourcePathCount += 1
End Sub

Function IsSupportedSource(ByRef FilePath As String) As Integer
    Select Case FileExtensionLower(FilePath)
        Case ".bas", ".bi"
            Return -1
    End Select

    Return 0
End Function

Function IsFreeBasicSource(ByRef FilePath As String) As Integer
    Select Case FileExtensionLower(FilePath)
        Case ".bas", ".bi"
            Return -1
    End Select

    Return 0
End Function

Function PathIsDirectory(ByRef PathIn As String) As Integer
    Dim As Integer Attributes = fbGetAttr(PathIn)

    If Attributes = -1 Then
        Return 0
    End If

    If (Attributes And fbDirectory) <> 0 Then
        Return -1
    End If

    Return 0
End Function

Function PathExists(ByRef PathIn As String) As Integer
    If fbGetAttr(PathIn) = -1 Then
        Return 0
    End If

    Return -1
End Function

Sub RecordAnalysisFailure(ByRef MessageText As String)
    If FblintCaptureSourceRuleFailure(MessageText) <> 0 Then Exit Sub
    OperationalErrorCount += 1
    Print "FB-LINTER ERROR " + MessageText
End Sub

Sub RecordInputOpenFailure(ByRef FilePath As String)
    Print "fb-linter: could not read source file: "; FilePath
    OperationalErrorCount += 1
End Sub

Sub CollectPath(ByRef PathIn As String)
    Dim As String EntryName
    Dim As String FullPath
    Dim As Integer Attributes
    ReDim As String Entries(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim As Integer EntryAttrs(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As Integer EntryCount = 0

    If PathIsExcluded(PathIn) Then Exit Sub

    If PathIsDirectory(PathIn) = 0 Then
        If IsSupportedSource(PathIn) Then
            AddSourcePath PathIn
        End If

        Exit Sub
    End If

    /'
        FreeBASIC's named attribute masks can miss Windows files whose only
        visible attribute is "normal".  The linter must discover every source
        file, so directory scans use the all-attributes mask.
    '/
    EntryName = Dir(JoinPath(PathIn, "*"), LINTER_DIR_ALL_ATTRIBUTES, _
        @Attributes)

    Do While Len(EntryName) <> 0
        If (EntryName <> ".") And (EntryName <> "..") Then
            If EntryCount > UBound(Entries) Then
                ReDim Preserve Entries(0 To (UBound(Entries) * 2) + 16)
                ReDim Preserve EntryAttrs(0 To UBound(Entries))
            End If
            Entries(EntryCount) = EntryName
            EntryAttrs(EntryCount) = Attributes
            EntryCount += 1
        End If

        EntryName = Dir(@Attributes)
    Loop

    For I As Integer = 0 To EntryCount - 1
        FullPath = JoinPath(PathIn, Entries(I))
        If PathIsExcluded(FullPath) Then Continue For

        If (EntryAttrs(I) And fbDirectory) <> 0 Then
            CollectPath FullPath
        ElseIf IsSupportedSource(FullPath) Then
            AddSourcePath FullPath
        End If
    Next I
End Sub

Function fbGetAttr(ByRef PathIn As String) As Integer
    Dim As Integer Attributes
    Dim As String PhysicalPath

    PhysicalPath = SourceReadPath(PathIn)

    If Len(Dir(PhysicalPath, LINTER_DIR_ALL_ATTRIBUTES, @Attributes)) = 0 Then
        Return -1
    End If
    Return Attributes
End Function

Sub CollectArgumentPath(ByRef PathIn As String)
    If PathExists(PathIn) = 0 Then
        Print "fb-linter: path not found: "; PathIn
        End 2
    End If

    If PathIsDirectory(PathIn) = 0 And IsSupportedSource(PathIn) = 0 Then
        Print "fb-linter: unsupported source file: "; PathIn
        End 2
    End If

    CollectPath PathIn
End Sub

' -------------------------------------------------------------------------
' Rule helpers
' -------------------------------------------------------------------------

Function HeaderSeverity() As Integer
    If Options.StrictHeaders <> 0 Then
        Return FBLINT_SEVERITY_ERROR
    End If

    Return SEVERITY_WARNING
End Function

Function TabSeverity() As Integer
    If Options.StrictTabs <> 0 Then
        Return FBLINT_SEVERITY_ERROR
    End If

    Return SEVERITY_WARNING
End Function

Function HeaderTemplateChecksEnabled() As Integer
    If Options.StrictHeaders <> 0 Then
        Return -1
    End If

    Return 0
End Function

Function HeaderLooksUseful(ByRef UpperHeader As String, ByRef FileName As String) As Integer
    Dim As String BaseName
    Dim As Integer DotPos

    BaseName = FileName
    DotPos = InStr(BaseName, ".")

    If DotPos <> 0 Then
        BaseName = Left(BaseName, DotPos - 1)
    End If

    /'
        Default header policy

        External FreeBASIC projects often use short descriptive banner
        comments rather than our local "Project/File/Purpose" template.
        Those comments are still useful engineering documentation, so the
        normal profile accepts them and leaves the exact house template to
        --strict-headers.
    '/
    If Len(Trim(UpperHeader)) < MIN_USEFUL_HEADER_TEXT_LEN Then
        Return 0
    End If

    If InStr(UpperHeader, FileName) <> 0 Then
        Return -1
    End If

    If Len(BaseName) >= 4 And InStr(UpperHeader, BaseName) <> 0 Then
        Return -1
    End If

    If InStr(UpperHeader, "MODULE") <> 0 Then Return -1
    If InStr(UpperHeader, "COMPILER") <> 0 Then Return -1
    If InStr(UpperHeader, "PARSER") <> 0 Then Return -1
    If InStr(UpperHeader, "FRONT-END") <> 0 Then Return -1
    If InStr(UpperHeader, "BACK-END") <> 0 Then Return -1
    If InStr(UpperHeader, "HELPER") <> 0 Then Return -1
    If InStr(UpperHeader, "SUPPORT") <> 0 Then Return -1
    If InStr(UpperHeader, "RUNTIME") <> 0 Then Return -1
    If InStr(UpperHeader, "LEXER") <> 0 Then Return -1

    If Len(Trim(UpperHeader)) >= MAX_HEADER_SUMMARY_LEN Then
        Return -1
    End If

    Return 0
End Function

Function HeaderHasUsefulCommentNearTop(ByRef HeaderText As String, _
    ByRef FileName As String) As Integer

    Dim As String Remaining
    Dim As String LineText
    Dim As String Trimmed
    Dim As String TrimmedUpper
    Dim As String CommentText
    Dim As Integer LineNumber
    Dim As Integer BreakPos

    /'
        Some real FreeBASIC sources must start with a preprocessor guard before
        they can explain the file.  The default profile should accept that
        shape when a useful comment follows immediately afterwards.

        Strict header mode still requires the local house template at the top
        of the file.  This helper is only used by the default compatibility
        profile so external projects are not punished for a different, but
        still readable, opening convention.
    '/
    Remaining = HeaderText
    CommentText = ""
    LineNumber = 0

    Do While Len(Remaining) <> 0 And LineNumber < MAX_DOC_EXAMPLE_SCAN_LINES
        BreakPos = InStr(Remaining, Chr(10))

        If BreakPos = 0 Then
            LineText = Remaining
            Remaining = ""
        Else
            LineText = Left(Remaining, BreakPos - 1)
            Remaining = Mid(Remaining, BreakPos + 1)
        End If

        LineNumber += 1
        Trimmed = Trim(LineText)
        TrimmedUpper = UCase(Trimmed)

        If Len(Trimmed) = 0 Then
            Continue Do
        End If

        If StartsWithText(TrimmedUpper, "#IF") OrElse _
           StartsWithText(TrimmedUpper, "#ELSE") OrElse _
           StartsWithText(TrimmedUpper, "#ENDIF") OrElse _
           StartsWithText(TrimmedUpper, "#DEFINE") OrElse _
           StartsWithText(TrimmedUpper, "#UNDEF") OrElse _
           StartsWithText(TrimmedUpper, "#INCLUDE ONCE") Then
            Continue Do
        End If

        If StartsWithText(Trimmed, "'") OrElse _
           StartsWithText(Trimmed, "/'") Then
            ' Header comments are limited by MAX_HEADER_SCAN_LINES. FB-LINTER: DISABLE-NEXT-LINE FBL503
            CommentText += " " + Trimmed

            If HeaderLooksUseful(UCase(CommentText), FileName) <> 0 Then
                Return -1
            End If

            Continue Do
        End If

        Exit Do
    Loop

    Return 0
End Function

Function RoutineStartName(ByRef CodeUpper As String) As String
    Dim As String Work
    Dim As Integer NameStart
    Dim As Integer NameEnd

    Work = CodeUpper

    Do
        If StartsWithText(Work, "PRIVATE ") Then
            Work = Trim(Mid(Work, 9))
        ElseIf StartsWithText(Work, "PUBLIC ") Then
            Work = Trim(Mid(Work, 8))
        ElseIf StartsWithText(Work, "STATIC ") Then
            Work = Trim(Mid(Work, 8))
        ElseIf StartsWithText(Work, "CONST ") Then
            Work = Trim(Mid(Work, 7))
        ElseIf StartsWithText(Work, "VIRTUAL ") Then
            Work = Trim(Mid(Work, 9))
        ElseIf StartsWithText(Work, "ABSTRACT ") Then
            Work = Trim(Mid(Work, 10))
        Else
            Exit Do
        End If
    Loop

    If StartsWithText(Work, "FUNCTION ") Then
        NameStart = Len("FUNCTION ") + 1
    ElseIf StartsWithText(Work, "SUB ") Then
        NameStart = Len("SUB ") + 1
    ElseIf StartsWithText(Work, "PROPERTY ") Then
        NameStart = Len("PROPERTY ") + 1
    ElseIf StartsWithText(Work, "CONSTRUCTOR ") Then
        NameStart = Len("CONSTRUCTOR ") + 1
    ElseIf StartsWithText(Work, "DESTRUCTOR ") Then
        NameStart = Len("DESTRUCTOR ") + 1
    ElseIf StartsWithText(Work, "OPERATOR ") Then
        NameStart = Len("OPERATOR ") + 1
    Else
        Return ""
    End If

    NameEnd = InStr(NameStart, Work, "(")
    If NameEnd = 0 Then NameEnd = InStr(NameStart, Work, " ")
    If NameEnd = 0 Then NameEnd = Len(Work) + 1

    Return Trim(Mid(Work, NameStart, NameEnd - NameStart))
End Function

Function IsRoutineEnd(ByRef CodeUpper As String) As Integer
    If StartsWithText(CodeUpper, "END FUNCTION") Then Return -1
    If StartsWithText(CodeUpper, "END SUB") Then Return -1
    If StartsWithText(CodeUpper, "END PROPERTY") Then Return -1
    If StartsWithText(CodeUpper, "END CONSTRUCTOR") Then Return -1
    If StartsWithText(CodeUpper, "END DESTRUCTOR") Then Return -1
    If StartsWithText(CodeUpper, "END OPERATOR") Then Return -1

    Return 0
End Function

Function RoutineLineHasEnd(ByRef CodeUpper As String) As Integer
    If InStr(CodeUpper, ": END FUNCTION") <> 0 Then Return -1
    If InStr(CodeUpper, ":END FUNCTION") <> 0 Then Return -1
    If InStr(CodeUpper, ": END SUB") <> 0 Then Return -1
    If InStr(CodeUpper, ":END SUB") <> 0 Then Return -1
    If InStr(CodeUpper, ": END PROPERTY") <> 0 Then Return -1
    If InStr(CodeUpper, ":END PROPERTY") <> 0 Then Return -1
    If InStr(CodeUpper, ": END CONSTRUCTOR") <> 0 Then Return -1
    If InStr(CodeUpper, ":END CONSTRUCTOR") <> 0 Then Return -1
    If InStr(CodeUpper, ": END DESTRUCTOR") <> 0 Then Return -1
    If InStr(CodeUpper, ":END DESTRUCTOR") <> 0 Then Return -1
    If InStr(CodeUpper, ": END OPERATOR") <> 0 Then Return -1
    If InStr(CodeUpper, ":END OPERATOR") <> 0 Then Return -1

    Return 0
End Function


Sub CheckHeader(ByRef FilePath As String, ByRef HeaderText As String, _
    ByVal FirstLineIsBlockHeader As Integer)

    Dim As String UpperHeader
    Dim As String FileName
    Dim As Integer Severity

    UpperHeader = UCase(HeaderText)
    FileName = UCase(FileNameOnly(FilePath))
    Severity = HeaderSeverity()

    If HeaderTemplateChecksEnabled() = 0 And _
        HeaderLooksUseful(UpperHeader, FileName) <> 0 Then

        Exit Sub
    End If

    If InStr(UpperHeader, "PROJECT:") = 0 Then
        AddFinding FilePath, 1, 1, "FBL020", Severity, "documentation", _
            "File header must contain 'Project:' followed by the project or subsystem name."
    End If

    If InStr(UpperHeader, "FILE:") = 0 Then
        AddFinding FilePath, 1, 1, "FBL021", Severity, "documentation", _
            "File header must contain 'File:' followed by the file name."
    End If

    If InStr(UpperHeader, FileName) = 0 Then
        AddFinding FilePath, 1, 1, "FBL022", Severity, "documentation", _
            "File header should contain the current file name."
    End If

    If InStr(UpperHeader, "PURPOSE:") = 0 Then
        AddFinding FilePath, 1, 1, "FBL023", Severity, "documentation", _
            "File header must contain 'Purpose:' followed by an explanation of why the file exists."
    End If

    If InStr(UpperHeader, "RESPONSIBILITIES:") = 0 Then
        AddFinding FilePath, 1, 1, "FBL024", Severity, "documentation", _
            "File header must contain 'Responsibilities:' followed by the jobs the file owns."
    End If

    If InStr(UpperHeader, "THIS FILE INTENTIONALLY DOES NOT CONTAIN:") = 0 Then
        AddFinding FilePath, 1, 1, "FBL025", Severity, "documentation", _
            "File header must contain 'This file intentionally does NOT contain:' followed by excluded responsibilities."
    End If

    If FirstLineIsBlockHeader = 0 Then
        AddFinding FilePath, 1, 1, "FBL026", Severity, "documentation", _
            "Source should start with a file header comment."
    End If
End Sub



Sub CheckFooter(ByRef FilePath As String, ByRef LastNonBlank As String, _
    ByVal LastLineNumber As Integer)

    Dim As String BaseName
    Dim As String FooterText
    Dim As String FooterIdentity
    Dim As String FileSuffix
    Dim As Integer FooterMarker
    Dim As Integer FooterValid
    Dim As Integer Severity

    Severity = HeaderSeverity()
    If HeaderTemplateChecksEnabled() = 0 Then
        Exit Sub
    End If

    BaseName = UCase(FileNameOnly(FilePath))
    FooterText = UCase(Trim(LastNonBlank))

    ' Ignore the closing delimiter before checking the identifying suffix.
    If Right(FooterText, 2) = "'/" OrElse Right(FooterText, 2) = "*/" Then
        FooterText = Trim(Left(FooterText, Len(FooterText) - 2))
    End If

    ' A source-tree footer may use either the basename or its relative/absolute
    ' path. In both cases the basename must be the final identifying component.
    FooterMarker = InStr(FooterText, "END OF ")
    If FooterMarker > 0 Then
        FooterIdentity = Trim(Mid(FooterText, FooterMarker + Len("END OF ")))
        If FooterIdentity = BaseName Then
            FooterValid = -1
        Else
            FileSuffix = "/" + BaseName
            If Right(FooterIdentity, Len(FileSuffix)) = FileSuffix Then
                FooterValid = -1
            Else
                FileSuffix = "\" + BaseName
                If Right(FooterIdentity, Len(FileSuffix)) = FileSuffix Then _
                    FooterValid = -1
            End If
        End If
    End If

    ' Support both C-style /* */ and Basic-style ' comments for the footer identifying the file
    If FooterValid = 0 Then
        AddFinding FilePath, LastLineNumber, 1, "FBL030", Severity, _
            "documentation", "File must end with a footer identifying the file, e.g. /* end of " + FileNameOnly(FilePath) + " */"
    End If
End Sub

Function PathLooksTranslatedWindowsBinding(ByRef FilePath As String) As Integer
    Dim As String PathUpper

    /'
        The FreeBASIC inc/win tree is a translation of external Windows SDK
        and MinGW declarations.  Its UDTs describe native ABI structures, not
        application-owned disk or network records, and pointer arithmetic in
        those declarations mirrors the source API rather than project logic.
    '/
    PathUpper = ReplaceAll(UCase(FilePath), "\", "/")

    If StartsWithText(PathUpper, "INC/WIN/") Then Return -1
    If InStr(PathUpper, "/INC/WIN/") <> 0 Then Return -1

    Return 0
End Function

Function PathLooksExternalIncludeBinding(ByRef FilePath As String) As Integer
    Dim As String PathUpper

    /'
        Public include trees describe declarations supplied to a program. A
        type name such as PROTOCOL or HEADER in that context identifies an
        external ABI, but does not establish that the FreeBASIC program writes
        the UDT as a raw disk or network record. Apply raw-record and layout
        documentation guidance to application-owned records instead.
    '/
    PathUpper = ReplaceAll(UCase(FilePath), "\", "/")

    If StartsWithText(PathUpper, "INC/") Then Return -1
    If InStr(PathUpper, "/INC/") <> 0 Then Return -1

    Return 0
End Function

#Include Once "fb_linter_project_index.bi"
#Define FBLINT_SCHEMA27_TRACE
#Include Once "fb_linter_semantic.bi"
#Include Once "fb_linter_parser_rules.bi"
#Include Once "fb_linter_string_literal_rules.bi"
#Include Once "fb_linter_local_flow.bi"
#Include Once "fb_linter_proposed_rules.bi"
#Include Once "fb_linter_source_unicode.bi"
#Include Once "fb_linter_construct_metrics.bi"
#Include Once "fb_linter_comprehensive_rules.bi"
#Include Once "fb_linter_contract_rules.bi"
#Include Once "fb_linter_include_rules.bi"
#Include Once "fb_linter_let_rules.bi"
#Include Once "fb_linter_enum_rules.bi"
#Include Once "fb_linter_constant_rules.bi"
#Include Once "fb_linter_contract_paths.bi"
#Include Once "fb_linter_copy_rules.bi"
#Include Once "fb_linter_dispatch_rules.bi"
#Include Once "fb_linter_override_rules.bi"
#Include Once "fb_linter_lifecycle_rules.bi"
#Include Once "fb_linter_predefined_names.bi"
#Include Once "fb_linter_symbol_policy.bi"
#Include Once "fb_linter_declaration_budgets.bi"
#Include Once "fb_linter_unused_arguments.bi"
#Include Once "fb_linter_statement_metrics.bi"
#Include Once "fb_linter_branch_rules.bi"
#Include Once "fb_linter_empty_body_rules.bi"
#Include Once "fb_linter_control_rules.bi"
#Include Once "fb_linter_reachability_rules.bi"
#Include Once "fb_linter_boolean_rules.bi"
#Include Once "fb_linter_expression_provenance.bi"
#Include Once "fb_linter_numeric_semantics.bi"
#Include Once "fb_linter_numeric_policy_rules.bi"
#Include Once "fb_linter_unsigned_abs_rules.bi"
#Include Once "fb_linter_numeric_comparison_rules.bi"
#Include Once "fb_linter_numeric_literal_rules.bi"
#Include Once "fb_linter_float_literal_rules.bi"
#Include Once "fb_linter_boolean_predicate_rules.bi"
#Include Once "fb_linter_boolean_range_sets.bi"
#Include Once "fb_linter_memory_semantics.bi"
#Include Once "fb_linter_memory_size_rules.bi"
#Include Once "fb_linter_size_query_rules.bi"
#Include Once "fb_linter_boolean_assignment_rules.bi"
#Include Once "fb_linter_memory_raw_rules.bi"
#Include Once "fb_linter_binary_length_rules.bi"
#Include Once "fb_linter_string_storage.bi"
#Include Once "fb_linter_pointer_lifetime_rules.bi"
#Include Once "fb_linter_dangling_handle_rules.bi"
#Include Once "fb_linter_pointer_flow_rules.bi"
#Include Once "fb_linter_null_storage_flow_rules.bi"
#Include Once "fb_linter_string_borrow_rules.bi"
#Include Once "fb_linter_putenv_stack_rules.bi"
#Include Once "fb_linter_shift_count_rules.bi"
#Include Once "fb_linter_divide_zero_rules.bi"
#Include Once "fb_linter_definite_initialization_rules.bi"
#Include Once "fb_linter_uninitialized_storage_rules.bi"
#Include Once "fb_linter_numeric_loop_rules.bi"
#Include Once "fb_linter_for_semantic_rules.bi"
#Include Once "fb_linter_loop_condition_rules.bi"
#Include Once "fb_linter_for_bound_rules.bi"
#Include Once "fb_linter_for_ownership_rules.bi"
#Include Once "fb_linter_string_conversion_rules.bi"
#Include Once "fb_linter_string_intrinsic_rules.bi"
#Include Once "fb_linter_string_length_rules.bi"
#Include Once "fb_linter_string_allocation_rules.bi"
#Include Once "fb_linter_fixed_string_capacity_rules.bi"
#Include Once "fb_linter_character_pointer_rules.bi"
#Include Once "fb_linter_literal_buffer_write_rules.bi"
#Include Once "fb_linter_string_append_rules.bi"
#Include Once "fb_linter_array_resize_rules.bi"
#Include Once "fb_linter_array_range_rules.bi"
#Include Once "fb_linter_stack_storage_rules.bi"
#Include Once "fb_linter_array_storage_rules.bi"
#Include Once "fb_linter_array_base_rules.bi"
#Include Once "fb_linter_array_contract_rules.bi"
#Include Once "fb_linter_string_length_allocation_rules.bi"
#Include Once "fb_linter_compiler_diagnostic_rules.bi"
#Include Once "fb_linter_link_rules.bi"
#Include Once "fb_linter_binary_layout_rules.bi"
#Include Once "fb_linter_binary_io_rules.bi"
#Include Once "fb_linter_file_call_rules.bi"
#Include Once "fb_linter_file_session_rules.bi"
#Include Once "fb_linter_file_path_rules.bi"
#Include Once "fb_linter_file_status_rules.bi"
#Include Once "fb_linter_file_buffer_rules.bi"
#Include Once "fb_linter_file_mode_rules.bi"
#Include Once "fb_linter_file_eof_rules.bi"
#Include Once "fb_linter_file_user_path_rules.bi"
#Include Once "fb_linter_file_ownership_rules.bi"
#Include Once "fb_linter_binary_documentation_rules.bi"
#Include Once "fb_linter_file_policy_rules.bi"
#Include Once "fb_linter_string_policy_rules.bi"
#Include Once "fb_linter_pointer_expression_rules.bi"
#Include Once "fb_linter_pointer_identity_rules.bi"
#Include Once "fb_linter_memory_family_rules.bi"
#Include Once "fb_linter_heap_lifetime_rules.bi"
#Include Once "fb_linter_boxed_local.bi"
#Include Once "fb_linter_memory_operator_rules.bi"
#Include Once "fb_linter_pointer_array_rules.bi"
#Include Once "fb_linter_pointer_array_initialization.bi"
#Include Once "fb_linter_numeric_random_rules.bi"
#Include Once "fb_linter_formal_spans.bi"
#Include Once "fb_linter_parameter_names.bi"
#Include Once "fb_linter_namespace_rules.bi"
#Include Once "fb_linter_denied_names.bi"
#Include Once "fb_linter_hardcoded_credentials.bi"
#Include Once "fb_linter_denied_api.bi"
#Include Once "fb_linter_denied_types.bi"
#Include Once "fb_linter_denied_macros.bi"
#Include Once "fb_linter_variadic_policy.bi"
#Include Once "fb_linter_name_repetitions.bi"
#Include Once "fb_linter_enum_names.bi"
#Include Once "fb_linter_acronym_names.bi"
#Include Once "fb_linter_enum_declaration_rules.bi"
#Include Once "fb_linter_enum_cast_rules.bi"
#Include Once "fb_linter_enum_default_rules.bi"
#Include Once "fb_linter_enum_truth_rules.bi"
#Include Once "fb_linter_post_test_loop_rules.bi"
#Include Once "fb_linter_manual_loop_policy.bi"
#Include Once "fb_linter_header_extensions.bi"
#Include Once "fb_linter_header_definitions.bi"
#Include Once "fb_linter_anonymous_header_rules.bi"
#Include Once "fb_linter_field_names.bi"
#Include Once "fb_linter_stop_rules.bi"
#Include Once "fb_linter_control_symbol_rules.bi"
#Include Once "fb_linter_handler_fallthrough_rules.bi"
#Include Once "fb_linter_resource_jump_rules.bi"
#Include Once "fb_linter_legacy_keywords.bi"
#Include Once "fb_linter_option_base.bi"
#Include Once "fb_linter_parameter_modes.bi"
#Include Once "fb_linter_parameter_writes.bi"
#Include Once "fb_linter_parameter_loops.bi"
#Include Once "fb_linter_parameter_api_rules.bi"
#Include Once "fb_linter_parameter_byval_rules.bi"
#Include Once "fb_linter_call_argument_rules.bi"
#Include Once "fb_linter_option_explicit.bi"
#Include Once "fb_linter_conversion_rules.bi"
#Include Once "fb_linter_logic_rules.bi"
#Include Once "fb_linter_case_rules.bi"
#Include Once "fb_linter_declaration_type_rules.bi"
#Include Once "fb_linter_option_policy_rules.bi"
#Include Once "fb_linter_option_literal_rules.bi"
#Include Once "fb_linter_array_module_rules.bi"
#Include Once "fb_linter_empty_routine_rules.bi"
#Include Once "fb_linter_declaration_policy.bi"
#Include Once "fb_linter_callback_rules.bi"
#Include Once "fb_linter_aggregate_access_rules.bi"
#Include Once "fb_linter_string_declaration_rules.bi"
#Include Once "fb_linter_field_initialization_rules.bi"
#Include Once "fb_linter_binding_scope_rules.bi"
#Include Once "fb_linter_bidi_context.bi"
#Include Once "fb_linter_bidi_rules.bi"
#Include Once "fb_linter_todo_comments.bi"
#Include Once "fb_linter_source_endings.bi"
#Include Once "fb_linter_source_whitespace.bi"
#Include Once "fb_linter_source_budgets.bi"
#Include Once "fb_linter_source_indentation.bi"
#Include Once "fb_linter_source_line_length.bi"
#Include Once "fb_linter_copyright_policy.bi"
#Include Once "fb_linter_source_worker.bi"
#Include Once "fb_linter_option_unicode.bi"
#Include Once "fb_linter_recurring_rules.bi"
#Include Once "fb_linter_logical_rules.bi"
#Include Once "fb_linter_pointer_guard_rules.bi"
#Include Once "fb_linter_array_guard_rules.bi"
#Include Once "fb_linter_if_chain_rules.bi"
#Include Once "fb_linter_nested_boolean_rules.bi"
#Include Once "fb_linter_equivalent_branch_rules.bi"
#Include Once "fb_linter_self_assignment_rules.bi"
#Include Once "fb_linter_global_state_rules.bi"
#Include Once "fb_linter_comparison_pair_rules.bi"
#Include Once "fb_linter_boolean_range_rules.bi"
#Include Once "fb_linter_self_comparison_rules.bi"
#Include Once "fb_linter_repeated_value_keys.bi"
#Include Once "fb_linter_repeated_operation_rules.bi"
#Include Once "fb_linter_numeric_assignment_rules.bi"
#Include Once "fb_linter_assignment_sequence.bi"
#Include Once "fb_linter_manual_swap_rules.bi"
#Include Once "fb_linter_let_destination_rules.bi"
#Include Once "fb_linter_let_unused_rules.bi"
#Include Once "fb_linter_abi_policy_rules.bi"
#Include Once "fb_linter_private_use_rules.bi"
#Include Once "fb_linter_internal_linkage.bi"
#Include Once "fb_linter_unused_local_rules.bi"
#Include Once "fb_linter_overwritten_value_rules.bi"
#Include Once "fb_linter_style_rules.bi"
#Include Once "fb_linter_fix_rules.bi"
#Include Once "fb_linter_procedure_documentation.bi"
#Include Once "fb_linter_check_profile.bi"
#Include Once "fb_linter_context_rule_cache.bi"
#Include Once "fb_linter_semantic_expression_receipts.bi"
#Include Once "fb_linter_semantic_expression_facts.bi"
#Include Once "fb_linter_typed_pointer_policies.bi"
#Include Once "fb_linter_c_format_rules.bi"
#Include Once "fb_linter_semantic_expression_contexts.bi"
#Include Once "fb_linter_semantic_value_context.bi"
#Include Once "fb_linter_semantic_procedure_typing.bi"
#Include Once "fb_linter_semantic_flow_facts.bi"
#Include Once "fb_linter_semantic_native_actions.bi"
#Include Once "fb_linter_semantic_native_access.bi"
#Include Once "fb_linter_numeric_suffix.bi"
#Include Once "fb_linter_unary_signs.bi"
#Include Once "fb_linter_operator_policy.bi"
#Include Once "fb_linter_address_operator_rules.bi"
#Include Once "fb_linter_default_declarations.bi"
#Include Once "fb_linter_console_output.bi"
#Include Once "fb_linter_empty_output.bi"
#Include Once "fb_linter_source_comments.bi"
#Include Once "fb_linter_note_markers.bi"
#Include Once "fb_linter_suppression_checks.bi"
#Include Once "fb_linter_delimiter_spacing.bi"
#Include Once "fb_linter_blank_lines.bi"
#Include Once "fb_linter_statement_layout.bi"
#Include Once "fb_linter_keyword_continuations.bi"
#Include Once "fb_linter_non_ascii_literals.bi"
#Include Once "fb_linter_quote_escape_rules.bi"
#Include Once "fb_linter_escape_spelling_rules.bi"
#Include Once "fb_linter_numeric_spelling.bi"
#Include Once "fb_linter_assembler_policy.bi"
#Include Once "fb_linter_unconditional_pp.bi"
#Include Once "fb_linter_redundant_pp.bi"
#Include Once "fb_linter_concise_pp.bi"
#Include Once "fb_linter_unused_rounding.bi"
#Include Once "fb_linter_redundant_grouping.bi"
#Include Once "fb_linter_permission_modes.bi"
#Include Once "fb_linter_explicit_cast_rules.bi"
#Include Once "fb_linter_precedence_rules.bi"
#Include Once "fb_linter_boolean_grouping.bi"
#Include Once "fb_linter_math_grouping_rules.bi"
#Include Once "fb_linter_suspicious_grouping_rules.bi"
#Include Once "fb_linter_operator_spacing_rules.bi"
#Include Once "fb_linter_binary_spacing.bi"
#Include Once "fb_linter_empty_comment_rules.bi"
#Include Once "fb_linter_global_name_policy.bi"
#Include Once "fb_linter_local_name_inputs.bi"
#Include Once "fb_linter_local_name_policy.bi"
#Include Once "fb_linter_source_file_name_policy.bi"
#Include Once "fb_linter_macro_boundary_rules.bi"
#Include Once "fb_linter_macro_parentheses.bi"
#Include Once "fb_linter_public_boundary_test_rules.bi"
#Include Once "fb_linter_terminating_continue_rules.bi"
#Include Once "fb_linter_namespace_comment_rules.bi"
#Include Once "fb_linter_namespace_import_rules.bi"
#Include Once "fb_linter_unused_namespace_rules.bi"
#Include Once "fb_linter_allowed_namespaces.bi"
#Include Once "fb_linter_qualified_paths.bi"
#Include Once "fb_linter_static_construction_rules.bi"
#Include Once "fb_linter_recursion_memory_calls.bi"
#Include Once "fb_linter_temporary_construction_rules.bi"
#Include Once "fb_linter_explicit_constructor_rules.bi"
#Include Once "fb_linter_integer_rounding.bi"
#Include Once "fb_linter_integer_operations.bi"
#Include Once "fb_linter_unnecessary_casts.bi"
#Include Once "fb_linter_function_pointer_casts.bi"
#Include Once "fb_linter_pointer_cast_policies.bi"
#Include Once "fb_linter_integral_comparisons.bi"
#Include Once "fb_linter_string_emptiness.bi"
#Include Once "fb_linter_trim_patterns.bi"
#Include Once "fb_linter_close_on_exec.bi"
#Include Once "fb_linter_cf_retain.bi"
#Include Once "fb_linter_cfnumber.bi"
#Include Once "fb_linter_chroot.bi"
#Include Once "fb_linter_fixed_address.bi"
#Include Once "fb_linter_malloc_sizeof.bi"
#Include Once "fb_linter_member_initialization_rules.bi"
#Include Once "fb_linter_default_member_initialization.bi"
#Include Once "fb_linter_slicing_rules.bi"
#Include Once "fb_linter_unconditional_recursion.bi"
#Include Once "fb_linter_mpi_request.bi"
#Include Once "fb_linter_suspicious_memcmp.bi"
#Include Once "fb_linter_declaration_spacing.bi"
#Include Once "fb_linter_debugger_policy.bi"
#Include Once "fb_linter_crt_open_mode_rules.bi"
#Include Once "fb_linter_native_security_calls.bi"
#Include Once "fb_linter_taint_rules.bi"
#Include Once "fb_linter_taint_storage_rules.bi"
#Include Once "fb_linter_object_initialization_rules.bi"
#Include Once "fb_linter_default_call_rules.bi"
#Include Once "fb_linter_single_use.bi"
#Include Once "fb_linter_unit_comparisons.bi"
#Include Once "fb_linter_union_policy.bi"
#Include Once "fb_linter_single_loop.bi"
#Include Once "fb_linter_length_api.bi"
#Include Once "fb_linter_struct_pack_rules.bi"
#Include Once "fb_linter_padding_performance.bi"
#Include Once "fb_linter_empty_if.bi"
#Include Once "fb_linter_manual_memory_policy.bi"
#Include Once "fb_linter_call_spacing.bi"
#Include Once "fb_linter_operator_gaps.bi"
#Include Once "fb_linter_required_operators.bi"
#Include Once "fb_linter_no_effect_replace.bi"
#Include Once "fb_linter_enum_portability.bi"
#Include Once "fb_linter_environment_casing.bi"
#Include Once "fb_linter_ascii_comparison.bi"
#Include Once "fb_linter_case_fold_select.bi"
#Include Once "fb_linter_unsafe_permissions.bi"
#Include Once "fb_linter_floating_comparisons.bi"
#Include Once "fb_linter_floating_arithmetic.bi"
#Include Once "fb_linter_floating_loop_counters.bi"
#Include Once "fb_linter_assertions.bi"
#Include Once "fb_linter_late_initialization.bi"
#Include Once "fb_linter_conditional_readability.bi"
#Include Once "fb_linter_conditional_iif_readability.bi"
#Include Once "fb_linter_conditional_assignment.bi"
#Include Once "fb_linter_host_endian.bi"
#Include Once "fb_linter_type_complexity.bi"
#Include Once "fb_linter_hierarchy_downcast.bi"
#Include Once "fb_linter_temporary_assignment.bi"
#Include Once "fb_linter_constructor_field_order.bi"
#Include Once "fb_linter_suspicious_enum.bi"
#Include Once "fb_linter_tagged_union_member_count.bi"
#Include Once "fb_linter_procedure_function.bi"
#Include Once "fb_linter_parent_delegation.bi"
#Include Once "fb_linter_redundant_member_initialization.bi"
#Include Once "fb_linter_const_pointee.bi"
#Include Once "fb_linter_global_scope.bi"
#Include Once "fb_linter_binding_casts.bi"
#Include Once "fb_linter_special_members.bi"
#Include Once "fb_linter_manual_midpoint.bi"
#Include Once "fb_linter_pointer_alignment.bi"
#Include Once "fb_linter_element_count.bi"
#Include Once "fb_linter_sizeof_container.bi"
#Include Once "fb_linter_small_byref.bi"
#Include Once "fb_linter_large_byval.bi"
#Include Once "fb_linter_collection_reads.bi"
#Include Once "fb_linter_unused_io_amount.bi"
#Include Once "fb_linter_recursive_value_flow.bi"
#Include Once "fb_linter_math_promotion.bi"
#Include Once "fb_linter_unnecessary_minmax.bi"
#Include Once "fb_linter_floating_accuracy.bi"
#Include Once "fb_linter_simplify_array_subscript.bi"
#Include Once "fb_linter_simplify_container_subscript.bi"
#Include Once "fb_linter_container_data_pointer.bi"
#Include Once "fb_linter_simplify_string_subscript.bi"
#Include Once "fb_linter_bulk_copy.bi"
#Include Once "fb_linter_batched_file_write.bi"
#Include Once "fb_linter_late_items.bi"
#Include Once "fb_linter_unused_nontrivial.bi"
#Include Once "fb_linter_const_return.bi"
#Include Once "fb_linter_boolean_api.bi"
#Include Once "fb_linter_procedure_typing.bi"
#Include Once "fb_linter_original_names.bi"
#Include Once "fb_linter_declaration_name_inputs.bi"
#Include Once "fb_linter_declaration_name_policy.bi"
#Include Once "fb_linter_member_name_policy.bi"
#Include Once "fb_linter_formal_name_contracts.bi"
#Include Once "fb_linter_identifier_style.bi"
#Include Once "fb_linter_parameter_types.bi"
#Include Once "fb_linter_variable_declaration_rules.bi"
#Include Once "fb_linter_extension_case.bi"
#Include Once "fb_linter_unicode_nfc_rules.bi"
#Include Once "fb_linter_similar_names.bi"
#Include Once "fb_linter_type_hint_rules.bi"
#Include Once "fb_linter_dummy_use.bi"
#Include Once "fb_linter_procedure_type_rules.bi"
#Include Once "fb_linter_native_include_rules.bi"
#Include Once "fb_linter_required_headers.bi"
#Include Once "fb_linter_facade_headers.bi"
#Include Once "fb_linter_public_include_rules.bi"
#Include Once "fb_linter_discarded_status_rules.bi"
#Include Once "fb_linter_runtime_platform_rules.bi"
#Include Once "fb_linter_security_boundary_rules.bi"
#Include Once "fb_linter_process_path_rules.bi"
#Include Once "fb_linter_process_result.bi"
#Include Once "fb_linter_process_termination.bi"
#Include Once "fb_linter_declaration_nesting.bi"
#Include Once "fb_linter_identifier_hint_inputs.bi"
#Include Once "fb_linter_parameter_docs.bi"
#Include Once "fb_linter_private_docs.bi"
#Include Once "fb_linter_translation_rules.bi"
#Include Once "fb_linter_return_docs.bi"
#Include Once "fb_linter_constructor_docs.bi"
#Include Once "fb_linter_ignored_parameter_docs.bi"
#Include Once "fb_linter_method_signature_shadow.bi"
#Include Once "fb_linter_deprecated_arguments.bi"
#Include Once "fb_linter_deprecated_types.bi"
#Include Once "fb_linter_target_path_rules.bi"
#Include Once "fb_linter_sleep_policy_rules.bi"
#Include Once "fb_linter_error_flow_rules.bi"
#Include Once "fb_linter_file_documentation_rules.bi"
#Include Once "fb_linter_shared_state_rules.bi"
#Include Once "fb_linter_lock_balance_rules.bi"
#Include Once "fb_linter_thread_access_rules.bi"
#Include Once "fb_linter_preprocessor_policy_rules.bi"
#Include Once "fb_linter_tcp_transfer_rules.bi"
#Include Once "fb_linter_backward_goto_rules.bi"
#Include Once "fb_linter_routine_policy_rules.bi"
#Include Once "fb_linter_mccabe_complexity.bi"
#Include Once "fb_linter_result_rules.bi"
#Include Once "fb_linter_property_result.bi"
#Include Once "fb_linter_return_copy_rules.bi"
#Include Once "fb_linter_cleanup_exit_rules.bi"
#Include Once "fb_linter_native_redeclarations.bi"
#Include Once "fb_linter_member_state.bi"
#Include Once "fb_linter_receiver_policy.bi"
#Include Once "fb_linter_punctuation_assembly.bi"
#Include Once "fb_linter_c_stream_rules.bi"
#Include Once "fb_linter_implicit_literal_inputs.bi"
#Include Once "fb_linter_explicit_literal_inputs.bi"
#Include Once "fb_linter_initializer_literal_inputs.bi"
#Include Once "fb_linter_raw_regex.bi"
#Include Once "fb_linter_banned_symbols.bi"
#Include Once "fb_linter_builtin_policy.bi"
#Include Once "fb_linter_header_guard_policy.bi"
#Include Once "fb_linter_include_name_policy.bi"
#Include Once "fb_linter_preferred_includes.bi"
#Include Once "fb_linter_include_order.bi"
#Include Once "fb_linter_restricted_includes.bi"
#Include Once "fb_linter_declaration_order.bi"
#Include Once "fb_linter_include_placement.bi"
#Include Once "fb_linter_required_includes.bi"
#Include Once "fb_linter_literal_security.bi"
#Include Once "fb_linter_keyword_gaps.bi"
#Include Once "fb_linter_stderr_output.bi"
#Include Once "fb_linter_inferred_constant_rules.bi"
#Include Once "fb_linter_unhandled_code_paths.bi"
#Include Once "fb_linter_c_library_contract_rules.bi"
#Include Once "fb_linter_c_errno_rules.bi"
#Include Once "fb_linter_c_string_rules.bi"
#Include Once "fb_linter_semantic_source_inputs.bi"
#Include Once "fb_linter_trivial_select.bi"
#Include Once "fb_linter_single_select.bi"
#Include Once "fb_linter_same_case_arms.bi"
#Include Once "fb_linter_repeated_alternatives.bi"
#Include Once "fb_linter_shared_branches.bi"
#Include Once "fb_linter_branch_clone_bodies.bi"
#Include Once "fb_linter_signed_byte.bi"
#Include Once "fb_linter_const_alias.bi"
#Include Once "fb_linter_forward_declaration_namespace.bi"
#Include Once "fb_linter_misnamed_getters.bi"
#Include Once "fb_linter_length_results.bi"
#Include Once "fb_linter_shared_defaults.bi"
#Include Once "fb_linter_unhandled_self_assignment.bi"
#Include Once "fb_linter_cxx_self_assignment_rules.bi"
#Include Once "fb_linter_array_delete.bi"
#Include Once "fb_linter_bitwise_pointer_cast.bi"
#Include Once "fb_linter_crosspointer_transmute.bi"
#Include Once "fb_linter_redundant_string_cstr.bi"
#Include Once "fb_linter_not_null_terminated.bi"
#Include Once "fb_linter_signal_handler.bi"
#Include Once "fb_linter_swapped_arguments.bi"
#Include Once "fb_linter_indirect_call_rules.bi"
#Include Once "fb_linter_call_message_rules.bi"
#Include Once "fb_linter_environment_pointer_rules.bi"
#Include Once "fb_linter_pointer_subtraction_rules.bi"
#Include Once "fb_linter_delete_null.bi"
#Include Once "fb_linter_embedded_nul.bi"
#Include Once "fb_linter_static_instance.bi"
#Include Once "fb_linter_posix_return.bi"
#Include Once "fb_linter_weak_random.bi"
#Include Once "fb_linter_privilege_status.bi"
#Include Once "fb_linter_mt_unsafe.bi"
#Include Once "fb_linter_unsafe_functions.bi"
#Include Once "fb_linter_implicit_bool_conversion.bi"
#Include Once "fb_linter_inverted_subtraction.bi"
#Include Once "fb_linter_decimal_float_literal.bi"
#Include Once "fb_linter_bool_literals.bi"
#Include Once "fb_linter_implicit_index_conversion.bi"
#Include Once "fb_linter_math_constants.bi"
#Include Once "fb_linter_magic_comparison.bi"
#Include Once "fb_linter_string_compare.bi"
#Include Once "fb_linter_suspicious_string_compare.bi"
#Include Once "fb_linter_collection_empty.bi"
#Include Once "fb_linter_sizeof_expression.bi"
#Include Once "fb_linter_string_self_update.bi"
#Include Once "fb_linter_leading_loop_guard.bi"
#Include Once "fb_linter_boolean_select.bi"
#Include Once "fb_linter_vfork_child.bi"
#Include Once "fb_linter_va_list_rules.bi"
#Include Once "fb_linter_darwin_spinlock.bi"
#Include Once "fb_linter_mmap_wx.bi"
#Include Once "fb_linter_process_wait_rules.bi"
#Include Once "fb_linter_unix_api.bi"
#Include Once "fb_linter_unix_api_misuse.bi"
#Include Once "fb_linter_placement_new.bi"
#Include Once "fb_linter_vla_size_rules.bi"
#Include Once "fb_linter_infinite_loop.bi"
#Include Once "fb_linter_nonnull_param.bi"

' -------------------------------------------------------------------------
' Literal-policy macro recognition
' -------------------------------------------------------------------------

Function RoutineNestingKnownMacroAppears(ByRef StatementText As String) _
    As Integer

    Dim As Integer I
    Dim As Integer NameStart
    Dim As Integer NameEnd
    Dim As String Ch
    Dim As String NameText
    Dim As String Work

    Work = UCase(StatementText)
    I = 1

    Do While I <= Len(Work)
        Ch = Mid(Work, I, 1)
        If ParserIsIdentStart(Ch) = 0 Then
            I += 1
            Continue Do
        End If

        NameStart = I
        Do While I <= Len(Work)
            Ch = Mid(Work, I, 1)
            If ParserIsIdentChar(Ch) = 0 Then Exit Do
            I += 1
        Loop
        NameEnd = I - 1
        NameText = Mid(Work, NameStart, NameEnd - NameStart + 1)

        If ProjectIndexFind(NameText, "MACRO") >= 0 Then Return -1
    Loop

    Return 0
End Function

' -------------------------------------------------------------------------
' Shared immutable source cache
' -------------------------------------------------------------------------

Function SourceCachePathKey(ByRef FilePath As String) As String
    Dim As String KeyText

    KeyText = ReplaceAll(SourceReadPath(FilePath), "/", "\")

#Ifdef __FB_WIN32__
    KeyText = UCase(KeyText)
#EndIf

    Return KeyText
End Function

Function SourceCachePrepareUnicode(ByRef RawText As String, UnicodeLines() As FixSourceLine, _
    ByRef UnicodeLineCount As Integer, ByRef UnicodeByteLength As Integer, _
    ByRef UnicodeError As String) As Integer
    Dim As String UnicodeText
    If SourceUnicodeDecodeWide(RawText, UnicodeText, UnicodeError) = 0 Then Return 0
    If FixSplitPhysicalLines(UnicodeText, UnicodeLines(), UnicodeLineCount) = 0 Then
        UnicodeError = "could not split the decoded Unicode source view"
        Return 0
    End If
    UnicodeByteLength = Len(UnicodeText)
    UnicodeError = SourceUnicodeRetentionError(UnicodeByteLength, UnicodeLineCount, _
        SourceCacheUnicodeByteCount, SourceCacheUnicodeLineCount)
    Return (Len(UnicodeError) = 0)
End Function

Sub SourceCacheRetainUnicode(ByVal CacheIndex As Integer, UnicodeLines() As FixSourceLine, _
    ByVal UnicodeLineCount As Integer, ByVal UnicodeByteLength As Integer)
    Dim As String FirstPhysicalEnding
    SourceCacheFiles(CacheIndex).UnicodeMixedLineEndings = 0
    SourceCacheFiles(CacheIndex).UnicodeMixedLineEndingLine = 0
    If SourceEndingPreferenceEnabled() AndAlso UnicodeLineCount > 0 Then
        ' One byte per physical line avoids retaining a managed string for
        ' every terminator. Zero means the last line has no terminator.
        SourceCacheFiles(CacheIndex).PhysicalEndingStyles = String(UnicodeLineCount, 0)
    End If
    For LineIndex As Integer = 0 To UnicodeLineCount - 1
        ' Preserve decoded CR/LF/CRLF sequences before retaining just text.
        ' Encoded zero bytes are not NUL source characters or line boundaries.
        If Len(UnicodeLines(LineIndex).Ending) > 0 Then
            If Len(SourceCacheFiles(CacheIndex).PhysicalEndingStyles) > 0 Then
                Mid(SourceCacheFiles(CacheIndex).PhysicalEndingStyles, LineIndex + 1, 1) = _
                    Chr(SourceEndingStyle(UnicodeLines(LineIndex).Ending))
            End If
            If Len(FirstPhysicalEnding) = 0 Then
                FirstPhysicalEnding = UnicodeLines(LineIndex).Ending
            ElseIf FirstPhysicalEnding <> UnicodeLines(LineIndex).Ending AndAlso _
                   SourceCacheFiles(CacheIndex).UnicodeMixedLineEndings = 0 Then
                SourceCacheFiles(CacheIndex).UnicodeMixedLineEndings = -1
                SourceCacheFiles(CacheIndex).UnicodeMixedLineEndingLine = LineIndex + 1
            End If
        End If
        If SourceCacheUnicodeLineCount > UBound(SourceCacheUnicodeLines) Then
            Dim As Integer NewUnicodeCapacity = (UBound(SourceCacheUnicodeLines) * 2) + 16
            If NewUnicodeCapacity >= SOURCE_UNICODE_CACHE_LINES Then NewUnicodeCapacity = SOURCE_UNICODE_CACHE_LINES - 1
            ' Geometric growth gives logarithmic reallocations within the proved bound. FB-LINTER: DISABLE-NEXT-LINE FBL523
            ReDim Preserve SourceCacheUnicodeLines(0 To NewUnicodeCapacity) As String
        End If
        SourceCacheUnicodeLines(SourceCacheUnicodeLineCount) = UnicodeLines(LineIndex).Text
        SourceCacheUnicodeLineCount += 1
    Next LineIndex
    SourceCacheFiles(CacheIndex).UnicodeLineCount = UnicodeLineCount
    SourceCacheFiles(CacheIndex).UnicodeByteLength = UnicodeByteLength
    If UnicodeLineCount > 0 Then
        SourceCacheFiles(CacheIndex).UnicodeHasFinalNewline = _
            (Len(UnicodeLines(UnicodeLineCount - 1).Ending) > 0)
    End If
    SourceCacheUnicodeByteCount += UnicodeByteLength
End Sub

Function SourceCacheLoad(ByRef FilePath As String) As Integer
    Dim Lines() As FixSourceLine
    Dim UnicodeLines() As FixSourceLine
    Dim As Integer CacheIndex
    Dim As Integer I
    Dim As Integer LineCount
    Dim As Integer HasUnicodeBom
    Dim As Integer HasNulBytes
    Dim As Integer HasWideEncoding
    Dim As Integer EndingStyleFactsValid
    Dim As Integer HasFinalNewline
    Dim As Integer MixedLineEndings
    Dim As Integer MixedLineEndingLine
    Dim As Integer ContentStart
    Dim As Integer RawLength
    Dim As String PathKey
    Dim As String RawText
    Dim As String CurrentByte
    Dim As String FirstPhysicalEnding
    Dim As String CurrentPhysicalEnding
    Dim As String PhysicalEndingStyles
    Dim As String UnicodeError
    Dim As Integer UnicodeLineCount
    Dim As Integer UnicodeByteLength
    Dim As Integer FirstUnicodeLineIndex = -1

    PathKey = SourceCachePathKey(FilePath)

    For CacheIndex = 0 To SourceCacheFileCount - 1
        If SourceCacheFiles(CacheIndex).Valid <> 0 AndAlso _
           SourceCacheFiles(CacheIndex).PathKey = PathKey Then
            SourceCacheHitCount += 1
            Return CacheIndex + 1
        End If
    Next CacheIndex

    If FixReadBytes(FilePath, RawText) = 0 Then Return 0

    /'
        Byte-oriented layout analysis cannot interpret UTF-16 or UTF-32 source
        safely. Retain the exact NUL-byte fact so style checks can decline
        presentation diagnostics without weakening semantic source checks.
    '/
    HasNulBytes = (InStr(RawText, Chr(0)) <> 0)
    HasWideEncoding = 0
    EndingStyleFactsValid = 0
    HasFinalNewline = 0
    MixedLineEndings = 0
    MixedLineEndingLine = 0
    FirstPhysicalEnding = ""

    ' UTF-16 and UTF-32 BOMs distinguish encoded zero bytes from source NULs.
    If Len(RawText) >= 4 Then
        If Left(RawText, 4) = Chr(255) + Chr(254) + Chr(0) + Chr(0) OrElse _
           Left(RawText, 4) = Chr(0) + Chr(0) + Chr(254) + Chr(255) Then
            HasWideEncoding = -1
        End If
    End If
    If HasWideEncoding = 0 AndAlso Len(RawText) >= 2 Then
        If Left(RawText, 2) = Chr(255) + Chr(254) OrElse _
           Left(RawText, 2) = Chr(254) + Chr(255) Then
            HasWideEncoding = -1
        End If
    End If

    ' Semantic publishers use decoded physical lines for suppression comments,
    ' even when no security, naming or contract rule requests that text view.
    If HasWideEncoding AndAlso (RuleIsEnabled("FBL-SEC-010", "sec") OrElse RuleIsEnabled("FBL-SEC-014", "sec") OrElse _
       RuleIsEnabled("FBL-SEC-015", "sec") OrElse SemanticHardcodedCredentialRulesEnabled() OrElse _
       RuleIsEnabled("FBL-ASSIGN-001", "assignment") OrElse _
       RuleIsEnabled("FBL-DECL-013", "decl") OrElse _
       RuleIsEnabled("FBL-ASSIGN-005", "assignment") OrElse SemanticConversionRulesEnabled() OrElse SemanticExplicitCastPolicyEnabled() OrElse SemanticPrecedenceRulesEnabled() OrElse SemanticOperatorSpacingRulesEnabled() OrElse SemanticMathGroupingRulesEnabled() OrElse _
       RuleIsEnabled("FBL-BOOL-001", "bool") OrElse RuleIsEnabled("FBL-BOOL-002", "bool") OrElse RuleIsEnabled("FBL-BOOL-003", "bool") OrElse RuleIsEnabled("FBL603", "control-flow") OrElse _
       RuleIsEnabled("FBL-BOOL-008", "bool") OrElse RuleIsEnabled("FBL-BOOL-009", "bool") OrElse RuleIsEnabled("FBL-BOOL-010", "bool") OrElse RuleIsEnabled("FBL-BOOL-025", "bool") OrElse RuleIsEnabled("FBL-BOOL-022", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-013", "bool") OrElse RuleIsEnabled("FBL610", "control-flow") OrElse _
       RuleIsEnabled("FBL-CF-001", "cf") OrElse RuleIsEnabled("FBL-METH-003", "method") OrElse _
       SemanticDeclarationPolicyRulesEnabled() OrElse SemanticCallbackRulesEnabled() OrElse SemanticProcedureDocumentationRulesEnabled() OrElse SemanticDeclarationTypeRulesEnabled() OrElse _
       SemanticStringDeclarationRulesEnabled() OrElse SemanticFieldInitializationRulesEnabled() OrElse _
       SemanticProcedureTypeRulesEnabled() OrElse SemanticCopyRulesEnabled() OrElse _
       SemanticDispatchRulesEnabled() OrElse SemanticLifecycleRulesEnabled() OrElse _
       SemanticSymbolPolicyRulesEnabled() OrElse SemanticDeclarationBudgetRulesEnabled() OrElse _
        Options.HonorSuppressions OrElse TodoCommentRulesEnabled() OrElse SourceEndingRulesEnabled() OrElse _
        SourceWhitespaceRulesEnabled() OrElse _
        SourceBudgetRulesEnabled() OrElse _
        SourceIndentationRulesEnabled() OrElse _
        SourceLineLengthRulesEnabled() OrElse _
       RuleIsEnabled("FBL-API-016", "api")) Then
        If SourceCachePrepareUnicode(RawText, UnicodeLines(), UnicodeLineCount, _
            UnicodeByteLength, UnicodeError) Then
            FirstUnicodeLineIndex = SourceCacheUnicodeLineCount
        End If
    End If
    If Len(UnicodeError) = 0 Then
        If FixSplitPhysicalLines(RawText, Lines(), LineCount) = 0 Then Return 0
    End If

    If HasWideEncoding = 0 Then
        If SourceEndingPreferenceEnabled() AndAlso LineCount > 0 AndAlso _
           LineCount <= SOURCE_UNICODE_MAX_LINES AndAlso Len(RawText) <= SOURCE_UNICODE_MAX_BYTES Then
            PhysicalEndingStyles = String(LineCount, 0)
        End If
        For I = 0 To LineCount - 1
            CurrentPhysicalEnding = Lines(I).Ending
            If Len(PhysicalEndingStyles) > 0 Then
                Mid(PhysicalEndingStyles, I + 1, 1) = Chr(SourceEndingStyle(CurrentPhysicalEnding))
            End If
            If Len(CurrentPhysicalEnding) <> 0 Then
                If Len(FirstPhysicalEnding) = 0 Then
                    FirstPhysicalEnding = CurrentPhysicalEnding
                ElseIf CurrentPhysicalEnding <> FirstPhysicalEnding AndAlso _
                       MixedLineEndings = 0 Then
                    MixedLineEndings = -1
                    MixedLineEndingLine = I + 1
                End If
            End If
        Next I
    End If

    ' Physical endings are byte facts; do not infer them from normalized lines.
    RawLength = Len(RawText)
    If HasWideEncoding = 0 Then
        ContentStart = 1
        If RawLength >= UTF8_BOM_BYTE_COUNT Then
            If Left(RawText, UTF8_BOM_BYTE_COUNT) = _
               Chr(UTF8_BOM_FIRST_BYTE) + Chr(UTF8_BOM_SECOND_BYTE) + _
               Chr(UTF8_BOM_THIRD_BYTE) Then
                ContentStart = UTF8_BOM_BYTE_COUNT + 1
            End If
        End If

        If RawLength >= ContentStart Then
            EndingStyleFactsValid = -1
            CurrentByte = Mid(RawText, RawLength, 1)
            If CurrentByte = Chr(10) OrElse CurrentByte = Chr(13) Then
                HasFinalNewline = -1
            End If

        End If
    End If

    ' A byte-order mark is an explicit source-encoding contract.  The cache
    ' retains that fact because later rule passes read normalized line slices.
    HasUnicodeBom = 0
    If Len(RawText) >= 2 Then
        If Left(RawText, 2) = Chr(255) + Chr(254) OrElse _
           Left(RawText, 2) = Chr(254) + Chr(255) Then
            HasUnicodeBom = -1
        End If
    End If

    If Len(RawText) >= UTF8_BOM_BYTE_COUNT Then
        If Left(RawText, UTF8_BOM_BYTE_COUNT) = _
           Chr(UTF8_BOM_FIRST_BYTE) + Chr(UTF8_BOM_SECOND_BYTE) + _
           Chr(UTF8_BOM_THIRD_BYTE) Then
            HasUnicodeBom = -1
        End If
    End If

    If Len(RawText) >= 4 Then
        If Left(RawText, 4) = Chr(0) + Chr(0) + Chr(254) + Chr(255) Then
            HasUnicodeBom = -1
        End If
    End If

    If SourceCacheFileCount > UBound(SourceCacheFiles) Then
        ReDim Preserve SourceCacheFiles( _
            0 To (UBound(SourceCacheFiles) * 2) + 16) As SourceCacheFile
    End If

    CacheIndex = SourceCacheFileCount
    SourceCacheFiles(CacheIndex).PathKey = PathKey
    SourceCacheFiles(CacheIndex).FirstLineIndex = SourceCacheLineCount
    SourceCacheFiles(CacheIndex).LineCount = LineCount
    SourceCacheFiles(CacheIndex).HasUnicodeBom = HasUnicodeBom
    SourceCacheFiles(CacheIndex).HasNulBytes = HasNulBytes
    SourceCacheFiles(CacheIndex).HasWideEncoding = HasWideEncoding
    SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex = FirstUnicodeLineIndex
    SourceCacheFiles(CacheIndex).UnicodeLineCount = 0
    SourceCacheFiles(CacheIndex).UnicodeByteLength = 0
    SourceCacheFiles(CacheIndex).UnicodeError = UnicodeError
    SourceCacheFiles(CacheIndex).UnicodeErrorReported = 0
    SourceCacheFiles(CacheIndex).PhysicalEndingStyles = PhysicalEndingStyles
    If FirstUnicodeLineIndex >= 0 Then
        SourceCacheRetainUnicode CacheIndex, UnicodeLines(), UnicodeLineCount, UnicodeByteLength
    End If
    SourceCacheFiles(CacheIndex).EndingStyleFactsValid = _
        EndingStyleFactsValid
    SourceCacheFiles(CacheIndex).HasFinalNewline = HasFinalNewline
    SourceCacheFiles(CacheIndex).MixedLineEndings = MixedLineEndings
    SourceCacheFiles(CacheIndex).MixedLineEndingLine = MixedLineEndingLine
    SourceCacheFiles(CacheIndex).RawByteLength = Len(RawText)
    ' Native linking runs after frontend analysis. Retain the original raw
    ' revision only for that mode, so changed files cannot inherit findings.
    SourceCacheFiles(CacheIndex).RawDigest = ""
    If Options.CompilerLink Then SourceCacheFiles(CacheIndex).RawDigest = SourceRevisionDigest(RawText)
    If SelectedRuleCount <> 0 AndAlso _
       RuleIsEnabled("FBL-DOC-COPY-001", "documentation") Then
        If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DOC-COPY-001", "documentation") Then
        CopyrightWindow RawText, HasWideEncoding, SourceCacheFiles(CacheIndex).CopyrightWindow, _
            SourceCacheFiles(CacheIndex).CopyrightSourceBytes, SourceCacheFiles(CacheIndex).CopyrightError
        End If
    End If
    SourceCacheFiles(CacheIndex).Valid = -1
    SourceCacheFileCount += 1

    For I = 0 To LineCount - 1
        If SourceCacheLineCount > UBound(SourceCacheLines) Then
            ' Geometric growth makes this amortized linear over all cached lines. FB-LINTER: DISABLE-NEXT-LINE FBL523
            ReDim Preserve SourceCacheLines( _
                0 To (UBound(SourceCacheLines) * 2) + 16) As String
        End If

        SourceCacheLines(SourceCacheLineCount) = Lines(I).Text
        SourceCacheLineCount += 1
    Next I

    SourceCacheMissCount += 1
    Return CacheIndex + 1
End Function

Function SourceReaderOpen(ByRef FilePath As String, _
    ByRef Reader As SourceTextReader) As Integer

    Dim As Integer CacheResult

    Reader.IsOpen = 0
    CacheResult = SourceCacheLoad(FilePath)
    If CacheResult = 0 Then Return 0

    Reader.CacheIndex = CacheResult - 1
    Reader.NextLineIndex = 0
    Reader.IsOpen = -1
    Return -1
End Function

Function SourceReaderEof(ByRef Reader As SourceTextReader) As Integer
    If Reader.IsOpen = 0 Then Return -1

    If Reader.NextLineIndex >= _
       SourceCacheFiles(Reader.CacheIndex).LineCount Then
        Return -1
    End If

    Return 0
End Function

Sub SourceReaderLineInput(ByRef Reader As SourceTextReader, _
    ByRef LineText As String)

    Dim As Integer LineIndex

    LineText = ""
    If SourceReaderEof(Reader) Then Exit Sub

    LineIndex = SourceCacheFiles(Reader.CacheIndex).FirstLineIndex + _
        Reader.NextLineIndex
    LineText = SourceCacheLines(LineIndex)
    Reader.NextLineIndex += 1
End Sub

Sub SourceReaderClose(ByRef Reader As SourceTextReader)
    Reader.IsOpen = 0
    Reader.CacheIndex = 0
    Reader.NextLineIndex = 0
End Sub

' Security suppressions use decoded comments, never encoded bytes that only
' happen to resemble an ASCII directive. Other consumers keep their old view.
Sub SourceCacheLoadUnicodeSuppressions(ByVal CacheIndex As Integer)
    Dim As Integer BlockDepth
    Dim As String LineText
    If SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex < 0 Then Exit Sub
    For LineNumber As Integer = 1 To SourceCacheFiles(CacheIndex).UnicodeLineCount
        LineText = SourceCacheUnicodeLines(SourceCacheFiles(CacheIndex).FirstUnicodeLineIndex + LineNumber - 1)
        RecordLintSuppression LineNumber, LineText, BlockDepth
        ' Only the updated nesting state is needed for the next directive.
        StripBlockCommentsWithState LineText, BlockDepth
    Next LineNumber
End Sub

Sub SourceCacheInvalidate(ByRef FilePath As String)
    Dim As Integer I
    Dim As String PathKey

    PathKey = SourceCachePathKey(FilePath)

    For I = 0 To SourceCacheFileCount - 1
        If SourceCacheFiles(I).Valid <> 0 AndAlso _
           SourceCacheFiles(I).PathKey = PathKey Then
            SourceCacheFiles(I).Valid = 0
            If SourceCacheFiles(I).FirstUnicodeLineIndex >= 0 Then
                For LineIndex As Integer = 0 To SourceCacheFiles(I).UnicodeLineCount - 1
                    SourceCacheUnicodeLines(SourceCacheFiles(I).FirstUnicodeLineIndex + LineIndex) = ""
                Next LineIndex
                SourceCacheUnicodeByteCount -= SourceCacheFiles(I).UnicodeByteLength
                SourceCacheFiles(I).UnicodeByteLength = 0
                SourceCacheFiles(I).UnicodeLineCount = 0
            End If
        End If
    Next I
End Sub

' -------------------------------------------------------------------------
' Standard input staging
' -------------------------------------------------------------------------

Function ReadStandardInputBytes(ByRef RawText As String) As Integer
    Const STDIN_READ_CHUNK_SIZE As Integer = 16384

    Dim As LongInt BufferCapacity
    Dim As LongInt ContentLength
    Dim As LongInt NewCapacity
    Dim As LongInt RequiredLength
    Dim As ULongInt BytesRead
    Dim As UByte Buffer(0 To STDIN_READ_CHUNK_SIZE - 1)

    RawText = ""

    Do
        ' `stdin` is the FILE pointer macro supplied by crt/stdio.bi. FB-LINTER: DISABLE-NEXT-LINE FBL310
        BytesRead = fread(@Buffer(0), 1, STDIN_READ_CHUNK_SIZE, stdin)

        If BytesRead <> 0 Then
            If BytesRead > FIX_MAX_STRING_LENGTH - ContentLength Then Return 0

            RequiredLength = ContentLength + BytesRead

            If RequiredLength > BufferCapacity Then
                NewCapacity = BufferCapacity
                If NewCapacity = 0 Then NewCapacity = STDIN_READ_CHUNK_SIZE

                Do While NewCapacity < RequiredLength
                    If NewCapacity > FIX_MAX_STRING_LENGTH \ 2 Then
                        NewCapacity = RequiredLength
                    Else
                        NewCapacity *= 2
                    End If
                Loop

                ' Capacity doubles, so large streams require logarithmic string growth. FB-LINTER: DISABLE-NEXT-LINE FBL503
                RawText += Space(CInt(NewCapacity - BufferCapacity))
                BufferCapacity = NewCapacity
            End If

            memcpy(StrPtr(RawText) + CInt(ContentLength), @Buffer(0), BytesRead)
            ContentLength = RequiredLength
        End If

        If BytesRead < STDIN_READ_CHUNK_SIZE Then Exit Do
    Loop

    ' `stdin` is the FILE pointer macro supplied by crt/stdio.bi. FB-LINTER: DISABLE-NEXT-LINE FBL310
    If ferror(stdin) <> 0 Then Return 0

    RawText = Left(RawText, CInt(ContentLength))
    Return -1
End Function

Function StageStandardInput() As Integer
    Dim As String RawText
    Dim As String TempDirectory
    Dim As String TempStem

    If Options.StdinMode = 0 Then Return -1

    If ReadStandardInputBytes(RawText) = 0 Then
        Print "fb-linter: could not read standard input"
        Return 0
    End If

    TempDirectory = Environ("TEMP")
    If Len(TempDirectory) = 0 Then TempDirectory = CurDir
    TempStem = JoinPath(TempDirectory, "fblint-stdin")
    StdinBackingPath = FixUnusedSiblingPath(TempStem, ".bas")

    If Len(StdinBackingPath) = 0 OrElse _
       FixWriteVerifiedTemporaryFile(StdinBackingPath, RawText) = 0 Then
        StdinBackingPath = ""
        Print "fb-linter: could not stage standard input"
        Return 0
    End If

    Return -1
End Function

Sub CleanupStandardInput()
    If Len(StdinBackingPath) = 0 Then Exit Sub

    If FixDeleteKnownFile(StdinBackingPath) = 0 Then
        Print "fb-linter: could not remove standard input staging file: "; _
            StdinBackingPath
        OperationalErrorCount += 1
    End If

    StdinBackingPath = ""
End Sub


Function TypeLineHasManagedStorage(ByRef CodeUpper As String) As Integer
    Dim As String Work

    Work = " " + CodeUpper + " "

    If InStr(Work, " AS FUNCTION") <> 0 Then Return 0
    If InStr(Work, " AS SUB") <> 0 Then Return 0
    If InStr(Work, " AS ZSTRING") <> 0 Then Return 0
    If InStr(Work, " AS WSTRING") <> 0 Then Return 0

    If InStr(Work, " AS STRING") <> 0 Then
        If InStr(Work, " AS STRING *") <> 0 Then Return 0
        If InStr(Work, " AS STRING PTR") <> 0 Then Return 0
        Return -1
    End If

    If InStr(Work, "()") <> 0 And InStr(Work, " AS ") <> 0 Then
        Return -1
    End If

    Return 0
End Function


Function HeaderLooksUserFacingOutputOwner(ByRef HeaderUpper As String) As Integer
    If InStr(HeaderUpper, "CLI") <> 0 Then Return -1
    If InStr(HeaderUpper, "COMMAND LINE") <> 0 Then Return -1
    If InStr(HeaderUpper, "COMMAND-LINE") <> 0 Then Return -1
    If InStr(HeaderUpper, "CONSOLE") <> 0 Then Return -1
    If InStr(HeaderUpper, "PRINT") <> 0 Then Return -1
    If InStr(HeaderUpper, "PREVIEW") <> 0 Then Return -1
    If InStr(HeaderUpper, "TEXT-DRIVEN") <> 0 Then Return -1
    If InStr(HeaderUpper, "TEXT DRIVEN") <> 0 Then Return -1
    If InStr(HeaderUpper, "TEST") <> 0 Then Return -1
    If InStr(HeaderUpper, "TOOL") <> 0 Then Return -1
    If InStr(HeaderUpper, "REPORT") <> 0 Then Return -1
    If InStr(HeaderUpper, "AUDIT") <> 0 Then Return -1
    If InStr(HeaderUpper, "CAPTURE") <> 0 Then Return -1

    Return 0
End Function

Function PathLooksUserFacingOutputOwner(ByRef FilePath As String) As Integer
    Dim As String PathUpper
    Dim As String FileUpper

    PathUpper = ReplaceAll(UCase(FilePath), "\", "/")
    FileUpper = UCase(FileNameOnly(FilePath))

    If InStr(PathUpper, "/TEST/") <> 0 Then Return -1
    If InStr(PathUpper, "/TESTS/") <> 0 Then Return -1
    If StartsWithText(PathUpper, "EXAMPLES/") Then Return -1
    If InStr(PathUpper, "/EXAMPLES/") <> 0 Then Return -1
    If InStr(PathUpper, "/TOOL/") <> 0 Then Return -1
    If InStr(PathUpper, "/TOOLS/") <> 0 Then Return -1
    If InStr(FileUpper, "_TEST") <> 0 Then Return -1
    If InStr(FileUpper, "_SMOKE") <> 0 Then Return -1
    If InStr(FileUpper, "_DIAG") <> 0 Then Return -1
    If InStr(FileUpper, "_DUMP") <> 0 Then Return -1

    Return 0
End Function

Function RoutineLooksUserFacingOutputOwner(ByRef RoutineUpper As String) _
    As Integer

    If InStr(RoutineUpper, "HELP") <> 0 Then Return -1
    If InStr(RoutineUpper, "USAGE") <> 0 Then Return -1
    If InStr(RoutineUpper, "PRINT") <> 0 Then Return -1
    If InStr(RoutineUpper, "DUMP") <> 0 Then Return -1
    If InStr(RoutineUpper, "REPORT") <> 0 Then Return -1
    If InStr(RoutineUpper, "TEST") <> 0 Then Return -1
    If InStr(RoutineUpper, "SMOKE") <> 0 Then Return -1
    If InStr(RoutineUpper, "PROBE") <> 0 Then Return -1

    Return 0
End Function

Function PrintStatementLooksDebugCandidate(ByRef FilePath As String, _
    ByRef HeaderUpper As String, ByRef LineText As String, _
    ByRef CodeUpper As String, ByRef CurrentRoutineName As String) As Integer

    Dim As String LineUpper
    Dim As String RoutineUpper

    If CodeStartsWithKeyword(CodeUpper, "PRINT") = 0 AndAlso _
       CodeStartsWithKeyword(CodeUpper, "WRITE") = 0 Then
        Return 0
    End If

    If InStr(CodeUpper, "PRINT #") <> 0 OrElse _
       InStr(CodeUpper, "PRINT#") <> 0 OrElse _
       InStr(CodeUpper, "WRITE #") <> 0 OrElse _
       InStr(CodeUpper, "WRITE#") <> 0 Then
        Return 0
    End If

    LineUpper = UCase(LineText)
    RoutineUpper = UCase(CurrentRoutineName)

    If InStr(LineUpper, Chr(34)) = 0 Then Return 0
    If InStr(LineUpper, "__FB_DEBUG__") <> 0 Then Return 0
    If HeaderLooksUserFacingOutputOwner(HeaderUpper) Then Return 0
    If PathLooksUserFacingOutputOwner(FilePath) Then Return 0
    If RoutineLooksUserFacingOutputOwner(RoutineUpper) Then Return 0

    Return -1
End Function

Function LineHasTopLevelComma(ByRef TextIn As String) As Integer
    Dim As Integer I
    Dim As Integer Depth
    Dim As Integer InString
    Dim As String Ch

    For I = 1 To Len(TextIn)
        Ch = Mid(TextIn, I, 1)

        If Ch = Chr(34) Then
            InString = Not InString
        ElseIf InString = 0 Then
            If Ch = "(" Or Ch = "{" Then
                Depth += 1
            ElseIf (Ch = ")" Or Ch = "}") And Depth > 0 Then
                Depth -= 1
            ElseIf Ch = "," And Depth = 0 Then
                Return -1
            End If
        End If
    Next I

    Return 0
End Function

Function AnyPtrCastNeedsOwnershipReview(ByRef CodeUpper As String) As Integer
    Dim As Integer SearchPos
    Dim As Integer CastPos
    Dim As Integer CommaPos
    Dim As Integer ClosePos
    Dim As String CastText
    Dim As String PayloadText

    If InStr(CodeUpper, "CAST(") = 0 Then Return 0
    If InStr(CodeUpper, "ANY PTR") = 0 Then Return 0

    SearchPos = 1

    Do
        CastPos = InStr(SearchPos, CodeUpper, "CAST(")
        If CastPos = 0 Then Exit Do

        ClosePos = InStr(CastPos, CodeUpper, ")")
        If ClosePos = 0 Then ClosePos = Len(CodeUpper)

        CastText = Mid(CodeUpper, CastPos, ClosePos - CastPos + 1)
        SearchPos = CastPos + Len("CAST(")

        If InStr(CastText, "ANY PTR") = 0 Then Continue Do

        ' ZstrDup() allocates the literal text that the TAC entry owns until
        ' its later flush path releases it.
        If InStr(CastText, "ZSTRDUP(") <> 0 Then Continue Do

        CommaPos = InStr(CastText, ",")
        If CommaPos = 0 Then Return -1

        PayloadText = UCase(Trim(Mid(CastText, CommaPos + 1)))
        If Right(PayloadText, 1) = ")" Then PayloadText = Trim(Left(PayloadText, Len(PayloadText) - 1))

        If PayloadText = "NULL" Or PayloadText = "INVALID" Or _
           PayloadText = "FALSE" Or PayloadText = "TRUE" Then Continue Do

        If CompHas(CodeUpper, "_EMIT(") AndAlso PayloadText = "FILLCHAR" Then
            Continue Do
        End If

        If Len(PayloadText) <> 0 Then
            If (Left(PayloadText, 1) >= "0" And Left(PayloadText, 1) <= "9") Or _
               StartsWithText(PayloadText, "&H") Or _
               StartsWithText(PayloadText, "-") Then
                Continue Do
            End If
        End If

        Return -1
    Loop

    Return 0
End Function


Function AllocationTargetFromDeclaration(ByRef LeftText As String) As String
    Dim As String Work
    Dim As String BeforeAs
    Dim As String AfterAs
    Dim As Integer AsPos
    Dim As Integer I
    Dim As Integer EndPos
    Dim As Integer StartPos

    Work = Trim(LeftText)

    If StartsWithText(Work, "DIM ") Then
        Work = Trim(Mid(Work, 5))
    ElseIf StartsWithText(Work, "STATIC ") Then
        Work = Trim(Mid(Work, 8))
    ElseIf StartsWithText(Work, "VAR ") Then
        Work = Trim(Mid(Work, 5))
    Else
        Return ""
    End If

    If StartsWithText(Work, "SHARED ") Then
        Work = Trim(Mid(Work, 8))
    End If

    AsPos = InStr(Work, " AS ")

    If StartsWithText(Work, "AS ") Then
        AfterAs = Work
    ElseIf AsPos <> 0 Then
        BeforeAs = Trim(Left(Work, AsPos - 1))

        If InStr(BeforeAs, ",") <> 0 Then Return ""
        If InStr(BeforeAs, "(") <> 0 Then Return ""

        Return BeforeAs
    Else
        AfterAs = Work
    End If

    EndPos = 0

    For I = Len(AfterAs) To 1 Step -1
        If IsCodeIdentifierChar(Mid(AfterAs, I, 1)) Then
            EndPos = I
            Exit For
        End If
    Next

    If EndPos = 0 Then Return ""

    StartPos = EndPos

    Do While StartPos > 1
        If IsCodeIdentifierChar(Mid(AfterAs, StartPos - 1, 1)) = 0 Then Exit Do
        StartPos -= 1
    Loop

    Return Mid(AfterAs, StartPos, EndPos - StartPos + 1)
End Function

' -------------------------------------------------------------------------
' Source scanning
' -------------------------------------------------------------------------

' Reason: the top-level scanner keeps the source-file pass linear so rule state is visible in one place.
' FB-LINTER: DISABLE-NEXT-LINE FBL110 FBL111
' These consumers depend on the receiver, lock and runtime helpers above.
#Include Once "fb_linter_cognitive_complexity.bi"
#Include Once "fb_linter_member_const.bi"
#Include Once "fb_linter_array_iteration_mutation.bi"
#Include Once "fb_linter_critical_section.bi"
#Include Once "fb_linter_spurious_wakeup.bi"
#Include Once "fb_linter_global_init_rules.bi"
#Include Once "fb_linter_static_init_cycle_rules.bi"

#Include Once "fb_linter_unnecessary_copy_rules.bi"
#Include Once "fb_linter_unnecessary_value_param_rules.bi"
#Include Once "fb_linter_for_range_copy_rules.bi"
#Include Once "fb_linter_mixed_read_write_rules.bi"
#Include Once "fb_linter_dispatch_once.bi"
#Include Once "fb_linter_cferror.bi"
#Include Once "fb_linter_cf_container_bounds.bi"
#Include Once "fb_linter_cf_pointer_values.bi"
#Include Once "fb_linter_useless_lock.bi"
#Include Once "fb_linter_significant_drop.bi"
#Include Once "fb_linter_setgid_setuid_order.bi"
#Include Once "fb_linter_duplicate_code.bi"
#Include Once "fb_linter_conditional_readability_checks.bi"
#Include Once "fb_linter_check_dispatch.bi"

Sub ScanSourceFile(ByRef FilePath As String, _
    ByRef NextSemanticPath As String)
    Dim As Double PhaseStartedAt
    Dim As SourceTextReader Reader
    Dim As Integer LineNumber
    Dim As Integer SourceCacheIndex
    Dim As Integer I
    Dim As Integer FirstNonBlankSeen
    Dim As Integer FirstLineIsBlockHeader
    Dim As Integer InRoutine
    Dim As Integer TabLineCount
    Dim As Integer MixedIndentCount
    Dim As Integer PreviousLineHasExplicitContinuation
    Dim As Integer FirstNonAsciiLine
    Dim As Integer FirstNonAsciiColumn
    Dim As Integer UnicodeSourceOptIn
    Dim As Integer RandomizeSeen
    Dim As Integer RndSeen
    Dim As Integer ScreenLockCount
    Dim As Integer ScreenUnlockCount
    Dim As Integer PendingVagueMarkerLine
    Dim As Integer BasicBlockCommentDepth
    Dim As Integer BannerCount
    Dim As Integer SimpleSectionHeadingCount
    Dim As Integer LastBannerLine
    Dim As Integer BannerJustStarted
    Dim As String LineMinus1
    Dim As String LineMinus2
    Dim As String PreviousExecutableLine
    Dim As Integer PreviousLineContinues
    Dim As String RoutineName
    Dim As String LineText
    Dim As String RuleLineText
    Dim As String CodeUpper
    Dim As String HeaderText
    Dim As String LastNonBlank
    Dim As String ExtLower
    Dim As String RawTrimUpper
    Dim As String RuleId
    Dim As String Category
    Dim As String Message
    Dim As String RawMaintenanceMarkerText
    Dim As String PendingVagueMarkerMessage
    Dim As String MaintenanceCommentTextValue

    If SourceReaderOpen(FilePath, Reader) = 0 Then
        FblintDiscardSemanticPrefetchForPath FilePath
        RecordInputOpenFailure FilePath
        Exit Sub
    End If

    SourceCacheIndex = Reader.CacheIndex

    If Len(SourceCacheFiles(SourceCacheIndex).UnicodeError) > 0 Then
        If SourceCacheFiles(SourceCacheIndex).UnicodeErrorReported = 0 Then
            Print "fb-linter: could not analyze Unicode source: "; FilePath; ": "; _
                SourceCacheFiles(SourceCacheIndex).UnicodeError
            OperationalErrorCount += 1
            SourceCacheFiles(SourceCacheIndex).UnicodeErrorReported = -1
        End If
        SourceReaderClose Reader
        FblintDiscardSemanticPrefetchForPath FilePath
        Exit Sub
    End If

    PhaseStartedAt = Timer
    FblintAnalyzeSemantics FilePath, -1
    TimingSemanticSeconds += ElapsedTimerSeconds(PhaseStartedAt)

    ' Only the compiler subprocess runs ahead. The current model, source cache
    ' and all rule state remain owned by this thread while the next root builds.
    If Len(NextSemanticPath) > 0 Then _
        FblintStartSemanticPrefetch NextSemanticPath

    If IsFreeBasicSource(FilePath) <> 0 Then
        FblintContextRuleCacheBeginFile FilePath
        If FblintContextRuleCacheWillRun() <> 0 Then _
            FblintStartCompilerBooleanReplay FilePath
    End If

    UnicodeSourceOptIn = SourceCacheFiles(Reader.CacheIndex).HasUnicodeBom

    ResetLintSuppressions FilePath
    SourceCacheLoadUnicodeSuppressions SourceCacheIndex

    HeaderText = ""
    LastNonBlank = ""
    LineNumber = 0
    FirstNonBlankSeen = 0
    FirstLineIsBlockHeader = 0
    InRoutine = 0
    TabLineCount = 0
    MixedIndentCount = 0
    PreviousLineHasExplicitContinuation = 0
    FirstNonAsciiLine = 0
    FirstNonAsciiColumn = 0
    RandomizeSeen = 0
    RndSeen = 0
    ScreenLockCount = 0
    ScreenUnlockCount = 0
    PendingVagueMarkerLine = 0
    BasicBlockCommentDepth = 0
    RoutineName = ""
    PreviousExecutableLine = ""
    PendingVagueMarkerMessage = ""
    ExtLower = FileExtensionLower(FilePath)

    Do While SourceReaderEof(Reader) = 0
        SourceReaderLineInput Reader, LineText
        LineNumber += 1
        RawTrimUpper = UCase(Trim(LineText))

        /'
            Windows editors often save Basic source as UTF-8 with a byte-order
            marker. The marker is file metadata, not source text, so it must
            not be considered when reviewing source encoding portability.
        '/
        If LineNumber = 1 Then
            If Len(LineText) >= UTF8_BOM_BYTE_COUNT Then
                If (Asc(Mid(LineText, 1, 1)) = UTF8_BOM_FIRST_BYTE) And _
                   (Asc(Mid(LineText, 2, 1)) = UTF8_BOM_SECOND_BYTE) And _
                   (Asc(Mid(LineText, 3, 1)) = UTF8_BOM_THIRD_BYTE) Then
                    LineText = Mid(LineText, UTF8_BOM_BYTE_COUNT + 1)
                End If
            End If
        End If

        /'
            Register the current line before running rules.  This is required
            for DISABLE-LINE to affect diagnostics emitted while scanning the
            same line, and lets aggregate counters omit suppressed lines.
        '/
        If SourceCacheFiles(SourceCacheIndex).FirstUnicodeLineIndex < 0 Then _
            RecordLintSuppression LineNumber, LineText, BasicBlockCommentDepth

        ' A source that selects the compiler's Unicode mode intentionally
        ' carries a matching source-encoding contract for its wide literals.
        If RawTrimUpper = "#DEFINE UNICODE" OrElse _
           RawTrimUpper = "# DEFINE UNICODE" Then
            UnicodeSourceOptIn = -1
        End If

        If LineNumber <= MAX_HEADER_SCAN_LINES Then
            ' HeaderText is deliberately capped by MAX_HEADER_SCAN_LINES. FB-LINTER: DISABLE-NEXT-LINE FBL503
            HeaderText += LineText + Chr(10)
        End If

        If Len(Trim(LineText)) <> 0 Then
            LastNonBlank = LineText

            If FirstNonBlankSeen = 0 Then
                FirstNonBlankSeen = -1

                If StartsWithText(Trim(LineText), "'") OrElse _
                   StartsWithText(Trim(LineText), "/'") Then
                    FirstLineIsBlockHeader = -1
                End If
            End If
        End If

        RuleId = "FBL003"
        If (InStr(LineText, Chr(9)) <> 0) And _
           (FindingIsSuppressed(FilePath, LineNumber, RuleId) = 0) Then
            TabLineCount += 1
        End If

        /'
            Translated public headers retain upstream spelling in comments,
            labels, and declarations. Their encoding is part of the imported
            API source, not an application portability decision. Keep the
            source-encoding warning for owned code and examples.
        '/
        If PathLooksExternalIncludeBinding(FilePath) = 0 AndAlso _
           FirstNonAsciiLine = 0 Then
            For I = 1 To Len(LineText)
                If Asc(Mid(LineText, I, 1)) > 127 Then
                    FirstNonAsciiLine = LineNumber
                    FirstNonAsciiColumn = I
                    Exit For
                End If
            Next I
        End If

        If StartsWithText(LineText, "<<<<<<<") Or _
           StartsWithText(LineText, "=======") Or _
           StartsWithText(LineText, ">>>>>>>") Then
            AddFinding FilePath, LineNumber, 1, "FBL005", FBLINT_SEVERITY_ERROR, _
                "correctness", "Source contains a merge-conflict marker."
        End If

        RuleLineText = StripBlockCommentsWithState(LineText, _
            BasicBlockCommentDepth)
        MaintenanceCommentTextValue = MaintenanceCommentText(RuleLineText)

        /'
            Continuation indentation is horizontal alignment within one
            logical statement, not an indentation level.  Skip FBL009 while
            an explicit continuation is active so a tab used to reach an
            aligned continuation column does not mask an otherwise
            consistent block indentation convention.
        '/
        RuleId = "FBL009"
        If PreviousLineHasExplicitContinuation = 0 AndAlso _
           HasMixedIndent(LineText) AndAlso _
           (FindingIsSuppressed(FilePath, LineNumber, RuleId) = 0) Then
            MixedIndentCount += 1
        End If

        PreviousLineHasExplicitContinuation = _
            StyleLineEndsWithContinuation(UCase(Trim(RuleLineText)))


        ' Section banner tracking
        If IsLegacySectionMarker(LineText) <> 0 Then
            BannerCount += 1
            LastBannerLine = LineNumber
            BannerJustStarted = 0
        ElseIf IsBannerDashLine(LineText) <> 0 Then
            If IsBannerDashLine(LineMinus2) <> 0 And BannerJustStarted = 0 Then
                ' This might be the closing line of a banner
                If (StartsWithText(Trim(LineMinus1), "'") <> 0 OrElse _
                    StartsWithText(Trim(LineMinus1), "/'") <> 0) And _
                   IsBannerDashLine(LineMinus1) = 0 Then
                    ' Valid banner detected
                    BannerCount += 1
                    LastBannerLine = LineNumber

                    If IsPerfectBannerDashLine(LineMinus2) = 0 Or _
                       IsPerfectBannerDashLine(LineText) = 0 Then
                        AddFinding FilePath, LineNumber - 2, 1, "FBL031", HeaderSeverity(), "documentation", _
                            "Section banner should follow the standard 73-dash format."
                    End If
                End If
            End If
            BannerJustStarted = -1
        ElseIf IsCompilerBannerDashLine(LineText) <> 0 Then
            If IsCompilerBannerDashLine(LineMinus2) <> 0 And BannerJustStarted = 0 Then
                ' Established compiler banner: '' ---- / '' title / '' ----
                If StartsWithText(LineMinus1, "''") <> 0 And _
                   IsCompilerBannerDashLine(LineMinus1) = 0 Then
                    BannerCount += 1
                    LastBannerLine = LineNumber
                End If
            End If
            BannerJustStarted = -1
        Else
            BannerJustStarted = 0
        End If

        If LineNumber > MIN_HEADER_LINE_FOR_LATE_DOC_CHECK And _
           (Trim(LineMinus1) = "" Or Trim(LineMinus1) = "''") And _
           IsSimpleSectionHeading(LineText) <> 0 Then
            SimpleSectionHeadingCount += 1
        End If

        PreviousLineContinues = CodeLineEndsWithContinuation(UCase(LineMinus1))
        LineMinus2 = LineMinus1
        LineMinus1 = LineText

        If PendingVagueMarkerLine <> 0 AndAlso _
           LineNumber <> PendingVagueMarkerLine Then
            If MaintenanceContinuationHasActionText( _
                MaintenanceCommentTextValue) Then
                If Options.EnableStrict <> 0 Or _
                   MaintenanceMarkerHasTrackerReference( _
                       MaintenanceCommentTextValue) = 0 Then
                    AddFinding FilePath, PendingVagueMarkerLine, 1, "FBL006", _
                        SEVERITY_WARNING, "maintenance", _
                        "Maintenance marker should be resolved: " + _
                        PendingVagueMarkerMessage
                End If

                PendingVagueMarkerLine = 0
                PendingVagueMarkerMessage = ""
            ' Blank comment-only lines leave the pending marker open.
            ElseIf MaintenanceContinuationIsBlankComment(LineText) = 0 Then
                AddFinding FilePath, PendingVagueMarkerLine, 1, "FBL006", _
                    SEVERITY_WARNING, "maintenance", _
                    "Maintenance marker should be resolved: " + _
                    PendingVagueMarkerMessage

                AddFinding FilePath, PendingVagueMarkerLine, 1, "FBL011", _
                    SEVERITY_WARNING, "maintenance", _
                    "Maintenance marker has no actionable description."

                PendingVagueMarkerLine = 0
                PendingVagueMarkerMessage = ""
            End If
        End If

        If ContainsMaintenanceMarker(MaintenanceCommentTextValue) Then
            RawMaintenanceMarkerText = _
                Trim(MaintenanceCommentTextValue)
            Message = RawMaintenanceMarkerText

            If Len(Message) > MAX_TODO_DESCRIPTION_LEN Then
                Message = Left(Message, MAX_TODO_DESCRIPTION_LEN - 3) + "..."
            End If

            If MaintenanceMarkerHasTrackerReference( _
                   RawMaintenanceMarkerText) And _
               Options.EnableStrict = 0 Then
                PendingVagueMarkerLine = 0
                PendingVagueMarkerMessage = ""
            ElseIf MaintenanceMarkerHasActionText(Message) = 0 Then
                PendingVagueMarkerLine = LineNumber
                PendingVagueMarkerMessage = Message
            Else
                AddFinding FilePath, LineNumber, 1, "FBL006", _
                    SEVERITY_WARNING, "maintenance", _
                    "Maintenance marker should be resolved: " + _
                    Message
            End If
        End If

        CodeUpper = TrimUpperCode(RuleLineText)


        If CredentialLineShouldWarn(LineText, CodeUpper) Then
            AddFinding FilePath, LineNumber, 1, "FBL008", _
                SEVERITY_WARNING, "security", _
                "Credential-related text should be reviewed carefully."
        End If

        ' Compiler pointer value flow owns allocation-result null checks.

        ' Native block ancestry and predicate inputs own sleep-loop review.

        ' Selected runtime calls own random generation and seeding policies.

        ' Typed EX operands and assignment receipts own FBL404 through FBL408.
        ' A slash, decimal point or unary minus in source proves no input type.

        ' Native descriptor operations own cumulative String growth checks.

        ' Selected initializer capacities and copy contracts own string truncation.


        ' Native raw transfer identities select layout documentation subjects.

        If (ExtLower = ".bas") Or (ExtLower = ".bi") Then
            ' Accepted source occurrence policies own public header protection.

            If StartsWithText(CodeUpper, "#INCLUDE ") And _
               (StartsWithText(CodeUpper, "#INCLUDE ONCE") = 0) Then
                AddFinding FilePath, LineNumber, 1, "FBL100", _
                    SEVERITY_WARNING, "maintainability", _
                    "Prefer #Include Once for reusable FreeBASIC modules."
            End If



            ' Typed Boolean assignment normalization owns FBL410.


            ' The typed memory pass owns FBL802 and the selected realloc slot.

            ' Accepted destination types drive the raw memory checks.




            If StartsWithText(CodeUpper, "SCREENLOCK") Then
                ScreenLockCount += 1
            End If

            If StartsWithText(CodeUpper, "SCREENUNLOCK") Then
                ScreenUnlockCount += 1
            End If





            ' Accepted library requests and typed procedure headers own ABI policy.

            If PrintStatementLooksDebugCandidate(FilePath, UCase(HeaderText), _
                LineText, CodeUpper, RoutineName) Then
                AddFinding FilePath, LineNumber, 1, "FBL012", SEVERITY_WARNING, "design", _
                    "Prefer a centralized debugging system (e.g. DEBUG_LOG macro) over scattered Print/Write statements."
            End If

            ' This tracker now supplies only the lexical debug-name policy.
            If InRoutine = 0 Then
                RoutineName = RoutineStartName(CodeUpper)

                If Len(RoutineName) <> 0 Then
                    InRoutine = -1
                    If RoutineLineHasEnd(CodeUpper) Then
                        InRoutine = 0
                        RoutineName = ""
                    End If
                End If
            Else
                If IsRoutineEnd(CodeUpper) Then


                    InRoutine = 0
                    RoutineName = ""
                End If
            End If
        End If

        If Len(CodeUpper) = 0 Then
        Else
            If StartsWithText(CodeUpper, "#") = 0 Then


            End If
        End If

        If Len(CodeUpper) <> 0 Then
            PreviousExecutableLine = RuleLineText
        End If
    Loop

    FblintRunSourceRuleChecks FilePath, Reader.CacheIndex
    If IsFreeBasicSource(FilePath) = 0 Then RunSourceCommentSpacingChecks FilePath, Reader.CacheIndex

    SourceReaderClose Reader

    If PendingVagueMarkerLine <> 0 Then
        AddFinding FilePath, PendingVagueMarkerLine, 1, "FBL006", _
            SEVERITY_WARNING, "maintenance", _
            "Maintenance marker should be resolved or tracked: " + _
            PendingVagueMarkerMessage

        AddFinding FilePath, PendingVagueMarkerLine, 1, "FBL011", _
            SEVERITY_WARNING, "maintenance", _
            "Maintenance marker has no actionable description."
    End If

    If FirstNonAsciiLine <> 0 And UnicodeSourceOptIn = 0 AndAlso _
       InStr(UCase(HeaderText), "#DEFINE UNICODE") = 0 AndAlso _
       InStr(UCase(HeaderText), "# DEFINE UNICODE") = 0 Then
        AddFinding FilePath, FirstNonAsciiLine, FirstNonAsciiColumn, "FBL004", _
            SEVERITY_WARNING, "portability", _
            "Non-ASCII source text requires matching compiler and editor encoding."
    End If

    If TabLineCount <> 0 And Options.StrictTabs <> 0 Then
        AddFinding FilePath, 0, 0, "FBL003", TabSeverity(), _
            "format", "File contains " + LTrim(Str(TabLineCount)) + _
            " tab character line(s)."
    End If

    If Options.Profile = "style" Then
        If MixedIndentCount <> 0 Then
            AddFinding FilePath, 0, 0, "FBL009", SEVERITY_WARNING, _
                "format", "File contains " + LTrim(Str(MixedIndentCount)) + _
                " mixed indentation line(s)."
        End If

    End If


    ' Selected screen operations and native paths own lock balance.

    CheckHeader FilePath, HeaderText, FirstLineIsBlockHeader
    CheckFooter FilePath, LastNonBlank, LineNumber
    CheckCopyrightNotice FilePath, SourceCacheIndex

    If LineNumber > LARGE_FILE_THRESHOLD And BannerCount = 0 And SimpleSectionHeadingCount < MIN_SECTION_HEADINGS_FOR_LARGE_FILE And _
       InStr(UCase(HeaderText), "GENERATED") = 0 AndAlso _
       PathLooksExternalIncludeBinding(FilePath) = 0 Then
        AddFinding FilePath, 1, 1, "FBL032", HeaderSeverity(), "documentation", _
            "Large file should be divided into sections using banners or headings."
    End If



    If IsFreeBasicSource(FilePath) <> 0 Then
        ConstantInitializeReporting
        RunSourceFileNamePolicyChecks FilePath
        TraceLog "parser checks: " + FilePath
        PhaseStartedAt = Timer
        RunParserBackedChecks FilePath
        TimingParserSeconds += ElapsedTimerSeconds(PhaseStartedAt)
        RunSourceCommentSpacingChecks FilePath, SourceCacheIndex
        RunDelimiterSpacingChecks FilePath, SourceCacheIndex
        RunSourceBlankLineChecks FilePath, SourceCacheIndex
        TraceLog "proposed checks: " + FilePath
        PhaseStartedAt = Timer
        RunProposedRuleChecks FilePath
        TimingProposedSeconds += ElapsedTimerSeconds(PhaseStartedAt)
        TraceLog "comprehensive checks: " + FilePath
        PhaseStartedAt = Timer
        RunComprehensiveRuleChecks FilePath
        RunRegisteredContextChecks FilePath
        FblintDiscardCompilerBooleanReplay
        FblintContextRuleCacheFinishFile FilePath
        ConstantFinishReporting
        TimingComprehensiveSeconds += ElapsedTimerSeconds(PhaseStartedAt)
        TraceLog "recurring problem checks: " + FilePath
        PhaseStartedAt = Timer
        RunRecurringRuleChecks FilePath
        TimingRecurringSeconds += ElapsedTimerSeconds(PhaseStartedAt)
        /'
            Layout diagnostics belong to the explicit style profile.  Strict
            review focuses on correctness, safety, and compatibility, while
            callers that are actively normalizing presentation select
            `--profile style` and receive the same focused layout findings.
        '/
        If Options.Profile = "style" OrElse _
           (SelectedRuleCount > 0 AndAlso _
            (RuleIsEnabled("FBL-NAME-001", "naming") OrElse _
             RuleIsEnabled("FBL-NAME-002", "naming") OrElse _
             RuleIsEnabled("FBL-NAME-003", "naming") OrElse _
             RuleIsEnabled("FBL-NAME-004", "naming") OrElse _
             RuleIsEnabled("FBL-NAME-005", "naming") OrElse _
             RuleIsEnabled("FBL-STYLE-003", "style"))) Then
            TraceLog "style layout checks: " + FilePath
            PhaseStartedAt = Timer
            RunStyleRuleChecks FilePath
            TimingStyleSeconds += ElapsedTimerSeconds(PhaseStartedAt)
        End If

        ReportUnusedSuppressions FilePath
        TraceLog "done checks: " + FilePath
    End If
End Sub

' -------------------------------------------------------------------------
' Output
' -------------------------------------------------------------------------

Dim Shared As Integer PrimaryOutputFileNumber
Dim Shared As Integer PrimaryOutputIsOpen

Function IntegerText(ByVal Value As LongInt) As String
    Return LTrim(Str(Value))
End Function

Function TextSummaryInteger(ByVal Value As LongInt) As String
    ' Preserve the sign column emitted by the original semicolon Print form.
    If Value >= 0 Then Return " " + IntegerText(Value)
    Return IntegerText(Value)
End Function

Function JsonEscapeSequence(ByVal ByteValue As Integer, _
    ByRef Ch As String, ByRef Slash As String) As String

    Select Case ByteValue
        Case 8
            Return Slash + "b"

        Case 9
            Return Slash + "t"

        Case 10
            Return Slash + "n"

        Case 12
            Return Slash + "f"

        Case 13
            Return Slash + "r"

        Case 34
            Return Slash + Chr(34)

        Case 92
            Return Slash + Slash

        Case 0 To 31
            Return Slash + "u00" + Right("0" + Hex(ByteValue), 2)
    End Select

    Return Ch
End Function

Function JsonEscape(ByRef TextIn As String) As String
    Dim As Integer ByteValue
    Dim As Integer I
    Dim As Integer OutputPosition
    Dim As LongInt OutputLength
    Dim As String Ch
    Dim As String EscapedText
    Dim As String Result
    Dim As String Slash

    Slash = Chr(92)

    For I = 1 To Len(TextIn)
        Ch = Mid(TextIn, I, 1)
        ByteValue = Asc(Ch)
        EscapedText = JsonEscapeSequence(ByteValue, Ch, Slash)
        OutputLength += Len(EscapedText)

        If OutputLength > FIX_MAX_STRING_LENGTH Then Return ""
    Next I

    If OutputLength = 0 Then Return ""

    Result = Space(CInt(OutputLength))
    OutputPosition = 1

    For I = 1 To Len(TextIn)
        Ch = Mid(TextIn, I, 1)
        ByteValue = Asc(Ch)
        EscapedText = JsonEscapeSequence(ByteValue, Ch, Slash)
        Mid(Result, OutputPosition, Len(EscapedText)) = EscapedText
        OutputPosition += Len(EscapedText)
    Next I

    Return Result
End Function

#Include Once "fb_linter_json_path.bi"

Function GithubEscapeMessage(ByRef TextIn As String) As String
    Dim As String Result

    Result = ReplaceAll(TextIn, "%", "%25")
    Result = ReplaceAll(Result, Chr(13), "%0D")
    Result = ReplaceAll(Result, Chr(10), "%0A")
    Return Result
End Function

Function GithubEscapeProperty(ByRef TextIn As String) As String
    Dim As String Result

    Result = GithubEscapeMessage(TextIn)
    Result = ReplaceAll(Result, ":", "%3A")
    Result = ReplaceAll(Result, ",", "%2C")
    Return Result
End Function

Function OpenPrimaryOutput() As Integer
    Dim As String OutputDirectory

    If Len(Options.OutputPath) = 0 Then Return -1

    If ReportPathConflictsWithSource(Options.OutputPath) Then
        Print "fb-linter: refusing to overwrite source with output file: "; _
            Options.OutputPath
        Return 0
    End If

    If Len(Options.CsvPath) <> 0 AndAlso _
       ComparablePath(Options.OutputPath) = ComparablePath(Options.CsvPath) Then
        Print "fb-linter: --output-file and --csv require different paths"
        Return 0
    End If

    OutputDirectory = ParentDirectory(Options.OutputPath)
    If Len(OutputDirectory) <> 0 Then EnsureDirectoryTree OutputDirectory

    PrimaryOutputFileNumber = FreeFile

    If Open(Options.OutputPath For Output As #PrimaryOutputFileNumber) <> 0 Then
        Print "fb-linter: could not write output file: "; Options.OutputPath
        Return 0
    End If

    PrimaryOutputIsOpen = -1
    ' The program entry point owns and closes this intentionally returned handle state. FB-LINTER: DISABLE-NEXT-LINE FBL-IO-004
    Return -1
End Function

Sub ClosePrimaryOutput()
    If PrimaryOutputIsOpen <> 0 Then
        Close #PrimaryOutputFileNumber
        PrimaryOutputIsOpen = 0
    End If
End Sub

Sub EmitPrimaryLine(ByRef LineText As String)
    If PrimaryOutputIsOpen <> 0 Then
        Print #PrimaryOutputFileNumber, LineText
    Else
        Print LineText
    End If
End Sub

#Include Once "fb_linter_semantic_status.bi"

Function FindingOutputLine(ByRef Finding As LintFinding) As String
    Dim As String AnnotationType
    Dim As String LineText
    Dim As String Quote

    Quote = Chr(34)

    Select Case Options.OutputFormat
        Case OUTPUT_FORMAT_JSONL
            Return "{" + Quote + "type" + Quote + ":" + Quote + _
                "finding" + Quote + "," + Quote + "path" + Quote + ":" + _
                Quote + JsonEscapePath(Finding.Path) + Quote + "," + Quote + _
                "line" + Quote + ":" + IntegerText(Finding.Line) + "," + _
                Quote + "column" + Quote + ":" + _
                IntegerText(Finding.Column) + "," + Quote + "severity" + _
                Quote + ":" + Quote + SeverityName(Finding.Severity) + Quote + _
                "," + Quote + "rule" + Quote + ":" + Quote + _
                JsonEscape(Finding.RuleId) + Quote + "," + Quote + _
                "category" + Quote + ":" + Quote + _
                JsonEscape(Finding.Category) + Quote + "," + Quote + _
                "message" + Quote + ":" + Quote + _
                JsonEscape(Finding.Message) + Quote + "}"

        Case OUTPUT_FORMAT_GITHUB
            Select Case Finding.Severity
                Case FBLINT_SEVERITY_ERROR
                    AnnotationType = "error"

                Case SEVERITY_WARNING
                    AnnotationType = "warning"

                Case Else
                    AnnotationType = "notice"
            End Select

            LineText = "::" + AnnotationType + " file=" + _
                GithubEscapeProperty(Finding.Path)

            If Finding.Line > 0 Then
                LineText += ",line=" + IntegerText(Finding.Line)
                If Finding.Column > 0 Then _
                    LineText += ",col=" + IntegerText(Finding.Column)
            End If

            LineText += ",title=" + GithubEscapeProperty(Finding.RuleId + _
                " [" + Finding.Category + "]") + "::" + _
                GithubEscapeMessage(Finding.Message)
            Return LineText
    End Select

    Return Finding.Path + "(" + IntegerText(Finding.Line) + "," + _
        IntegerText(Finding.Column) + "): " + _
        SeverityName(Finding.Severity) + " " + Finding.RuleId + " [" + _
        Finding.Category + "] " + Finding.Message
End Function

Function FixOutputLine(ByRef FixReport As SourceFixReport) As String
    Dim As String ActionText
    Dim As String Quote

    Quote = Chr(34)
    ActionText = IIf(FixReport.Applied, "applied", "planned")

    Select Case Options.OutputFormat
        Case OUTPUT_FORMAT_JSONL
            Return "{" + Quote + "type" + Quote + ":" + Quote + "fix" + _
                Quote + "," + Quote + "path" + Quote + ":" + Quote + _
                JsonEscapePath(FixReport.Path) + Quote + "," + Quote + "line" + _
                Quote + ":" + IntegerText(FixReport.LineNumber) + "," + _
                Quote + "column" + Quote + ":" + _
                IntegerText(FixReport.StartColumn) + "," + Quote + _
                "remove_length" + Quote + ":" + _
                IntegerText(FixReport.RemoveLength) + "," + Quote + _
                "replacement" + Quote + ":" + Quote + _
                JsonEscape(FixReport.ReplacementText) + Quote + "," + Quote + _
                "rule" + Quote + ":" + Quote + _
                JsonEscape(FixReport.RuleId) + Quote + "," + Quote + _
                "applicability" + Quote + ":" + Quote + _
                FixReport.Applicability + Quote + "," + Quote + "fix_type" + _
                Quote + ":" + Quote + FixReport.FixType + Quote + "," + _
                Quote + "status" + Quote + ":" + Quote + ActionText + _
                Quote + "}"

        Case OUTPUT_FORMAT_GITHUB
            Return "::notice file=" + GithubEscapeProperty(FixReport.Path) + _
                ",line=" + IntegerText(FixReport.LineNumber) + ",col=" + _
                IntegerText(FixReport.StartColumn) + ",title=" + _
                GithubEscapeProperty(FixReport.RuleId + " safe " + _
                    FixReport.FixType + " fix") + "::" + _
                GithubEscapeMessage(ActionText + " repair; remove " + _
                    IntegerText(FixReport.RemoveLength) + " byte(s); replacement=" + _
                    Quote + JsonEscape(FixReport.ReplacementText) + Quote)
    End Select

    Return FixReport.Path + "(" + IntegerText(FixReport.LineNumber) + "," + _
        IntegerText(FixReport.StartColumn) + "): fix " + _
        FixReport.RuleId + " [" + FixReport.Applicability + "/" + _
        FixReport.FixType + "] " + ActionText + " remove=" + _
        IntegerText(FixReport.RemoveLength) + " replacement=" + Quote + _
        JsonEscape(FixReport.ReplacementText) + Quote
End Function

Sub PrintFindings()
    Dim As Integer I

    If Options.Quiet <> 0 Then
        Exit Sub
    End If

    For I = 0 To FindingCount - 1
        EmitPrimaryLine FindingOutputLine(Findings(I))
    Next I
End Sub

Sub PrintFixReports()
    Dim As Integer I

    If Options.Quiet <> 0 OrElse Options.ShowFixes = 0 Then Exit Sub

    For I = 0 To SourceFixReportCount - 1
        EmitPrimaryLine FixOutputLine(SourceFixReports(I))
    Next I
End Sub

Function WriteCsvReport(ByRef CsvPath As String) As Integer
    Dim As Integer FileNumber
    Dim As Integer I
    Dim As String ReportDirectory

    If Len(CsvPath) = 0 Then
        Return -1
    End If

    If ReportPathConflictsWithSource(CsvPath) Then
        Print "fb-linter: refusing to overwrite source with CSV report: "; CsvPath
        Return 0
    End If

    ReportDirectory = ParentDirectory(CsvPath)
    If Len(ReportDirectory) <> 0 Then
        EnsureDirectoryTree ReportDirectory
    End If

    FileNumber = FreeFile

    If Open(CsvPath For Output As #FileNumber) <> 0 Then
        Print "fb-linter: could not write CSV report: "; CsvPath
        Return 0
    End If

    Print #FileNumber, "path,line,column,severity,rule,category,message"

    For I = 0 To FindingCount - 1
        Print #FileNumber, CsvEscape(Findings(I).Path); ","; _
            Str(Findings(I).Line); ","; _
            Str(Findings(I).Column); ","; _
            CsvEscape(SeverityName(Findings(I).Severity)); ","; _
            CsvEscape(Findings(I).RuleId); ","; _
            CsvEscape(Findings(I).Category); ","; _
            CsvEscape(Findings(I).Message)
    Next I

    Close #FileNumber
    Return -1
End Function

Sub PrintSummary()
    Dim As Integer I
    Dim As Integer ErrorCount
    Dim As Integer WarningCount
    Dim As Integer InfoCount

    ErrorCount = 0
    WarningCount = 0
    InfoCount = 0

    For I = 0 To FindingCount - 1
        Select Case Findings(I).Severity
            Case FBLINT_SEVERITY_ERROR
                ErrorCount += 1

            Case SEVERITY_WARNING
                WarningCount += 1

            Case Else
                InfoCount += 1
        End Select
    Next I

    Dim As String LineText
    Dim As String Quote

    Quote = Chr(34)

    If Options.OutputFormat = OUTPUT_FORMAT_JSONL Then
        LineText = "{" + Quote + "type" + Quote + ":" + Quote + _
            "summary" + Quote + "," + Quote + "files" + Quote + ":" + _
            IntegerText(SourcePathCount) + "," + Quote + "fixed_files" + _
            Quote + ":" + IntegerText(FixedSourceFileCount) + "," + Quote + _
            "applied_fixes" + Quote + ":" + _
            IntegerText(AppliedSourceFixCount) + "," + Quote + _
            "planned_files" + Quote + ":" + _
            IntegerText(PlannedSourceFileCount) + "," + Quote + _
            "planned_fixes" + Quote + ":" + _
            IntegerText(PlannedSourceFixCount) + "," + Quote + "errors" + _
            Quote + ":" + IntegerText(ErrorCount) + "," + Quote + _
            "warnings" + Quote + ":" + IntegerText(WarningCount) + "," + _
            Quote + "info" + Quote + ":" + IntegerText(InfoCount) + "}"
    ElseIf Options.FixSources <> 0 Then
        LineText = "FB-LINTER SUMMARY files=" + _
            TextSummaryInteger(SourcePathCount) + " fixed_files=" + _
            TextSummaryInteger(FixedSourceFileCount) + " fixes=" + _
            TextSummaryInteger(AppliedSourceFixCount) + " errors=" + _
            TextSummaryInteger(ErrorCount) + " warnings=" + _
            TextSummaryInteger(WarningCount) + " info=" + _
            TextSummaryInteger(InfoCount)
    ElseIf Options.FixDryRun <> 0 Then
        LineText = "FB-LINTER SUMMARY files=" + _
            TextSummaryInteger(SourcePathCount) + " planned_files=" + _
            TextSummaryInteger(PlannedSourceFileCount) + " planned_fixes=" + _
            TextSummaryInteger(PlannedSourceFixCount) + " errors=" + _
            TextSummaryInteger(ErrorCount) + " warnings=" + _
            TextSummaryInteger(WarningCount) + " info=" + _
            TextSummaryInteger(InfoCount)
    Else
        LineText = "FB-LINTER SUMMARY files=" + _
            TextSummaryInteger(SourcePathCount) + " errors=" + _
            TextSummaryInteger(ErrorCount) + " warnings=" + _
            TextSummaryInteger(WarningCount) + " info=" + _
            TextSummaryInteger(InfoCount)
    End If

    FblintAppendSemanticSummary LineText
    EmitPrimaryLine LineText
End Sub

Sub PrintTimings()
    Dim As String LineText
    Dim As String Quote
    Dim As LongInt TotalMilliseconds

    If Options.ShowTimings = 0 Then Exit Sub

    Quote = Chr(34)
    TotalMilliseconds = CLng(ElapsedTimerSeconds(TimingStartedAt) * 1000.0)

    If Options.OutputFormat = OUTPUT_FORMAT_JSONL Then
        LineText = "{" + Quote + "type" + Quote + ":" + Quote + _
            "timings" + Quote + "," + Quote + "unit" + Quote + ":" + _
            Quote + "milliseconds" + Quote + "," + Quote + "config" + _
            Quote + ":" + IntegerText(CLng(TimingConfigSeconds * 1000.0)) + _
            "," + Quote + "fix" + Quote + ":" + _
            IntegerText(CLng(TimingFixSeconds * 1000.0)) + "," + Quote + _
            "project_index" + Quote + ":" + _
            IntegerText(CLng(TimingProjectIndexSeconds * 1000.0)) + "," + _
            Quote + "semantic_call_cache_hits" + Quote + ":" + _
            IntegerText(SemanticCallCacheHits) + "," + Quote + _
            "semantic_call_cache_builds" + Quote + ":" + _
            IntegerText(SemanticCallCacheBuilds) + "," + Quote + _
            "semantic_call_cache_bytes" + Quote + ":" + _
            IntegerText(SemanticCallCacheBytes) + "," + _
            Quote + "main_scan" + Quote + ":" + _
            IntegerText(CLng(TimingMainScanSeconds * 1000.0)) + "," + Quote + _
            "semantic" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticSeconds * 1000.0)) + "," + Quote + _
            "semantic_full_model" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticFullModelSeconds * 1000.0)) + "," + Quote + _
            "semantic_source_replay" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticSourceReplaySeconds * 1000.0)) + "," + Quote + _
            "semantic_schema_load" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticSchemaLoadSeconds * 1000.0)) + "," + Quote + _
            "semantic_tokenize" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticTokenizeSeconds * 1000.0)) + "," + Quote + _
            "semantic_schema_graph" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticSchemaGraphSeconds * 1000.0)) + "," + Quote + _
            "semantic_identity" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticIdentitySeconds * 1000.0)) + "," + Quote + _
            "semantic_core_import" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticCoreImportSeconds * 1000.0)) + "," + Quote + _
            "semantic_post_index" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticPostIndexSeconds * 1000.0)) + "," + Quote + _
            "semantic_graph_references" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticGraphReferencesSeconds * 1000.0)) + "," + Quote + _
            "semantic_graph_nodes" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticGraphNodesSeconds * 1000.0)) + "," + Quote + _
            "semantic_graph_flow" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticGraphFlowSeconds * 1000.0)) + "," + Quote + _
            "semantic_model_bytes" + Quote + ":" + _
            IntegerText(FblintSemanticModelBytes) + "," + Quote + _
            "semantic_disk_cache_hits" + Quote + ":" + _
            IntegerText(SemanticDiskCacheHits) + "," + Quote + _
            "semantic_disk_cache_misses" + Quote + ":" + _
            IntegerText(SemanticDiskCacheMisses) + "," + Quote + _
            "semantic_disk_cache_stores" + Quote + ":" + _
            IntegerText(SemanticDiskCacheStores) + "," + Quote + _
            "semantic_compiler_runs" + Quote + ":" + _
            IntegerText(SemanticCompilerRuns) + "," + Quote + _
            "semantic_scan_cache_hits" + Quote + ":" + _
            IntegerText(ScanCacheHits) + "," + Quote + _
            "semantic_scan_cache_stores" + Quote + ":" + _
            IntegerText(ScanCacheStores) + "," + Quote + _
            "semantic_cache_source_hashes" + Quote + ":" + _
            IntegerText(SemanticCacheSourceHashes) + "," + Quote + _
            "semantic_model_max_bytes" + Quote + ":" + _
            IntegerText(FblintSemanticMaximumModelBytes) + "," + Quote + _
            "semantic_token_rows" + Quote + ":" + _
            IntegerText(Schema27TokenizedRowTotal) + "," + Quote + _
            "semantic_token_fallback_rows" + Quote + ":" + _
            IntegerText(Schema27TokenFallbackRowTotal) + "," + Quote + _
            "semantic_token_peak_bytes" + Quote + ":" + _
            IntegerText(Schema27TokenPeakBytes) + "," + Quote + _
            "semantic_token_models" + Quote + ":" + _
            IntegerText(Schema27TokenizedModelTotal) + "," + Quote + _
            "semantic_frozen_rows" + Quote + ":" + _
            IntegerText(Schema27FrozenRowTotal) + "," + Quote + _
            "parser" + Quote + ":" + _
            IntegerText(CLng(TimingParserSeconds * 1000.0)) + "," + Quote + _
            "proposed" + Quote + ":" + _
            IntegerText(CLng(TimingProposedSeconds * 1000.0)) + "," + Quote + _
            "comprehensive" + Quote + ":" + _
            IntegerText(CLng(TimingComprehensiveSeconds * 1000.0)) + "," + _
            Quote + "recurring" + Quote + ":" + _
            IntegerText(CLng(TimingRecurringSeconds * 1000.0)) + "," + Quote + _
            "style" + Quote + ":" + _
            IntegerText(CLng(TimingStyleSeconds * 1000.0)) + "," + Quote + _
            "source_rules" + Quote + ":" + _
            IntegerText(CLng(TimingSourceRuleSeconds * 1000.0)) + "," + Quote + _
            "context_rules" + Quote + ":" + _
            IntegerText(CLng(TimingContextRuleSeconds * 1000.0)) + "," + Quote + _
            "context_replay" + Quote + ":" + _
            IntegerText(CLng(TimingContextReplaySeconds * 1000.0)) + "," + Quote + _
            "jobs" + Quote + ":" + IntegerText(Options.Jobs) + "," + Quote + _
            "source_worker_batches" + Quote + ":" + _
            IntegerText(SourceRuleWorkerBatchCount) + "," + Quote + _
            "source_worker_tasks" + Quote + ":" + _
            IntegerText(SourceRuleWorkerTaskCount) + "," + Quote + _
            "source_worker_findings" + Quote + ":" + _
            IntegerText(SourceRuleWorkerFindingCount) + "," + Quote + _
            "source_worker_fallbacks" + Quote + ":" + _
            IntegerText(SourceRuleWorkerFallbackCount) + "," + Quote + _
            "source_worker_overflows" + Quote + ":" + _
            IntegerText(SourceRuleWorkerOverflowCount) + "," + Quote + _
            "source_worker" + Quote + ":" + _
            IntegerText(CLng(TimingSourceRuleWorkerSeconds * 1000.0)) + "," + Quote + _
            "source_worker_overlap" + Quote + ":" + _
            IntegerText(CLng(TimingSourceRuleOverlapSeconds * 1000.0)) + "," + Quote + _
            "source_worker_wait" + Quote + ":" + _
            IntegerText(CLng(TimingSourceRuleWaitSeconds * 1000.0)) + "," + Quote + _
            "semantic_prefetch_tasks" + Quote + ":" + _
            IntegerText(SemanticPrefetchWorkerTaskCount) + "," + Quote + _
            "semantic_prefetch_hits" + Quote + ":" + _
            IntegerText(SemanticPrefetchWorkerHitCount) + "," + Quote + _
            "semantic_prefetch_fallbacks" + Quote + ":" + _
            IntegerText(SemanticPrefetchWorkerFallbackCount) + "," + Quote + _
            "semantic_prefetch_discards" + Quote + ":" + _
            IntegerText(SemanticPrefetchWorkerDiscardCount) + "," + Quote + _
            "semantic_prefetch_large_skips" + Quote + ":" + _
            IntegerText(SemanticPrefetchLargeModelSkipCount) + "," + Quote + _
            "semantic_prefetch_worker" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticPrefetchWorkerSeconds * 1000.0)) + _
            "," + Quote + "semantic_prefetch_overlap" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticPrefetchOverlapSeconds * 1000.0)) + _
            "," + Quote + "semantic_prefetch_wait" + Quote + ":" + _
            IntegerText(CLng(TimingSemanticPrefetchWaitSeconds * 1000.0)) + _
            "," + Quote + _
            "boolean_worker_tasks" + Quote + ":" + _
            IntegerText(BooleanReplayWorkerTaskCount) + "," + Quote + _
            "boolean_worker_fallbacks" + Quote + ":" + _
            IntegerText(BooleanReplayWorkerFallbackCount) + "," + Quote + _
            "boolean_worker_discards" + Quote + ":" + _
            IntegerText(BooleanReplayWorkerDiscardCount) + "," + Quote + _
            "boolean_worker" + Quote + ":" + _
            IntegerText(CLng(TimingBooleanReplayWorkerSeconds * 1000.0)) + "," + Quote + _
            "boolean_worker_overlap" + Quote + ":" + _
            IntegerText(CLng(TimingBooleanReplayOverlapSeconds * 1000.0)) + "," + Quote + _
            "boolean_worker_wait" + Quote + ":" + _
            IntegerText(CLng(TimingBooleanReplayWaitSeconds * 1000.0)) + "," + Quote + _
            "context_cache_builds" + Quote + ":" + _
            IntegerText(ContextRuleCacheBuildCount) + "," + Quote + _
            "context_cache_hits" + Quote + ":" + _
            IntegerText(ContextRuleCacheHitCount) + "," + Quote + _
            "context_cache_findings" + Quote + ":" + _
            IntegerText(ContextRuleCacheStoredFindingTotal) + "," + Quote + _
            "context_cache_overflows" + Quote + ":" + _
            IntegerText(ContextRuleCacheOverflowCount) + "," + Quote + _
            "semantic_core_cache_builds" + Quote + ":" + _
            IntegerText(Schema27ProjectedCoreBuildCount) + "," + Quote + _
            "semantic_core_cache_hits" + Quote + ":" + _
            IntegerText(Schema27ProjectedCoreHitCount) + "," + Quote + _
            "semantic_core_cache_bytes" + Quote + ":" + _
            IntegerText(Schema27ProjectedCoreUsed) + "," + Quote + _
            "source_cache_misses" + Quote + ":" + _
            IntegerText(SourceCacheMissCount) + "," + Quote + _
            "source_cache_hits" + Quote + ":" + _
            IntegerText(SourceCacheHitCount) + "," + Quote + _
            "total" + Quote + ":" + IntegerText(TotalMilliseconds) + "}"
    Else
        LineText = "FB-LINTER TIMINGS unit=ms config=" + _
            IntegerText(CLng(TimingConfigSeconds * 1000.0)) + " fix=" + _
            IntegerText(CLng(TimingFixSeconds * 1000.0)) + _
            " project_index=" + _
            IntegerText(CLng(TimingProjectIndexSeconds * 1000.0)) + _
            " main_scan=" + _
            IntegerText(CLng(TimingMainScanSeconds * 1000.0)) + _
            " semantic=" + _
            IntegerText(CLng(TimingSemanticSeconds * 1000.0)) + _
            " semantic_full_model=" + _
            IntegerText(CLng(TimingSemanticFullModelSeconds * 1000.0)) + _
            " semantic_source_replay=" + _
            IntegerText(CLng(TimingSemanticSourceReplaySeconds * 1000.0)) + _
            " semantic_schema_load=" + _
            IntegerText(CLng(TimingSemanticSchemaLoadSeconds * 1000.0)) + _
            " semantic_tokenize=" + _
            IntegerText(CLng(TimingSemanticTokenizeSeconds * 1000.0)) + _
            " semantic_schema_graph=" + _
            IntegerText(CLng(TimingSemanticSchemaGraphSeconds * 1000.0)) + _
            " semantic_identity=" + _
            IntegerText(CLng(TimingSemanticIdentitySeconds * 1000.0)) + _
            " semantic_core_import=" + _
            IntegerText(CLng(TimingSemanticCoreImportSeconds * 1000.0)) + _
            " semantic_post_index=" + _
            IntegerText(CLng(TimingSemanticPostIndexSeconds * 1000.0)) + _
            " semantic_graph_references=" + _
            IntegerText(CLng(TimingSemanticGraphReferencesSeconds * 1000.0)) + _
            " semantic_graph_nodes=" + _
            IntegerText(CLng(TimingSemanticGraphNodesSeconds * 1000.0)) + _
            " semantic_graph_flow=" + _
            IntegerText(CLng(TimingSemanticGraphFlowSeconds * 1000.0)) + _
            " semantic_call_cache_hits=" + IntegerText(SemanticCallCacheHits) + _
            " semantic_call_cache_builds=" + IntegerText(SemanticCallCacheBuilds) + _
            " semantic_call_cache_bytes=" + IntegerText(SemanticCallCacheBytes) + _
            " semantic_model_bytes=" + _
            IntegerText(FblintSemanticModelBytes) + _
            " semantic_disk_cache_hits=" + IntegerText(SemanticDiskCacheHits) + _
            " semantic_disk_cache_misses=" + IntegerText(SemanticDiskCacheMisses) + _
            " semantic_disk_cache_stores=" + IntegerText(SemanticDiskCacheStores) + _
            " semantic_compiler_runs=" + IntegerText(SemanticCompilerRuns) + _
            " semantic_scan_cache_hits=" + IntegerText(ScanCacheHits) + _
            " semantic_scan_cache_stores=" + IntegerText(ScanCacheStores) + _
            " semantic_cache_source_hashes=" + IntegerText(SemanticCacheSourceHashes) + _
            " semantic_model_max_bytes=" + _
            IntegerText(FblintSemanticMaximumModelBytes) + _
            " semantic_token_rows=" + _
            IntegerText(Schema27TokenizedRowTotal) + _
            " semantic_token_fallback_rows=" + _
            IntegerText(Schema27TokenFallbackRowTotal) + _
            " semantic_token_peak_bytes=" + _
            IntegerText(Schema27TokenPeakBytes) + _
            " semantic_token_models=" + _
            IntegerText(Schema27TokenizedModelTotal) + _
            " semantic_frozen_rows=" + _
            IntegerText(Schema27FrozenRowTotal) + _
            " parser=" + IntegerText(CLng(TimingParserSeconds * 1000.0)) + _
            " proposed=" + IntegerText(CLng(TimingProposedSeconds * 1000.0)) + _
            " comprehensive=" + _
            IntegerText(CLng(TimingComprehensiveSeconds * 1000.0)) + _
            " recurring=" + _
            IntegerText(CLng(TimingRecurringSeconds * 1000.0)) + _
            " style=" + IntegerText(CLng(TimingStyleSeconds * 1000.0)) + _
            " source_rules=" + _
            IntegerText(CLng(TimingSourceRuleSeconds * 1000.0)) + _
            " context_rules=" + _
            IntegerText(CLng(TimingContextRuleSeconds * 1000.0)) + _
            " context_replay=" + _
            IntegerText(CLng(TimingContextReplaySeconds * 1000.0)) + _
            " jobs=" + IntegerText(Options.Jobs) + _
            " source_worker_batches=" + _
            IntegerText(SourceRuleWorkerBatchCount) + _
            " source_worker_tasks=" + IntegerText(SourceRuleWorkerTaskCount) + _
            " source_worker_findings=" + _
            IntegerText(SourceRuleWorkerFindingCount) + _
            " source_worker_fallbacks=" + _
            IntegerText(SourceRuleWorkerFallbackCount) + _
            " source_worker_overflows=" + _
            IntegerText(SourceRuleWorkerOverflowCount) + _
            " source_worker=" + _
            IntegerText(CLng(TimingSourceRuleWorkerSeconds * 1000.0)) + _
            " source_worker_overlap=" + _
            IntegerText(CLng(TimingSourceRuleOverlapSeconds * 1000.0)) + _
            " source_worker_wait=" + _
            IntegerText(CLng(TimingSourceRuleWaitSeconds * 1000.0)) + _
            " semantic_prefetch_tasks=" + _
            IntegerText(SemanticPrefetchWorkerTaskCount) + _
            " semantic_prefetch_hits=" + _
            IntegerText(SemanticPrefetchWorkerHitCount) + _
            " semantic_prefetch_fallbacks=" + _
            IntegerText(SemanticPrefetchWorkerFallbackCount) + _
            " semantic_prefetch_discards=" + _
            IntegerText(SemanticPrefetchWorkerDiscardCount) + _
            " semantic_prefetch_large_skips=" + _
            IntegerText(SemanticPrefetchLargeModelSkipCount) + _
            " semantic_prefetch_worker=" + _
            IntegerText(CLng(TimingSemanticPrefetchWorkerSeconds * 1000.0)) + _
            " semantic_prefetch_overlap=" + _
            IntegerText(CLng(TimingSemanticPrefetchOverlapSeconds * 1000.0)) + _
            " semantic_prefetch_wait=" + _
            IntegerText(CLng(TimingSemanticPrefetchWaitSeconds * 1000.0)) + _
            " boolean_worker_tasks=" + IntegerText(BooleanReplayWorkerTaskCount) + _
            " boolean_worker_fallbacks=" + IntegerText(BooleanReplayWorkerFallbackCount) + _
            " boolean_worker_discards=" + IntegerText(BooleanReplayWorkerDiscardCount) + _
            " boolean_worker=" + _
            IntegerText(CLng(TimingBooleanReplayWorkerSeconds * 1000.0)) + _
            " boolean_worker_overlap=" + _
            IntegerText(CLng(TimingBooleanReplayOverlapSeconds * 1000.0)) + _
            " boolean_worker_wait=" + _
            IntegerText(CLng(TimingBooleanReplayWaitSeconds * 1000.0)) + _
            " context_cache_builds=" + IntegerText(ContextRuleCacheBuildCount) + _
            " context_cache_hits=" + IntegerText(ContextRuleCacheHitCount) + _
            " context_cache_findings=" + IntegerText(ContextRuleCacheStoredFindingTotal) + _
            " context_cache_overflows=" + IntegerText(ContextRuleCacheOverflowCount) + _
            " semantic_core_cache_builds=" + _
            IntegerText(Schema27ProjectedCoreBuildCount) + _
            " semantic_core_cache_hits=" + _
            IntegerText(Schema27ProjectedCoreHitCount) + _
            " semantic_core_cache_bytes=" + _
            IntegerText(Schema27ProjectedCoreUsed) + _
            " source_cache_misses=" + IntegerText(SourceCacheMissCount) + _
            " source_cache_hits=" + IntegerText(SourceCacheHitCount) + _
            " total=" + IntegerText(TotalMilliseconds)
    End If

    EmitPrimaryLine LineText
End Sub

Function EffectiveFailureCount() As Integer
    Dim As Integer I
    Dim As Integer Result
    Dim As Integer WarningCount

    Result = 0

    For I = 0 To FindingCount - 1
        If Findings(I).Severity = FBLINT_SEVERITY_ERROR Then
            Result += 1
        ElseIf (Findings(I).Severity = SEVERITY_WARNING) And _
               (Options.FailOnWarning <> 0) Then
            Result += 1
        End If

        If Findings(I).Severity = SEVERITY_WARNING Then WarningCount += 1
    Next I

    If Options.MaxWarnings >= 0 AndAlso _
       WarningCount > Options.MaxWarnings Then
        Result += 1
    End If

    Return Result
End Function

' -------------------------------------------------------------------------
' Command line
' -------------------------------------------------------------------------

Function ArgumentLooksLikeOption(ByRef ArgText As String) As Integer
    If Len(ArgText) >= 2 Then
        If Left(ArgText, 2) = "--" Then Return -1
    End If

    If Len(ArgText) >= 2 Then
        If Left(ArgText, 1) = "-" Then Return -1
    End If

    Return 0
End Function

Function RequiredOptionValue(ByVal ArgIndex As Integer, _
    ByRef OptionName As String, ByRef ValueDescription As String) As String

    Dim As String ValueText

    ValueText = Command(ArgIndex + 1)

    If Len(ValueText) = 0 Or ArgumentLooksLikeOption(ValueText) Then
        Print "fb-linter: "; OptionName; " requires "; ValueDescription
        End 2
    End If

    Return ValueText
End Function

Function ParsePositiveIntegerOption(ByRef OptionName As String, _
    ByRef ValueText As String) As Integer

    Dim As LongInt Result
    Dim As Integer I
    Dim As Integer Digit
    Dim As String Ch

    If Len(ValueText) = 0 Then
        Print "fb-linter: "; OptionName; " requires a positive integer"
        End 2
    End If

    Result = 0

    For I = 1 To Len(ValueText)
        Ch = Mid(ValueText, I, 1)

        If Ch < "0" Or Ch > "9" Then
            Print "fb-linter: "; OptionName; " requires a positive integer: "; _
                ValueText
            End 2
        End If

        Digit = Asc(Ch) - Asc("0")
        Result = (Result * DECIMAL_RADIX) + Digit

        '
        ' One million is far above the practical lint thresholds supported by
        ' this command line, and keeps accidental huge values from overflowing
        ' the Integer fields used by the scanner.
        '
        If Result > 1000000 Then
            Print "fb-linter: "; OptionName; " value is too large: "; ValueText
            End 2
        End If
    Next I

    If Result <= 0 Then
        Print "fb-linter: "; OptionName; " requires a positive integer: "; _
            ValueText
        End 2
    End If

    Return CInt(Result)
End Function

Function TargetNameIsKnown(ByRef TargetText As String) As Integer
    Select Case TargetText
        Case "windows", "linux", "embedded", "nuttx", "js", "android", _
             "dos", "wii", "xbox", "haiku", "bsd", "cygwin"
            Return -1
    End Select

    Return 0
End Function

Sub ApplyTarget(ByRef TargetText As String)
    Options.Target = LCase(Trim(TargetText))

    If TargetNameIsKnown(Options.Target) = 0 Then
        Print "fb-linter: unknown target "; Options.Target
        End 2
    End If

    If Options.Target = "embedded" Then
        Options.EnableEmbedded = -1
        Options.EnablePortable = -1
    End If
End Sub

Sub ApplyProfile(ByRef ProfileText As String)
    Options.Profile = LCase(Trim(ProfileText))
    Options.EnablePortable = 0
    Options.EnableEmbedded = 0
    Options.EnableQbCompat = 0
    Options.EnableLibrary = 0
    Options.EnableStrict = 0

    Select Case Options.Profile
        Case "strict"
            Options.EnableStrict = -1

        Case "portable"
            Options.EnablePortable = -1

        Case "qb-compat"
            Options.EnableQbCompat = -1

        Case "embedded"
            Options.EnableEmbedded = -1
            Options.EnablePortable = -1

            If Options.Target = "windows" Then
                Options.Target = "embedded"
            End If

        Case "library"
            Options.EnableLibrary = -1

        Case "style"
            Options.EnableStrict = 0

        Case Else
            Print "fb-linter: unknown profile "; Options.Profile
            End 2
    End Select
End Sub

Sub InitializeOptions()
    Options.Quiet = 0
    Options.FixSources = 0
    Options.FixDryRun = 0
    Options.ShowFixes = 0
    Options.UnsafeFixes = 0
    Options.FixType = "all"
    Options.CsvPath = ""
    Options.OutputFormat = OUTPUT_FORMAT_TEXT
    Options.OutputPath = ""
#Ifdef __FB_DOS__
    Options.Target = "dos"
#ElseIf Defined(__FB_HAIKU__)
    Options.Target = "haiku"
#ElseIf Defined(__FB_LINUX__)
    Options.Target = "linux"
#ElseIf Defined(__FB_FREEBSD__) Or Defined(__FB_OPENBSD__) Or Defined(__FB_NETBSD__) Or Defined(__FB_DRAGONFLY__)
    Options.Target = "bsd"
#Else
    Options.Target = "windows"
#EndIf
    Options.Profile = "strict"
    FblintInitializeProduct
    Options.Engine = ProductDefaultEngine
    Options.FailOnWarning = 0
    Options.MaxWarnings = -1
    Options.HonorSuppressions = -1
    Options.SuppressionOptionSeen = 0
    Options.ReportUnusedSuppressions = 0
    Options.StrictHeaders = 0
    Options.StrictTabs = 0
    Options.ShowSettings = 0
    Options.ShowTimings = 0
    Options.CheckProfile = 0
    Options.SemanticCallCache = -1
    Options.Progress = 0
#If __FB_MT__ <> 0
    Options.Jobs = DEFAULT_LINTER_JOBS
#Else
    Options.Jobs = 1
#EndIf
    Options.ListRules = 0
    Options.ListChecks = 0
    Options.ExplainRule = ""
    Options.StdinMode = 0
    Options.StdinFilename = ""
    Options.ConfigPath = ""
    Options.CompilerPath = ""
    Options.SemanticRoot = ""
    Options.SemanticBundle = ""
    Options.CompilerIncludes = ""
    Options.CompilerDefines = ""
    Options.CompilerTarget = ""
    Options.CompilerBackend = ""
    Options.CompilerMain = ""
    Options.CompilerPrefix = ""
    Options.CompilerErrorCheck = 0
    Options.CompilerMultithreaded = 0
    Options.CompilerLink = 0
    Options.CompilerObjects = ""
    Options.CompilerLibraries = ""
    Options.CompilerLibraryPaths = ""
    Options.SemanticAnalysis = -1
    Options.AssertionMutableInputsOnly = 0
    Options.AllowModuloComparisonToZero = -1
    Options.EnumAllowZeroFirst = -1
    Options.EnumAllowSequential = -1
    Options.EnumAllowReferences = 0
    Options.CheckImplicitWideningCasts = 0
    Options.ContextRuleCache = -1
    Options.SemanticCoreCache = -1
    Options.SemanticDiskCache = -1
    Options.SemanticResultCache = -1
    Options.SemanticCachePath = ""
    Options.RequireSemantic = 0
    Options.ShowSemantic = 0
    Options.NoConfig = 0
    Options.IndentWidth = DEFAULT_INDENT_WIDTH
    Options.AutoIndentWidth = 0
    Options.EnablePortable = 0
    Options.EnableEmbedded = 0
    Options.EnableQbCompat = 0
    Options.EnableLibrary = 0
    Options.EnableStrict = -1
    Options.MaxLineLength = DEFAULT_MAX_LINE_LENGTH
    Options.MaxRoutineLength = DEFAULT_MAX_ROUTINE_LENGTH
    Options.MaxDisplayLineLength = 88
    Options.MaxDocLineLength = 0
    Options.LineTabWidth = 4
    Options.IgnoreLongLines = SOURCE_LENGTH_DEFAULT_IGNORE
    Options.IgnorePatternInLongLines = ""
    Options.IgnoreOverlongTaskComments = 0
    Options.LineLengthTaskTags = "TODO,FIXME,XXX"
    Options.ExpectedLineEnding = "any"
    Options.MaxModuleLines = DEFAULT_MAX_MODULE_LINES
    Options.MaxRoutineComplexity = DEFAULT_MAX_ROUTINE_COMPLEXITY
    Options.MaxTypeComplexity = DEFAULT_MAX_TYPE_COMPLEXITY
    Options.MaxReturns = DEFAULT_MAX_RETURNS
    Options.MaxStatements = DEFAULT_MAX_STATEMENTS
    Options.DuplicateCodeMinStatements = DEFAULT_MIN_DUPLICATE_STATEMENTS
    Options.MaxBranches = DEFAULT_MAX_BRANCHES
    Options.MaxRoutineNesting = DEFAULT_MAX_ROUTINE_NESTING
    Options.MaxCaseFanout = DEFAULT_MAX_CASE_FANOUT
    Options.MaxProcedureParameters = DEFAULT_MAX_PROCEDURE_PARAMETERS
    Options.MaxProcedureLocals = DEFAULT_MAX_PROCEDURE_LOCALS
    Options.MaxArguments = DEFAULT_MAX_ARGUMENTS
    Options.MaxPositionalArguments = DEFAULT_MAX_POSITIONAL_ARGUMENTS
    Options.MaxProcedureBindings = DEFAULT_MAX_PROCEDURE_BINDINGS
    Options.IgnoredArgumentNames = "^(_.*|ignored_|unused_)"
    Options.MaxBooleanExpressions = DEFAULT_MAX_BOOLEAN_EXPRESSIONS
    Options.MaxBooleanParameters = DEFAULT_MAX_BOOLEAN_PARAMETERS
    Options.MaxBooleanFields = DEFAULT_MAX_BOOLEAN_FIELDS
    Options.MagicAllowedTypes = "[""str"",""bytes""]"
    Options.MagicAllowedValues = "[-1,0,1,-1.0,0.0,1.0,""""]"
    Options.MagicExtendedValues = "[]"
    Options.MinIdentChars = DEFAULT_MIN_IDENT_CHARS
    Options.AllowedShortIdentifiers = "i;j;x;y;z;w;n"
    Options.DisallowedNames = "foo;baz;quux"
    Options.DisallowedNamePatterns = ""
    Options.AllowedNames = ""
    Options.AllowedNamePatterns = ""
    Options.DisallowedTypes = ""
    Options.UnusedNontrivialIncludeTypes = ".*"
    Options.UnusedNontrivialExcludeTypes = ""
    Options.SignificantDropTypes = ""
    Options.DisallowedFields = ""
    Options.DisallowedMethods = ""
    Options.BannedApis = ""
    Options.ExtendedBannedApis = ""
    Options.BadBuiltins = ""
    Options.RequiredIncludes = ""
    Options.NestedIncludeAllowlist = ""
    Options.HeaderGuardExtensions = "bi;inc"
    Options.HeaderGuardRoot = ""
    Options.LiteralTempPrefixes = ""
    Options.LiteralTempExtendPrefixes = ""
    Options.LiteralTempPrefixesSet = 0
    Options.LiteralTempCliSeen = 0
    Options.LiteralTempExtendCliSeen = 0
    Options.DummyVariableRegex = ""
    Options.DisallowedMacros = ""
    Options.DisallowedTemporaryTypes = ""
    Options.AllowedNamePrefixes = "to;as;into;from;try_into;try_from"
    Options.AllowExactNameRepetitions = -1
    Options.EnumVariantNameThreshold = 3
    Options.StructFieldNameThreshold = 3
    Options.AvoidBreakingExportedApi = -1
    Options.UpperCaseAcronymsAggressive = 0
    Options.IgnoreInheritedVirtualFunctions = 0
    Options.DowncastStrictMode = -1
    Options.SpecialMembersIgnoreMacros = -1
    Options.MinIdentCharsCheckOverrides = 0
    Options.MaxSingleCharNames = DEFAULT_MAX_SINGLE_CHAR_NAMES
    Options.MaxInstanceFields = DEFAULT_MAX_INSTANCE_FIELDS
    Options.MaxAncestors = DEFAULT_MAX_ANCESTORS
    Options.IgnoredParents = ""
    Options.IgnoredUnnamedParameterTypes = ""
    Options.MaxPublicMethods = DEFAULT_MAX_PUBLIC_METHODS
    Options.ConstLiteralDigitsThreshold = 30
    Options.VirtualNearMissDistance = DEFAULT_VIRTUAL_NEAR_MISS_DISTANCE
    Options.OverrideVisibilityChange = "any"
    Options.OverrideCheckDestructors = 0
    Options.OverrideIgnoreDestructors = 0
    Options.OverrideCheckOperators = 0
    Options.OverrideIgnoredFunctions = ""
    Options.PostTestLoopIgnoreMacros = 0
    Options.TrivialSelectIgnoreMacros = -1
    Options.MaxCognitiveComplexity = DEFAULT_MAX_COGNITIVE_COMPLEXITY
    Options.CognitiveComplexityIgnoreMacros = 0
    Options.AnonymousHeaderExtensions = "bi;inc"
    Options.GlobalImportHeaderExtensions = "bi;inc"
    Options.NamespaceShortLines = 1
    Options.NamespaceCommentSpaces = 1
    Options.AllowOmittingNamespaceComments = 0
    Options.AllowedConfusables = ""
    Options.UnicodeConfusables = 0
    Options.CopyrightNoticeRegex = ""
    Options.CopyrightPatternConfigured = 0
    Options.CopyrightAuthor = ""
    Options.CopyrightMinFileSize = 0
    Options.NumericSuffixes = ""
    Options.NumericSuffixIgnoreMacros = -1
    Options.BooleanAllowedCalls = ""
    Options.MethodStaticCheckEmpty = 0
    Options.ExposedFieldsIgnoreAllPublic = 0
    Options.ExposedFieldsIgnorePublic = 0
    Options.DeclarationNamesStrict = 0
    Options.DeclarationNamesIgnoreMacros = -1
    Options.RedundantDeclarationsIgnoreMacros = -1
    Options.SignedByteComparisons = -1
    Options.SignedByteIgnoredTypes = ""
    Options.SuspiciousEnumStrict = 0
    Options.TaggedUnionStrict = 0
    Options.TaggedUnionCountingEnumHeuristic = -1
    Options.TaggedUnionCountingPrefixes = ""
    Options.TaggedUnionCountingSuffixes = "count"
    Options.TaggedUnionCountingPrefixesSet = 0
    Options.TaggedUnionCountingSuffixesSet = 0
    Options.UnhandledSelfAssignmentSuspiciousOnly = -1
    Options.SignalHandlerSafeSet = "POSIX"
    Options.MtUnsafeFunctionSet = "any"
    Options.UnsafeFunctionsDefaults = -1
    Options.UnsafeFunctionsMore = -1
    Options.UnsafeFunctionsAnnexK = "unavailable"
    Options.UnsafeFunctionsCustom = ""
    Options.DeprecatedArguments = ""
    Options.DeprecatedTypes = ""
    Options.IdentifierNamePatterns = ""
    Options.PreferredIncludes = ""
    Options.IncludeOrderGroups = ""
    Options.RestrictedIncludeRoots = ""
    Options.AllowedSdkIncludes = ""
    Options.DeclarationOrder = ""
    Options.AllowedUsingNamespaces = ""
    Options.QualifiedPathMaxSegments = 2
    Options.QualifiedPathExemptNamespaces = ""
    Options.ImplicitBoolAllowIntegerConditions = 0
    Options.ImplicitBoolAllowPointerConditions = 0
    Options.ImplicitBoolAllowLogicalResults = 0
    Options.BoolLiteralsIgnoreMacros = -1
    Options.TrivialCopySizeLimit = -1
    Options.PassByValueSizeLimit = 256
    Options.ConstReturnIgnoreMacros = -1
    Options.IgnoredIncludeFilesRegex = ""
    Options.RequiredIncludePaths = ""
    Options.FacadeHeaderPaths = ""
    Options.StrictFacadeHeaders = 0
    Options.OverrideDummyNamesRegex = "_+$|(_[a-zA-Z0-9_]*[a-zA-Z0-9]+?$)|dummy|^ignored_|^unused_"
    Options.ParameterTypesSuppressDummyArgs = 0
    Options.ParameterTypesIgnoreFullyUntyped = 0
    Options.ParameterTypesDummyNamesRegex = "^(?:_+|_+[A-Za-z0-9_]*[A-Za-z0-9])$"
    Options.RawMemorySetNames = ""
    Options.RawMemoryCopyNames = ""
    Options.RawMemoryCompareNames = ""
    Options.SuspiciousCompareImplicit = -1
    Options.SuspiciousCompareLogicalNot = 0
    Options.DecimalStringTypes = ""
    Options.SizeEmptyEquivalentTypes = ""
    Options.DefaultEmptyEquivalentTypes = ""
    Options.EmptyStringEquivalentTypes = ""
    Options.SignOnlyCompareFunctions = ""
    Options.CompareEqualityEquivalentTypes = ""
    Options.DataSubscriptEquivalentTypes = ""
    Options.NoteTags = "FIXME,XXX,TODO"
    Options.NotesRegex = ""
    ExternalSuppressionPrefixCount = 0

    SelectedRuleCount = 0
    IgnoredRuleCount = 0
    ExcludePatternCount = 0
    RepeatableIncludePatternCount = 0
    LoadedConfigPath = ""
End Sub

Function ParseNonNegativeIntegerOption(ByRef OptionName As String, _
    ByRef ValueText As String) As Integer

    Dim As LongInt Result
    Dim As Integer I
    Dim As Integer Digit
    Dim As String Ch

    If Len(ValueText) = 0 Then
        Print "fb-linter: "; OptionName; " requires a non-negative integer"
        End 2
    End If

    Result = 0

    For I = 1 To Len(ValueText)
        Ch = Mid(ValueText, I, 1)

        If Ch < "0" OrElse Ch > "9" Then
            Print "fb-linter: "; OptionName; _
                " requires a non-negative integer: "; ValueText
            End 2
        End If

        Digit = Asc(Ch) - Asc("0")
        Result = (Result * DECIMAL_RADIX) + Digit

        If Result > 1000000 Then
            Print "fb-linter: "; OptionName; " value is too large: "; ValueText
            End 2
        End If
    Next I

    Return CInt(Result)
End Function

Function ParseNamespaceCommentSpaces(ByRef OptionName As String, ByRef ValueText As String) As Integer
    Dim As Integer Result = ParseNonNegativeIntegerOption(OptionName, ValueText)
    ' This controls a diagnostic example, not validation of an existing gap.
    ' Bound its width so an option cannot allocate an enormous finding string.
    If Result > 64 Then
        Print "fb-linter: "; OptionName; " requires an integer from 0 to 64."
        End 2
    End If
    Return Result
End Function

Function ParseVirtualNearMissDistance(ByRef OptionName As String, ByRef ValueText As String) As Integer
    Dim As Integer Result = ParseNonNegativeIntegerOption(OptionName, ValueText)
    If Result > MAX_VIRTUAL_NEAR_MISS_DISTANCE Then
        Print "fb-linter: "; OptionName; " requires an integer from 0 to 128"
        End 2
    End If
    Return Result
End Function

Function ParseOverrideVisibilityChange(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Result = LCase(Trim(ValueText))
    If Result <> "any" AndAlso Result <> "widening" AndAlso Result <> "narrowing" Then
        Print "fb-linter: "; OptionName; " requires any, widening or narrowing"
        End 2
    End If
    Return Result
End Function

Function ParseOverrideIgnoredFunctions(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As OverrideIgnoredPattern Patterns(Any)
    Dim As Integer Count
    Dim As String ErrorText
    If OverrideCompilePatterns(ValueText, Patterns(), Count, ErrorText) = 0 Then
        Print "fb-linter: "; OptionName; " "; ErrorText
        End 2
    End If
    OverrideFreePatterns Patterns(), Count
    Return ValueText
End Function

Function CommandOptionConsumesValue(ByRef OptionText As String) As Integer
    Select Case LCase(OptionText)
        Case "--enum-allow-zero-first", "--enum-allow-sequential", "--enum-allow-references": Return -1
        Case "--min-duplicate-statements": Return -1
        Case "--significant-drop-types": Return -1
        Case "--mt-unsafe-function-set": Return -1
        Case "--required-include": Return -1
        Case "--deprecated-arguments": Return -1
        Case "--deprecated-types": Return -1
        Case "--identifier-name-patterns": Return -1
        Case "--preferred-includes": Return -1
        Case "--declaration-order": Return -1
        Case "--allowed-using-namespaces": Return -1
        Case "--qualified-path-max-segments", "--qualified-path-exempt-namespaces": Return -1
        Case "--unsafe-functions-defaults", "--unsafe-functions-more", _
             "--unsafe-functions-annex-k", "--unsafe-functions-custom": Return -1
        Case "--bool-literals-ignore-macros", "--implicit-bool-allow-integer-conditions", "--implicit-bool-allow-pointer-conditions", "--implicit-bool-allow-logical-results", "--signal-handler-safe-set", "--facade-header", "--pass-by-value-size-limit", "--trivial-copy-size-limit", _
             "--jobs", "--semantic-cache", "--engine": Return -1
        Case "--tagged-union-counting-prefixes", "--tagged-union-counting-suffixes": Return -1
        Case "--banned-api", "--extend-banned-api", "--bad-builtins", "--required-includes", "--nested-include-allowlist", "--header-guard-extensions", "--header-guard-root", "--literal-temp-prefix", "--literal-temp-prefix-extend": Return -1
        Case "--numeric-suffixes", "--boolean-allowed-calls", "--ignored-include-files-rgx", _
             "--dummy-variable-rgx", "--parameter-types-dummy-names-rgx", "--override-dummy-names-rgx", "--notes", "--notes-rgx", "--external-suppression-prefix", _
             "--anonymous-header-extensions", "--global-import-header-extensions", "--namespace-short-lines", "--namespace-comment-spaces"
            Return -1
        Case "--compiler-target", "--compiler-backend", "--compiler-main", "--compiler-prefix", "--semantic-root", "--semantic-bundle", "--compiler-include", "--compiler-define", _
             "--compiler-object", "--compiler-library", "--compiler-library-path", _
             "--csv", "--target", "--profile", "--compiler", "--virtual-near-miss-distance", _
             "--override-visibility-change", "--override-ignored-functions", _
             "--indent-width", "--expected-line-ending", _
             "--max-line-length", "--max-routine-lines", _
             "--max-display-line-length", "--max-doc-line-length", "--line-tab-width", _
             "--ignore-long-lines", "--ignore-pattern-in-long-lines", "--line-length-task-tags", _
             "--max-module-lines", _
             "--max-complexity", "--max-type-complexity", "--max-returns", "--max-statements", "--max-branches", "--max-nesting", _
             "--max-case-fanout", _
             "--max-procedure-parameters", "--max-procedure-locals", _
             "--max-arguments", "--max-positional-arguments", "--max-procedure-bindings", "--ignored-argument-names", _
             "--max-boolean-expressions", _
             "--max-boolean-parameters", _
             "--allow-magic-value-types", "--allow-magic-values", "--extend-allow-magic-values", _
             "--max-boolean-fields", "--min-ident-chars", _
             "--allowed-short-identifiers", "--disallowed-names", "--disallowed-name-patterns", _
             "--unused-nontrivial-include-types", "--unused-nontrivial-exclude-types", "--disallowed-types", "--disallowed-fields", "--disallowed-methods", "--disallowed-macros", "--disallowed-temporary-types", "--allowed-name-prefixes", _
             "--enum-variant-name-threshold", "--struct-field-name-threshold", _
             "--allowed-names", "--allowed-name-patterns", "--max-single-char-names", _
             "--max-instance-fields", _
             "--format", _
             "--output-file", "--select", "--ignore", "--exclude", _
             "--repeatable-include", "--max-ancestors", "--ignored-parents", "--ignored-unnamed-parameter-types", "--signed-byte-ignored-types", "--max-public-methods", "--const-literal-digits-threshold", "--allowed-confusables", _
             "--raw-memory-set-names", "--raw-memory-copy-names", "--raw-memory-compare-names", "--default-empty-equivalent-types", "--empty-string-equivalent-types", _
             "--decimal-string-types", "--size-empty-equivalent-types", "--sign-only-compare-functions", "--compare-equality-equivalent-types", "--data-subscript-equivalent-types", _
             "--max-warnings", "--config", "--stdin-filename", _
             "--fix-type", "--explain"
            Return -1
    End Select

    Return 0
End Function

Sub PreScanConfiguration(ByRef ExplicitConfigPath As String, _
    ByRef DisableConfig As Integer, ByRef FirstInputPath As String)

    Dim As Integer ArgIndex
    Dim As String ArgText

    ArgIndex = 1

    Do While Len(Command(ArgIndex)) <> 0
        ArgText = Command(ArgIndex)

        Select Case LCase(ArgText)
            Case "--config"
                ExplicitConfigPath = Command(ArgIndex + 1)
                ArgIndex += 2

            Case "--no-config"
                DisableConfig = -1
                ArgIndex += 1

            Case Else
                If CommandOptionConsumesValue(ArgText) Then
                    ArgIndex += 2
                Else
                    If ArgumentLooksLikeOption(ArgText) = 0 AndAlso _
                       Len(FirstInputPath) = 0 Then
                        FirstInputPath = ArgText
                    End If

                    ArgIndex += 1
                End If
        End Select
    Loop
End Sub

Function ConfigDiscoveryDirectory(ByRef FirstInputPath As String) As String
    Dim As String StartPath

    If Len(FirstInputPath) = 0 Then Return CurDir

    StartPath = FirstInputPath

    If Len(StartPath) < 2 OrElse Mid(StartPath, 2, 1) <> ":" Then
        If Left(StartPath, 1) <> "/" AndAlso Left(StartPath, 1) <> "\" Then
            StartPath = JoinPath(CurDir, StartPath)
        End If
    End If

    If PathIsDirectory(StartPath) Then Return StartPath

    StartPath = ParentDirectory(StartPath)
    If Len(StartPath) = 0 Then Return CurDir
    Return StartPath
End Function

Function DiscoverConfigPath(ByRef FirstInputPath As String) As String
    ' The counter bounds parent-directory traversal; its value is not otherwise needed. FB-LINTER: DISABLE-NEXT-LINE FBL311
    Dim As Integer Depth
    Dim As String DirectoryPath
    Dim As String CandidatePath
    Dim As String ParentPath

    DirectoryPath = ConfigDiscoveryDirectory(FirstInputPath)

    For Depth = 0 To MAX_CONFIG_SEARCH_DEPTH
        CandidatePath = JoinPath(DirectoryPath, FBLINT_CONFIG_FILE_NAME)

        If PathExists(CandidatePath) AndAlso _
           PathIsDirectory(CandidatePath) = 0 Then
            Return CandidatePath
        End If

        ParentPath = ParentDirectory(DirectoryPath)
        If Len(ParentPath) = 0 OrElse ParentPath = DirectoryPath Then Exit For
        DirectoryPath = ParentPath
    Next Depth

    Return ""
End Function

Function ConfigStripComment(ByRef LineText As String) As String
    Dim As Integer I
    Dim As Integer InQuote
    Dim As String Ch

    For I = 1 To Len(LineText)
        Ch = Mid(LineText, I, 1)

        If Ch = Chr(34) Then
            If InQuote = 0 Then
                InQuote = -1
            Else
                InQuote = 0
            End If
        End If
        If Ch = "#" AndAlso InQuote = 0 Then Return Trim(Left(LineText, I - 1))
    Next I

    Return Trim(LineText)
End Function

Function ConfigStringValue(ByRef ValueText As String, _
    ByVal LineNumber As Integer) As String

    Dim As String Work

    Work = Trim(ValueText)

    If Len(Work) < 2 OrElse Left(Work, 1) <> Chr(34) OrElse _
       Right(Work, 1) <> Chr(34) Then
        Print "fb-linter: config line "; LineNumber; _
            " requires a quoted string"
        End 2
    End If

    Work = Mid(Work, 2, Len(Work) - 2)
    Work = ReplaceAll(Work, "\" + Chr(34), Chr(34))
    Work = ReplaceAll(Work, "\\", "\")
    Return Work
End Function

Function CopyrightRegexSettings(ByRef RequestedPattern As String, _
    ByRef CompiledPattern As String) As Integer

    Dim As String CopyrightSymbol

    If Len(RequestedPattern) = 0 Then
        CopyrightSymbol = Chr(&hC2) + Chr(&hA9)
        CompiledPattern = _
            "Copyright[[:space:]]+((\(C\)|" + CopyrightSymbol + _
            ")[[:space:]]+)?[0-9]{4}(-[0-9]{4}|,[[:space:]]+[0-9]{4})*"
        Return REG_EXTENDED Or REG_ICASE
    End If

    CompiledPattern = RequestedPattern
    If Left(CompiledPattern, 4) = "(?i)" Then
        CompiledPattern = Mid(CompiledPattern, 5)
        Return REG_EXTENDED Or REG_ICASE
    End If

    Return REG_EXTENDED
End Function

Function ConfigCopyrightRegexValue(ByRef ValueText As String, _
    ByVal LineNumber As Integer) As String

    Dim As String PatternText
    Dim As String CompiledPattern
    Dim As regex_t TestRegex
    Dim As Integer RegexFlags
    Dim As Integer CompileResult

    PatternText = ConfigStringValue(ValueText, LineNumber)
    RegexFlags = CopyrightRegexSettings(PatternText, CompiledPattern)

    If Len(PatternText) > COPYRIGHT_PATTERN_MAX_BYTES OrElse InStr(PatternText, Chr(0)) > 0 Then
        Print "fb-linter: config line "; LineNumber; " requires a NUL-free copyright regex of at most "; COPYRIGHT_PATTERN_MAX_BYTES; " bytes"
        End 2
    End If
    If Len(PatternText) = 0 OrElse Len(CompiledPattern) = 0 Then Return PatternText

    CompileResult = tre_regcomp(@TestRegex, StrPtr(CompiledPattern), _
        RegexFlags)
    If CompileResult <> REG_OK Then
        Print "fb-linter: config line "; LineNumber; _
            " has an invalid copyright-notice-rgx"
        End 2
    End If

    tre_regfree @TestRegex
    Return PatternText
End Function

Function ConfigBooleanValue(ByRef ValueText As String, _
    ByVal LineNumber As Integer) As Integer

    Select Case LCase(Trim(ValueText))
        Case "true"
            Return -1

        Case "false"
            Return 0
    End Select

    Print "fb-linter: config line "; LineNumber; " requires true or false"
    End 2
End Function

Sub ConfigAddStringArray(ByRef KeyName As String, _
    ByRef ValueText As String, ByVal LineNumber As Integer)

    Dim As Integer I
    Dim As Integer InQuote
    Dim As String Ch
    Dim As String ItemText
    Dim As String Work

    Work = Trim(ValueText)

    If Left(Work, 1) <> "[" OrElse Right(Work, 1) <> "]" Then
        Print "fb-linter: config line "; LineNumber; _
            " requires an array of quoted strings"
        End 2
    End If

    Work = Trim(Mid(Work, 2, Len(Work) - 2))
    If Len(Work) = 0 Then Exit Sub
    ItemText = ""

    For I = 1 To Len(Work) + 1
        If I <= Len(Work) Then
            Ch = Mid(Work, I, 1)
        Else
            Ch = ","
        End If

        If Ch = Chr(34) Then
            If InQuote = 0 Then
                InQuote = -1
            Else
                InQuote = 0
            End If
        End If

        If Ch = "," AndAlso InQuote = 0 Then
            ItemText = ConfigStringValue(ItemText, LineNumber)

            Select Case KeyName
                Case "literal-temp-prefixes", "literal-temp-prefixes-extend"
                    LiteralSecurityAddPrefix ItemText, KeyName = "literal-temp-prefixes-extend"

                Case "select"
                    AddStringListItem SelectedRules(), SelectedRuleCount, ItemText

                Case "ignore"
                    AddStringListItem IgnoredRules(), IgnoredRuleCount, ItemText

                Case "exclude"
                    AddStringListItem ExcludePatterns(), ExcludePatternCount, ItemText

                Case "external-suppression-prefixes"
                    AddExternalSuppressionPrefix ItemText, "config external-suppression-prefixes"

                Case "repeatable-includes"
                    AddStringListItem RepeatableIncludePatterns(), _
                        RepeatableIncludePatternCount, ItemText
            End Select

            ItemText = ""
        Else
            ItemText += Ch
        End If
    Next I

    If InQuote <> 0 Then
        Print "fb-linter: unterminated string on config line "; LineNumber
        End 2
    End If
End Sub

Sub ApplyConfigSetting(ByRef KeyName As String, ByRef ValueText As String, _
    ByVal LineNumber As Integer)

    Dim As String StringValue
    Dim As String NumberText

    Select Case KeyName
        Case "profile"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            ApplyProfile StringValue

        Case "engine"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            FblintSetEngine StringValue

        Case "target"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            ApplyTarget StringValue

        Case "compiler"
            Options.CompilerPath = ConfigStringValue(ValueText, LineNumber)

        Case "semantic-analysis"
            Options.SemanticAnalysis = ConfigBooleanValue(ValueText, LineNumber)

        Case "assertion-mutable-inputs-only"
            Options.AssertionMutableInputsOnly = ConfigBooleanValue(ValueText, LineNumber)

        Case "check-implicit-widening-casts"
            Options.CheckImplicitWideningCasts = ConfigBooleanValue(ValueText, LineNumber)
        Case "allow-modulo-comparison-to-zero"
            Options.AllowModuloComparisonToZero = ConfigBooleanValue(ValueText, LineNumber)

        Case "semantic-bundle"
            Options.SemanticBundle = ConfigStringValue(ValueText, LineNumber)

        Case "require-semantic"
            Options.RequireSemantic = ConfigBooleanValue(ValueText, LineNumber)

        Case "show-semantic"
            Options.ShowSemantic = ConfigBooleanValue(ValueText, LineNumber)

        Case "notes"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.NoteTags = NoteValidateTags("config notes", StringValue)

        Case "notes-rgx"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.NotesRegex = NoteValidateRegex("config notes-rgx", StringValue)

        Case "declaration-names-strict"
            Options.DeclarationNamesStrict = ConfigBooleanValue(ValueText, LineNumber)

        Case "declaration-names-ignore-macros"
            Options.DeclarationNamesIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)

        Case "const-return-ignore-macros"
            Options.ConstReturnIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)

        Case "redundant-declarations-ignore-macros"
            Options.RedundantDeclarationsIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)

        Case "enum-allow-zero-first"
            Options.EnumAllowZeroFirst = ConfigBooleanValue(ValueText, LineNumber)
        Case "enum-allow-sequential"
            Options.EnumAllowSequential = ConfigBooleanValue(ValueText, LineNumber)
        Case "enum-allow-references"
            Options.EnumAllowReferences = ConfigBooleanValue(ValueText, LineNumber)

        Case "bool-literals-ignore-macros"
            Options.BoolLiteralsIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)
        Case "implicit-bool-allow-integer-conditions"
            Options.ImplicitBoolAllowIntegerConditions = ConfigBooleanValue(ValueText, LineNumber)

        Case "implicit-bool-allow-pointer-conditions"
            Options.ImplicitBoolAllowPointerConditions = ConfigBooleanValue(ValueText, LineNumber)

        Case "implicit-bool-allow-logical-results"
            Options.ImplicitBoolAllowLogicalResults = ConfigBooleanValue(ValueText, LineNumber)


        Case "unsafe-functions-defaults"
            Options.UnsafeFunctionsDefaults = ConfigBooleanValue(ValueText, LineNumber)
        Case "unsafe-functions-more"
            Options.UnsafeFunctionsMore = ConfigBooleanValue(ValueText, LineNumber)
        Case "qualified-path-max-segments"
            NumberText = Trim(ValueText)
            Options.QualifiedPathMaxSegments = ParseQualifiedPathMaximum("config qualified-path-max-segments", NumberText)
        Case "qualified-path-exempt-namespaces"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.QualifiedPathExemptNamespaces = ParseAllowedUsingNamespaces("config qualified-path-exempt-namespaces", StringValue)
        Case "allowed-using-namespaces"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.AllowedUsingNamespaces = ParseAllowedUsingNamespaces("config allowed-using-namespaces", StringValue)
        Case "declaration-order"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.DeclarationOrder = ParseDeclarationOrder("config declaration-order", StringValue)
        Case "restricted-include-roots"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.RestrictedIncludeRoots = ParseRestrictedIncludeRoots("config restricted-include-roots", StringValue)
        Case "allowed-sdk-includes"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.AllowedSdkIncludes = ParseAllowedSdkIncludes("config allowed-sdk-includes", StringValue)
        Case "include-order-groups"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.IncludeOrderGroups = ParseIncludeOrderGroups("config include-order-groups", StringValue)
        Case "preferred-includes"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.PreferredIncludes = ParsePreferredIncludes("config preferred-includes", StringValue)
        Case "identifier-name-patterns"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.IdentifierNamePatterns = ParseIdentifierNamePatterns("config identifier-name-patterns", StringValue)
        Case "deprecated-types"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.DeprecatedTypes = ParseDeprecatedTypes("config deprecated-types", StringValue)
        Case "deprecated-arguments"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.DeprecatedArguments = ParseDeprecatedArguments("config deprecated-arguments", StringValue)
        Case "unsafe-functions-custom"
            Options.UnsafeFunctionsCustom = ConfigStringValue(ValueText, LineNumber)
        Case "unsafe-functions-annex-k"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            If ConfigureUnsafeFunctionsAnnexK(StringValue) = 0 Then
                Print "fb-linter: unsafe-functions-annex-k must be available or unavailable": End 2
            End If
        Case "mt-unsafe-function-set"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            If ConfigureMtUnsafeFunctionSet(StringValue) = 0 Then
                Print "fb-linter: mt-unsafe-function-set must be any, posix or glibc": End 2
            End If

        Case "signal-handler-safe-set"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            If ConfigureSignalHandlerAsyncSafeFunctionSet(StringValue) = 0 Then
                Print "fb-linter: signal-handler-safe-set must be minimal or POSIX": End 2
            End If

        Case "facade-header"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.FacadeHeaderPaths = FacadeHeaderAppend(Options.FacadeHeaderPaths, StringValue)

        Case "strict-facade-headers"
            Options.StrictFacadeHeaders = ConfigBooleanValue(ValueText, LineNumber)

        Case "required-include"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.RequiredIncludePaths = RequiredHeaderAppend(Options.RequiredIncludePaths, StringValue)

        Case "ignored-include-files-rgx"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.IgnoredIncludeFilesRegex = NativeIncludeValidateRegex("config ignored-include-files-rgx", StringValue)

        Case "dummy-variable-rgx"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.DummyVariableRegex = FormalNameValidateRegex("config dummy-variable-rgx", StringValue)
        Case "parameter-types-suppress-dummy-args"
            Options.ParameterTypesSuppressDummyArgs = ConfigBooleanValue(ValueText, LineNumber)

        Case "parameter-types-ignore-fully-untyped"
            Options.ParameterTypesIgnoreFullyUntyped = ConfigBooleanValue(ValueText, LineNumber)

        Case "parameter-types-dummy-names-rgx"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.ParameterTypesDummyNamesRegex = ParameterTypesValidateRegex("config parameter-types-dummy-names-rgx", StringValue)

        Case "override-dummy-names-rgx"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.OverrideDummyNamesRegex = FormalNameValidateRegex("config override-dummy-names-rgx", StringValue)

        Case "numeric-suffixes"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.NumericSuffixes = NumericSuffixConfiguration(KeyName, StringValue)

        Case "numeric-suffix-ignore-macros"
            Options.NumericSuffixIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)

        Case "boolean-allowed-calls"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.BooleanAllowedCalls = ParseBooleanAllowedCalls("config boolean-allowed-calls", StringValue)

        Case "method-static-check-empty"
            Options.MethodStaticCheckEmpty = ConfigBooleanValue(ValueText, LineNumber)

        Case "exposed-fields-ignore-all-public"
            Options.ExposedFieldsIgnoreAllPublic = ConfigBooleanValue(ValueText, LineNumber)

        Case "exposed-fields-ignore-public"
            Options.ExposedFieldsIgnorePublic = ConfigBooleanValue(ValueText, LineNumber)

        Case "raw-memory-set-names"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.RawMemorySetNames = NamedFormalTypeList("config raw-memory-set-names", NumberText)
        Case "raw-memory-copy-names"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.RawMemoryCopyNames = NamedFormalTypeList("config raw-memory-copy-names", NumberText)
        Case "suspicious-string-compare-implicit"
            Options.SuspiciousCompareImplicit = ConfigBooleanValue(ValueText, LineNumber)
        Case "suspicious-string-compare-logical-not"
            Options.SuspiciousCompareLogicalNot = ConfigBooleanValue(ValueText, LineNumber)
        Case "decimal-string-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DecimalStringTypes = NamedFormalTypeList("config decimal-string-types", NumberText)
        Case "size-empty-equivalent-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.SizeEmptyEquivalentTypes = NamedFormalTypeList("config size-empty-equivalent-types", NumberText)
        Case "default-empty-equivalent-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DefaultEmptyEquivalentTypes = NamedFormalTypeList("config default-empty-equivalent-types", NumberText)
        Case "empty-string-equivalent-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.EmptyStringEquivalentTypes = NamedFormalTypeList("config empty-string-equivalent-types", NumberText)
        Case "sign-only-compare-functions"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.SignOnlyCompareFunctions = NamedFormalTypeList("config sign-only-compare-functions", NumberText)
        Case "compare-equality-equivalent-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.CompareEqualityEquivalentTypes = NamedFormalTypeList("config compare-equality-equivalent-types", NumberText)
        Case "data-subscript-equivalent-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DataSubscriptEquivalentTypes = NamedFormalTypeList("config data-subscript-equivalent-types", NumberText)

        Case "raw-memory-compare-names"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.RawMemoryCompareNames = NamedFormalTypeList("config raw-memory-compare-names", NumberText)
        Case "allowed-confusables"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            If ConfusableAllowlist(StringValue, Options.AllowedConfusables) = 0 Then
                Print "fb-linter: config line "; LineNumber; " requires comma-separated U+ scalar labels."
                End 2
            End If

        Case "unicode-confusables"
            Options.UnicodeConfusables = ConfigBooleanValue(ValueText, LineNumber)

        Case "copyright-notice-rgx"
            Options.CopyrightNoticeRegex = _
                ConfigCopyrightRegexValue(ValueText, LineNumber)
            Options.CopyrightPatternConfigured = -1

        Case "copyright-author"
            Options.CopyrightAuthor = ConfigStringValue(ValueText, LineNumber)

        Case "copyright-min-file-size"
            NumberText = Trim(ValueText)
            Options.CopyrightMinFileSize = ParseNonNegativeIntegerOption( _
                "config copyright-min-file-size", NumberText)

        Case "format"
            StringValue = LCase(ConfigStringValue(ValueText, LineNumber))

            If StringValue <> OUTPUT_FORMAT_TEXT AndAlso _
               StringValue <> OUTPUT_FORMAT_JSONL AndAlso _
               StringValue <> OUTPUT_FORMAT_GITHUB Then
                Print "fb-linter: config line "; LineNumber; _
                    " has unknown output format "; StringValue
                End 2
            End If

            Options.OutputFormat = StringValue

        Case "output-file"
            Options.OutputPath = ConfigStringValue(ValueText, LineNumber)

        Case "fix-type"
            StringValue = LCase(ConfigStringValue(ValueText, LineNumber))

            If StringValue <> "all" AndAlso StringValue <> "layout" Then
                Print "fb-linter: config line "; LineNumber; _
                    " has unsupported fix type "; StringValue
                End 2
            End If

            Options.FixType = StringValue

        Case "select", "ignore", "exclude", "repeatable-includes", "external-suppression-prefixes"
            ConfigAddStringArray KeyName, ValueText, LineNumber

        Case "honor-suppressions"
            Options.HonorSuppressions = ConfigBooleanValue(ValueText, LineNumber)
            Options.SuppressionOptionSeen = -1

        Case "report-unused-suppressions"
            Options.ReportUnusedSuppressions = _
                ConfigBooleanValue(ValueText, LineNumber)

        Case "strict-headers"
            Options.StrictHeaders = ConfigBooleanValue(ValueText, LineNumber)

        Case "strict-tabs"
            Options.StrictTabs = ConfigBooleanValue(ValueText, LineNumber)

        Case "fail-on-warning"
            Options.FailOnWarning = ConfigBooleanValue(ValueText, LineNumber)

        Case "timings"
            Options.ShowTimings = ConfigBooleanValue(ValueText, LineNumber)

        Case "check-profile"
            Options.CheckProfile = ConfigBooleanValue(ValueText, LineNumber)

        Case "semantic-call-cache"
            Options.SemanticCallCache = ConfigBooleanValue(ValueText, LineNumber)

        Case "progress"
            Options.Progress = ConfigBooleanValue(ValueText, LineNumber)

        Case "jobs"
            NumberText = Trim(ValueText)
            Options.Jobs = ParsePositiveIntegerOption( _
                "config jobs", NumberText)
            If Options.Jobs > MAX_LINTER_JOBS Then
                Print "fb-linter: config jobs must not exceed "; _
                    MAX_LINTER_JOBS
                End 2
            End If

        Case "context-rule-cache"
            Options.ContextRuleCache = ConfigBooleanValue(ValueText, LineNumber)

        Case "semantic-core-cache"
            Options.SemanticCoreCache = ConfigBooleanValue(ValueText, LineNumber)

        Case "max-warnings"
            NumberText = Trim(ValueText)
            Options.MaxWarnings = ParseNonNegativeIntegerOption( _
                "config max-warnings", NumberText)

        Case "indent-width"
            NumberText = LCase(Trim(ValueText))

            If Left(NumberText, 1) = Chr(34) Then
                NumberText = LCase(ConfigStringValue(ValueText, LineNumber))
            End If

            If NumberText = "auto" Then
                Options.AutoIndentWidth = -1
            Else
                Options.IndentWidth = ParsePositiveIntegerOption( _
                    "config indent-width", NumberText)
                Options.AutoIndentWidth = 0

                If Options.IndentWidth > MAX_INDENT_WIDTH Then
                    Print "fb-linter: config indent-width must not exceed "; _
                        MAX_INDENT_WIDTH
                    End 2
                End If
            End If

        Case "expected-line-ending"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.ExpectedLineEnding = ParseExpectedLineEnding("config expected-line-ending", StringValue)

        Case "max-line-length"
            NumberText = Trim(ValueText)
            Options.MaxLineLength = ParsePositiveIntegerOption( _
                "config max-line-length", NumberText)

        Case "max-display-line-length"
            NumberText = Trim(ValueText)
            Options.MaxDisplayLineLength = ParsePositiveIntegerOption("config max-display-line-length", NumberText)

        Case "max-doc-line-length"
            NumberText = Trim(ValueText)
            Options.MaxDocLineLength = ParseNonNegativeIntegerOption("config max-doc-line-length", NumberText)

        Case "line-tab-width"
            NumberText = Trim(ValueText)
            Options.LineTabWidth = ParsePositiveIntegerOption("config line-tab-width", NumberText)
            If Options.LineTabWidth > 255 Then Print "fb-linter: config line-tab-width must not exceed 255": End 2

        Case "ignore-long-lines", "ignore-pattern-in-long-lines"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            StringValue = SourceLengthCheckedPattern(KeyName, StringValue)
            If KeyName = "ignore-long-lines" Then Options.IgnoreLongLines = StringValue Else Options.IgnorePatternInLongLines = StringValue

        Case "ignore-overlong-task-comments"
            Options.IgnoreOverlongTaskComments = ConfigBooleanValue(ValueText, LineNumber)

        Case "line-length-task-tags"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            If Len(StringValue) > 4096 OrElse InStr(StringValue, Chr(0)) > 0 Then Print "fb-linter: config line-length-task-tags exceeds limit": End 2
            Options.LineLengthTaskTags = StringValue

        Case "max-routine-lines"
            NumberText = Trim(ValueText)
            Options.MaxRoutineLength = ParsePositiveIntegerOption( _
                "config max-routine-lines", NumberText)

        Case "max-module-lines"
            NumberText = Trim(ValueText)
            Options.MaxModuleLines = ParseNonNegativeIntegerOption( _
                "config max-module-lines", NumberText)

        Case "max-instance-fields"
            NumberText = Trim(ValueText)
            Options.MaxInstanceFields = ParseNonNegativeIntegerOption( _
                "config max-instance-fields", NumberText)

        Case "max-ancestors"
            NumberText = Trim(ValueText)
            Options.MaxAncestors = ParseNonNegativeIntegerOption( _
                "config max-ancestors", NumberText)

        Case "max-public-methods"
            Options.MaxPublicMethods = ParseNonNegativeIntegerOption( _
                "config max-public-methods", Trim(ValueText))

        Case "const-literal-digits-threshold"
            Options.ConstLiteralDigitsThreshold = ParseNonNegativeIntegerOption( _
                "config const-literal-digits-threshold", Trim(ValueText))

        Case "ignored-parents"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.IgnoredParents = AncestorIgnoreList("config ignored-parents", NumberText)

        Case "pass-by-value-size-limit"
            NumberText = Trim(ValueText)
            Options.PassByValueSizeLimit = ParseLargeByvalLimit("config pass-by-value-size-limit", NumberText)

        Case "trivial-copy-size-limit"
            NumberText = Trim(ValueText)
            Options.TrivialCopySizeLimit = ParseSmallRefLimit("config trivial-copy-size-limit", NumberText)

        Case "unhandled-self-assignment-warn-only-if-suspicious-field"
            Options.UnhandledSelfAssignmentSuspiciousOnly = ConfigBooleanValue(ValueText, LineNumber)

        Case "suspicious-enum-strict"
            Options.SuspiciousEnumStrict = ConfigBooleanValue(ValueText, LineNumber)

        Case "tagged-union-strict"
            Options.TaggedUnionStrict = ConfigBooleanValue(ValueText, LineNumber)

        Case "tagged-union-counting-enum-heuristic"
            Options.TaggedUnionCountingEnumHeuristic = ConfigBooleanValue(ValueText, LineNumber)

        Case "tagged-union-counting-prefixes"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.TaggedUnionCountingPrefixes = TaggedUnionAffixList( _
                "config tagged-union-counting-prefixes", NumberText)
            Options.TaggedUnionCountingPrefixesSet = -1

        Case "tagged-union-counting-suffixes"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.TaggedUnionCountingSuffixes = TaggedUnionAffixList( _
                "config tagged-union-counting-suffixes", NumberText)
            Options.TaggedUnionCountingSuffixesSet = -1

        Case "signed-byte-ignored-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.SignedByteIgnoredTypes = NamedFormalTypeList("config signed-byte-ignored-types", NumberText)

        Case "signed-byte-comparisons"
            Options.SignedByteComparisons = ConfigBooleanValue(ValueText, LineNumber)

        Case "ignored-unnamed-parameter-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.IgnoredUnnamedParameterTypes = NamedFormalTypeList("config ignored-unnamed-parameter-types", NumberText)

        Case "virtual-near-miss-distance"
            NumberText = Trim(ValueText)
            Options.VirtualNearMissDistance = ParseVirtualNearMissDistance( _
                "config virtual-near-miss-distance", NumberText)

        Case "override-visibility-change"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.OverrideVisibilityChange = ParseOverrideVisibilityChange("config override-visibility-change", NumberText)

        Case "override-check-destructors"
            Options.OverrideCheckDestructors = ConfigBooleanValue(ValueText, LineNumber)

        Case "override-ignore-destructors"
            Options.OverrideIgnoreDestructors = ConfigBooleanValue(ValueText, LineNumber)

        Case "override-check-operators"
            Options.OverrideCheckOperators = ConfigBooleanValue(ValueText, LineNumber)

        Case "override-ignored-functions"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.OverrideIgnoredFunctions = ParseOverrideIgnoredFunctions("config override-ignored-functions", NumberText)

        Case "max-complexity"
            NumberText = Trim(ValueText)
            Options.MaxRoutineComplexity = ParsePositiveIntegerOption( _
                "config max-complexity", NumberText)

        Case "max-type-complexity"
            NumberText = Trim(ValueText)
            Options.MaxTypeComplexity = ParseNonNegativeIntegerOption("config max-type-complexity", NumberText)

        Case "max-returns"
            NumberText = Trim(ValueText)
            Options.MaxReturns = ParseNonNegativeIntegerOption( _
                "config max-returns", NumberText)

        Case "min-duplicate-statements"
            NumberText = Trim(ValueText)
            Options.DuplicateCodeMinStatements = ParseNonNegativeIntegerOption("config min-duplicate-statements", NumberText)
        Case "max-statements"
            NumberText = Trim(ValueText)
            Options.MaxStatements = ParseNonNegativeIntegerOption( _
                "config max-statements", NumberText)

        Case "max-nesting"
            NumberText = Trim(ValueText)
            Options.MaxRoutineNesting = ParseNonNegativeIntegerOption( _
                "config max-nesting", NumberText)

        Case "max-branches"
            NumberText = Trim(ValueText)
            Options.MaxBranches = ParseNonNegativeIntegerOption( _
                "config max-branches", NumberText)

        Case "max-case-fanout"
            NumberText = Trim(ValueText)
            Options.MaxCaseFanout = ParsePositiveIntegerOption( _
                "config max-case-fanout", NumberText)

        Case "max-procedure-parameters"
            NumberText = Trim(ValueText)
            Options.MaxProcedureParameters = ParsePositiveIntegerOption( _
                "config max-procedure-parameters", NumberText)

        Case "max-procedure-locals"
            NumberText = Trim(ValueText)
            Options.MaxProcedureLocals = ParsePositiveIntegerOption( _
                "config max-procedure-locals", NumberText)

        Case "max-arguments"
            Options.MaxArguments = ParseNonNegativeIntegerOption("config max-arguments", Trim(ValueText))

        Case "max-positional-arguments"
            Options.MaxPositionalArguments = ParseNonNegativeIntegerOption("config max-positional-arguments", Trim(ValueText))

        Case "max-procedure-bindings"
            Options.MaxProcedureBindings = ParseNonNegativeIntegerOption("config max-procedure-bindings", Trim(ValueText))

        Case "ignored-argument-names"
            Options.IgnoredArgumentNames = ValidateIgnoredArgumentNames(ConfigStringValue(ValueText, LineNumber))

        Case "max-boolean-expressions"
            NumberText = Trim(ValueText)
            Options.MaxBooleanExpressions = ParsePositiveIntegerOption( _
                "config max-boolean-expressions", NumberText)

        Case "max-boolean-parameters"
            NumberText = Trim(ValueText)
            Options.MaxBooleanParameters = ParseNonNegativeIntegerOption( _
                "config max-boolean-parameters", NumberText)

        Case "max-boolean-fields"
            Options.MaxBooleanFields = ParseNonNegativeIntegerOption("config max-boolean-fields", Trim(ValueText))

        Case "allow-magic-value-types", "allow-magic-values", "extend-allow-magic-values"
            Dim As String MagicSetting = ConfigStringValue(ValueText, LineNumber)
            ValidateMagicOption KeyName, MagicSetting, KeyName = "allow-magic-value-types"
            Select Case KeyName
            Case "allow-magic-value-types": Options.MagicAllowedTypes = MagicSetting
            Case "allow-magic-values": Options.MagicAllowedValues = MagicSetting
            Case "extend-allow-magic-values": Options.MagicExtendedValues = MagicSetting
            End Select

        Case "min-ident-chars"
            Options.MinIdentChars = ParseIdentifierThreshold("config min-ident-chars", Trim(ValueText))

        Case "allowed-short-identifiers"
            Options.AllowedShortIdentifiers = ConfigStringValue(ValueText, LineNumber)
            ValidateShortIdentifiers Options.AllowedShortIdentifiers

        Case "disallowed-names"
            Options.DisallowedNames = ConfigStringValue(ValueText, LineNumber)
            ValidateIdentifierList "disallowed-names", Options.DisallowedNames, -1
        Case "allowed-names"
            Options.AllowedNames = ConfigStringValue(ValueText, LineNumber)
            ValidateIdentifierList "allowed-names", Options.AllowedNames, -1
        Case "disallowed-name-patterns"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DisallowedNamePatterns = ParseOverrideIgnoredFunctions("config disallowed-name-patterns", NumberText)
        Case "allowed-name-patterns"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.AllowedNamePatterns = ParseOverrideIgnoredFunctions("config allowed-name-patterns", NumberText)

        Case "banned-api"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.BannedApis = ParseDeniedApiList("config banned-api", NumberText)
        Case "extend-banned-api"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.ExtendedBannedApis = ParseDeniedApiList("config extend-banned-api", NumberText)
        Case "bad-builtins"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.BadBuiltins = ParseBadBuiltinList("config bad-builtins", NumberText)
        Case "required-includes"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.RequiredIncludes = ParseRequiredIncludes("config required-includes", NumberText)
        Case "nested-include-allowlist"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.NestedIncludeAllowlist = ParseNestedIncludeAllowlist("config nested-include-allowlist", NumberText)
        Case "header-guard-extensions"
            Options.HeaderGuardExtensions = ParseHeaderExtensions(ConfigStringValue(ValueText, LineNumber), "header-guard-extensions")
        Case "header-guard-root"
            StringValue = ConfigStringValue(ValueText, LineNumber)
            Options.HeaderGuardRoot = ParseHeaderGuardRoot(StringValue)
        Case "literal-temp-prefixes"
            Options.LiteralTempPrefixes = "": Options.LiteralTempPrefixesSet = -1
            ConfigAddStringArray KeyName, ValueText, LineNumber
        Case "literal-temp-prefixes-extend"
            Options.LiteralTempExtendPrefixes = ""
            ConfigAddStringArray KeyName, ValueText, LineNumber
        Case "unused-nontrivial-include-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.UnusedNontrivialIncludeTypes = ValidateUnusedNontrivialTypes("config unused-nontrivial-include-types", NumberText)
        Case "unused-nontrivial-exclude-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.UnusedNontrivialExcludeTypes = ValidateUnusedNontrivialTypes("config unused-nontrivial-exclude-types", NumberText)
        Case "significant-drop-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.SignificantDropTypes = NamedFormalTypeList("config significant-drop-types", NumberText)
        Case "disallowed-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DisallowedTypes = ParseDeniedApiList("config disallowed-types", NumberText)
        Case "disallowed-fields"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DisallowedFields = ParseDeniedApiList("config disallowed-fields", NumberText)
        Case "disallowed-methods"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DisallowedMethods = ParseDeniedApiList("config disallowed-methods", NumberText)
        Case "disallowed-macros"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DisallowedMacros = ParseDeniedMacroList("config disallowed-macros", NumberText)
        Case "disallowed-temporary-types"
            NumberText = ConfigStringValue(ValueText, LineNumber)
            Options.DisallowedTemporaryTypes = NamedFormalTypeList("config disallowed-temporary-types", NumberText)
        Case "allowed-name-prefixes"
            Options.AllowedNamePrefixes = ConfigStringValue(ValueText, LineNumber)
            ValidateIdentifierList "allowed-name-prefixes", Options.AllowedNamePrefixes
        Case "allow-exact-name-repetitions"
            Options.AllowExactNameRepetitions = ConfigBooleanValue(ValueText, LineNumber)
        Case "enum-variant-name-threshold"
            Options.EnumVariantNameThreshold = ParseNonNegativeIntegerOption("config enum-variant-name-threshold", Trim(ValueText))
        Case "struct-field-name-threshold"
            Options.StructFieldNameThreshold = ParseNonNegativeIntegerOption("config struct-field-name-threshold", Trim(ValueText))
        Case "avoid-breaking-exported-api"
            Options.AvoidBreakingExportedApi = ConfigBooleanValue(ValueText, LineNumber)
        Case "upper-case-acronyms-aggressive"
            Options.UpperCaseAcronymsAggressive = ConfigBooleanValue(ValueText, LineNumber)
        Case "special-member-ignore-macros"
            Options.SpecialMembersIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)
        Case "downcast-strict-mode"
            Options.DowncastStrictMode = ConfigBooleanValue(ValueText, LineNumber)
        Case "ignore-inherited-virtual-functions"
            Options.IgnoreInheritedVirtualFunctions = ConfigBooleanValue(ValueText, LineNumber)

        Case "min-ident-chars-check-overrides"
            Options.MinIdentCharsCheckOverrides = ConfigBooleanValue(ValueText, LineNumber)

        Case "post-test-loop-ignore-macros"
            Options.PostTestLoopIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)

        Case "max-cognitive-complexity"
            Options.MaxCognitiveComplexity = ParseNonNegativeIntegerOption("max-cognitive-complexity", ValueText)

        Case "cognitive-complexity-ignore-macros"
            Options.CognitiveComplexityIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)

        Case "trivial-select-ignore-macros"
            Options.TrivialSelectIgnoreMacros = ConfigBooleanValue(ValueText, LineNumber)

        Case "anonymous-header-extensions"
            Options.AnonymousHeaderExtensions = ParseAnonymousHeaderExtensions(ConfigStringValue(ValueText, LineNumber))

        Case "global-import-header-extensions"
            Options.GlobalImportHeaderExtensions = ParseHeaderExtensions(ConfigStringValue(ValueText, LineNumber), "global-import-header-extensions")

        Case "namespace-short-lines"
            Options.NamespaceShortLines = ParseNonNegativeIntegerOption("config namespace-short-lines", Trim(ValueText))

        Case "namespace-comment-spaces"
            Options.NamespaceCommentSpaces = ParseNamespaceCommentSpaces("config namespace-comment-spaces", Trim(ValueText))

        Case "allow-omitting-namespace-comments"
            Options.AllowOmittingNamespaceComments = ConfigBooleanValue(ValueText, LineNumber)

        Case "max-single-char-names"
            Options.MaxSingleCharNames = ParseNonNegativeIntegerOption("config max-single-char-names", Trim(ValueText))

        Case Else
            Print "fb-linter: unknown config key on line "; LineNumber; _
                ": "; KeyName
            End 2
    End Select
End Sub

Sub LoadConfigFile(ByRef ConfigPath As String)
    Dim As Integer EqualPosition
    Dim As Integer FileNumber
    Dim As Integer LineNumber
    Dim As Integer InSupportedSection
    Dim As String KeyName
    Dim As String LineText
    Dim As String Work
    Dim As String ValueText

    FileNumber = FreeFile

    If Open(ConfigPath For Input As #FileNumber) <> 0 Then
        Print "fb-linter: could not read config file: "; ConfigPath
        End 2
    End If

    LoadedConfigPath = ConfigPath
    InSupportedSection = -1

    Do While Not Eof(FileNumber)
        Line Input #FileNumber, LineText
        LineNumber += 1
        Work = ConfigStripComment(LineText)

        If Len(Work) = 0 Then Continue Do

        If Left(Work, 1) = "[" Then
            Select Case LCase(Work)
                Case "[fblint]", "[tool.fblint]"
                    InSupportedSection = -1

                Case Else
                    InSupportedSection = 0
            End Select

            Continue Do
        End If

        If InSupportedSection = 0 Then Continue Do

        EqualPosition = InStr(Work, "=")

        If EqualPosition = 0 Then
            Close #FileNumber
            Print "fb-linter: invalid config syntax on line "; LineNumber
            End 2
        End If

        KeyName = LCase(Trim(Left(Work, EqualPosition - 1)))
        KeyName = ReplaceAll(KeyName, "_", "-")
        ValueText = Trim(Mid(Work, EqualPosition + 1))
        ApplyConfigSetting KeyName, ValueText, LineNumber
    Loop

    Close #FileNumber
End Sub

Sub LoadProjectConfiguration()
    Dim As Double StartedAt
    Dim As Integer DisableConfig
    Dim As String ConfigPath
    Dim As String ExplicitConfigPath
    Dim As String FirstInputPath

    StartedAt = Timer
    PreScanConfiguration ExplicitConfigPath, DisableConfig, FirstInputPath

    If DisableConfig <> 0 Then
        Options.NoConfig = -1
        TimingConfigSeconds = ElapsedTimerSeconds(StartedAt)
        Exit Sub
    End If

    If Len(ExplicitConfigPath) <> 0 Then
        If PathExists(ExplicitConfigPath) = 0 OrElse _
           PathIsDirectory(ExplicitConfigPath) Then
            Print "fb-linter: config file not found: "; ExplicitConfigPath
            End 2
        End If

        ConfigPath = ExplicitConfigPath
        Options.ConfigPath = ExplicitConfigPath
    Else
        ConfigPath = DiscoverConfigPath(FirstInputPath)
    End If

    If Len(ConfigPath) <> 0 Then LoadConfigFile ConfigPath
    TimingConfigSeconds = ElapsedTimerSeconds(StartedAt)
End Sub

Function JoinedStringList(Items() As String, ByVal ItemCount As Integer) As String
    Dim As Integer I
    Dim As String Result

    For I = 0 To ItemCount - 1
        If Len(Result) <> 0 Then
            ' CLI and config lists are bounded by the command or small project file. FB-LINTER: DISABLE-NEXT-LINE FBL503
            Result += ","
        End If

        ' CLI and config lists are bounded by the command or small project file. FB-LINTER: DISABLE-NEXT-LINE FBL503
        Result += Items(I)
    Next I

    Return Result
End Function

Sub PrintEffectiveSettings()
    Print "numeric-suffixes="; Options.NumericSuffixes
    Print "numeric-suffix-ignore-macros="; Options.NumericSuffixIgnoreMacros
    Print "notes="; Options.NoteTags
    Print "notes-rgx="; Options.NotesRegex
    Print "boolean-allowed-calls="; Options.BooleanAllowedCalls
    Print "method-static-check-empty="; IIf(Options.MethodStaticCheckEmpty, "true", "false")
    Print "exposed-fields-ignore-all-public="; IIf(Options.ExposedFieldsIgnoreAllPublic, "true", "false")
    Print "exposed-fields-ignore-public="; IIf(Options.ExposedFieldsIgnorePublic, "true", "false")
    Print "declaration-names-strict="; IIf(Options.DeclarationNamesStrict, "true", "false")
    Print "declaration-names-ignore-macros="; IIf(Options.DeclarationNamesIgnoreMacros, "true", "false")
    Print "const-return-ignore-macros="; IIf(Options.ConstReturnIgnoreMacros, "true", "false")
    Print "redundant-declarations-ignore-macros="; IIf(Options.RedundantDeclarationsIgnoreMacros, "true", "false")
    Dim As Integer RequiredPosition = 1
    Do While RequiredPosition <= Len(Options.RequiredIncludePaths)
        Dim As Integer RequiredEnding = InStr(RequiredPosition, Options.RequiredIncludePaths, Chr(10))
        If RequiredEnding = 0 Then Exit Do
        Print "required-include="; Mid(Options.RequiredIncludePaths, RequiredPosition, RequiredEnding - RequiredPosition)
        RequiredPosition = RequiredEnding + 1
    Loop
    Print "ignored-include-files-rgx="; Options.IgnoredIncludeFilesRegex
    FacadeHeaderPrintSettings
    Print "override-dummy-names-rgx="; Options.OverrideDummyNamesRegex
    Print "parameter-types-suppress-dummy-args="; IIf(Options.ParameterTypesSuppressDummyArgs, "true", "false")
    Print "parameter-types-ignore-fully-untyped="; IIf(Options.ParameterTypesIgnoreFullyUntyped, "true", "false")
    Print "parameter-types-dummy-names-rgx="; Options.ParameterTypesDummyNamesRegex
    Print "external-suppression-prefixes="; JoinedStringList(ExternalSuppressionPrefixes(), _
        ExternalSuppressionPrefixCount)
    Print "FB-LINTER SETTINGS"
    Print "version="; FBLINT_VERSION
    Print "engine="; Options.Engine
    Print "ruleset="; FBLINT_RULESET_VERSION
    Print "config="; IIf(Len(LoadedConfigPath) = 0, "<none>", LoadedConfigPath)
    Print "profile="; Options.Profile
    Print "target="; Options.Target
    Print "semantic-analysis="; _
        IIf(Options.SemanticAnalysis <> 0, "true", "false")
    Print "assertion-mutable-inputs-only="; IIf(Options.AssertionMutableInputsOnly, "true", "false")
    Print "allow-modulo-comparison-to-zero="; IIf(Options.AllowModuloComparisonToZero, "true", "false")
    Print "check-implicit-widening-casts="; IIf(Options.CheckImplicitWideningCasts, "true", "false")
    Print "semantic-bundle="; IIf(Len(Options.SemanticBundle) = 0, _
        "<none>", Options.SemanticBundle)
    Print "context-rule-cache="; _
        IIf(Options.ContextRuleCache <> 0, "true", "false")
    Print "semantic-core-cache="; _
        IIf(Options.SemanticCoreCache <> 0, "true", "false")
    Print "semantic-call-cache="; _
        IIf(Options.SemanticCallCache <> 0, "true", "false")
    Print "check-profile="; IIf(Options.CheckProfile <> 0, "true", "false")
    Print "require-semantic="; IIf(Options.RequireSemantic <> 0, "true", "false")
    Print "show-semantic="; IIf(Options.ShowSemantic <> 0 OrElse _
        Options.RequireSemantic <> 0, "true", "false")
    Print "compiler="; IIf(Len(Options.CompilerPath) = 0, _
        "<auto>", Options.CompilerPath)
    Print "compiler-link="; IIf(Options.CompilerLink, "true", "false")
    Print "format="; Options.OutputFormat
    Print "output-file="; IIf(Len(Options.OutputPath) = 0, "<stdout>", Options.OutputPath)
    Print "copyright-notice-rgx="; IIf(Options.CopyrightPatternConfigured, Options.CopyrightNoticeRegex, "<default>")
    Print "copyright-author="; Options.CopyrightAuthor
    Print "copyright-min-file-size="; Options.CopyrightMinFileSize
    Print "progress="; IIf(Options.Progress <> 0, "true", "false")
    Print "jobs="; Options.Jobs
    If Options.AutoIndentWidth <> 0 Then
        Print "indent-width=auto"
    Else
        Print "indent-width="; Options.IndentWidth
    End If
    Print "max-line-length="; Options.MaxLineLength
    Print "max-display-line-length="; Options.MaxDisplayLineLength
    Print "max-doc-line-length="; Options.MaxDocLineLength
    Print "line-tab-width="; Options.LineTabWidth
    Print "ignore-long-lines="; Options.IgnoreLongLines
    Print "ignore-pattern-in-long-lines="; Options.IgnorePatternInLongLines
    Print "ignore-overlong-task-comments="; Options.IgnoreOverlongTaskComments
    Print "line-length-task-tags="; Options.LineLengthTaskTags
    Print "expected-line-ending="; Options.ExpectedLineEnding
    Print "max-routine-lines="; Options.MaxRoutineLength
    Print "max-module-lines="; Options.MaxModuleLines
    Print "max-instance-fields="; Options.MaxInstanceFields
    Print "max-ancestors="; Options.MaxAncestors
    Print "ignored-parents="; Options.IgnoredParents
    Print "pass-by-value-size-limit="; Options.PassByValueSizeLimit
    Print "trivial-copy-size-limit="; IIf(Options.TrivialCopySizeLimit < 0, "auto", LTrim(Str(Options.TrivialCopySizeLimit)))
    Print "signal-handler-safe-set="; Options.SignalHandlerSafeSet
    Print "enum-allow-zero-first="; IIf(Options.EnumAllowZeroFirst, "true", "false")
    Print "enum-allow-sequential="; IIf(Options.EnumAllowSequential, "true", "false")
    Print "enum-allow-references="; IIf(Options.EnumAllowReferences, "true", "false")
    Print "mt-unsafe-function-set="; Options.MtUnsafeFunctionSet
    Print "unsafe-functions-defaults="; IIf(Options.UnsafeFunctionsDefaults, "true", "false")
    Print "unsafe-functions-more="; IIf(Options.UnsafeFunctionsMore, "true", "false")
    Print "unsafe-functions-annex-k="; Options.UnsafeFunctionsAnnexK
    Print "unsafe-functions-custom="; Options.UnsafeFunctionsCustom
    Print "deprecated-arguments="; Options.DeprecatedArguments
    Print "deprecated-types="; Options.DeprecatedTypes
    Print "identifier-name-patterns="; Options.IdentifierNamePatterns
    Print "preferred-includes="; Options.PreferredIncludes
    Print "declaration-order="; Options.DeclarationOrder
    Print "allowed-using-namespaces="; Options.AllowedUsingNamespaces
    Print "qualified-path-max-segments="; LTrim(Str(Options.QualifiedPathMaxSegments))
    Print "qualified-path-exempt-namespaces="; Options.QualifiedPathExemptNamespaces
    Print "implicit-bool-allow-integer-conditions="; IIf(Options.ImplicitBoolAllowIntegerConditions, "true", "false")
    Print "implicit-bool-allow-pointer-conditions="; IIf(Options.ImplicitBoolAllowPointerConditions, "true", "false")
    Print "implicit-bool-allow-logical-results="; IIf(Options.ImplicitBoolAllowLogicalResults, "true", "false")
    Print "bool-literals-ignore-macros="; IIf(Options.BoolLiteralsIgnoreMacros, "true", "false")
    Print "unhandled-self-assignment-warn-only-if-suspicious-field="; _
        IIf(Options.UnhandledSelfAssignmentSuspiciousOnly, "true", "false")
    Print "suspicious-enum-strict="; IIf(Options.SuspiciousEnumStrict, "true", "false")
    Print "tagged-union-strict="; IIf(Options.TaggedUnionStrict, "true", "false")
    Print "tagged-union-counting-enum-heuristic="; _
        IIf(Options.TaggedUnionCountingEnumHeuristic, "true", "false")
    Print "tagged-union-counting-prefixes="; Options.TaggedUnionCountingPrefixes
    Print "tagged-union-counting-suffixes="; Options.TaggedUnionCountingSuffixes
    Print "signed-byte-ignored-types="; Options.SignedByteIgnoredTypes
    Print "signed-byte-comparisons="; IIf(Options.SignedByteComparisons, "true", "false")
    Print "ignored-unnamed-parameter-types="; Options.IgnoredUnnamedParameterTypes
    Print "max-public-methods="; Options.MaxPublicMethods
    Print "const-literal-digits-threshold="; Options.ConstLiteralDigitsThreshold
    Print "virtual-near-miss-distance="; Options.VirtualNearMissDistance
    Print "override-visibility-change="; Options.OverrideVisibilityChange
    Print "override-check-destructors="; IIf(Options.OverrideCheckDestructors, "true", "false")
    Print "override-ignore-destructors="; IIf(Options.OverrideIgnoreDestructors, "true", "false")
    Print "override-check-operators="; IIf(Options.OverrideCheckOperators, "true", "false")
    Print "override-ignored-functions="; Options.OverrideIgnoredFunctions
    Print "raw-memory-set-names="; Options.RawMemorySetNames
    Print "raw-memory-copy-names="; Options.RawMemoryCopyNames
    Print "raw-memory-compare-names="; Options.RawMemoryCompareNames
    Print "suspicious-string-compare-implicit="; IIf(Options.SuspiciousCompareImplicit, "true", "false")
    Print "suspicious-string-compare-logical-not="; IIf(Options.SuspiciousCompareLogicalNot, "true", "false")
    Print "decimal-string-types="; Options.DecimalStringTypes
    Print "size-empty-equivalent-types="; Options.SizeEmptyEquivalentTypes
    Print "default-empty-equivalent-types="; Options.DefaultEmptyEquivalentTypes
    Print "empty-string-equivalent-types="; Options.EmptyStringEquivalentTypes
    Print "sign-only-compare-functions="; Options.SignOnlyCompareFunctions
    Print "compare-equality-equivalent-types="; Options.CompareEqualityEquivalentTypes
    Print "data-subscript-equivalent-types="; Options.DataSubscriptEquivalentTypes
    Print "allowed-confusables="; Options.AllowedConfusables
    Print "unicode-confusables="; IIf(Options.UnicodeConfusables <> 0, "true", "false")
    Print "max-complexity="; Options.MaxRoutineComplexity
    Print "max-type-complexity="; Options.MaxTypeComplexity
    Print "max-returns="; Options.MaxReturns
    Print "min-duplicate-statements="; Options.DuplicateCodeMinStatements
    Print "max-statements="; Options.MaxStatements
    Print "max-branches="; Options.MaxBranches
    Print "max-nesting="; Options.MaxRoutineNesting
    Print "max-case-fanout="; Options.MaxCaseFanout
    Print "max-procedure-parameters="; Options.MaxProcedureParameters
    Print "max-procedure-locals="; Options.MaxProcedureLocals
    Print "max-arguments="; Options.MaxArguments
    Print "max-positional-arguments="; Options.MaxPositionalArguments
    Print "max-procedure-bindings="; Options.MaxProcedureBindings
    Print "ignored-argument-names="; Options.IgnoredArgumentNames
    Print "max-boolean-expressions="; Options.MaxBooleanExpressions
    Print "max-boolean-parameters="; Options.MaxBooleanParameters
    Print "max-boolean-fields="; Options.MaxBooleanFields
    Print "allow-magic-value-types="; Options.MagicAllowedTypes
    Print "allow-magic-values="; Options.MagicAllowedValues
    Print "extend-allow-magic-values="; Options.MagicExtendedValues
    Print "min-ident-chars="; Options.MinIdentChars
    Print "allowed-short-identifiers="; Options.AllowedShortIdentifiers
    Print "disallowed-names="; Options.DisallowedNames
    Print "disallowed-name-patterns="; Options.DisallowedNamePatterns
    Print "allowed-names="; Options.AllowedNames
    Print "allowed-name-patterns="; Options.AllowedNamePatterns
    Print "unused-nontrivial-include-types="; Options.UnusedNontrivialIncludeTypes
    Print "significant-drop-types="; Options.SignificantDropTypes
    Print "unused-nontrivial-exclude-types="; Options.UnusedNontrivialExcludeTypes
    Print "disallowed-types="; Options.DisallowedTypes
    Print "disallowed-fields="; Options.DisallowedFields
    Print "disallowed-methods="; Options.DisallowedMethods
    Print "banned-api="; Options.BannedApis
    Print "extend-banned-api="; Options.ExtendedBannedApis
    Print "bad-builtins="; Options.BadBuiltins
    Print "required-includes="; Options.RequiredIncludes
    Print "nested-include-allowlist="; Options.NestedIncludeAllowlist
    Print "header-guard-extensions="; Options.HeaderGuardExtensions
    Print "header-guard-root="; Options.HeaderGuardRoot
    Print "literal-temp-prefixes="; JsonEscape(LiteralSecurityPrefixes())
    Print "dummy-variable-rgx="; Options.DummyVariableRegex
    Print "disallowed-macros="; Options.DisallowedMacros
    Print "disallowed-temporary-types="; Options.DisallowedTemporaryTypes
    Print "allowed-name-prefixes="; Options.AllowedNamePrefixes
    Print "allow-exact-name-repetitions="; IIf(Options.AllowExactNameRepetitions, "true", "false")
    Print "enum-variant-name-threshold="; LTrim(Str(Options.EnumVariantNameThreshold))
    Print "struct-field-name-threshold="; LTrim(Str(Options.StructFieldNameThreshold))
    Print "avoid-breaking-exported-api="; IIf(Options.AvoidBreakingExportedApi, "true", "false")
    Print "upper-case-acronyms-aggressive="; IIf(Options.UpperCaseAcronymsAggressive, "true", "false")
    Print "special-member-ignore-macros="; IIf(Options.SpecialMembersIgnoreMacros, "true", "false")
    Print "downcast-strict-mode="; IIf(Options.DowncastStrictMode, "true", "false")
    Print "ignore-inherited-virtual-functions="; IIf(Options.IgnoreInheritedVirtualFunctions, "true", "false")
    Print "min-ident-chars-check-overrides="; IIf(Options.MinIdentCharsCheckOverrides, "true", "false")
    Print "post-test-loop-ignore-macros="; IIf(Options.PostTestLoopIgnoreMacros, "true", "false")
    Print "max-cognitive-complexity="; Options.MaxCognitiveComplexity
    Print "cognitive-complexity-ignore-macros="; IIf(Options.CognitiveComplexityIgnoreMacros, "true", "false")
    Print "trivial-select-ignore-macros="; IIf(Options.TrivialSelectIgnoreMacros, "true", "false")
    Print "anonymous-header-extensions="; Options.AnonymousHeaderExtensions
    Print "global-import-header-extensions="; Options.GlobalImportHeaderExtensions
    Print "namespace-short-lines="; LTrim(Str(Options.NamespaceShortLines))
    Print "namespace-comment-spaces="; LTrim(Str(Options.NamespaceCommentSpaces))
    Print "allow-omitting-namespace-comments="; IIf(Options.AllowOmittingNamespaceComments, "true", "false")
    Print "max-single-char-names="; Options.MaxSingleCharNames
    Print "max-warnings="; Options.MaxWarnings
    Print "honor-suppressions="; IIf(Options.HonorSuppressions, "true", "false")
    Print "report-unused-suppressions="; _
        IIf(Options.ReportUnusedSuppressions, "true", "false")
    Print "select="; JoinedStringList(SelectedRules(), SelectedRuleCount)
    Print "ignore="; JoinedStringList(IgnoredRules(), IgnoredRuleCount)
    Print "exclude="; JoinedStringList(ExcludePatterns(), ExcludePatternCount)
    Print "repeatable-includes="; JoinedStringList(RepeatableIncludePatterns(), _
        RepeatableIncludePatternCount)
    Print "fix-type="; Options.FixType
    Print "unsafe-fixes="; IIf(Options.UnsafeFixes, "true", "false")
End Sub

Function RuleCatalogContains(ByRef RuleId As String) As Integer
    Dim As String SearchText

    SearchText = "|" + FBLINT_RULE_CATALOG + "|"
    If InStr(SearchText, "|" + UCase(Trim(RuleId)) + "|") <> 0 Then Return -1
    Return 0
End Function

Function RuleFamilyPrefixName(ByRef Work As String) As String
    If StartsWithText(Work, "FBL-ABI-") Then Return "bindings and ABI"
    If StartsWithText(Work, "FBL-API-") Then Return "API design"
    If StartsWithText(Work, "FBL-ASSIGN-") Then Return "assignment correctness"
    If StartsWithText(Work, "FBL-ARR-") Then Return "array safety"
    If StartsWithText(Work, "FBL-BOOL-") Then Return "Boolean logic"
    If StartsWithText(Work, "FBL-BUILD-") Then Return "build consistency"
    If StartsWithText(Work, "FBL-CASE-") Then Return "case and branch structure"
    If StartsWithText(Work, "FBL-CF-") Then Return "control flow"
    If StartsWithText(Work, "FBL-COMP-") Then Return "compatibility"
    If StartsWithText(Work, "FBL-CTOR-") Then Return "constructor correctness"
    If StartsWithText(Work, "FBL-DATA-") Then Return "data flow"
    If StartsWithText(Work, "FBL-DECL-") Then Return "declarations"
    If StartsWithText(Work, "FBL-DESIGN-") Then Return "design and complexity"
    If StartsWithText(Work, "FBL-DOC-") Then Return "documentation and suppressions"
    If StartsWithText(Work, "FBL-DTOR-") Then Return "destruction interfaces"
    If StartsWithText(Work, "FBL-ERR-") Then Return "error handling"
    If StartsWithText(Work, "FBL-FMT-") Then Return "formatting"
    If StartsWithText(Work, "FBL-INC-") Then Return "include structure"
    If StartsWithText(Work, "FBL-INIT-") Then Return "initialization safety"
    If StartsWithText(Work, "FBL-IO-") Then Return "input and output safety"
    If StartsWithText(Work, "FBL-LOOP-") Then Return "loop correctness"
    If StartsWithText(Work, "FBL-LIFE-") Then Return "object lifecycle"
    If StartsWithText(Work, "FBL-LINK-") Then Return "linkage design"
    If StartsWithText(Work, "FBL-MEM-") Then Return "memory management"
    If StartsWithText(Work, "FBL-METH-") Then Return "method body maintenance"
    If StartsWithText(Work, "FBL-NUM-") Then Return "numeric correctness"
    If StartsWithText(Work, "FBL-NAME-") Then Return "naming"
    If StartsWithText(Work, "FBL-OPT-") Then Return "compiler options"
    If StartsWithText(Work, "FBL-PAIR-") Then Return "resource pairing"
    If StartsWithText(Work, "FBL-PP-") Then Return "preprocessor macros"
    If StartsWithText(Work, "FBL-PERF-") Then Return "copy performance"
    If StartsWithText(Work, "FBL-PTR-") Then Return "pointer safety"
    If StartsWithText(Work, "FBL-RET-") Then Return "return-value correctness"
    If StartsWithText(Work, "FBL-SEC-") Then Return "security"
    If StartsWithText(Work, "FBL-STR-") Then Return "string safety"
    If StartsWithText(Work, "FBL-THREAD-") Then Return "thread safety"
    If StartsWithText(Work, "FBL-VA-") Then Return "C variadic argument safety"
    If StartsWithText(Work, "FBL-TEST-") Then Return "test quality"

    Return ""
End Function

Function RuleFamilyName(ByRef RuleId As String) As String
    Dim As String Work
    Dim As String PrefixFamily

    Work = UCase(RuleId)
    PrefixFamily = RuleFamilyPrefixName(Work)
    If Len(PrefixFamily) <> 0 Then Return PrefixFamily

    Select Case Work
        Case "FBL300"
            Return "symbols"
        Case "FBL101"
            Return "control flow"
        Case "FBL004", "FBL007"
            Return "portability"
        Case "FBL005"
            Return "correctness"
        Case "FBL008"
            Return "security"
        Case "FBL012"
            Return "design and complexity"
        Case "FBL020"
            Return "documentation and suppressions"
        Case "FBL021"
            Return "documentation and suppressions"
        Case "FBL022"
            Return "documentation and suppressions"
        Case "FBL023"
            Return "documentation and suppressions"
        Case "FBL024"
            Return "documentation and suppressions"
        Case "FBL025"
            Return "documentation and suppressions"
        Case "FBL026"
            Return "documentation and suppressions"
        Case "FBL030"
            Return "documentation and suppressions"
        Case "FBL031"
            Return "documentation and suppressions"
        Case "FBL032"
            Return "documentation and suppressions"
        Case "FBL100"
            Return "include structure"
        Case "FBL102"
            Return "security"
        Case "FBL103"
            Return "reliability"
        Case "FBL104"
            Return "readability"
        Case "FBL110"
            Return "design and complexity"
        Case "FBL111"
            Return "design and complexity"
        Case "FBL112"
            Return "correctness"
        Case "FBL113"
            Return "design and complexity"
        Case "FBL314"
            Return "bindings and ABI"
        Case "FBL301"
            Return "shared-state ownership"
        Case "FBL316"
            Return "pointer safety"
        Case "FBL320"
            Return "bindings and ABI"
        Case "FBL601", "FBL613"
            Return "error handling"
        Case "FBL610"
            Return "control flow"
        Case "FBL602"
            Return "loop correctness"
        Case "FBL603"
            Return "Boolean logic"
        Case "FBL321"
            Return "type safety"
        Case "FBL500"
            Return "string safety"
        Case "FBL510"
            Return "string safety"
        Case "FBL513"
            Return "string safety"
        Case "FBL514"
            Return "string safety"
        Case "FBL516"
            Return "string safety"
        Case "FBL517"
            Return "input and output safety"
        Case "FBL318", "FBL319"
            Return "resource pairing"
        Case "FBL014"
            Return "documentation and suppressions"
        Case "FBL001", "FBL003", "FBL009", "FBL010", _
             "FBL015", "FBL016", "FBL017", "FBL018", "FBL019"
            Return "formatting"
        Case "FBL802"
            Return "memory management"
        Case "FBL426", "FBL428"
            Return "type safety"
        Case "FBL317", "FBL520", "FBL521", "FBL522", "FBL523", "FBL524"
            Return "array safety"
        Case "FBL700", "FBL701", "FBL710", "FBL720", "FBL730", "FBL731", _
             "FBL740", "FBL750", "FBL754", "FBL780", "FBL781"
            Return "target portability"
        Case "FBL770", "FBL771"
            Return "embedded targets"
        Case "FBL790", "FBL791"
            Return "retro target compatibility"
        Case "FBL733", "FBL734", "FBL737"
            Return "graphics compatibility"
        Case "FBL702", "FBL703", "FBL704", "FBL705"
            Return "networking"
        Case "FBL711", "FBL712", "FBL713"
            Return "thread safety"
        Case "FBL732"
            Return "graphics compatibility"
        Case "FBL751"
            Return "portability"
        Case "FBL760", "FBL761", "FBL762", "FBL763"
            Return "file I/O safety"
        Case "FBL900", "FBL950"
            Return "include structure"
        Case "FBL930", "FBL931", "FBL932", "FBL970", "FBL971"
            Return "bindings and ABI"
        Case "FBL951", "FBL953"
            Return "preprocessor boundaries"
        Case "FBL972"
            Return "native code boundaries"
        Case "FBL525"
            Return "stack usage"
        Case "FBL006", "FBL011"
            Return "maintenance"
        Case "FBL114"
            Return "design and complexity"
        Case "FBL-STYLE-001"
            Return "style and readability"
        Case "FBL-STYLE-003"
            Return "style and readability"
        Case "FBL-STYLE-004"
            Return "style and readability"
        Case "FBL-STYLE-005"
            Return "style and readability"
        Case "FBL-STYLE-006", "FBL-STYLE-007", "FBL-STYLE-008", _
             "FBL-STYLE-009", "FBL-STYLE-010", "FBL-STYLE-011", "FBL-STYLE-012", "FBL-STYLE-013", "FBL-STYLE-014"
            Return "style and readability"
        Case "FBL-ENUM-001", "FBL-ENUM-002", "FBL-ENUM-003", "FBL-ENUM-004", "FBL-ENUM-005", "FBL-ENUM-006", "FBL-ENUM-007"
            Return "enumeration consistency"
    End Select

    Return "core analysis"
End Function

Function RuleSummaryText(ByRef RuleId As String) As String
    If UCase(RuleId) = "FBL-VA-001" Then Return _
        "Explicit analyzer: compiler flow can use an uninitialized or ended Cva_List, restart or overwrite a live list, copy invalid storage, or leave a list unended at normal exit. " + _
        "Direct local storage and supported native operations are checked; fields, arrays, opaque effects and external consumers remain unknown. No automatic repair."
    If UCase(RuleId) = "FBL-VA-002" Then Return _
        "Explicit analyzer: every entry path reaches Cva_Arg before a condition can confirm that a variadic argument is present. " + _
        "Only compiler-selected direct Cva_Arg operations and complete procedure flow are checked. No automatic repair."
    If UCase(RuleId) = "FBL-NAME-011" Then Return _
        "Opt-in or style: compiler-confirmed named types, aliases, enums and named-enum members use all-uppercase acronym spellings. " + _
        "Aggressive mode also checks acronym runs in mixed-case names. Anonymous enum members and foreign ABI names are excluded. " + _
        "No automatic rename."
    If UCase(RuleId) = "FBL-DESIGN-022" Then Return "Review equivalent compiler-selected statement sequences across distinct source files."
    If UCase(RuleId) = "FBL-SEC-029" Then Return "Review group-ID changes after user-ID changes."
    If UCase(RuleId) = "FBL-LIFE-005" Then Return "Review opportunities to narrow significant object lifetimes."
    If UCase(RuleId) = "FBL-THREAD-009" Then Return "Review locally created mutexes that do not synchronize shared work."
    If UCase(RuleId) = "FBL-API-047" Then Return "Review CFErrorRef output declarations and nullable stores on Darwin."
    If UCase(RuleId) = "FBL-API-048" Then Return "Review proven Core Foundation array bounds on Darwin."
    If UCase(RuleId) = "FBL-API-049" Then Return "Review pointer-sized Core Foundation container values on Darwin."
    If UCase(RuleId) = "FBL-DATA-012" Then Return "Review a source local scalar read and exact write in sibling parts of one expression. No automatic rewrite."
    If UCase(RuleId) = "FBL-INC-017" Then Return "Configured required files must occur in the compiler opened-dependency set; direct, transitive and command-line includes count. No automatic edits."
    If UCase(RuleId) = "FBL-INC-006" Then Return _
        "Explicit-only: a source-owned mutable DIM SHARED or COMMON SHARED definition in a guarded public .bi/.inc exposes global storage to its includers. " + _
        "Ordinary .bas globals, EXTERN declarations and aliases to other storage are outside this policy. Review keeping shared state in one implementation module; no automatic rewrite."
    If UCase(RuleId) = "FBL-CF-001" Then Return _
        "Compiler-owned dead-operation check shared with FBL610. A runtime operation is reported only when all procedure-entry paths prove its statement unreachable. " + _
        "Unused procedures, labels and compile-only declarations are not dead operations. No automatic deletion."
    If UCase(RuleId) = "FBL-DOC-TODO-008" Then Return _
        "The selected TODO-attribution check requires a nonblank closed (owner) form or a colon followed by owner - details. " + _
        "It validates written syntax, not whether the person or issue exists. Tag, colon, description and link policies remain separate."
    If UCase(RuleId) = "FBL-IO-018" Then Return _
        "A compiler-selected Dir continuation uses an earlier search state after another mask replaces the thread's directory search. " + _
        "The check uses local call results and same-procedure control flow; arbitrary iterator protocols and interprocedural effects remain outside. No automatic rewrite."
    If UCase(RuleId) = "FBL310" Then Return _
        "Compiler error 42 marks an identifier the compiler could not resolve in the active declaration scope. " + _
        "The linter uses the structured diagnostic's spelling and physical point after validating the complete diagnostic set. " + _
        "It does not infer undefined names from text; standalone includes and dialect-specific implicit names remain outside."
    If UCase(RuleId) = "FBL311" Then Return _
        "A compiler-bound source local scalar or pointer variable/constant has no resolved read or address use in the translation unit. " + _
        "Macro references, ByRef/address uses and FOR-counter execution count as uses. Parameters, shared/static/external storage and nontrivial UDTs are excluded; no automatic deletion."
    If UCase(RuleId) = "FBL312" Then Return _
        "Compiler control flow reaches a read of a local explicit Any variable before a definite write. " + _
        "FreeBASIC initializes ordinary local values; the explicit Any marker removes that guarantee. " + _
        "A declaration without an initializer alone is not reported."
    If UCase(RuleId) = "FBL313" Then Return _
        "A procedure-local variable, constant or parameter hides an earlier visible shared global or constant in an enclosing namespace. " + _
        "Compiler-owned lexical owners and declaration order define visibility; local-on-local shadowing is covered by FBL-DECL-022. " + _
        "Project-wide imports are not inferred."
    If UCase(RuleId) = "FBL-INC-023" Then Return _
    "Explicit analyzer: an externally linked procedure body or Public Dim Shared definition in a .bi or .inc file is emitted by at least two complete supplied compilation roots. " + _
    "Module-private procedures, ordinary Dim Shared, Common Shared, declarations, macros and incomplete models stay quiet. " + _
    "Move the definition to one .bas module and retain only its declaration in the header; no automatic rewrite."
    If UCase(RuleId) = "FBL-CTOR-006" Then Return "Explicit-only analyzer: report a compiler-selected implicit conversion constructor at the use site. Written Type(...) construction, default and copy construction stay quiet. FreeBASIC has no EXPLICIT constructor modifier, so no declaration rewrite is proposed."
    If UCase(RuleId) = "FBL-DESIGN-025" Then Return "Explicit McCabe source decision policy: one base path plus IF/ELSEIF arms, loops, non-default CASE clauses and native computed-dispatch choices. Uses --max-complexity; does not count Boolean operands or compiler-generated comparisons. No automatic rewrite."
    If UCase(RuleId) = "FBL-BOOL-045" Then Return _
        "Original IIf arms have identical compiler-observed structures, including selected types and bindings. " + _
        "Review the conditional while preserving condition evaluation, result conversions and temporary " + _
        "lifetimes. Effectful calls are not declared pure; no automatic rewrite is offered."
    If UCase(RuleId) = "FBL-BOOL-046" Then Return _
        "Explicit review: a simple If/Else assigns same-type scalar values to one destination. Consider IIf " + _
        "when clearer. Calls, macro-expanded arms, multi-statement branches and cleanup-sensitive values " + _
        "remain quiet; no automatic rewrite is offered."
    If UCase(RuleId) = "FBL-BOOL-047" Then Return _
        "Explicit review: a compiler-selected IIf uses built-in Boolean Not or a canonical comparison as its " + _
        "condition. Consider swapping the arms to remove Not while preserving condition evaluation; no " + _
        "automatic rewrite is offered."
    If UCase(RuleId) = "FBL-NUM-060" Then Return _
        "Review reversed operands in guarded subtraction that can wrap in unsigned arithmetic or conversion. " + _
        "Preserve evaluation and result conversion behavior; no automatic rewrite is offered."
    If UCase(RuleId) = "FBL-NUM-053" Then Return "Explicit-only: review signed Byte widening, equality with UByte and original indices when the value represents an encoded byte. Numeric Byte values may be intentional; no automatic rewrite."
    If UCase(RuleId) = "FBL-PTR-049" Then Return "Explicit-only: Const qualifies a selected pointer typedef while its immediate pointee remains mutable. Review the intended qualifier; no automatic rewrite."
    If UCase(RuleId) = "FBL-RET-014" Then Return "Explicit LEN result policy: review non-integer result domains and proved negative final writes on normal return paths. Native conversions, overwritten writes and zero defaults remain distinct. No automatic rewrite."
    If UCase(RuleId) = "FBL-RET-013" Then Return "Explicit-only: a trivial instance getter returns a different field while its actual receiver exposes a same-typed field matching the getter name. Requires one result statement and no explicit parameters; no automatic rewrite."
    If UCase(RuleId) = "FBL-API-046" Then Return "Explicit-only analyzer: an omitted optional argument aliases persistent storage written through its formal or a selected direct callee. FreeBASIC evaluates defaults per call; no automatic API rewrite."
    If UCase(RuleId) = "FBL-BOOL-039" Then Return "Explicit-only: repeated comparison alternatives in whole IF predicates and executable expression groups, including alternatives separated by proved stable predicates. Preserve comparison domains, evaluation, scopes and exits; no automatic rewrite."
    If UCase(RuleId) = "FBL-BOOL-040" Then Return "Explicit-only: common branch statements. Preserve branch selection, bindings, scope and cleanup; no automatic rewrite."
    If UCase(RuleId) = "FBL-CASE-014" Then Return "Explicit selection: Clippy single_match and single_match_else. Review an ordinary SELECT with one constant comparison and an eligible fallback. Preserve evaluation order, scopes, comments and EXIT SELECT targets; no automatic rewrite."
    If UCase(RuleId) = "FBL-CASE-013" Then Return "Explicit selection: Clippy match_same_arms. Compare complete native CASE bodies and prove alternatives can be grouped without changing first-match order, comparison effects, control targets or local lifetimes. No automatic merge."
    If UCase(RuleId) = "FBL-ASSIGN-008" Then Return "Explicit selection: bugprone-unhandled-self-assignment and cert-oop54-cpp. Review exact source copy Operator Let definitions for an identity guard or complete copy-first/swap implementation. The default suspicious-field filter can be disabled for the CERT all-field scope. No automatic rewrite."
    If UCase(RuleId) = "FBL-ASSIGN-009" Then Return "Explicit selection: clang-analyzer-cplusplus.SelfAssignment. Analyze exact copy Operator Let bodies with This and the source aliased; report concrete pointer-field reads or releases after release. Correlated branches and IIF use bounded path state. This is not a direct x=x style warning; no automatic rewrite."
    If UCase(RuleId) = "FBL-PTR-046" Then Return "Explicit selection: clang-analyzer-cplusplus.ArrayDelete. Prove stable local New[] ownership, derived/base layouts and Delete[] lowering. Report a wrong array stride for static destructor traversal or unproved destructor dispatch. Escaped owners and unknown layouts remain unproved; preserve the allocated pointer type. No automatic rewrite."
    If UCase(RuleId) = "FBL-PTR-045" Then Return "Explicit selection: bugprone-bitwise-pointer-cast. Review a complete target-width memcpy between direct source pointer slots; typed pointer assignment or explicit CPtr makes the conversion visible. Partial/dynamic copies and unknown aliases stay quiet; no automatic rewrite."
    If UCase(RuleId) = "FBL-PTR-054" Then Return "Explicit analyzer: review a complete target-width memcpy between direct source-owned T and T Ptr storage. Exact pointee identity and copy size are required. No automatic rewrite."
    If UCase(RuleId) = "FBL-STR-042" Then Return "Explicit analyzer: a native String argument is rebuilt through StrPtr or SAdd. Review the original String because the round trip can truncate embedded NUL bytes. No automatic rewrite."
    If UCase(RuleId) = "FBL-STR-027" Then Return "Explicit selection: bugprone-not-null-terminated-result. Review exact C memory/string counts equal to a direct source length, or a bounded comparison including its terminator. Copy results require distinct fixed storage. Pointer destinations and wmemchr remain outside this partial policy; no automatic rewrite."
    If UCase(RuleId) = "FBL-SEC-030" Then Return _
        "Explicit selection: bugprone-signal-handler, cert-sig30-c and native C-ABI portion of cert-msc54-cpp. " + _
        "Follow physical/macro calls and lowered runtime work from direct C handlers once per reachable procedure. " + _
        "Report unsafe external calls and unverifiable indirect/virtual targets. POSIX names require a POSIX target. " + _
        "No signal delivery or automatic rewrite."
    If UCase(RuleId) = "FBL-API-040" Then Return "Explicit selection: bugprone-swapped-arguments. Adjacent original arguments require built-in or user-defined implicit conversions and fit the opposite formal types. Selected call identities, exact conversions and physical/macro sites are required; explicit casts and same numeric families stay quiet. No automatic rewrite."
    If UCase(RuleId) = "FBL-INC-018" Then Return "Configured facade headers aggregate includes/USING rather than defining own native code. Strict mode also rejects active includes/USING. CPP-only guards/metadata remain allowed. Scope is relative to actual file visits, including foreign caller scopes. No purity/Python import claim or automatic removal."
    If UCase(RuleId) = "FBL-ARR-016" Then Return "Explicit selection: local arrays mutated without a query or escape. Preserve allocation, evaluation, alias and cleanup effects; no automatic removal."
    If UCase(RuleId) = "FBL-IO-026" Then Return "Explicit selection: a selected native or external transfer discards its actual amount. Native control-flow def-use distinguishes a checked count from an overwritten or unread one. Preserve intentional partial transfers; no automatic retry."
    If UCase(RuleId) = "FBL-API-044" Then Return "Explicit selection: a parameter value only contributes to direct self-recursive arguments through pure dependencies. Observable uses, writes, escapes and cross-slot dependencies disable this review. Preserve checked arithmetic and interface effects; no automatic removal."
    If UCase(RuleId) = "FBL-API-045" Then Return "Explicit selection: THIS only supplies direct recursive receiver arguments. The shared parameter/receiver graph rejects observable member/address uses and virtual contracts. Preserve dispatch and ABI; no automatic STATIC conversion."
    If UCase(RuleId) = "FBL-PERF-001" Then Return "Opt-in: a nontrivial local copy is only read, including copies initialized from selected Const reference-returning free functions or Const member getters. Native return/receiver identity and lifetime are checked. Review snapshots, copy and cleanup effects; no automatic rewrite."
    If UCase(RuleId) = "FBL-PERF-002" Then Return "Opt-in: an expensive ByVal parameter is not modified through accepted physical and macro uses. Exact surviving macro ByRef nodes are checked against their selected call/formal and copyback facts; mutable or unknown references and escapes remain unsafe. Review ABI, value snapshots and lifetime effects; no signature rewrite."
    If UCase(RuleId) = "FBL-PERF-003" Then Return "Opt-in: a nontrivial array element is copied into a read-only loop local from a rank-one local fixed/dynamic array or qualified array formal. Selected const/value calls, macro-generated formals and pointer-field reads are checked. Resizing, erase, target mutation, escapes, nonlocal/field sources and broader containers remain excluded; review snapshots and lifetime before aliasing. No automatic rewrite."
    If UCase(RuleId) = "FBL-PERF-004" Then Return "Explicit-only: a small compiler-trivial scalar New value has one local owner, pointee-only uses and exact scalar cleanup without escape. Review automatic storage while preserving initialization, allocation failure, scope and release timing. No automatic rewrite."
    If UCase(RuleId) = "FBL-BOOL-009" Then Return _
        "Compiler-owned branch bodies retain selected operations, bindings, values and origins across IF, SELECT, WHILE, DO, FOR, SCOPE and WITH. WITH requires the original receiver expression, selected base and promoted-local receipts. Missing required ownership refuses analysis; unsupported structures remain unmatched. Preserve condition and receiver evaluation; no automatic rewrite or source-text fallback."
    If UCase(RuleId) = "FBL-API-001" Then Return _
        "Adjacent native parameter ranges accept exchanged values. Type mixability, original names and related body uses distinguish intended interfaces. Review confusing ranges without rewriting signatures or changing ABI behavior."
    If UCase(RuleId) = "FBL-DATA-006" Then Return _
        "A local scalar store has no later value read on the accepted reachable control flow. Initialization, joins, loop state and final stores are included. Assembler in-place operations retain a distinct write and operand reads. Macro-written assignments follow the original exclusion. Preserve right-side effects; no automatic removal."
    If UCase(RuleId) = "FBL-DESIGN-023" Then Return _
        "Opt-in: SonarSource-derived cognitive complexity exceeds the configured limit, default 25. Compiler-owned control nesting, original IIf ancestry, logical sequences and written transfers contribute to the score. Optional snapshots are not extra conditionals. Macro exclusion is configurable; recursion cycles are not inferred."
    If UCase(RuleId) = "FBL-METH-009" Then Return _
        "Opt-in: native receiver observations identify an instance method suitable for review as Const. Logical constness, private scalar fields, exact selected calls and interface exclusions apply. Virtual interfaces and unsupported alias effects remain distinct; no signature rewrite."
    If UCase(RuleId) = "FBL-ARR-015" Then Return _
        "Opt-in: dynamic array storage is resized or erased during a compiler-visible traversal of its own bounds. Native bound identity, loop ancestry and reachable mutation sites distinguish changes to unrelated arrays or element values. User-defined iterator contracts are not inferred."
    If UCase(RuleId) = "FBL-THREAD-005" Then Return _
        "Opt-in analyzer: a recognized blocking operation is reachable while a selected mutex is held. Exact native/imported API identity, signatures and reachable lock state are required before atomic publication. Unknown external effects are not guessed; no synchronization rewrite."
    If UCase(RuleId) = "FBL-THREAD-006" Then Return _
        "Opt-in analyzer: a native or imported condition wait lacks a recurring application predicate. One-shot guards, unconditional cycles and wait status alone do not establish that predicate. Exact API linkage, macro-call ownership and compiler flow are required; no synchronization rewrite."
    If UCase(RuleId) = "FBL-INIT-005" Then Return _
        "Opt-in analyzer: a non-local initializer directly reads external or later-defined storage whose initialization order is not established. Native constructor selections, read roles and declaration groups are required. Macro declarations and hidden call effects follow the original exclusion; no initializer reordering."
    If UCase(RuleId) = "FBL-INIT-006" Then Return _
        "Opt-in analyzer: native static initialization dependencies form a cycle through storage and complete direct callees. Value reads, writes, address uses and unevaluated queries are distinct. FreeBASIC local Static construction occurs at first entry. Unknown aliases and hidden effects are not guessed; no ordering rewrite."
    If UCase(RuleId) = "FBL-STR-031" Then Return "Opt-in: case-sensitive native Right comparisons against extension-like literals. Preserve character units, Unicode case properties and exact call/literal identities; no filesystem assumption or rewrite."
    If UCase(RuleId) = "FBL-STR-032" Then Return "Opt-in: non-NFC Unicode in compiler-owned literal source spelling. Unicode17 canonical normalization preserves ASCII escape spelling; no runtime normalization or automatic rewrite."
    If UCase(RuleId) = "FBL-NAME-019" Then Return "Opt-in: similar visible local binding names, using original body formals, native scope ancestry and case-insensitive identities. The original directional comparison exemptions apply; no automatic rename."
    If UCase(RuleId) = "FBL-CF-015" Then Return "Opt-in: review a SELECT with one label, default only, or one label plus default. Preserve evaluation, comparisons, arm scope and transfers; no automatic rewrite. --trivial-select-ignore-macros defaults true."
    If UCase(RuleId) = "FBL-DECL-033" Then Return "Explicit local-item ordering policy: DECLARE, CONST, TYPE, UNION and ENUM follow an ordinary statement in the same native block or arm. DIM/VAR are statements. No hoisting or Rust visibility assumption."
    If UCase(RuleId) = "FBL-RET-012" Then Return "Explicit property policy: an implemented getter has no result-producing syntax or explicit END/ERROR. Empty, abstract and assembly getters remain distinct. This is not definite-return analysis; no automatic rewrite."
    If UCase(RuleId) = "FBL-STR-036" Then Return "Explicit regex policy: a compiler-proved constant pattern and flags select a native regex parser that accepts a literal or assertion-only language. Review direct text tests while preserving final-newline behavior, match options, offsets, code units and capture consumers. No automatic rewrite."
    If UCase(RuleId) = "FBL-STR-035" Then Return "Explicit performance: a compiler-proved constant native regex compilation request lies on a reachable cycle within a source loop. Review reusable regex ownership outside the repeating path; no automatic rewrite."
    If UCase(RuleId) = "FBL-STR-034" Then Return "Explicit correctness: a compiler-proved constant regex pattern is rejected by its selected native parser, flags and code-unit domain. Unknown providers, contexts and storage refuse validation; no source rewrite."
    If UCase(RuleId) = "FBL-STR-033" Then Return _
        "Explicit regex literal policy: accepted original arguments to ABI-qualified regex compiler APIs contain escape-enabled literal parts. " + _
        "Native dialect/Option Escape, original token and join facts establish the mode. User bodies, wrappers and indirect targets are excluded; no automatic prefix rewrite."
    If UCase(RuleId) = "FBL-API-043" Then Return _
        "Configured project API bans using complete native symbol bindings, canonical declaration ownership and fresh physical references. " + _
        "--banned-api uses path|reason|replacement entries separated by semicolons; --extend-banned-api overrides or adds keys. " + _
        "Namespace bans include descendants; more-specific entries win. Other symbols match exactly. Missing optional APIs are quiet. " + _
        "Calls, construction, addresses, fields, constants, types, module variables and Using references are checked; declarations alone are not uses. " + _
        "Typedefs retain their declared identity. No source-name, foreign-link-alias or indirect-callee inference and no automatic replacement."
    If UCase(RuleId) = "FBL-BUILTIN-001" Then Return _
        "Configured FreeBASIC builtin policy using closed native parser observations, not token-shaped calls. " + _
        "--bad-builtins takes unqualified native name|reason|replacement entries separated by semicolons; the default is empty. " + _
        "Accepted intrinsic function syntax (including its overloaded form) and source-selected runtime routines are covered. " + _
        "User functions, declarations, pointer addresses, indirect targets and preprocessor names used as literals are not builtin calls. " + _
        "Every quiet observation participates in closure. Fresh physical B/MR sites and complete counted-builtin-function-uses are required. No automatic replacement."
    If UCase(RuleId) = "FBL-INC-020" Then Return _
        "Opt-in LLVM physical path-derived header-guard policy. Native PPB/PPT/PPD/PPE/ML ownership, counted closure and fresh source bytes " + _
        "establish guards and exact written names. Once protection is accepted, but existing whole-file guards still receive naming checks. " + _
        "Inactive bodies are not invented. Existing closing comments must match; absent comments are allowed. --header-guard-extensions defaults" + _
        " to bi;inc. --header-guard-root limits scope and derives portable project-relative names. Identifier sanitization and a SHA-256 suffix " + _
        "keep long names valid. No automatic macro rename or insertion."
    If UCase(RuleId) = "FBL-FILE-NAME-002" Then Return _
        "Explicit non-ASCII include-request portability policy. Counted compiler INC facts and original physical/direct macro-invocation " + _
        "locations establish written requests. Resolved ambient directories and compiler preincludes are separate; no identifier error, file " + _
        "rename or automatic fix is implied."
    If UCase(RuleId) = "FBL-INC-022" Then Return _
        "Explicit include-placement review using counted native include requests and captured procedure/block/namespace owners. " + _
        "Module/namespace scope, including module control-flow blocks and enumeration containers, is quiet; procedure and TYPE/UNION scope is reviewed. " + _
        "Inactive directives and compiler preincludes are excluded; macros and once-skipped requests remain observed. " + _
        "--nested-include-allowlist is an exact requested-spelling semicolon list, empty by default. " + _
        "Generated headers require deliberate allowances or suppressions, not filename guesses. No automatic relocation."
    If UCase(RuleId) = "FBL-INC-021" Then Return _
        "Project-configured required include request spellings, separated by semicolons; default empty. " + _
        "Each native root must actively request each spelling directly from source in the analyzed compiler context. " + _
        "Case, separators, dot segments and filename whitespace are significant. Macro-expanded and once-skipped source requests count; " + _
        "transitive, inactive and command-line includes do not. Closed counted-include-requests and fresh source bytes are required. " + _
        "Missing requirements are anchored at root 1:1, not a guessed insertion point. No automatic insertion."
    If UCase(RuleId) = "FBL-SEC-035" Then Return "Explicit possible-hazard policy: an original decoded string literal/group equals the IPv4 wildcard address. No claim that a socket is bound; no automatic rewrite."
    If UCase(RuleId) = "FBL-SEC-036" Then Return "Explicit possible-hazard policy: an original decoded literal/group starts with a configured temporary-directory prefix. Case-sensitive prefix matching, replacement/extension configuration, no file-creation or safety claim and no automatic rewrite."
    If UCase(RuleId) = "FBL-NAME-018" Then Return _
        "Configured dummy local has a compiler-resolved read, address or argument use. " + _
        "--dummy-variable-rgx is a case-sensitive PCRE2 search on original local names; default empty. " + _
        "Parameters, module storage, fields, hidden storage, '_' and double-ended dunder names are excluded. " + _
        "Write-only destinations are quiet. Complete source and macro access roles are required. " + _
        "No automatic rename is offered."
    If UCase(RuleId) = "FBL-FMT-040" Then Return "Explicit E271 policy: multiple horizontal spaces after compiler-consumed physical keywords. Identifier bindings, comment gaps and generated replacement tokens are excluded; no automatic fix."
    If UCase(RuleId) = "FBL-FMT-041" Then Return "Explicit E272 policy: multiple horizontal spaces before compiler-consumed physical keywords. Indentation and gaps owned by preceding keywords are excluded; no automatic fix."
    If UCase(RuleId) = "FBL-FMT-042" Then Return "Explicit E273 policy: tab-containing whitespace after compiler-consumed physical keywords. Tabs take precedence over multiple spaces; no automatic fix."
    If UCase(RuleId) = "FBL-FMT-043" Then Return "Explicit E274 policy: tab-containing whitespace before compiler-consumed physical keywords. Indentation and gaps owned by preceding keywords are excluded; no automatic fix."
    If UCase(RuleId) = "FBL-IO-027" Then Return "Explicit selection: review direct writes to native CRT standard error using selected external interfaces and original stream identities. No debugging-intent, numbered-file or transitive wrapper inference; no automatic output deletion."
    If UCase(RuleId) = "FBL-CASE-015" Then Return "Explicit selection: review a non-enum integer Select Case with multiple alternatives, no Case Else and values outside its proved comparison domain. Unknown domains and generated selectors remain quiet."
    If UCase(RuleId) = "FBL-CF-016" Then Return "Explicit selection: review a physical block If/ElseIf chain without a final Else. Simple If, inline If and macro-generated arms remain quiet."
    If UCase(RuleId) = "FBL-SEC-031" Then Return "Explicit selection: review prohibited operations on a proved vfork child path before successful exec or _exit. No automatic rewrite."
    If UCase(RuleId) = "FBL-THREAD-003" Then Return "Explicit selection: review deprecated Darwin OSSpinLock calls and their proper replacement storage and lifetime. No automatic rewrite."
    If UCase(RuleId) = "FBL-SEC-028" Then Return "Explicit selection: review compiler-proved writable and executable memory mapping or protection requests. No automatic rewrite."
    If UCase(RuleId) = "FBL-PROC-001" Then Return "Explicit selection: reap compiler-proven child processes before their local ownership can escape. No automatic rewrite."
    If UCase(RuleId) = "FBL-API-041" Then Return "Explicit selection: review zero-size allocation requests at compiler-selected Unix allocation boundaries. No automatic rewrite."
    If UCase(RuleId) = "FBL-IO-024" Then Return "Explicit selection: review compiler-proven flag, mode and arity defects in selected Unix open calls. No automatic rewrite."
    If UCase(RuleId) = "FBL-API-042" Then Return "Explicit selection: review pointer and capacity contracts at selected Unix line-input calls. No automatic rewrite."
    If UCase(RuleId) = "FBL-THREAD-004" Then Return "Explicit selection: review the required storage lifetime and initialization of selected pthread_once controls. No automatic rewrite."
    If UCase(RuleId) = "FBL-PTR-044" Then Return "Explicit selection: review placement New when fixed storage capacity or target alignment is proved insufficient. No automatic rewrite."
    If UCase(RuleId) = "FBL-ARR-014" Then Return "Explicit selection: review executed ReDim bounds whose dimension or total size is proved impossible or overflowing. No automatic rewrite."
    If UCase(RuleId) = "FBL-LOOP-025" Then Return "Explicit selection: review stable local loop conditions with no compiler-proven mutation or escape. No automatic rewrite."
    If UCase(RuleId) = "FBL-API-035" Then Return "Explicit selection: review ByRef arguments formed through pointers proved null at the selected call. No automatic rewrite."
    If UCase(RuleId) = "FBL-PTR-047" Then Return "Explicit selection: review a null guard whose sole selected statement deletes that pointer; preserve other arms and evaluation. No automatic rewrite."
    If UCase(RuleId) = "FBL-STR-029" Then Return "Explicit selection: review compiler-decoded embedded NULs at selected terminated-string boundaries and suspicious escape values."
    If UCase(RuleId) = "FBL-DESIGN-019" Then Return "Explicit selection: review a static member accessed through an instance; preserve receiver evaluation when using a type qualifier."
    If UCase(RuleId) = "FBL-API-031" Then Return "Explicit selection: compare selected POSIX and pthread status results with their nonnegative error-number contract."
    If UCase(RuleId) = "FBL-SEC-032" Then Return "Explicit selection: review selected weak C random generators on Apple/BSD targets; preserve state, range and reproducibility."
    If UCase(RuleId) = "FBL-SEC-033" Then Return "Explicit selection: check the returned status of compiler-selected privilege-changing C calls."
    If UCase(RuleId) = "FBL-STR-028" Then Return "Explicit selection: review a String assignment repeating its destination as the first concatenation operand; preserve operand effects."
    If UCase(RuleId) = "FBL-LOOP-024" Then Return "Explicit selection: review a constant-true loop beginning with a conditional exit of that same loop; preserve scopes and transfers."
    If UCase(RuleId) = "FBL-BOOL-038" Then Return "Explicit selection: review two CASE clauses dispatching on a Boolean expression; preserve CASE evaluation, scopes and EXIT SELECT."
    If UCase(RuleId) = "FBL-LIFE-004" Then Return "Explicit selection: review compiler-proven Darwin Core Foundation ownership leaks, unowned releases and use after final release."
    If UCase(RuleId) = "FBL-API-034" Then Return "Explicit selection: compiler flow can pass null to Core Foundation retain or release operations. Guard the object before the call."
    If UCase(RuleId) = "FBL-API-032" Then Return "Explicit selection: pass integral storage matching the CFNumberType width promised to the compiler-selected Darwin CFNumber API; no automatic rewrite."
    If UCase(RuleId) = "FBL-SEC-034" Then Return "Explicit selection: follow a successful compiler-selected chroot call with a safe working-directory change before using the new root."
    If UCase(RuleId) = "FBL-PTR-050" Then Return "Explicit selection: review compiler-proven dereferences of fixed numeric memory addresses. No automatic rewrite."
    If UCase(RuleId) = "FBL-PTR-048" Then Return "Explicit selection: review compiler-selected allocation sizes whose sizeof type differs from the destination pointee type."
    If UCase(RuleId) = "FBL-INIT-004" Then Return "Explicit selection: review members declared Any that remain uninitialized when a compiler-selected constructor returns normally."
    If UCase(RuleId) = "FBL-CTOR-004" Then Return "Explicit analyzer: review a scalar field assigned the same compiler-valued constant in every constructor before any field observation or observable call. No automatic rewrite."
    If UCase(RuleId) = "FBL-UDT-002" Then Return "Explicit selection: review derived UDT values copied into base storage when derived state or virtual behavior is discarded."
    If UCase(RuleId) = "FBL-UDT-003" Then Return "Explicit selection: compare distinct tag values with direct payload alternatives in compiler-proven tagged-union structures."
    If UCase(RuleId) = "FBL-DESIGN-020" Then Return "Explicit selection: review procedures that cannot return without a compiler-proven direct self-recursive call."
    If UCase(RuleId) = "FBL-PAIR-008" Then Return "Explicit selection: complete compiler-selected MPI requests before reusing their storage or leaving the local scope."
    If UCase(RuleId) = "FBL-MEM-005" Then Return "Explicit selection: review compiler-selected raw memory comparisons of objects with padding or representation-sensitive values."
    If UCase(RuleId) = "FBL-FMT-037" Then Return "Explicit selection: separate member procedure definitions with the required blank line."
    If UCase(RuleId) = "FBL-FMT-038" Then Return "Explicit selection: separate top-level procedure and type definitions with the required blank lines."
    If UCase(RuleId) = "FBL-FMT-039" Then Return "Explicit selection: leave the required blank lines after a top-level definition."
    If UCase(RuleId) = "FBL-DBG-001" Then Return "Explicit selection: review compiler-selected debugger break operations in production code."
    If UCase(RuleId) = "FBL-NUM-058" Then Return "Explicit selection: review compiler-selected floating operation patterns for possible alternatives. Preserve effects and floating behavior; no automatic rewrite."
    If UCase(RuleId) = "FBL-NUM-059" Then Return "Explicit selection: review compiler-selected floating patterns for accuracy-sensitive alternatives. Preserve effects and floating behavior; no automatic rewrite."
    If UCase(RuleId) = "FBL-ARR-018" Then Return "Explicit selection: review compiler-proven array subscript simplifications; no automatic rewrite."
    If UCase(RuleId) = "FBL-ARR-019" Then Return "Explicit selection: review compiler-proven container subscript simplifications; no automatic rewrite."
    If UCase(RuleId) = "FBL-ARR-020" Then Return "Explicit selection: review compiler-proven container data pointer access; no automatic rewrite."
    If UCase(RuleId) = "FBL-STR-037" Then Return "Explicit selection: review compiler-proven string subscript simplifications; no automatic rewrite."
    If UCase(RuleId) = "FBL-ARR-022" Then Return _
        "Explicit native index policy: an original Single/Double expression is converted to the compiler-selected target Integer " + _
        "for built-in array, string or pointer subscripting. Review rounding and representable range, including exactly integral literals. " + _
        "Explicit integer conversions and user-defined subscript operators are distinct inputs. " + _
        "Written unevaluated indexes retain their selected type policy; this does not claim their evaluation executes. No automatic rewrite."
    If UCase(RuleId) = "FBL-NUM-062" Then Return _
        "An explicit mathematical-constant policy compares compiler-typed written floating literals with rounded " + _
        "or truncated pi, e and tau, plus Clippy precision-aware named constants. Compiler point-of-use facts prove an active canonical " + _
        "scalar definition; tau can also use twice an active M_PI. Single selection stays explicit and a " + _
        "lower-precision alternative cannot supply a Double constant. Unavailable, noncanonical and nonliteral " + _
        "definitions stay quiet. Replacing an approximation can change numerical results; no automatic rewrite."
    If UCase(RuleId) = "FBL-NUM-061" Then Return _
        "Explicit decimal-string-types contracts assert exact string construction for canonical decimal types. " + _
        "A first positional binary floating literal, including grouped unary signs, reaches an actual constructor " + _
        "with an accessible compiler-selected string alternative and the same remaining arguments. " + _
        "Named constants, explicit casts, calculations and omitted defaults stay quiet. " + _
        "Even exactly representable literals request review. Changing to string input may change the numeric value; no automatic rewrite."
    If UCase(RuleId) = "FBL-ARR-021" Then Return _
        "Explicit size-empty-equivalent-types contracts require nonnegative counts, zero iff the selected emptiness accessor is true, " + _
        "and equivalent API effects for every runtime receiver. Default-empty and empty-string policies separately assert comparison truth/effects, including construction/destruction. " + _
        "Preserve result type, Boolean normalization, evaluation and dispatch. No automatic rewrite."
    If UCase(RuleId) = "FBL-STR-039" Then Return _
        "Bound CRT/Win32 and explicitly configured sign-only comparisons: review nonzero magnitudes, arithmetic, bitwise Not, implicit truth and target conversions. " + _
        "The actual ABI and signature must match. Builtin StrComp is normalized. No automatic rewrite."
    If UCase(RuleId) = "FBL-STR-038" Then Return _
        "Configured UDT Compare/equality advice additionally needs compare-equality-equivalent-types, actual selected equality/conversions and stable operands. Preserve Boolean normalization, inversion and result type. " + _
        "Explicit semantic review of bound binary StrComp and CRT strcmp/wcscmp equality or truth tests. Original domains, ABI and typed contexts are required. Preserve StrComp Err updates; CRT pointer operands need terminated content comparisons, not pointer-address equality. No automatic rewrite."
    If UCase(RuleId) = "FBL-NUM-051" Then Return "Explicit selection: review non-wrapping integer unit adjustments in inclusive comparisons. Preserve selected conversions and evaluation; no automatic rewrite."
    If UCase(RuleId) = "FBL-DESIGN-015" Then Return "Explicit selection: review compiler-selected union object members without active-field or invalid-read assumptions."
    If UCase(RuleId) = "FBL-LOOP-022" Then Return "Explicit selection: review native integer FOR loops proved to have a single pass, preserving counter effects, final value and scope. No automatic removal."
    If UCase(RuleId) = "FBL-TEST-006" Then
        Return "A compiler-confirmed builtin assertion condition is constant, " + _
            "including named and folded values. Use #assert for compile-time " + _
            "invariants or an explicit error path for deliberate failure. No automatic rewrite."
    End If

    Select Case UCase(RuleId)
        Case "FBL-UDT-003"
            Return "Explicit selection: a source UDT has exactly one scalar enum field and one union field. " + _
                "Compiler-owned identities, direct declared-field order and distinct enum values are compared. " + _
                "The configurable case-insensitive count-marker heuristic follows the final enumerator value, " + _
                "and strict mode also reports excess tags. Arrays, foreign/generated declarations and incomplete " + _
                "semantic inputs are excluded. Runtime tag-to-member correspondence is not inferred and no enum " + _
                "or binary-layout rewrite is offered."

        Case "FBL-TEST-007"
            Return "A compiler-confirmed builtin assertion condition always fails when assertions are enabled. Use an explicit error or test-failure path when that is the intent. No automatic rewrite."

        Case "FBL-TEST-009"
            Return "Explicit native composite assertions. Separate independent scalar clauses for clearer failure messages. " + _
                "Compiler-owned Assert identity and original Boolean operands are required, including the verified enabled " + _
                "query for disabled assertions. Calls, strings, indexing, dereferences, arithmetic, AssertWarn and wrapper " + _
                "macros are excluded. Bitwise conjunction and negated disjunction require normalized Boolean operands. " + _
                "No automatic rewrite or manual destructor advice."

        Case "FBL-TEST-008"
            Return "A builtin assertion has a string-literal condition. FreeBASIC does not apply Python string truthiness: the enabled macro requires comparison with numeric zero and rejects this condition. No automatic rewrite."

        Case "FBL-SEC-023"
            Return "Opt-in: a compiler-identified builtin Assert or AssertWarn is removable without -eassert. Do not rely on it alone for input validation or security contracts. No automatic rewrite."

        Case "FBL-SEC-024"
            Return "Compiler control flow carries external input to a command, loader or format-string sink without an explicit validation policy. Selected native calls and runtime operations are required. Bounded local record fields, fixed array elements and direct-call effects participate when compiler facts prove them."

        Case "FBL-SEC-025"
            Return "Compiler control flow carries external input to an allocation extent without a proved nonnegative safe bound. Target-width ranges, multiplicative extents and selected native signatures are checked. Bounded local record fields, fixed array elements and direct-call effects participate when compiler facts prove them."

        Case "FBL-SEC-027"
            Return "Explicit selection: proven effective chmod-family mode bits include world-write (&O2), group-execute (&O10), or invalid bits outside &O7777. Compiler-selected C ABI roles and converted values are required. Review intended access; creation APIs and umask are excluded. No automatic rewrite."

        Case "FBL-SEC-026"
            Return "Compiler control flow carries external input to an integer divisor without a proved nonzero guard. Bounded local record fields, fixed array elements and direct-call effects participate when compiler facts prove them. FBL-NUM-046 independently requires a divisor proved equal to zero."

        Case "FBL-DOC-NOTE-001"
            Return "Opt-in prefix-note policy uses notes (default FIXME,XXX,TODO) and optional notes-rgx. Literal tags are escaped; PCRE2 UTF/UCP case-insensitive regexes require colon, Unicode whitespace or end after the tag. Reports the complete comment tail at its first note character. Empty notes disables this policy, including regexes; no docstring inference or automatic rewrite."

        Case "FBL-DOC-FIX-001", "FBL-DOC-FIX-002", "FBL-DOC-FIX-003", "FBL-DOC-FIX-004"
            Return "Opt-in release policy flags the first FIXME/TODO/XXX/HACK directive at a real comment start or after #, regardless of tracking or resolution. Unicode word boundaries and UTF-16 source columns are checked; ambiguous boundaries refuse atomic publication. No automatic rewrite."

        Case "FBL-FMT-013"
            Return "Explicit inline-comment spacing policy: separate actual apostrophe or whole-keyword REM comments from code by at least two whitespace characters. Strings, nested block prose and standalone comments are excluded; native assembly comments share the same boundaries. Real UTF-16 sites and suppressions; review only."

        Case "FBL-FMT-014"
            Return "Explicit inline-comment text policy: one ASCII space after an apostrophe documentation-marker cluster or REM keyword, unless the comment is empty. Extra leading whitespace is reported. Shared native boundaries also cover assembly comments; all source encodings and no rewrite."

        Case "FBL-FMT-015"
            Return "Explicit formatting preference keeps compiler-owned END, EXIT, CONTINUE, SELECT CASE, OPTION and ON ERROR keyword parts on one physical line. Actual continuations use fresh physical byte ranges and UTF-16 sites; nested blocks and discarded tails follow native gap grammar. Generated parts and unrelated identifiers are excluded; no rewrite."

        Case "FBL-FMT-016"
            Return "Explicit physical code preference omits spaces/tabs after parentheses, native index brackets and initializer braces. Strings, native comments, continuation tails and preprocessor arguments are excluded; written macro bodies and inactive supplied code remain in scope. All encodings and actual UTF-16 sites; no rewrite."

        Case "FBL-FMT-017"
            Return "Independent physical code preference omits spaces/tabs before closing parentheses, native index brackets and initializer braces. Leading continuation alignment and a preceding comma are exempt. Shared lexical boundaries, all encodings, actual suppressions and no rewrite."

        Case "FBL-FMT-018"
            Return "Explicit physical punctuation preference omits spaces/tabs before native commas, semicolons and colons, except line-leading alignment and a preceding comma. Shared string/comment/continuation boundaries, decoded UTF-16 sites and real suppressions; no rewrite or default-profile change."

        Case "FBL-FMT-019"
            Return "Independent physical comma preference reports two or more ASCII spaces, not a single space or a missing gap. Gaps containing tabs belong only to FBL-FMT-020. Native comment padding, continuation tails and preprocessor arguments are excluded; no rewrite."

        Case "FBL-FMT-020"
            Return "Independent physical comma preference reports any tab in the immediately following space/tab gap, including mixed gaps. It does not infer a missing-space defect or report multiple spaces independently. Shared native boundaries, all encodings, actual suppressions and no rewrite."

        Case "FBL-FMT-021"
            Return "Explicit physical preference separates a comma, semicolon or colon from its following code token. Native empty operands, consecutive separators, comments, continuation tails and parser-owned ASM ranges are exempt. QB DATA and unowned ASM refuse atomically; existing FBL019, defaults and fixes are unchanged."

        Case "FBL-FMT-023"
            Return "Explicit selection: compiler-owned binary arithmetic operators require separation on both sides. Consistently tight power spacing is allowed. Unary, compound-assignment and generated operators are excluded; independent RHS operators remain checked. No automatic rewrite."

        Case "FBL-FMT-024"
            Return "Explicit selection: compiler-owned binary bitwise and shift operators require separation on both sides. Original roles, physical spelling and decoded sites are checked; generated operators are excluded. No automatic rewrite."

        Case "FBL-FMT-027"
            Return "Explicit selection: multiple ASCII spaces before a compiler-owned operator. Tabs belong to FBL-FMT-029. Native roles and adjacent-operator gap ownership are preserved; no automatic rewrite."

        Case "FBL-FMT-028"
            Return "Explicit selection: multiple ASCII spaces after a compiler-owned operator. Tabs belong to FBL-FMT-030. Native roles and adjacent-operator gap ownership are preserved; no automatic rewrite."

        Case "FBL-FMT-029"
            Return "Explicit selection: a tab before a compiler-owned operator, including mixed space/tab gaps. Native roles, comments and continuations are preserved; no automatic rewrite."

        Case "FBL-FMT-031"
            Return "Opt-in: missing separation around compiler-owned assignments, comparisons, short-circuit, RTTI Is and concatenation operators. Includes declaration/default equality and aggregate/ANY forms. Arithmetic, bitwise and modulo policies remain independent; no automatic rewrite."

        Case "FBL-FMT-030"
            Return "Explicit selection: a tab after a compiler-owned operator, including mixed space/tab gaps. Native roles, comments and continuations are preserved; no automatic rewrite."

        Case "FBL-FMT-026"
            Return "Explicit selection: whitespace before compiler-owned parameter or subscript delimiters. Native bindings, parsed expressions and macro origins establish applications. Preserve comments, continuations and macros; no automatic rewrite."

        Case "FBL-FMT-025"
            Return "Explicit selection: compiler-owned binary Mod requires separation on both sides. Original roles, physical spelling and decoded sites are checked; generated operators are excluded. No automatic rewrite."

        Case "FBL-FMT-022"
            Return "Style or explicit selection: an original binary operator touches a unary prefix whose immediate operand is preceded by an ASCII space. Native grouping, overloads, consecutive dereferences, comments and continued lines are respected. Generated operands/operators are exempt. Add separation between the operators without changing their meaning; no automatic rewrite."

        Case "FBL-DOC-REM-001"
            Return "Explicit comment-marker convention: prefer apostrophe comments to whole-keyword REM comments, including " + _
                "standalone, inline, inactive, macro-body and assembly text in supplied files. REM remains legal FreeBASIC " + _
                "syntax. Strings, typed REM identifiers and nested block prose are excluded; decoded physical sites and " + _
                "narrow suppressions are retained. Keyword-table changes and ambiguous boundaries fail before publication. " + _
                "Defaults and source bytes stay unchanged."

        Case "FBL-INC-012"
            Return "Strict or opt-in: the compiler actually loaded the same canonical host file more than once in one root, " + _
                "including loads through separate parent files or macro invocations. Include-once and pragma-once skips do " + _
                "not count. Suppressed and configured repeatable loads are filtered before advice; textual FreeBASIC " + _
                "includes can be intentional, so no module-identity or safe-deletion claim is made."

        Case "FBL-INC-013"
            Return "Strict or opt-in: an active include directly targets the same canonical host file as its source. Actual parent/target identities, including macro and alias paths, prove self-inclusion. Once/guard skips still form self-dependencies. Indirect cycles belong to FBL-INC-011 and do not satisfy this rule; no automatic deletion."

        Case "FBL-INC-014"
            Return "Style or explicit selection: the compiler accepted an anonymous namespace opening in a physical header. " + _
                "Native occurrence flags cover empty name macros and expanded statements without inferring anonymity from " + _
                "generated names or missing bindings. Named, qualified and reopened namespaces stay quiet. " + _
                "--anonymous-header-extensions defaults to bi;inc; logical #LINE names do not change header identity. " + _
                "Actual opening or macro invocation sites and suppressions are preserved. No C++ internal-linkage " + _
                "assumption or automatic rewrite."

        Case "FBL-INC-015"
            Return "Style or explicit selection: an accepted explicit USING imports a namespace's members. Native operation, " + _
                "keyword identity and complete source-policy closure receipts cover module, namespace and procedure " + _
                "scopes, qualified/comma-list imports, headers and macros. Implicit compiler imports, qualified references " + _
                "and PRINT USING do not qualify. One physical opening or outer invocation site per statement retains " + _
                "suppressions and deduplication. Missing capabilities, receipts or fresh source locations refuse analysis " + _
                "before publication. Prefer qualified names where broad imports are not project policy; FreeBASIC has no " + _
                "C++ selective using-declarations or user-defined literal exemption. Explicit allowed-using-namespaces " + _
                "matches complete native namespace ancestry, ignoring case and an optional root dot. Every comma operand " + _
                "must be allowed; header-global FBL-INC-016 remains independent. Advice only, no rewrite."

        Case "FBL-GLOB-011"
            Return "Style or opt-in: a globally persistent object has actual compiler-selected runtime construction. Includes " + _
                "explicit/copy/default and nontrivial generated constructors, arrays, namespace globals, Public Dim global " + _
                "storage and static type-member definitions. Procedure-local statics, lexical-scope locals, automatic " + _
                "module objects, uninitialized Any and constructor-free records are exempt. Complete native selections and " + _
                "fresh declaration or macro invocation sites are required. This is static-lifetime policy, not a defect or " + _
                "proof of pre-main execution; no automatic rewrite."

        Case "FBL-UDT-001"
            Return "Configured --disallowed-temporary-types exact qualified UDT names prohibit explicit UDT()/alias()/TYPE() " + _
                "constructor expressions. Native selected underlying types are case-insensitive; aliases resolve to the " + _
                "actual type and inheritance is not followed. Named default or argument-list construction, implicit " + _
                "conversion/copy, BASE and NEW are exempt. The original explicit expression still counts when " + _
                "initialization elides its temporary or it occurs in an unevaluated query. Default list empty; no rewrite " + _
                "or inferred lifetime diagnosis. Complete native source observations and fresh physical or macro " + _
                "invocation sites are required."

        Case "FBL-INC-016"
            Return "Style or explicit selection: an accepted global USING in a header changes each including module's name " + _
                "lookup. Native statement/block parents and the receiving namespace distinguish global imports from " + _
                "namespace, procedure and lexical-scope imports. Every included file qualifies regardless of suffix; " + _
                "--global-import-header-extensions (default bi;inc) additionally classifies main files. Macro-generated " + _
                "opening keywords and implicit imports are exempt, unlike the separate broad-import convention. Operand " + _
                "macros do not exempt a written USING. Physical source identity, complete import coverage, fresh " + _
                "revisions, suppression and atomic publication are retained. Advice only, no rewrite."

        Case "FBL-DOC-NS-001"
            Return "Style or explicit selection: long compiler-owned namespaces need a matching closing comment. Native block " + _
                "pairs distinguish dotted from separately nested names and genuine anonymous scopes. Apostrophe, REM and " + _
                "same-line block comments support end/of and anonymous/unnamed spellings; identifiers compare " + _
                "case-insensitively. --namespace-short-lines exempts inclusive physical spans up to its value (default 1). " + _
                "--allow-omitting-namespace-comments permits absent/unrecognized comments, never recognized wrong names. " + _
                "--namespace-comment-spaces controls the suggested example only (0..64, default 1); correct existing " + _
                "spacing stays quiet. Macro openings/closers and split-file scopes are excluded; #LINE, body/name macros, " + _
                "decoded sites and suppressions are preserved. Advice only, no automatic rewrite."

        Case "FBL-OPT-009"
            Return "A compiler-accepted OPTION BASE commits zero when its entry context already had default zero. Actual " + _
                "committed values, not numeric spelling, distinguish a redundant default from a necessary restoration " + _
                "after BASE 1. Original physical OPTION or macro-invocation sites, headers and active contexts are " + _
                "retained. Explicitly selected convention advice, not an array defect; no source reparser or automatic " + _
                "rewrite."

        Case "FBL-METH-007"
            Return "Strict or explicit selection: direct output to constant-zero logical console stream inside an actual " + _
                "source Operator Cast returning String or UString, including aliases and ByRef results. Canonical body, " + _
                "receiver, return type, runtime CALL and formal stream identities are independent proofs. Numeric/pointer " + _
                "casts, ordinary formatting-named methods, file and unknown streams, wrappers and transitive calls are " + _
                "excluded. Actual statement or physical macro sites and decoded suppressions are retained; no automatic " + _
                "rewrite or portable stderr claim."

        Case "FBL-DECL-032"
            Return "Opt-in or style: a compiler-proven public field, static member or externally public module variable exposes state directly. Plain records and read-only storage are included; private state, local variables, constants and compiler-generated controls stay quiet. This is an encapsulation review, not a mutation or security claim."

        Case "FBL-API-024"
            Return "Opt-in or style: a public property setter has no getter of the same name in its actual owning type. Any getter, including private or differently indexed forms, satisfies this existence policy. FBL-API-019 independently reviews the public readable interface; neither check rewrites accessors."

        Case "FBL-API-025"
            Return "Explicit selection only: a compiler-selected argument uses its formal default rather than an explicitly supplied value. Defaults at declarations are a separate policy. Functions, SUBs, methods and construction use original source ownership; explicit values equal to defaults stay quiet. Missing omission or source facts refuse atomically. No automatic call rewrite."

        Case "FBL-API-026"
            Return "Explicit selection: a scalar ByRef input has complete compiler reference coverage and no observed write, " + _
                "address escape or forwarding to a ByRef formal. Numeric, enum and pointer inputs are eligible; strings " + _
                "and aggregates retain reference passing because copies have additional consequences. Virtual, external, " + _
                "exported, opaque and address-exposed procedure interfaces stay quiet. This is input-intent review, not a " + _
                "promise that changing an interface preserves every caller; no automatic rewrite."

        Case "FBL-DESIGN-011"
            Return "Explicit selection only: restrict source-defined Operator overloads throughout the accepted translation " + _
                "unit, including prototypes, private members, included APIs, Cast, New and Delete. Same-type UDT Operator " + _
                "Let copies and compiler-created operators are exempt. One warning per canonical overload; fresh " + _
                "declaration or body-invocation sites are used where exported, otherwise the finding is explicitly " + _
                "unlocated. This is project policy, not proof of a defect; no automatic rewrite."

        Case "FBL-DESIGN-012"
            Return "Explicit selection only: restrict written parameter default initializers throughout the accepted " + _
                "translation unit, including prototypes, definitions, private/included APIs, constructors and callback " + _
                "signatures. Original native initializer relationships retain defaults discarded during canonical merging. " + _
                "Inherited defaults are not new writing; descriptor = Any is not optional. Fresh names or macro " + _
                "invocations anchor findings; unavailable sites remain explicitly unlocated. This is API policy, not a " + _
                "defect or an omitted-call diagnostic; no automatic rewrite."

        Case "FBL-DESIGN-014"
            Return "Explicit selection: review compiler-bound manual raw allocation APIs without assuming a leak or rewriting ownership."
        Case "FBL-DESIGN-016"
            Return "Explicit selection: review a public integer length API without a compatible Boolean IsEmpty/is_empty instance companion. Native ownership and signatures only; no automatic implementation or rewrite."

        Case "FBL-DESIGN-017"
            Return "Explicit selection only: report measured padding in finalized source Types with scalar fields. " + _
                "Review FIELD, ABI and serialized storage before changing layout. Informational advice; no automatic rewrite."

        Case "FBL-DESIGN-018"
            Return "Explicit selection only: review target-derived avoidable Type padding above 24 bytes, " + _
                "including proved fixed-array amplification. Estimated field order is informational; " + _
                "review ABI, serialized data and positional initializers before reordering. No automatic rewrite."

        Case "FBL-DESIGN-013"
            Return "Explicit selection only: restrict compiler-selected unary address-of Operator @ overloads, including " + _
                "const/private members, prototypes, bodies and included APIs. One warning per canonical overload uses a " + _
                "fresh declaration or macro body invocation where available; missing physical sites remain explicitly " + _
                "unlocated. Built-in @, And, concatenation and ordinary function aliases stay quiet. This is API policy " + _
                "because an overload can return an address other than the object's storage; no automatic rewrite."

        Case "FBL-STR-026"
            Return "Opt-in: impossible equality CASE value after native ASCII or UString case folding. " + _
                "Locale-dependent String/WString modes remain unknown. No automatic fix."

        Case "FBL-STR-019"
            Return "Explicit selection: a compiler-owned physical string literal contains non-ASCII source spelling. ASCII escapes do not warn. Native escape state and fresh encoded byte ranges are required; macro-expanded literals and QB raw DATA refuse analysis. No normalization or automatic escape rewrite."

        Case "FBL-STR-020"
            Return "Explicit selection: an accepted escaped string contains a redundant apostrophe escape. Native individual " + _
                "literal inputs, bounded pre-escape lexer content and fresh physical token or macro invocation sites are " + _
                "required. Plain/raw strings, escaped backslashes, required double quotes and numeric/Unicode escapes are " + _
                "distinct. One finding per literal or invocation; no automatic source rewrite."

        Case "FBL-STR-021"
            Return "Explicit selection: a bare numeric escape starts with zero and another octal digit. FreeBASIC consumes decimal, not C-style octal digits. Explicit octal, escaped backslashes and plain/raw forms remain quiet. Complete native literal inputs, lexer kind/mode and fresh physical token or macro invocation sites are required. Intent is not inferred and no rewrite is offered."

        Case "FBL-STR-022"
            Return "Explicit selection: an accepted escaped token contains an unknown escape introducer whose backslash is discarded. Native narrow/wide limits, numeric and Unicode introducers, case-sensitive named escapes, quotes and slash parity are respected. Plain/raw forms remain quiet. This is intent advice, not an invalid-program claim; no automatic rewrite."

        Case "FBL-PORT-001"
            Return "Explicit selection: an accepted inline assembly construct violates the selected portability policy. Native ASM/__ASM ownership and physical keyword or macro invocation sites are required. Instructions are not parsed by the linter; empty assembly is still assembly. Aliases are linkage, not assembly, and no automatic rewrite is offered."

        Case "FBL-NUM-044"
            Return "Opt-in broad review of compiler-selected built-in floating equality or inequality. " + _
                "Unlike FBL-NUM-013, zero/infinity, SGN results and equality/NaN routine names do not exempt a comparison. " + _
                "Choose any tolerance according to the application; no automatic rewrite is applied."

        Case "FBL-NUM-045"
            Return "Opt-in review of compiler-bound C rand calls and explicit FreeBASIC CRT-generator selection. " + _
                "Requires the native API and selected algorithm value, not source names or inferred global Rnd state. " + _
                "Choose statistical and cryptographic properties according to the application; no automatic rewrite is applied."

        Case "FBL-NUM-046"
            Return "Compiler control flow proves that a built-in integer division or Mod divisor is zero. " + _
                "Bounded local record fields, fixed array elements and direct-call results participate when compiler facts prove them; " + _
                "overloaded, floating and uncertain values remain excluded."

        Case "FBL-NUM-047"
            Return "Opt-in review of every compiler-parsed C* numeric conversion, CAST or CPTR, including lossless, " + _
                "same-type, enum, pointer, procedure-pointer, overloaded and unevaluated casts. Implicit conversions are " + _
                "excluded. Original typed inputs, complete coverage and fresh physical keywords or macro invocation sites " + _
                "are required. This is an independent restriction policy, not a numeric-loss claim; no automatic rewrite " + _
                "is applied."

        Case "FBL-NUM-048"
            Return "A built-in subtraction, division, logical AND/OR or bitwise AND/OR/XOR repeats equivalent stable operands. Original bindings, selected types, casts and owned storage establish equivalence; named constants remain distinct. Preserve evaluation, zero divisors and floating exceptional values. No automatic simplification is offered."

        Case "FBL-NUM-057"
            Return "Explicit numeric policy: ABI-verified C fmin/fmax/fminf/fmaxf selects a known operand for compiler-selected finite constants or integral-to-floating ranges. Preserve effects, selected conversions, NaNs, signed zero and the floating environment; no automatic rewrite."
        Case "FBL-NUM-052"
            Return "Explicit-only: a selected body-free C math call receives original Single inputs through Double ABI formals. " + _
                "All floating inputs must be Single; mixed/explicit Double arguments, native intrinsics, wrong prototypes and local bodies are excluded. " + _
                "Integer exponents/results and int output pointers retain target C ABI shapes. Review Single entrypoint availability and the required precision/error contract; no automatic rewrite."

        Case "FBL-NUM-050"
            Return "Related compiler-parsed built-in operations disagree at one canonical operand position. Typed fields, " + _
                "nested members, array indices and direct IF block ownership establish the pattern. Original call inputs " + _
                "retain selected formal order, defaults and ByRef boundaries. Differing structures, unevaluated inputs and " + _
                "macro-generated operators are excluded. Review the exceptional pair for a copy/paste error; operand order " + _
                "and evaluation are preserved and no automatic rewrite is inferred."

        Case "FBL-NUM-049"
            Return "Style or explicit selection: a decimal floating literal exceeds the selected Single/Double decimal " + _
                "precision and a shorter decimal round-trips to the same native IEEE value. Constant/static initializers " + _
                "at or above --const-literal-digits-threshold (default 30; zero exempts all) are excluded. Literal typing " + _
                "precedes assignment conversion. Infinities and non-exponent whole-result cases are excluded; no automatic " + _
                "rewrite is offered."

        Case "FBL-INIT-001"
            Return "Compiler control flow reaches a read of explicitly uninitialized Any local scalar storage before every path has written it. " + _
                "Exact compiler access roles cover reads, writes and escapes; aliases, aggregate storage, opaque flow and incomplete facts stay quiet."

        Case "FBL-PTR-001"
            Return "Compiler facts prove a null pointer dereference or a null receiver at a selected method call. Exact pointer origins, bindings and control flow establish the warning. Unknown values and unsupported aliases remain opaque; no automatic repair is offered."

        Case "FBL-INIT-003"
            Return "A selected call can observe uninitialized bytes in a by-value record argument. Exact record ownership, original call inputs and compiler control flow establish the affected fields. Unknown layouts, writes, escapes and incomplete facts remain opaque; no automatic initialization is inferred."

        Case "FBL-IO-023"
            Return "Compiler-selected C FILE operations violate a proved local stream-state requirement. The check follows exact stream identities and control flow, including closes, direction changes and positioning. Unknown calls, escapes and merged uncertainty limit the proof; no automatic change to stream operations is offered."

        Case "FBL-API-027"
            Return "A compiler-selected C library call violates a checked scalar, pointer or buffer precondition. Exact external identity, parameter ABI, original arguments and target-selected values determine the applicable contract. Unsupported interfaces and unknown storage remain quiet; no automatic call replacement is offered."

        Case "FBL-API-028"
            Return "Compiler control flow violates a supported C errno contract, such as inspecting errno without the required reset or failure guard. Exact native interfaces, errno storage and selected return-value observations establish the relationship. Unknown calls and writes end the proof; no automatic repair is offered."

        Case "FBL-API-030"
            Return "Configured named and primitive types: --disallowed-types qualified.path[|reason|replacement|allow-invalid]. Primitive policies require complete accepted primitive type inputs. No automatic rewrite."

        Case "FBL-API-029"
            Return "A selected C string operation receives a proved null argument or violates a supported size/buffer requirement. Exact ABI, original arguments and target-selected sizes establish the contract. Opaque storage and unsupported interfaces remain quiet; no automatic buffer or call rewrite is offered."

        Case "FBL-STR-023"
            Return "A selected C string operation receives an exact procedure address where its native contract requires a NUL-terminated string. Original pointer origins and the selected external interface establish the invalid argument. Unknown pointer provenance remains quiet; no automatic replacement is offered."

        Case "FBL-MEM-004"
            Return "A selected C string or memory operation can read a proved byte range of fixed local storage before every byte is definitely initialized. Exact storage extents, original arguments and compiler control flow establish the read. Unknown layouts, aliases, escapes and calls remain opaque; no automatic initialization is inferred."

        Case "FBL-PTR-040"
            Return "A compiler-confirmed indirect call can reach an uninitialized/null procedure pointer or provide too few required arguments for its exact target. Local pointer flow, guards and the selected call signature establish the problem. Mutable aliases, arbitrary aggregate targets and interprocedural values remain opaque."

        Case "FBL-PTR-041"
            Return "A C library-owned pointer can be used after another selected C library call invalidates its backing storage. Exact call identities and local compiler control flow establish the lifetime. Copy the data or reacquire the pointer; no automatic repair is offered."

        Case "FBL-PTR-043"
            Return "An exact compiler-bound C putenv call retains a pointer to proven automatic or temporary storage. " + _
                "Original argument bindings, storage ownership, control flow and helper-formal summaries establish its lifetime. " + _
                "Static, shared, heap and unknown origins stay quiet. Physical or macro invocation sites require complete fresh evidence; " + _
                "no automatic storage or lifetime rewrite is offered."

        Case "FBL-PTR-042"
            Return "Built-in pointer subtraction combines operands whose exact backing objects are proved distinct. FreeBASIC computes an element distance, so the diagnostic concerns its meaning rather than asserting C undefined behavior. Unknown, escaped, heap and multiple-origin pointers remain quiet; no automatic rewrite is offered."

        Case "FBL-INIT-002"
            Return "Compiler-backed constructor paths can return with scalar or pointer Any fields still uninitialized after another field was initialized. " + _
                "Exact field order, receiver bindings, access roles and normal exits avoid source guesses; unsupported layouts and opaque flow stay quiet."

        Case "FBL-NUM-043"
            Return "Opt-in: original compiler cast operands and selected comparison types prove a wider integer cast " + _
                "cannot reach the compared constant. Signedness conversions retain disconnected ranges. " + _
                "All six relations, named/folded constants, calls, fields, indexes and macros participate. " + _
                "Preserve evaluation and selected conversions; no automatic rewrite is applied."

        Case "FBL-NUM-040"
            Return "Opt-in: compiler-parsed repeated built-in unary plus or minus does not increment or decrement the operand. Grouping, whitespace and continuations are allowed; overloaded operators are excluded. Macro-generated signs without native operand receipts are not guessed, and no rewrite is offered."

        Case "FBL-NUM-041"
            Return "Opt-in: native Int/Fix or exact C floor/ceil/round/trunc calls preserve a whole floating literal's value and type. " + _
                "C aliases, prototypes and original arguments precede ABI conversions. Parsed literals support grouping and validated macro origins; " + _
                "ambiguous clipped generated payloads refuse atomically. Written precision is checked before Single narrowing. " + _
                "Named constants, computed/signed operands, defaults, indirect targets and integer conversions are excluded. " + _
                "No automatic rewrite or lexical fallback."

        Case "FBL-NUM-042"
            Return "Opt-in: compiler-confirmed Int/Fix on an integer operand preserves its exact native value and type. " + _
                "Variables, calls, computed values, includes and actual macros are supported. Native formal modes and original " + _
                "arguments protect ByRef copy barriers; type promotions and overloads are excluded. Native original call argument " + _
                "receipts are required. Preserve evaluation and required temporaries. No automatic rewrite or lexical fallback."

        Case "FBL-IO-021"
            Return "Opt-in console-output policy: actual compiler-selected runtime PRINT, ?, WRITE and PRINT USING calls with " + _
                "a constant-zero logical stream. Formal parameter identities select the stream, not reversed ARG order. " + _
                "File, printer, unknown streams and unrelated source procedures are excluded. One physical statement or " + _
                "macro invocation is the review site. This is not a stderr, debug-purpose, test-name or transitive-output " + _
                "check. Suppress intentional output explicitly; no automatic rewrite."

        Case "FBL-IO-022"
            Return "Opt-in CRT mode review: actual external C stream-opening functions, exact formals and original constant " + _
                "character units establish the selected mode. A C NUL terminates the effective string. Leading access, " + _
                "target flags, exclusive creation, translation conflicts and documented encoding clauses are checked. Some " + _
                "CRTs ignore extra characters, so a finding does not promise runtime failure. Runtime values, indirect " + _
                "calls, user bodies and incompatible signatures are excluded; no automatic rewrite."

        Case "FBL-PP-005"
            Return "Explicit selection: an evaluated #If uses only original literal values and operators. Native macro uses, named constants, target/configuration probes, inactive parents and #ElseIf are excluded. Built-in Boolean identities, fresh source bytes and physical condition endpoints are required. The compiler supplies truth; no automatic deletion."

        Case "FBL-PP-006"
            Return "Explicit selection: a repeated evaluated #If/#Ifdef/#Ifndef guard is implied or contradicted by a " + _
                "selected native ancestor, including conditional #ElseIf forms. Original literal spelling, resolved " + _
                "symbol/probe/macro identities, fresh physical ranges and configuration must match. Define/Undef, " + _
                "declarations, includes, intervening macro uses and skipped source are mutation barriers. Callback " + _
                "conditions, generated directives and lost macro endpoints stay quiet. Selected-build advice only, no " + _
                "compilerless approximation or automatic deletion."

        Case "FBL-PP-007"
            Return "Explicit selection: prefer #IfDef/#IfNDef or #ElseIfDef/#ElseIfNDef for a complete original single " + _
                "Defined(name) condition. Native directive ownership includes parent-inactive branches; balanced " + _
                "parentheses, Not parity, qualified names and original comment/continuation boundaries are required. " + _
                "Compound expressions, macro-generated conditions and already concise directives stay quiet. Fresh sources " + _
                "are required even with no findings. No compilerless fallback or automatic rewrite."

        Case "FBL-DOC-SUP-009"
            Return "An owned lint directive has malformed commands, delimiters or selector lists. Findings use physical UTF-16 columns, remain independent of unknown-command and unknown-value checks, and are withheld when source boundaries are incomplete. No automatic rewrite."

        Case "FBL-SEC-019"
            Return "Compiler-bound C mktemp/tmpnam/tempnam and their Windows narrow/wide or size-checked forms generate a name without atomically creating its file. Buffer bounds and a valid six-X template do not remove the race. Atomic creation APIs are not reported by this rule."

        Case "FBL-SEC-020"
            ' Rule help describes the API record, with no credential value. FB-LINTER: DISABLE-NEXT-LINE FBL-SEC-004
            Return "Compiler-bound C getpw reconstructs a password record without receiving a buffer capacity. Review replacement API ownership and threading contracts; no automatic rewrite."

        Case "FBL-SEC-021"
            Return "Compiler-bound C vfork shares parent state and suspends the parent. This reviews the API occurrence, not the separate restrictions on operations in the child."

        Case "FBL-SEC-022"
            Return "Compiler-bound mkstemp/mkdtemp/mkstemps receives constant C text without six consecutive X bytes immediately before its suffix, or a proven invalid suffix length. Uses decoded original text and selected C int suffix values; unknown runtime templates remain unknown."

        Case "FBL-BOOL-041"
            Return "Explicit lint policy: compiler-selected Boolean contexts use integer literals. " + _
                "Original literals, conditional arms, selected formal types and macro origins determine matches. " + _
                "FreeBASIC True is -1; preserve conversions and overloads. No automatic rewrite."

        Case "FBL-BOOL-042"
            Return "Explicit lint policy: compiler-selected built-in conversions between Boolean and numeric values, plus scalar truth conditions. Integer, pointer and logical-result condition exceptions are configurable. Macros and explicit casts stay quiet. FreeBASIC True is -1; no automatic rewrite."

        Case "FBL-NAME-021"
            Return "Explicit native namespace qualification policy. --qualified-path-max-segments (default 2) " + _
                "limits written identifier paths starting at a native root namespace. Configured " + _
                "--qualified-path-exempt-namespaces permits resolved namespace subtrees. Relative paths, " + _
                "receiver expressions and macro-generated paths remain distinct; enum items do not add a segment. " + _
                "Requires complete compiler qualification groups and fresh physical tokens. Advice only; no rewrite."

        Case "FBL-ORDER-001"
            Return "Explicit native module declaration ordering. --declaration-order supplies semicolon-separated groups, " + _
                "with + joining kinds and :alpha enabling case-insensitive name order within a group. " + _
                "Physical source occurrences and native lexical containers remain separate. " + _
                "Type/enum layouts and local declarations are excluded; generated declarations reset the ordering proof. " + _
                "Review visibility, initialization and ABI dependencies; no automatic reorder or default convention."

        Case "FBL-INC-025"
            Return "Explicit project include replacements over counted native requests. " + _
                "--preferred-includes supplies requested-path|replacement-path entries. " + _
                "Matching is case-sensitive and exact, including directories and separators. " + _
                "Active source requests, including macro and ONCE attempts, retain physical origins. " + _
                "Compiler preincludes have no written source directive. No automatic rewrite or default preference."

        Case "FBL-INC-026"
            Return "Explicit include ordering within adjacent physical native request runs. " + _
                "--include-order-groups supplies ordered exact paths, directory prefixes and an optional final *. " + _
                "An empty policy checks exact case-sensitive request order. Native statement/directive barriers, " + _
                "macro requests, unclassified headers and physical gaps separate runs. No automatic reorder."

        Case "FBL-INC-027"
            Return "Explicit SDK header restrictions. --restricted-include-roots names actual absolute host directories; " + _
                "--allowed-sdk-includes lists root-relative globs (* and ?, with ! exclusions and last-match precedence). " + _
                "The most specific physical root determines a header's relative name. Empty allowlists deny headers " + _
                "inside configured roots. Native resolved targets, aliases and transitive requests retain their identity. " + _
                "Compiler preincludes are quiet. No automatic header removal or guessed system-directory classification."

        Case "FBL-NAME-020"
            Return "Explicit project naming patterns over native declaration kinds and original spelling. --identifier-name-patterns supplies kind=POSIX-ERE entries; exact kind overrides its family, then all. Native foreign-interface and override contracts are exempt. Allowed names/patterns apply. Matching is case-sensitive and covers the whole accepted identifier stem; no automatic rename or default convention."

        Case "FBL-IO-028"
            Return "Explicit contiguous file-write policy. A compiler-selected scalar PUT is the only operation in a forward unit-step loop over fixed local array storage, with an unchanged unit associated with a binary OPEN. Consider one counted PUT; preserve final counter, failure handling and synchronization. No automatic rewrite."

        Case "FBL-INC-024"
            Return "Explicit unused USING policy over counted parser-applied native lookups and ordered import lifetimes. Candidates remain conservative across overloads or competing imports. Intentional namespace/header exports are preserved; local imports in headers are reviewed. Missing facts refuse atomically. No automatic removal."

        Case "FBL-API-053"
            Return "Explicit configured deprecation of a nominal UDT, following compiler-confirmed typedef identities including pointer aliases. Equal layouts, containing types and derived types are distinct identities. No automatic replacement or SDK-version inference."

        Case "FBL-API-052"
            Return "Explicit configured policy: a compiler-selected call supplies a deprecated API formal position. Hidden receivers, omitted/default arguments and unresolved pointer targets are distinct. Qualified BASIC selectors apply to all matching overloads; no automatic rewrite."

        Case "FBL-API-051"
            Return "Explicit review: native method ancestry identifies an inherited virtual interface with a differently shaped declaration lacking written Overload. Resolved overrides and their default arguments retain their existing rules. Review override or overload intent; no automatic rewrite."

        Case "FBL-API-050"
            Return "Explicit lint policy: resolved imported C functions or configured native function references match LLVM's unsafe-function policy. " + _
                "Defaults and additional sets are configurable; Annex K availability is an explicit library contract. " + _
                "Custom POSIX EREs match native unqualified/qualified names, including methods and addresses. " + _
                "Replacement names are advice only; no automatic rewrite."

        Case "FBL-THREAD-007"
            Return "Explicit lint policy: selected imported C routine belongs to the configured any/posix/glibc non-thread-safe function set. No concurrency, lock-coverage or platform-replacement safety proof; no automatic rewrite."

        Case "FBL-THREAD-008"
            Return "Explicit lint policy: compiler-selected dispatch_once_t automatic locals and value parameters need static or global predicate storage. Reference/pointer parameters, ordinary fields and other aliases are distinct. No call is required and no automatic rewrite is offered."

        Case "FBL-THREAD-002"
            Return "Compiler-bound POSIX pthread_setcanceltype receives the selected target's PTHREAD_CANCEL_ASYNCHRONOUS value. Immediate cancellation can interrupt lock/resource ownership; review deferred cancellation and controlled cleanup. No automatic rewrite."

        Case "FBL-LIFE-001"
            Return "A compiler-resolved call path from a constructor/destructor contains virtual dispatch on that same object; dispatch uses the active type, not a more-derived completed type. This is style/explicit-selection review guidance, not a guaranteed execution claim."
        Case "FBL-LIFE-002"
            Return "A compiler-resolved constructor/destructor call path may invoke a null abstract slot in the active type. Select the active implementation before treating a statically abstract base declaration as unimplemented; FreeBASIC initializes unimplemented slots to null."
        Case "FBL-STYLE-001"
            Return "Original compiler group and operand identities identify redundant nested pairs, atomic operands and complete " + _
                "assignment, argument or condition values. Saved parser restrictions, unevaluated operands, macro origins and " + _
                "callable pointer types protect required syntax. Source punctuation is verified only at the compiler-owned " + _
                "reporting token; no automatic rewrite is applied."

        Case "FBL-STYLE-003"
            Return "An integer hexadecimal literal mixes uppercase and lowercase digits, excluding its prefix and type " + _
                "suffix. Accepted compiler expressions use verified physical spelling, including active preprocessor " + _
                "expressions and decoded source. Macro-expanded literals lack complete native expression identities and " + _
                "remain unreported by this path. With semantics disabled or unavailable, the limited physical-line " + _
                "compatibility check remains. No automatic rewrite is offered."

        Case "FBL-STYLE-004"
            Return "Multiple native parser-owned statements share one physical source line. Colon-separated statements and inline branches use verified opening/ending tokens, including continuations and nested declarations; labels and generated macro dispatches are not separate written statements. Unmapped whole-statement ranges are not fabricated."

        Case "FBL-STYLE-005"
            Return "A nonzero decimal integer literal has leading zeros; remove the padding or use an explicit &O prefix when " + _
                "octal was intended. Padded zero, floating and radix-prefixed values stay quiet. Accepted compiler " + _
                "expressions use verified physical spelling, including active preprocessor expressions and decoded source. " + _
                "Macro-expanded literals lack complete native expression identities; the limited compiler-less " + _
                "physical-line check remains. No automatic rewrite is offered."

        Case "FBL-STYLE-006"
            Return "Style or explicit selection: original compiler operands prove an ungrouped arithmetic/shift/bit-combining " + _
                "relationship in either native parser direction. Constants, floating/Boolean/enum values, calls, members, " + _
                "indexes and continuations participate. Overloaded operators retain the same written grouping policy. " + _
                "Explicit groups/conversions and macro-generated operations are boundaries. Fresh physical operator sites " + _
                "are required; no evaluation, conversion or overload is removed and no automatic rewrite is offered. Older " + _
                "producers retain the limited physical-range path."

        Case "FBL-STYLE-007"
            Return _
                "Direct selection or style profile: each original same-line implicit literal join is established by native child identities, complete token/join closur" + _
                "e and verified physical or macro origins. Explicit-concatenation preference retains precedence; no source-token scanner or rewrite."
        Case "FBL-STYLE-008"
            Return _
                "Direct selection or style profile: each original literal join across physical source lines is established by native child identities and complete sour" + _
                "ce/macro provenance. FreeBASIC continuation syntax is preserved; no source-token scanner or rewrite."
        Case "FBL-STYLE-009"
            Return _
                "Direct selection: original typed + or & operands are literal strings or original literal groups. Prefer one literal or grouped adjacency. Named values" + _
                ", overloaded operations and runtime results remain distinct; this preference takes precedence over STYLE-007/008. No rewrite."
        Case "FBL-STYLE-010"
            Return "Opt-in or style: the compiler confirms an IIf directly used as the condition, true arm or false arm of another IIf after parentheses or casts. Ordinary calls, arithmetic and sibling expressions do not establish this relationship. Preserve one condition evaluation and lazy arm evaluation; no automatic hoisting or edit is offered."

        Case "FBL-STYLE-011"
            Return "Opt-in or style: one compiler-parsed formal parameter spans physical lines. A multiline parameter list alone is not a finding. Complete spans include modes, types, descriptors and default expressions; generated formals and missing older facts are not guessed. Review formatting without changing the interface; no automatic edit is offered."

        Case "FBL-STYLE-012"
            Return "Opt-in or style: original typed compiler operands show an ungrouped arithmetic, shift or bit-combining " + _
                "operation nested under a different native binding tier. Groups and explicit casts break that edge, but " + _
                "inner operations remain checked. Constants, unevaluated inputs, overloads and validated macro invocation " + _
                "sites participate. Compound parents are excluded without hiding their RHS. Preserve evaluation and " + _
                "conversions; no automatic edit is offered."

        Case "FBL-ENUM-007"
            Return "Explicit selection: a native 64-bit enum member is outside the signed 32-bit FreeBASIC enum domain. Actual membership, target storage and exact values are required. Implicit, computed and macro members participate; unrelated aliases do not. Review cross-target value stability; no foreign ABI equivalence or automatic renumbering."

        Case "FBL-STYLE-014"
            Return "Explicit selection: a compiler-bound environment key contains ASCII lowercase, excluding exact http_proxy, https_proxy and no_proxy conventions. Native runtime identities, resolved C signatures and constant string units are required; setter values and NUL tails are excluded. This is naming advice, not a missing-variable claim. No uppercase rewrite."

        Case "FBL-STR-025"
            Return "Explicit selection: a bound byte-source Replace preserves input bytes under proven start/count/comparison controls. Empty search, zero count, equal native text or pure descriptor identity establish content equality. ASCII text mode with equal patterns requires a nonletter search. Evaluation, allocation, temporaries and Err effects remain; no automatic removal."

        Case "FBL-STR-024"
            Return "Explicit selection: native equality or inequality uses ASCII mode UCase/LCase in one string domain with the same folding direction, or a proven canonical opposite constant. Preserve original string domain, copied-value snapshots, evaluation, Err and allocation behavior when considering a comparison API. No automatic rewrite."

        Case "FBL-STYLE-013"
            Return "Explicit selection: an original decimal or hexadecimal integer literal supplies a Unix permission operand " + _
                "of a bound external C API with a compatible prototype. Windows, DOS, constants, casts, computed values " + _
                "and omitted defaults are excluded. Octal and binary notation remain quiet. Native macro contexts " + _
                "must agree. Review intended bits before changing notation; adding &O can change the value. No automatic edit."

        Case "FBL001"
            Return "Physical source ends with Unicode White_Space, including blank lines, in byte/UTF-8 or BOM-declared UTF-16/32 source. Reports the first trailing character in UTF-16 columns. Literal contents are never automatically trimmed; ASCII repair requires unambiguous source boundaries, and wide repair remains refused."

        Case "FBL006"
            Return "An actionable TODO, FIXME, XXX, or HACK source-comment marker should be resolved or tracked."

        Case "FBL010"
            Return "Consecutive blank lines exceed two before an unindented line or one before an indented line. " + _
                "The following line's presentation indentation selects the limit; block-comment contents and " + _
                "continued statements are excluded. Trailing blank lines belong to FBL-FMT-002. No automatic edit."

        Case "FBL011"
            Return "A TODO, FIXME, XXX, or HACK source-comment marker has no actionable description."

        Case "FBL-FMT-001"
            Return "Physical source content lacks a final CR, LF or CRLF terminator. UTF-8 and BOM-declared UTF-16/32 use actual UTF-16 columns; empty/BOM-only sources are quiet. Selected malformed or oversized views fail; no automatic byte rewrite."

        Case "FBL-FMT-002"
            Return "Physical source ends with superfluous Unicode-whitespace blank lines, including an unterminated blank tail. UTF-8 and BOM-declared UTF-16/32 are decoded without changing source bytes; empty/BOM-only sources are quiet."

        Case "FBL-FMT-003"
            Return "Physical source mixes CR, LF or CRLF endings; the first differing line is reported in byte or BOM-declared UTF-16/32 source. A missing final terminator is a separate proposition, not another ending style. Uniform files need no preferred-ending setting."

        Case "FBL-FMT-004"
            Return "A compiler-selected variadic CRT stdio formatter needs more arguments than supplied. Schema 27 uses actual constant bytes, original argument inputs and target ABI, including macros, folded formats and positional stars. Dynamic formats and invalid grammar are skipped; unavailable semantics publish no approximation."

        Case "FBL-FMT-005"
            Return "A compiler-selected CRT stdio formatter has a constant format ending with an incomplete conversion directive. Schema 27 supplies the bytes passed to the CRT, including escapes, folded constants, macros and encoded sources. Dynamic formats and unavailable semantics are excluded."

        Case "FBL-FMT-006"
            Return "A compiler-selected CRT printf format has invalid conversion grammar or positional indexes for its target. Schema 27 supplies actual constant bytes and target types. Dynamic formats and unavailable semantics are excluded."

        Case "FBL-FMT-007"
            Return "A compiler-selected CRT printf conversion disagrees with the actual argument type after vararg promotion. Schema 27 supplies the selected ARG tree and target ABI. Checks integral width, floating category, character pointers and count-pointer storage; unavailable semantics publish no approximation."

        Case "FBL-FMT-008"
            Return "Each physical CR, LF or CRLF terminator differs from the configured expected-line-ending preference. Default any imposes no preference. Byte/UTF-8 and BOM-declared UTF-16/32 preserve actual lines and suppressions; missing final termination is separate. No automatic newline rewrite."

        Case "FBL-FMT-009"
            Return "Explicit selection: a physical indentation prefix contains both spaces and tabs. Byte/UTF-8 and BOM-declared UTF-16/32 use actual lines, including continuations and blank prefixes. Form feed is neutral. No block-depth inference or automatic rewrite."

        Case "FBL-FMT-010"
            Return "Explicit selection: a physical indentation prefix contains a tab, reported at its first tab column. Interior string/comment tabs do not establish indentation. Byte/UTF-8 and BOM-declared UTF-16/32 preserve actual sites and suppressions; no automatic rewrite."

        Case "FBL002"
            Return "Per-physical-line Unicode character budget, excluding trailing presentation whitespace and real native pragmas. Whole-line and removed-part POSIX regex exemptions are configurable. Located suppressions and byte/UTF-8 or BOM-declared UTF-16/32 views are supported. Default limit remains 400."
        Case "FBL-FMT-011"
            Return "Explicit display-width policy with configurable tab stops and pinned Unicode widths. Single words, URLs beginning before the limit, native SPDX comments and real pragmas are exempt. Optional task-comment exemption; no rewrite."
        Case "FBL-FMT-012"
            Return "Independent display-width budget for actual comment-only physical lines, including nested block comments. Code, inline code comments and string values are not documentation. Zero max-doc-line-length disables it. Display exemptions and real native suppression sites apply."
        Case "FBL003"
            Return "Existing --strict-tabs policy counts lines containing any tab, including interior string/comment tabs. This broad project policy is separate from the selected FBL-FMT-010 indentation-prefix convention."

        Case "FBL009"
            Return "Existing style-profile statement indentation mixes spaces and tabs, excluding explicit continuation alignment. The independent selected FBL-FMT-009 convention checks every physical indentation prefix."

        Case "FBL101"
            Return "Compiler-confirmed GOTO target is earlier in source order. Forward cleanup jumps, On Error Goto, unresolved labels, block-comment-shifted spans, and compiler-less analysis are excluded."

        Case "FBL300"
            Return "A compiler-selected legacy module has accepted content and still permits implicit variables. Effective contexts honor CLI dialects, includes, active macros and late OPTION EXPLICIT. Modern fb, empty modules and compiler-less guesses are excluded; file-level policy has no automatic compatibility rewrite."

        Case "FBL703"
            Return "Compiler-selected TCP OPEN uses a constant option value selecting port 80, 443 or 502. Named/folded options and actual macros participate; the runtime grammar and final duplicate key determine the port."

        Case "FBL704"
            Return "Compiler-selected TCP reads follow a preceding OPEN request for the same typed file unit without a provable positive timeout. Native control-flow barriers and writes stop the association."

        Case "FBL-COMP-007"
            Return "A compiler-owned legacy LET assignment prefix is optional. Actual statement keywords and per-statement dialect contexts retain included, inline, continued and expanded sites. Modern aggregate-destructuring LET is excluded. Preserve compatibility examples; no automatic rewrite."

        Case "FBL-COMP-008"
            Return "A compiler-owned CALL prefix is legacy syntax in deprecated and fblite. Actual statement keywords and per-statement dialect contexts retain included, inline, continued and expanded sites. QB mode is excluded to preserve compatibility, including undeclared forward calls. Declared QB calls use the same argument parser with or without CALL; no automatic rewrite."

        Case "FBL-INC-011"
            Return "Compiler-observed active user-source dependencies form a cycle, including direct self-inclusion. Actual " + _
                "conditional branches, macro filenames, search paths and canonical host aliases are supported. " + _
                "Include-once/guard skips remain dependency edges, not repeated loads. Ignored-include regexes and " + _
                "repeatable-header policy exempt intentional dependencies; no automatic removal. Compiler-less review " + _
                "retains only the older unconditional structural check."

        Case "FBL-INC-003"
            Return "An active literal include uses a different spelling for the same canonical compiler-opened host file, including case, separators, dot segments and link aliases. Native invocation-local macro epochs, actual conditional selection and encoded/remapped physical sites are used. A lone parent-relative path is not a finding; intentional repeatable and regex-exempt files stay quiet."

        Case "FBL-INC-004"
            Return "An active literal include repeats a filename or canonical compiler-opened host file within one source " + _
                "invocation. Actual macro definitions/undefinitions clear that invocation's history; conditionals and " + _
                "changes in a child header do not. Once skips can repeat directives without reloading files. Native " + _
                "encoded/remapped physical ranges, search paths, aliases and configured exemptions are supported; no " + _
                "automatic deletion."

        Case "FBL-ASSIGN-001"
            Return "Reciprocal adjacent assignments may overwrite both original values instead of swapping them."

        Case "FBL-ASSIGN-002"
            Return "Adjacent compiler-selected copies through an unobserved temporary, or integral XOR updates, form a manual exchange of matching storage types. Built-in strings, pointers, plain records and pure field/index/dereference paths are supported. Review SWAP, aliasing and temporary requirements; no automatic rewrite is offered."

        Case "FBL-ASSIGN-003"
            Return "A compiler-selected built-in operation assigns a pure expression containing its destination once back to that storage. Review the corresponding compound operator; original operand order, conversions, pointer arithmetic and short-circuit evaluation are preserved. No automatic rewrite is offered."

        Case "FBL-ASSIGN-004"
            Return "A compiler-selected compound assignment repeats its destination as an operand of the same built-in right-hand operation. Check the repeated target; only commutative operations permit a right-side match, and short-circuit operands retain their order."

        Case "FBL-ASSIGN-005"
            Return "A built-in assignment copies a compiler-resolved storage place back to itself."

        Case "FBL-ASSIGN-006"
            Return "Style or explicit selection: accepted assignment `=` touches an original unary minus, plus, NOT or " + _
                "dereference. Native destinations, result writes and property setters establish assignment context; " + _
                "initializers and grouped or generated inputs are excluded. Add a space after `=` without changing the " + _
                "operator. Older/no-semantic models retain the limited existing minus/dereference spelling advice."

        Case "FBL-ASSIGN-007"
            Return "A LET destructuring statement repeats a compiler-confirmed variable or fixed member destination; each selected field is assigned in order."

        Case "FBL-DATA-008"
            Return "An automatic scalar LET destination has no compiler-resolved use outside proved LET writes; review whether the field destination should be omitted."

        Case "FBL-DATA-011"
            Return "Explicit-only: an automatic nontrivial UDT object has no written compiler-bound reference. " + _
                "Configured type regex lists include or exclude canonical qualified types. Selected copy members, " + _
                "destructors, value fields and RTTI determine nontriviality; a default constructor alone is insufficient. " + _
                "Pointers, references, arrays, formals and persistent storage are excluded. Review lifetime purpose; no automatic deletion."

        Case "FBL-DATA-010"
            Return "Explicit selection: review internal procedures with one compiler-bound source reference. Preserve intentional helper, callback and ABI boundaries; no automatic inlining."

        Case "FBL-DATA-009"
            Return "An accepted FOR counter reuses a caller-supplied parameter variable or hides that argument with a distinct scoped counter. Compiler identities distinguish the two behaviors; no ABI rewrite is proposed."

        Case "FBL-BOOL-013"
            Return "Compiler-confirmed comparison operators form an ungrouped chain. " + _
                "Checks physical expressions in roots and headers, including continuations; cast widths and assignments are not comparisons."

        Case "FBL-BOOL-001"
            Return "A compiler-confirmed pointer check and access use eager And, so the access is not skipped when the guard fails. " + _
                "Use AndAlso with a correctly ordered non-null guard; pointer types and access origins, not names, establish the relation."

        Case "FBL-BOOL-002"
            Return "A compiler-confirmed array bound check and element read use eager And, so the read is not skipped when the guard fails. " + _
                "Use AndAlso with the matching bound check before the access; selected array and index facts are required."

        Case "FBL-BOOL-003"
            Return "A compiler-confirmed pointer check and access use eager Or, so the access is not skipped when the guard succeeds. " + _
                "Use OrElse with the correct null-test polarity and order; no name-based pointer inference."

        Case "FBL-BOOL-004"
            Return "A built-in equality compares a compiler-confirmed Boolean value with integer literal 1. " + _
                "FreeBASIC True is -1; review the intended truth test."

        Case "FBL-BOOL-006"
            Return "Built-in NOT applies directly to an ungrouped comparison. " + _
                "Add grouping if the intended operation is to negate the comparison result; no automatic rewrite."

        Case "FBL-BOOL-007"
            Return "An If, ElseIf or built-in IIf test is a compiler constant. Schema 27 uses owned condition expressions, with proved compiler preprocessing for missing macro operands. IIf and older transports retain physical-range checks. No branch is rewritten."

        Case "FBL-BOOL-010"
            Return "An ELSEIF integer comparison accepts only values already covered by the immediately preceding IF/ELSEIF comparison on the same stable local. " + _
                "Compiler-selected widths, signs and integer ranges must prove the implication; unknown ranges stay quiet."

        Case "FBL-BOOL-011"
            Return "A built-in eager OR combines a comparison with a nonzero integer constant, making the Boolean result true whenever evaluated. " + _
                "Both operands still evaluate; no automatic rewrite."

        Case "FBL-BOOL-012"
            Return "Two comparison alternatives on the same stable integer local use distinct values with a contradictory shape: unequal tests joined by OR, or equal tests joined by AND. " + _
                "Selected integer widths and values must prove the result; unknown comparisons stay quiet. No automatic rewrite."

        Case "FBL-BOOL-027"
            Return "Both operands of a built-in comparison have compiler values and the complete comparison folds to a constant. Schema 27 follows parser-owned operands in roots, headers and proved macro expansions. Runtime values, calls and overloads are excluded; older transports retain physical-range checks."

        Case "FBL-BOOL-008"
            Return "A compiler-confirmed pure local numeric comparison repeats an earlier condition in an uninterrupted If/ElseIf run; unknown predicates reset the history."

        Case "FBL-BOOL-025"
            Return "The same compiler-resolved function call repeats in successive If/ElseIf conditions; review for a possible copy/paste error."

        Case "FBL-BOOL-014"
            Return "Compiler parser inputs prove equality or inequality with an exact Boolean constant. Preserve the result " + _
                "type, value and evaluation count when simplifying, including folded constants. Typed original facts cover " + _
                "compound values and macro expansions; a guarded compiler assertion query covers disabled arguments. " + _
                "Unevaluated inputs, numeric truth guesses and overloads are excluded. No automatic rewrite."

        Case "FBL-BOOL-028"
            Return "Opt-in constant-right convention: a built-in comparison has a compiler constant on the left and a runtime value on the right. Preserve the comparison direction when moving it; no automatic edit is offered."

        Case "FBL-BOOL-029"
            Return "Opt-in integer truth convention: built-in equality or inequality with zero can use an explicit Boolean truth conversion cast back to the comparison's Integer type. Suggestions preserve -1/0, overload resolution and one evaluation, with QB-compatible casts. Boolean, floating, pointer and overloaded comparisons are excluded."

        Case "FBL-BOOL-015"
            Return "Opposite Boolean branch assignments or return values can use the condition or its negation directly."

        Case "FBL-BOOL-016"
            Return "Built-in comparison pairs can be combined, and weak inequality cycles require equal values; floating unordered behavior is preserved."

        Case "FBL-BOOL-017"
            Return "Opposite Return 1/0 branches can convert a Boolean condition with Abs(CInt(...))."

        Case "FBL-BOOL-018"
            Return "Selected comparisons on stable values make this conjunction impossible."

        Case "FBL-BOOL-019"
            Return "One selected comparison on the same stable value makes the other redundant."

        Case "FBL-BOOL-020"
            Return "Compiler-owned Boolean logic has a neutral constant, redundant inversion or repeated stable local operand, including bounded same-family absorption trees of stable local Boolean atoms. Operand effects, result types and eager/short-circuit evaluation remain distinct."

        Case "FBL-BOOL-021"
            Return "A built-in comparison has a valid inverse operator; ordered IEEE floating comparisons remain excluded."

        Case "FBL-BOOL-022"
            Return "A nested IF repeats an integer truth test already established on its enclosing true path, with exact storage, mutation, alias and re-entry proof; preserve other operand effects."

        Case "FBL-BOOL-023"
            Return "Compiler-owned Boolean logic has a constant result; operand side effects and result types must be retained."

        Case "FBL-BOOL-024"
            Return "A compiler-confirmed Boolean IIf with opposite Boolean literals can use its condition directly or with Not."

        Case "FBL-BOOL-026"
            Return "Opt-in: original Boolean AND/OR families mix without parentheses. Eager, short-circuit and normalized comparison forms retain FreeBASIC binding order; integer masks, grouping and overloads remain distinct. No evaluation rewrite."

        Case "FBL-BOOL-030"
            Return "Two built-in Not operators cancel; preserve numeric conversion, integer promotion and one operand evaluation."

        Case "FBL-BOOL-031"
            Return "Paired Boolean negations can use De Morgan's law without changing operand order or eager/short-circuit behavior."

        Case "FBL-BOOL-032"
            Return "Negated ordered floating comparison also accepts NaN; make unordered behavior explicit without inverting the comparison."

        Case "FBL-BOOL-033"
            Return "Opt-in compiler-owned sole nested If tests can use short-circuit AndAlso in the same order. Original numeric/pointer truth, body scopes and condition cleanup must remain unchanged."

        Case "FBL-BOOL-034"
            Return "Opt-in compiler-owned Else body contains only a nested If and can use ElseIf without changing its alternatives or body scopes."

        Case "FBL-BOOL-035"
            Return "Opt-in/style: a real two-arm If uses built-in Boolean/canonical-truth Not or primitive <>. Consider a positive test and exchange the bodies, preserving evaluation, conversions, comments and scopes. Integer bitwise Not, right-hand integer zero, ElseIf and generated tests are excluded; no automatic rewrite."

        Case "FBL-CF-002"
            Return "An accepted compiler-owned label has no bound reference in this translation unit. Goto, Gosub, Restore, error targets, assembly operands and generated references count by symbol identity. This does not prove the label body unreachable or authorize its deletion."

        Case "FBL524"
            Return "Compiler-confirmed local fixed array exceeds the 16,384-byte stack-array threshold."

        Case "FBL525"
            Return "Compiler-confirmed explicit local values and fixed arrays in a procedure exceed 512,000 combined bytes; parameters, return storage, compiler-generated temporaries, and unsupported declarations are omitted."

        Case "FBL-CF-005"
            Return "Compiler-selected END or direct C exit/_exit/_Exit/quick_exit inside a source procedure terminates the process without unwinding its local scope. Imported calls require exact C ABI, selected linkage and no source-defined replacement. Module-level termination, callbacks, incompatible prototypes, cleanup-only APIs and unrelated calls remain quiet. No automatic rewrite."

        Case "FBL-CF-007"
            Return "An accepted RETURN is parsed as a GOSUB return under its compiler-captured language options. Confirm the intended return target. Procedure returns with GOSUB disabled and ordinary identifiers beginning with Return remain quiet."

        Case "FBL-DECL-016"
            Return "A variable or Const statement declares multiple compiler-resolved symbols; the style profile prefers one per statement."

        Case "FBL-DECL-017"
            Return "A compiler-owned legacy DEFxxx directive assigns implicit variable types by initial letter. Actual parsed keywords, per-statement dialect contexts and fresh physical or macro sites include headers, continuations and active conditional source. Review explicit AS declarations where compatibility permits; no automatic rewrite."

        Case "FBL-DECL-018"
            Return "A compiler-resolved Const relies on its initializer to infer the constant type; add an explicit AS type or type suffix where the active dialect permits it."

        Case "FBL-DECL-019"
            Return "Explicit visibility policy: module or namespace routines and properties, named aggregate declarations, and TYPE member prototypes before an explicit access section. State the intended visibility; no automatic rewrite."

        Case "FBL-DECL-020"
            Return "An original compiler-parsed legacy Function prototype or definition relies on an implicit result type. " + _
                "Includes headers, continuations and macro-generated signatures, with effective dialects and verified " + _
                "sites. Written AS clauses and name suffixes are explicit; modern fb already rejects omission. Requires " + _
                "procedure-typing-inputs; no signature approximation or automatic rewrite."

        Case "FBL-DECL-021"
            Return "A compiler-confirmed legacy DIM declaration relies on an implicit dialect type; state the intended variable type with an AS clause."

        Case "FBL-DECL-022"
            Return "A compiler-confirmed local declaration hides an earlier binding in an enclosing scope of the same procedure."

        Case "FBL-DECL-023"
            Return "Opt-in: original named routine parameters omit a written type. Prototypes and bodies remain distinct; dummy-name and fully-untyped exemptions are independent. No type or ABI rewrite."

        Case "FBL-DECL-013"
            Return "A used compiler-bound prototype has an exact native undefined-symbol callback in the supplied link context. " + _
                "Requires --compiler-link and the project's object/library inputs; source hashes and native object names are verified. " + _
                "Unused prototypes and resolved objects/archives remain quiet. Expanded or remapped declarations use unlocated findings. " + _
                "No EXTERN/LIB/ALIAS source fallback is used."

        Case "FBL-DECL-024"
            Return "A compiler-confirmed local UDT receives immediate field assignments; consider positional initialization while preserving defaults and expression order. No automatic rewrite."

        Case "FBL-DECL-025"
            Return "Opt-in: direct compiler-typed scalar Boolean fields exceed max-boolean-fields. Arrays, pointers, static/inherited fields, unions and explicitly packed layouts are excluded. This is design advice, not proof of mutually exclusive states."

        Case "FBL-DECL-026"
            Return "Style or explicit advice: complete compiler-owned TYPE fields repeat their type name or share a whole-word affix. Scalar Boolean groups are exempt only from common-affix advice. Thresholds and exported interfaces are configurable; no automatic API rename."

        Case "FBL-DECL-002"
            Return "A compiler-resolved DIM declaration uses a legacy type suffix; an AS clause makes the declared type explicit."

        Case "FBL-CF-008"
            Return "An IF or ELSEIF branch contains no statements that form a body. Schema-27 compiler dispatches cover inline, continued, expanded and included arms. Labels and compile-only declarations do not supply body content; storage declarations do. No automatic deletion."

        Case "FBL-CF-009"
            Return "An ELSE branch contains no statements that form a body. Compiler-owned inline ELSE findings use the enclosing IF header; structured ELSE uses its own header. Labels and compile-only declarations do not supply body content; storage declarations do. No automatic deletion."

        Case "FBL-CF-010"
            Return "An ELSE/ELSEIF alternative follows arms that unconditionally transfer control. Compiler-owned scope boundaries and resolved graph targets prove that every preceding arm has no normal fallthrough. Inline, nested, expanded and continued forms are included; unknown transfers stay quiet. Preserve scopes and cleanup when flattening; no automatic rewrite."

        Case "FBL-CF-011"
            Return "A terminal Return, Exit, or Continue reaches the same target as natural fallthrough, including nested tails and intervening structural flow or cleanup. Compiler-owned statements and resolved graph targets supply the proof. Value returns and GOSUB returns are not deleted; meaningful work and loop tests prevent a redundant-tail claim. No automatic rewrite."

        Case "FBL-CF-012"
            Return "An actual compiler-selected runtime STOP call terminates the process. Physical callee bindings and macro " + _
                "expansion origins identify the review site, including headers and remapped lines. Source procedures, " + _
                "foreign aliases, strings and address-only references are not runtime STOP calls. This is release-time " + _
                "advice, not a reachability claim or VBA debugger break; no automatic rewrite."

        Case "FBL-CF-013"
            Return "Explicit selection: compiler-owned source calls and selected memory operators form a recursion cycle. " + _
                "One deterministic chain identifies the cycle; unresolved implicit call families remain outside this check. No automatic rewrite."

        Case "FBL-CF-014"
            Return "Explicit selection: review bare compiler-owned empty IF without alternatives or comments; retain condition effects and cleanup. No automatic deletion."

        Case "FBL-OPT-001"
            Return "An accepted OPTION follows another parsed non-OPTION statement in its compilation module. " + _
                "Empty separators and preprocessor-only text do not establish prior content; the rule uses compiler statement order."

        Case "FBL-OPT-002"
            Return "A compilation module has a second accepted OPTION statement; review repeated or conflicting defaults. " + _
                "The check uses compiler-parsed directives and module order, not raw option-like text."

        Case "FBL-OPT-003"
            Return "An accepted DIM or REDIM array dimension omits its lower bound and therefore uses the module's OPTION BASE default. " + _
                "The zero-upper-bound single-element case stays quiet; no indexing defect is inferred."

        Case "FBL-OPT-004"
            Return "A compiler-accepted OPTION BASE commits a non-zero default lower bound. Complete per-OPTION receipts and physical opening tokens distinguish repeated directives, operand macros, headers and inactive text. Prefer explicit bounds where compatibility permits; this is policy advice, not proof of an indexing defect. No automatic rewrite."

        Case "FBL-OPT-005"
            Return "With OPTION ESCAPE active, a parsed string literal contains a backslash and uses escape interpretation. " + _
                "Review whether the accepted escapes produce the intended text; the rule does not rewrite literals."

        Case "FBL-OPT-006"
            Return "With OPTION ESCAPE active, a parsed string literal decodes to an embedded null code unit. " + _
                "The check uses the compiler value, including aligned wide units; source spelling alone is not treated as the value."

        Case "FBL-OPT-007"
            Return "An accepted OPTION GOSUB enables the module's legacy subroutine default. " + _
                "Review whether the module still requires this compatibility behavior; no automatic rewrite."

        Case "FBL-OPT-008"
            Return "A compiler-selected QB-compatibility module defines routines without an accepted OPTION PRIVATE default. " + _
                "Review the intended visibility; command-line QB selection and source #LANG QB both count."

        Case "FBL-METH-001"
            Return "A compiler-confirmed routine body contains no source statements."

        Case "FBL-METH-002"
            Return "Compiler-bound receiver identities and original definition sites show no use of the exact This receiver. Review STATIC without rewriting an ABI or interface; checking empty bodies is an optional policy."

        Case "FBL-METH-003"
            Return "A compiler-confirmed instance method hides an accessible nonvirtual ancestor method with the same callable parameter shape; calls through a base type still select the ancestor implementation."

        Case "FBL-METH-004"
            Return "A compiler-selected direct virtual ancestor call on This bypasses an intermediate override; review the intended Base implementation. No dispatch or API is rewritten."

        Case "FBL-METH-005"
            Return "A compiler-owned instance method has a nearby name and compatible override signature for a visible virtual ancestor method that is not already overridden here. Review a possible spelling error; no method is renamed automatically."

        Case "FBL-METH-006"
            Return "Opt-in or style: a compiler-resolved override lacks the explicit OVERRIDE check in its TYPE declaration. Requires parser-owned written-marker receipts, including macro expansions. Destructors are included unless --override-ignore-destructors is set. VIRTUAL is preserved because it can affect FreeBASIC dispatch; no signature or marker is edited automatically."

        Case "FBL-DTOR-001"
            Return "A compiler-confirmed polymorphic type has neither a public virtual nor a protected nonvirtual destructor interface. Review base-pointer cleanup and intentional private ownership; synthesized PRIVATE members are not source access restrictions."

        Case "FBL-CASE-001"
            Return "A compiler-typed enum Select Case has no physical Case Else fallback; unnamed enum values remain legal."

        Case "FBL-CASE-002"
            Return "A Select Case that covers most compiler-defined enum members omits some members and has no Case Else; aliases sharing a covered value are handled together."

        Case "FBL-CASE-003"
            Return "A constant Case equality matches the same selector values as an earlier equality after compiler-selected comparison conversions."

        Case "FBL-CASE-004"
            Return "A constant Case range overlaps earlier constant alternatives; first-match ordering determines the selected branch."

        Case "FBL-CASE-005"
            Return "A constant Case range cannot match the compiler-typed selector, including the direct/inverse floating branch behavior."

        Case "FBL-CASE-006"
            Return "A constant Case alternative is fully covered by earlier alternatives, or Case Else cannot be reached; this does not claim that every item in a comma clause is unreachable."

        Case "FBL-CASE-008"
            Return "Opt-in: a Case expression contains a compiler-resolved call that earlier alternatives can skip; do not depend on its side effects. Arrays, casts and name-based purity guesses are not calls."

        Case "FBL-CASE-010"
            Return "A CASE branch contains no statements that form a body. Accepted compiler ownership covers normal and As Const clauses, ranges, lists, selected builds and expansions. Labels and compile-only declarations do not supply body content; storage declarations do. No automatic deletion."

        Case "FBL-CASE-011"
            Return "Three or more distinct contiguous integer values in a compiler-confirmed Select Case As Const can use one inclusive To range."

        Case "FBL-CASE-012"
            Return "Opt-in: a compiler-typed non-enum Select Case lacks Case Else. This explicit fallback policy is independent of enum coverage and does not claim that Else is reachable."

        Case "FBL-CTOR-001"
            Return "Compiler-confirmed copy constructor default-initializes a stateful, copyable base instead of copying it."

        Case "FBL-CTOR-002"
            Return "Compiler-confirmed copy constructor or LET operator writes to its ByRef source, directly or through a method with proved receiver writes."

        Case "FBL-CTOR-003"
            Return "Opt-in copy LET interface policy: use a Const ByRef source and a non-Const, non-virtual receiver. FreeBASIC LET returns no value; no interface is rewritten automatically."

        Case "FBL-CTOR-005"
            Return "Explicit-only: a physical zero-argument Base() statement selects the same default constructor FreeBASIC invokes implicitly. Exact derived/base ownership, selected callee, receiver storage and source token are required. Copy constructors, macros and written arguments stay quiet; no automatic rewrite."

        Case "FBL-CTOR-004"
            Return "Explicit analyzer: every complete source constructor directly assigns the same compiler-valued constant to this scalar field before any read, receiver escape or observable call. Conditional, repeated, aliased, macro-generated and lifecycle-sensitive forms stay quiet. Consider an in-declaration default member initializer; no automatic rewrite."

        Case "FBL-CTOR-007"
            Return "Explicit constructor field-order policy. Compare the initial contiguous group of independent " + _
                "own-field stores with compiler-declared field order. Exact THIS identity, complete nonoverlapping " + _
                "layout, original assignment forests and constants or same-type BYVAL scalar inputs are required. " + _
                "BYREF aliases, field reads, calls, arrays, bitfields, macros and repeated destinations are excluded. " + _
                "No source-name inference or automatic reorder."

        Case "FBL-API-002"
            Return "Opt-in: an original compiler-owned definition formal omits its passing word. Report its accepted BYVAL/BYREF mode at the physical name or macro invocation. Prototypes, callback signatures, descriptors and ellipses stay quiet; no ABI change or automatic rewrite is proposed."

        Case "FBL-API-003"
            Return "A private ByRef value has complete compiler-confirmed const-correct uses, including built-in reads and selected value/Const ByRef calls. Writes, mutable aliases, opaque uses and callback signatures prevent advice; pointee qualifiers remain separate."

        Case "FBL-API-004"
            Return "Opt-in: canonical caller-supplied fixed parameters exceed max-procedure-parameters (default 7). Prototypes, expanded interfaces and special members are included; hidden receivers, ellipses, nested callback signatures and foreign/override contracts are excluded. Dummy names do not reduce this Clippy-style count."

        Case "FBL-API-017"
            Return "Opt-in: non-ignored positional formals exceed max-positional-arguments (default 5). FreeBASIC has no keyword-only parameters. Compiler-owned slots, not call text, are counted; the threshold is independent of the total-argument policy. Missing prototype names cannot silently satisfy an ignored-name policy."

        Case "FBL-API-018"
            Return "Opt-in: non-ignored formals exceed max-arguments (default 5). Optional and descriptor-array formals each count once, but hidden receivers, ellipses and constrained foreign/override interfaces do not. ignored-argument-names is a case-insensitive POSIX extended pattern; Clippy-style API-004 remains unfiltered."

        Case "FBL-API-020"
            Return "Opt-in or style: a compiler-owned prototype of a defined routine or actual override has an unnamed written formal. Anonymous callbacks, variadic markers, generated formals, block-commented slots and configured scalar tag types are excluded. No parameter rename or interface rewrite is performed."

        Case "FBL-API-021"
            Return "Configured style/explicit policy: a resolved field reference uses a forbidden qualified identity. Actual owners distinguish unrelated names, inherited fields and aliases. Physical names use verified LOC/FILE spans; generated references use explicit macro-origin invocation anchors. Declarations stay quiet. No rename or automatic fix."

        Case "FBL-API-022"
            Return "Configured style/explicit policy: a selected procedure reference, address or source construction uses a forbidden qualified identity. Unresolved overload heads, indirect pointer calls and generated runtime scaffolding do not prove a selected API use. Reasons and replacement advice are optional; no call or ABI is rewritten."

        Case "FBL-API-023"
            Return "Style/explicit policy: an actual defined source procedure has an untyped variadic slot and compiler-owned BASIC/C++/Pascal linkage. Prototype-only imports and C/Windows/rtlib contracts stay quiet; CDECL or ALIAS alone is not foreign linkage. Fresh physical headers or genuine macro invocations anchor advice. No signature or ABI rewrite."

        Case "FBL-API-019"
            Return "Opt-in public property setter without a corresponding public getter, using canonical owners and actual " + _
                "index contracts. Derived declarations hide base property groups. Private/protected getters, other " + _
                "property names and incompatible scalar/indexed forms do not satisfy the public read interface. Builtin " + _
                "numeric/string conversions and potentially usable custom/pointer conversions are not declared write-only; " + _
                "unresolved complex index callability stays quiet. No accessor or API is rewritten."

        Case "FBL-API-005"
            Return "Opt-in: canonical caller-supplied Boolean slots exceed max-boolean-parameters. Source prototypes, constructors and abstract APIs are included; receivers, pointers, descriptors, nested callback formals and overridden/foreign interfaces are excluded."

        Case "FBL-API-006"
            Return "An implementation-owned procedure signature exposes ANY PTR or a compiler-equivalent void pointer; review whether a concrete pointee type or typed wrapper can reduce unchecked casts."

        Case "FBL-API-007"
            Return "Opt-in: a compiler-selected source CDECL call has an actual variadic formal slot. Prototypes, continuations and macro calls retain their selected interfaces and native reporting sites. Review the unchecked trailing argument types and positions."

        Case "FBL-API-008"
            Return "Opt-in: a compiler-bound Boolean literal is supplied positionally to a selected source call, " + _
                "independently of the formal type. Includes prototypes, members, callbacks, varargs and continued or " + _
                "unparenthesized calls. Named constants, computed expressions and omitted defaults are not literals. " + _
                "FreeBASIC has no named-argument call syntax; consider an enum or separate operation. " + _
                "--boolean-allowed-calls exempts exact compiler-qualified procedure identities."

        Case "FBL-API-009"
            Return "Opt-in: an original compiler-confirmed scalar Boolean positional parameter is reported at its written name or unnamed-formal token. Declarations, includes, constructors and base virtual APIs are included. Actual overrides, operators, property setters and nested callback signatures are exempt. FreeBASIC calls cannot name arguments; consider an enum or separate operation."

        Case "FBL-API-010"
            Return "Opt-in: an original compiler-bound Boolean literal parameter default is reported independently of the formal's declared type. Includes declarations and source headers; named constants, compound expressions and inherited unwritten defaults stay quiet. Actual overrides, operators, property setters and nested callback signatures are exempt. No API is rewritten."

        Case "FBL-API-011"
            Return "Original compiler-bound variables, fields or named constants form an exact positional permutation of the selected explicit formal names. Native groups, BYREF inputs, prototypes, methods, continuations and macros are supported. Computed inputs, repeated names and omitted slots stay quiet; review whether the permutation is intentional."

        Case "FBL-API-012"
            Return "Original names differ in the same compiler-defined formal slot. Definition names take precedence over " + _
                "prototypes; BASIC case and, unless declaration-names-strict, full-name prefixes/suffixes are allowed. " + _
                "Unnamed and keyword-shaped formals are exempt. declaration-names-ignore-macros defaults true; disabling " + _
                "it retains introducing expansion sites. Includes, decoded encodings and physical #line sites are " + _
                "verified. No automatic rename."

        Case "FBL-API-013"
            Return "Opt-in or style: an original parameter declaration writes a default on a compiler-confirmed virtual, " + _
                "abstract or overriding method. Defaults come from the caller's static signature, not the dispatched " + _
                "implementation. Original physical formals, includes, continuations, unnamed parameters and introducing " + _
                "macro sites are retained; canonical inherited defaults alone do not prove new writing. No automatic API " + _
                "rewrite."

        Case "FBL-API-014"
            Return "A compiler-confirmed override changes a formal's optional status or a known scalar default value. Equivalent compiler-folded constants stay quiet; dynamic, reference, string and composite defaults are not compared for value inequality."

        Case "FBL-API-015"
            Return "Opt-in or style: original interface names differ in exact compiler-defined base/override slots. A named " + _
                "prototype supplies the interface name, otherwise its definition does. Unnamed/keyword formals and initial " + _
                "matches of override-dummy-names-rgx on either name are exempt. Generated names retain introducing " + _
                "expansion sites. FreeBASIC positional calls remain valid; this is documentation guidance, not a " + _
                "keyword-call error or an automatic rename."

        Case "FBL-DECL-027"
            Return "A physically declared field hides an accessible same-named field in the compiler-defined base-type chain, creating separate storage. Private nearest base fields and unrelated types are excluded."

        Case "FBL-API-016"
            Return "Opt-in or style: an actual compiler-defined override changes inherited visibility. Configure any/widening/narrowing, optional destructors/operators and ignored qualified base-name regexes. Macro-generated declarations use honest compiler-bound type or root anchors; access depends on static type, not the runtime slot."

        Case "FBL-DECL-028"
            Return "Opt-in or style: a non-private instance field belongs to a type with user-declared instance methods. Read-only and promoted fields are included. The two exposed-fields-ignore settings can exempt all-public records or individual public fields; no layout or API is rewritten."

        Case "FBL-DECL-029"
            Return "Opt-in or style: a physical Public/Private/Protected section repeats the known visibility of a compiler-owned Type. Nested types keep separate state; directives, macro syntax and unknown bodies invalidate history. The first explicit section is retained."

        Case "FBL-DECL-030"
            Return "Opt-in or style: the parser accepted a repeated Extern, Type-alias or Declare contract. Original " + _
                "repetition receipts distinguish first declarations and array-bound/rank refinements from redundancies, " + _
                "including differently spelled equivalent types and accepted legacy prototypes. IgnoreMacros defaults true " + _
                "and examines the current and previous occurrence. Native physical or actual macro invocation sites are " + _
                "required; no signature approximation or automatic deletion."

        Case "FBL-DECL-031"
            Return "Opt-in or style: an explicitly typed dynamic String variable or field has a compiler-confirmed empty constant initializer. Fixed strings, buffers, pointers, arrays, ByRef bindings, mandatory Const/Var initialization, parameter defaults and later assignments stay quiet."

        Case "FBL-NAME-001"
            Return "A compiler-confirmed variable, constant, or parameter uses I, L, or O as its one-character name; prefer a descriptive identifier."

        Case "FBL-NAME-002"
            Return "A compiler-confirmed UDT or class type has the one-character name I, L, or O; prefer a descriptive type name."

        Case "FBL-NAME-003"
            Return "A compiler-confirmed Sub or Function declaration uses I, L, or O as its one-character name; prefer a descriptive procedure name."

        Case "FBL-NAME-004"
            Return "A compiler-confirmed variable or parameter name consists only of underscores and decimal digits; use a descriptive identifier."

        Case "FBL-NAME-005"
            Return "A compiler-owned signature has parameter names differing only by one leading underscore. Prototypes and actual body bindings are checked independently of order and case; nested callback signatures and foreign interfaces are excluded."

        Case "FBL-NAME-006"
            Return "Explicit-selection-only identifier policy: compiler-owned names at or below min-ident-chars are reported, including implicit and macro-generated bindings. Predefined identities come from this compiler, not a name list. Underscore prefixes, allowances, foreign APIs and unchanged inherited names are exempt. Zero disables; no automatic rename."

        Case "FBL-NAME-007"
            Return "Opt-in/style: more than max-single-char-names distinct letter bindings occur in a compiler-defined lexical scope. Parameters and visible enclosing locals count, shadowed names count once, and sibling/later enclosing declarations are not combined. This is independent of the I/L/O ambiguity check."

        Case "FBL-NAME-008"
            Return "Opt-in/style: a compiler-owned variable, actual body parameter or named declaration uses a configured " + _
                "disallowed name or initial-match POSIX extended pattern. Exact/regex allowances take precedence. " + _
                "Canonical scope excludes prototype-only formals, hidden storage, inherited method names and foreign " + _
                "interfaces; names are case-insensitive with BASIC suffixes normalized. Fresh physical sites or explicit " + _
                "honest fallback anchors; no automatic rename."

        Case "FBL-NAME-009"
            Return "Opt-in/style: a source namespace has the same name as its actual immediate parent namespace. Canonical ownership and fresh physical declaration bindings distinguish nesting from reopening, grandparent matches, prefixes, types and routines. Generated names are excluded. One finding per namespace; no automatic rename or flattening."
        Case "FBL-NAME-010"
            Return "Opt-in/style: a public direct namespace item repeats its containing namespace as a word prefix or suffix. " + _
                "Compiler owners and fresh original spellings distinguish unrelated substrings, members, locals, imports, " + _
                "enum values and generated declarations. Exact repeats are allowed by default; allowed-name-prefixes " + _
                "exempts conversion-style suffix uses. One physical site per canonical item; no automatic API rename."
        Case "FBL-NAME-012"
            Return "Explicit selection only: a native module/namespace variable has mixedCase original spelling. Ordinary DIM " + _
                "module storage, shared storage, inferred and implicit declarations and macro origins use actual compiler " + _
                "ownership, not canonical uppercase names. Lowercase, snake_case, PascalCase and all-uppercase spellings " + _
                "stay quiet. Existing exact/regex allowed-name policy applies; fresh complete occurrences and absolute " + _
                "physical coordinates are required. Advice only; no automatic API rename."

        Case "FBL-NAME-013"
            Return "Explicit selection only: uppercase letters in accepted procedure-local variable names. Native ownership " + _
                "follows nested SCOPE/FOR owners; parameters, fields, constants, hidden results and module storage are " + _
                "excluded. Original spellings, complete declaration coverage, fresh physical/macro sites and exact/regex " + _
                "allowances are required. Digits and underscores are uncased. No automatic rename."

        Case "FBL-NAME-014"
            Return "Explicit selection only: TYPE, UNION, ENUM and type-alias original names should use CapWords. Leading private underscores and acronym/digit runs are allowed; later underscores are not. Native occurrences, fresh source/macro origins and exact/regex allowances are required. Foreign ABI names are exempt. Advice only; no automatic rename or default-profile change."
        Case "FBL-NAME-015"
            Return "Explicit selection only: accepted SUB, FUNCTION and named PROPERTY original spellings should be lowercase " + _
                "or snake_case. Every prototype/body occurrence is independent, including macro-generated and overloaded " + _
                "headers. Constructors, destructors, operators, actual overrides and foreign ABI names are exempt. " + _
                "Complete native receipts, fresh sources and exact/regex allowances are required; no rename."
        Case "FBL-NAME-016"
            Return "Explicit selection only: original named formal parameters should be lowercase or snake_case. Prototypes " + _
                "and bodies retain independent names across native H merging. BYVAL, BYREF, descriptors and special-member " + _
                "arguments are included; implicit THIS, unnamed prototypes, varargs, procedure-pointer types, actual " + _
                "overrides and foreign ABI names are exempt. Complete native facts and fresh source/macro origins are " + _
                "required; no rename."

        Case "FBL-NAME-017"
            Return "Explicit selection only: mixedCase original TYPE/UNION data-member names. Native fields, static members " + _
                "and explicit member constants participate, including arrays, bitfields, anonymous/nested aggregates, " + _
                "inheritance and macros. Static prototype EXTERN storage is not a foreign-name exception; actual " + _
                "aliases/exported names and foreign owners are exempt. Quiet names and complete physical/macro occurrences " + _
                "are verified before atomic advice. Exact/regex allowances apply; no automatic API rename or " + _
                "default-profile change."

        Case "FBL-FILE-NAME-001"
            Return "Explicit selection only: a selected FreeBASIC source input has a non-ASCII basename. Parent directories, contents and logical #Line labels are not filenames. This portability convention uses actual input identity, works without semantic compilation and does not rename files or alter include references."

        Case "FBL-NAME-011"
            Return "Opt-in/style: original named type/union, type-alias, enum or actual enum-member spelling contains a " + _
                "capitalized acronym. Default checks entirely uppercase names longer than two letters; " + _
                "upper-case-acronyms-aggressive also checks uppercase runs in CamelCase. Effective public API owners are " + _
                "protected by avoid-breaking-exported-api; foreign aliases and anonymous enums are excluded. Native " + _
                "original spelling supports physical and macro declarations, source freshness and atomic refusal. Advice " + _
                "only; no automatic rename."

        Case "FBL-DESIGN-001"
            Return "Opt-in: canonical body-local variables and constants exceed max-procedure-locals (default 15), including expanded, unused, scoped, static, array and loop bindings. Parameters, fields, module scaffolding, array descriptors and compiler result storage do not count."

        Case "FBL-DESIGN-007"
            Return "Opt-in: actual procedure formals plus canonical body-local variables, constants and declared type names exceed max-procedure-bindings (default 15). Ignored formal names and the exact underscore discard binding are exempt. This Pylint-style namespace budget is independent of body-local-only DESIGN-001."

        Case "FBL-DESIGN-002"
            Return "Opt-in: compiler-owned IF/ELSEIF conditions exceed max-boolean-expressions (default 5). Grouping and Boolean subexpressions count recursively; calls, NOT, casts and comparisons are atoms. Integer bitmasks and overloaded operators are not Boolean connectives."

        Case "FBL-DESIGN-003"
            Return "Style or explicit selection: the supplied .bas/.bi physical file exceeds max-module-lines (default 1000; " + _
                "zero disables). Byte/UTF-8 and BOM-declared UTF-16/32 count actual CR/LF/CRLF lines, including comments " + _
                "and inactive text, without folding include expansion into the unit. Empty/BOM-only files are quiet; " + _
                "explicit selection includes external-looking paths. The warning is anchored at physical line one."

        Case "FBL-DESIGN-004"
            Return "Opt-in: compiler-owned direct declared instance fields exceed --max-instance-fields (default 7; zero " + _
                "disables). Arrays and bitfields count once; methods, static members, inherited and generated storage do " + _
                "not count. Schema 27 includes nested/included types and union alternatives without layout guesses. " + _
                "Missing physical declaration sites are unlocated; older transports retain conservative recovery."

        Case "FBL-DESIGN-005"
            Return "Opt-in explicit procedure-exit count exceeds --max-returns (default 6; zero reports any exit). " + _
                "Schema 27 uses accepted statements, effective GOSUB policy and actual branch targets, including expansions, methods and selected preprocessing. " + _
                "Loop/GOSUB returns and implicit fallthrough do not count. Older transports retain conservative source tracking."

        Case "FBL-DESIGN-008"
            Return "Opt-in compiler-owned routine statement count exceeds --max-statements (default 50; zero disables). " + _
                "Declarations, operations, control headers, Case/ElseIf clauses and written routine exits count once per accepted dispatch. " + _
                "Closers, labels, Else separators, aggregate members and assembly lines do not count. Not a lowered-node or physical-line metric."

        Case "FBL-DESIGN-009"
            Return "Opt-in compiler-owned routine branch count exceeds --max-branches (default 12; zero reports any branch). " + _
                "If/ElseIf/Else arms, Case clauses and For/Do/While loops count once each, including inline and expanded forms. " + _
                "Short-circuit expressions, helper jumps and destructor loops do not count. Not CFG or cognitive complexity; no source-only fallback."

        Case "FBL-DESIGN-006"
            Return "Compiler-resolved source-defined ancestors exceed --max-ancestors (default 7; zero disables). " + _
                "Compiler-provided roots are excluded by origin, not spelling. --ignored-parents matches exact " + _
                "case-insensitive qualified names and excludes each matching parent plus its ancestors, without skipping " + _
                "graph validation. Style or explicit selection enables this check; encoded/expanded declarations use " + _
                "validated sites or an honest unlocated finding."

        Case "FBL-DESIGN-010"
            Return "Opt-in: compiler-owned direct public methods exceed --max-public-methods (default 20; zero disables). " + _
                "Sub/function methods, static methods, overloads and property accessors count as separate callable " + _
                "entries. Inherited methods, private/protected members, constructors, destructors, operators and " + _
                "procedure-pointer fields do not count. Requires schema 27 ownership; missing declaration sites are " + _
                "reported as unlocated, not guessed."


        Case "FBL-DESIGN-026"
            Return "Explicit combined nesting policy: --max-nesting counts written namespace headers, procedure bodies " + _
                "and structured control blocks together. A dotted namespace header is one level. Zero disables it. " + _
                "Macro subtrees are skipped; textual includes retain lexical parents. Native parser totals, parent " + _
                "links and physical origins locate the first excessive block per subtree. FBL114 stays routine-only. No rewrite."

        Case "FBL-DESIGN-027"
            Return "Explicit-only: compiler-bound non-const global, shared, static and thread-local storage in .bas modules and direct definitions in .bi/.inc files. " + _
                "Procedure-local statics, EXTERN declarations and constants are excluded. FBL-INC-006 separately reviews SHARED storage exposed by guarded public headers; both rules can report their distinct design concerns. " + _
                "Aliases and indirect storage are outside this direct-definition policy. Review module ownership and mutability; no automatic rewrite."

        Case "FBL-DOC-021"
            Return "Explicit-only: a recognized Doxygen or Sphinx parameter entry names no written formal in the compiler-selected procedure header. " + _
                "Names compare case-insensitively; anonymous-formal headers and entries inside code examples are not treated as mismatches. This checks stale labels, not missing coverage."

        Case "FBL-DOC-022"
            Return "Explicit-only: a recognized parameter-type entry names no written formal in the compiler-selected procedure header. " + _
                "Names compare case-insensitively; anonymous-formal headers and entries inside code examples are not treated as mismatches. This checks stale labels, not missing coverage."

        Case "FBL-DOC-023"
            Return "Explicit-only: a documented native procedure has a parameter or type entry but omits a required named formal from its parameter entries. " + _
                "Configured ignored-argument names are exempt; explicit documentation references and comments without text are quiet. No automatic insertion."

        Case "FBL-DOC-024"
            Return "Explicit-only: documentation text exists for a native procedure with named parameters, but no parameter-description or parameter-type entries are present. " + _
                "Cross-reference documentation and names matched by the ignored-argument policy are excluded. No automatic insertion."

        Case "FBL-DOC-025"
            Return "Explicit-only: a compiler-selected non-public source declaration has no associated documentation text. " + _
                "Visibility follows compiler ownership. File-scope documentation and lint-suppression comments do not document the item; generated and procedure-local declarations are excluded."

        Case "FBL-DOC-026"
            Return "Explicit-only: a compiler-selected value-producing native procedure has no structured return description; a declared result type alone is not a description. " + _
                "Declaration and definition documentation are joined by native procedure identity. Constructors and destructors have no result value."

        Case "FBL-DOC-027"
            Return "Explicit-only: return or result-type documentation is attached to a compiler-selected native procedure with no result value. " + _
                "Review whether the entry documents an output parameter; no automatic removal."

        Case "FBL-DOC-BIN-001"
            Return "Explicit-only: a compiler-resolved record type used by a live raw file transfer has no nearby layout comment at its declaration or transfer site. " + _
                "Recognized markers include LAYOUT:, BINARY LAYOUT:, LAYOUT DOCUMENTED and RECORD SIZE:. No layout is inferred from names or transfer size."

        Case "FBL-DOC-BIN-002"
            Return "Explicit-only: an unsigned decimal RECORD SIZE comment differs from the compiler-selected target storage size for the transferred record. " + _
                "Malformed, ambiguous or overflowing values are ignored. Target storage size does not certify a portable serialized or wire format."

        Case "FBL-DOC-BIN-003"
            Return "Explicit-only: a live raw transfer through a preceding binary disk OPEN has no nearby file-format comment at the OPEN or transfer site. " + _
                "The transfer and file unit must remain compiler-resolved and unescaped; this requests documentation, not proof of file contents or I/O success."

        Case "FBL-DOC-FILE-001"
            Return "Strict-headers: .bas and .bi files must contain the literal TARGETS: in their first 80 source lines. " + _
                "This lexical marker requests dialect, target or profile assumptions; it does not verify their contents."

        Case "FBL-DOC-FILE-002"
            Return "Compiler-selected memory allocation/reallocation and file open/close/kill operations require OWNERSHIP in comment text within the first 80 lines. " + _
                "Wrapper effects are not inferred, and no header text is inserted automatically."

        Case "FBL-DOC-FILE-003"
            Return "Compiler-selected fb_Thread and fb_Mutex runtime calls require THREAD or THREADING in comment text within the first 80 lines. " + _
                "Other threading APIs and wrapper effects are outside this check; no header text is inserted automatically."

        Case "FBL-DOC-FILE-004"
            Return "A compiler-selected fb_FileOpen call conflicts with the literal PURE in comment text within the first 80 lines of the file header. " + _
                "This is a source-documentation check, not an analysis of every I/O operation or an automatic header edit."

        Case "FBL-DOC-FILE-005"
            Return "Strict-headers: .bas and .bi files must contain their current file name within the first 80 source lines. " + _
                "The check is a case-insensitive text search; it does not verify that the name labels a file field."

        Case "FBL-DOC-FILE-006"
            Return "A first-80-line header containing PURPOSE: UTILITIES or PURPOSE: HELPERS uses a generic purpose label. " + _
                "The check searches for those literal phrases and does not infer the file role."

        Case "FBL-DOC-FILE-007"
            Return "Strict-headers: every .bas and .bi file must contain MODULE API within its first 80 source lines, whether or not it exports public symbols. " + _
                "The marker documents the module boundary; no automatic header edit is offered."

        Case "FBL-DOC-FILE-008"
            Return "A .bi header with DEPENDENCIES: in its first 80 comment lines must be protected at every compiler-observed include occurrence. " + _
                "A missing per-occurrence once policy or recognized whole-file guard triggers review; include origins and source freshness are required."

        Case "FBL-INC-001"
            Return "Selected include policy: a public, non-system .bi or .inc has no observed whole-file #ifndef guard or #pragma once. " + _
                "Inner conditionals do not count; private implementation includes and system headers are excluded."

        Case "FBL-INC-002"
            Return "Explicit include policy: an active native include resolves to a .bas implementation source. " + _
                "A verified FBLINT-ALLOW-BAS-INCLUDES note or active FB_ANDROID_ single-unit policy can exempt it; no path is guessed from source text."

        Case "FBL-INC-005"
            Return "A guarded public header contains compiler-selected executable work at include scope. " + _
                "Ordinary procedure bodies and lowered declaration initialization are not treated as include-time execution; no automatic relocation."

        Case "FBL-INC-007"
            Return "An unguarded public header adds an active library/search-path directive or an external LIB dependency. " + _
                "Native directive and ABI facts are used; system and private implementation includes are excluded."

        Case "FBL-INC-008"
            Return "A guarded public header introduces a compiler-confirmed private namespace declaration. " + _
                "Review whether the declaration belongs in a public include; no visibility rewrite is offered."

        Case "FBL-INC-009"
            Return "A guarded public header exposes root-level API declarations with no usable name prefix, or inconsistent prefixes that do not match the header family. " + _
                "Variables, constants, procedures and enum values use separate prefix groups; no automatic API rename."

        Case "FBL-INC-010"
            Return "A guarded public header imports a namespace into the including root scope. " + _
                "Compiler-resolved recipient ownership distinguishes root imports from namespace-local imports; no automatic relocation."

        Case "FBL-STR-001"
            Return "A compiler-valued initializer for a fixed narrow ZString buffer reaches or exceeds its character capacity, leaving no room for the terminator. " + _
                "Exact decoded literal contents and target capacity are required; no inferred declaration capacity or automatic rewrite."

        Case "FBL-STR-002"
            Return "A selected one-byte CALLOCATE for ZString Ptr uses a supported LEN-derived character count without reserving the terminator byte. " + _
                "Only original LEN expressions and exact arithmetic identities are followed; no name-based capacity inference."

        Case "FBL-STR-003"
            Return "The compiler rejected Line Input because this character buffer has no known maximum length. " + _
                "The finding uses the structured compiler diagnostic and its physical source point."

        Case "FBL-STR-006"
            Return "A compiler-selected raw GET/PUT transfers native wide-character storage. " + _
                "Review the external character width and encoding; no serialized representation is inferred."

        Case "FBL-STR-010"
            Return "A built-in arithmetic expression uses the first byte of a dereferenced ZString Ptr as a number. " + _
                "Use an explicit character-code conversion when intended; overloaded operations and explicit casts are outside this check."

        Case "FBL-STR-011"
            Return "Compiler-confirmed literal-backed storage reaches a selected memory/string writer or a source callee with an observed direct pointee write. " + _
                "Zero-length writes are quiet; unknown aliases, pointer changes and opaque effects do not prove a write. No automatic rewrite."

        Case "FBL-STR-012"
            Return "A wide STRPTR buffer is reinterpreted as a narrow ZString Ptr. " + _
                "Native wide storage has a different width/encoding; choose an explicit conversion when narrow text is required."

        Case "FBL-ERR-003"
            Return "Explicit analyzer: a compiler-selected PRINT/WRITE output in an error handler has a path where the original ERR was not first saved with fb_ErrorGetNum. " + _
                "The check does not prove that the saved value is used later; no automatic rewrite."

        Case "FBL-ERR-004"
            Return "Explicit error policy: review every accepted ON ERROR handler installation for its active scope and recovery behavior. " + _
                "Handler roles come from compiler control-operation facts, not label names."

        Case "FBL-ERR-005"
            Return "Explicit error policy: an accepted ON ERROR installation occurs in a compiler context without runtime error checking (-e, -ex or -exx). " + _
                "The rule uses the selected compile options; it does not infer them from source directives."

        Case "FBL-ERR-006"
            Return "A compiler-confirmed error-handler label has a normal fallthrough path from its procedure entry. " + _
                "The check follows accepted control-flow and handler-target facts; no automatic label relocation."

        Case "FBL-ERR-007"
            Return "A compiler-selected RESUME NEXT continues after a failed operation. Review whether the handler restored the state required by following code; no automatic rewrite."

        Case "FBL-ERR-008"
            Return "A compiler-selected fb_ErrorSetNum call assigns ERR through its actual ERR argument. " + _
                "Review the manual error number against the project's documented range; no range is inferred and no automatic rewrite is offered."

        Case "FBL-ERR-010"
            Return "Explicit analyzer: a compiler-selected CLOSE/CLOSEALL in an error handler has a path where the original ERR was not first saved with fb_ErrorGetNum. " + _
                "Cleanup may replace the error state; no automatic rewrite."

        Case "FBL-ERR-011"
            Return "The compiler rejected ON ERROR RESUME NEXT syntax. FreeBASIC uses ON ERROR GOTO and RESUME NEXT inside a handler; this explanation comes from the structured compiler diagnostic."

        Case "FBL-PAIR-001"
            Return "Compiler control flow leaves a selected mutex Lock/Unlock operation unbalanced on a reachable path. " + _
                "Unknown aliases and opaque effects do not prove balance; review explicit ownership handoffs. No automatic lock insertion."

        Case "FBL-PAIR-002"
            Return "A compiler-classified blocking operation or unknown callback is reached while a tracked mutex remains held. " + _
                "The check uses selected runtime effects and lock identity; external alias effects are not inferred."

        Case "FBL-PAIR-003"
            Return "A compiler-selected thread-entry path accesses mutable Shared storage without a tracked mutex held. " + _
                "Thread roots, shared bindings and lock operations must be compiler-resolved; review synchronization or explicit ownership."

        Case "FBL-PAIR-004"
            Return "A reachable control-flow path leaves a graphics screen lock unmatched or changes graphics mode while that lock is held. " + _
                "The check follows compiler-selected GfxLock/GfxUnlock and mode-change operations."

        Case "FBL-PAIR-005"
            Return "A selected GfxImageCreate or GfxImageCreateQB result is discarded, losing the allocated image handle needed for ownership and cleanup. " + _
                "No automatic storage or destruction is proposed."

        Case "FBL-PAIR-006"
            Return "A selected Shell call discards its process result. Review whether exit status or failure information should be handled."

        Case "FBL-PAIR-007"
            Return "A compiler-selected Sleep occurs in a loop polling a compiler-bound Shared value. " + _
                "Review a synchronization primitive instead of timing-based coordination; no race or deadline is inferred."

        Case "FBL-ARR-002"
            Return "A compiler-selected ReDim Preserve changes a lower bound from the preceding constant-shape resize of the same array. " + _
                "Review whether existing element indices retain their intended meaning; no automatic rewrite."

        Case "FBL-ARR-003"
            Return "A compiler-selected ReDim Preserve changes an inner dimension upper bound from the preceding constant-shape resize of the same array. " + _
                "Review the preserved shape; no automatic rewrite."

        Case "FBL-ARR-004"
            Return "A compiler-selected element access reads a local dynamic array before any allocation is observed on the analyzed path. " + _
                "Unknown flow and unsupported storage do not prove the array is empty; no automatic rewrite."

        Case "FBL-ARR-005"
            Return "A compiler-selected FOR counter starts at zero and directly indexes an array dimension whose resolved lower bound is different. " + _
                "Review the loop origin or array bounds; no automatic rewrite."

        Case "FBL-ARR-006"
            Return "A compiler-selected FOR counter starts at one and directly indexes an array dimension whose resolved lower bound is different. " + _
                "Review the loop origin or array bounds; no automatic rewrite."

        Case "FBL-ARR-007"
            Return "A compiler-selected element access follows Erase of dynamic array storage without an intervening resize. " + _
                "The check follows supported local storage and control flow; unknown effects do not prove an empty array. No automatic rewrite."

        Case "FBL-ARR-008"
            Return "A compiler-selected dynamic-array resize occurs inside nested loops with supported bounds and no detected geometric capacity growth. " + _
                "Review repeated allocation cost; this is not a performance guarantee and offers no automatic rewrite."

        Case "FBL-ARR-009"
            Return "A compiler-selected ReDim without Preserve follows an observed write to the same local array on the analyzed path. " + _
                "Existing elements are discarded; unknown flow and intervening Erase remain quiet. No automatic rewrite."

        Case "FBL-ARR-010"
            Return "A compiler-selected source procedure unconditionally resizes a BYDESC fixed-array parameter, and a direct source call supplies fixed storage. " + _
                "Ordinary fixed-array BYDESC calls are quiet; no automatic signature or storage rewrite."

        Case "FBL-ARR-011"
            Return "A compiler-selected constant array index lies outside a resolved dimension bound. " + _
                "Unknown bounds and unevaluated accesses are not treated as out of range; no automatic rewrite."

        Case "FBL-ARR-012"
            Return "A compiler-selected Rnd-based array index has a proved value range that exceeds the resolved dimension bounds. " + _
                "Unknown random ranges and unresolved bounds are quiet; no automatic rewrite."

        Case "FBL-ARR-013"
            Return "A compiler-selected FOR index range exceeds the resolved bounds of the array dimension it indexes. " + _
                "The check requires stable loop bounds and selected counter identity; unknown ranges are quiet. No automatic rewrite."

        Case "FBL-DOC-028"
            Return "Explicit-only: a constructor's parameter entries duplicate positions already documented for its containing TYPE. " + _
                "Compiler-owned declaration and definition slots link the entries; review which location should hold the authoritative description. No automatic deletion."

        Case "FBL-DOC-029"
            Return "Explicit-only: a parameter-description entry names a formal matched by configured ignored-argument-names (case-insensitive POSIX ERE). " + _
                "Constructor and TYPE-level documentation are associated by native parameter identity; this is not an unused-value warning. No automatic deletion."

        Case "FBL-DOC-030"
            Return "Explicit-only: a parameter-type entry names a formal matched by configured ignored-argument-names (case-insensitive POSIX ERE). " + _
                "Constructor and TYPE-level documentation are associated by native parameter identity; this is not an unused-value warning. No automatic deletion."

        Case "FBL114"
            Return "Opt-in structured nesting: --max-nesting counts If, For, Do, While, Select, With and Scope levels inside routines. " + _
                "Compiler-owned blocks include expansions, selected preprocessing, methods and continuations. " + _
                "ElseIf/Case siblings add no level. Zero disables the check; unavailable semantics publish no approximation. This is not cognitive or CFG complexity."

        Case "FBL600"
            Return "A compiler-owned Select Case has no Case Else and its bound selector contains a source symbol named with STRICT, EXHAUSTIVE or REQUIRE_CASE_ELSE. Original operands preserve names through folding and macros. Quoted text and comments do not opt in; unavailable semantics publish no approximation."

        Case "FBL-ERR-009"
            Return "Status or error result from a direct fallible-function or gfxlib input-device call is ignored."

        Case "FBL-DATA-001"
            Return "A caller-supplied parameter has no compiler-bound source or AST use; required interfaces are retained."

        Case "FBL-DATA-002"
            Return "A private module-level constant is not referenced in the analyzed translation unit."

        Case "FBL-DATA-003"
            Return "A private module procedure has no non-recursive compiler-resolved use in the analyzed translation unit."

        Case "FBL-DATA-004"
            Return "A compiler-resolved BYVAL definition parameter has a direct source-write receipt; only the callee's local copy changes. Accepted native destinations and macro writes are included without source-parser fallback or ABI rewriting."

        Case "FBL-DATA-005"
            Return "Every compiler-resolved call discards this private function's return value."

        Case "FBL-DATA-007"
            Return "A private TYPE field has no compiler-resolved references in the analyzed translation unit."

        Case "FBL-RET-001"
            Return "A non-Naked Function has no visible result assignment or Return expression."

        Case "FBL-STR-008"
            Return "A selected runtime call appends to a dynamic String in an accepted loop. Compiler descriptor identities distinguish fixed storage, overloaded operations and adjacent unconditional reset chains."

        Case "FBL-STR-015"
            Return "An accepted FOR body repeats one compiler-proved byte with an exact representable iteration count. Descriptor-backed NUL content differs from a zero-terminated literal. Use a single String$ append while preserving observable counter state; no automatic rewrite."
        Case "FBL503"
            Return "A selected runtime call repeatedly grows a dynamic String in an accepted loop. STR-015 takes priority for proven character repeats, followed by STR-008; selecting FBL503 alone retains one finding per loop."

        Case "FBL-STR-016"
            Return "A compiler-resolved built-in Trim/LTrim/RTrim call uses Any with repeated native character units in a constant pattern; verify character-set trimming was intended rather than an exact prefix or suffix. Escapes and folded constants use compiler values. Runtime variables and unknown locale conversions are not guessed. No automatic rewrite is applied."

        Case "FBL-STR-017"
            Return "Opt-in: a compiler-confirmed String, ZString or WString content-length comparison tests only emptiness. Native LEN inputs, selected conversions and zero/nonzero domains distinguish it from storage sizes and narrowing casts. Literal LEN can count embedded NUL characters; folded lengths receive constant-result advice instead. Preserve evaluation; no automatic fix."

        Case "FBL-STR-018"
            Return _
                "An actual unparenthesized array element joins original string literals. Native element roles, independent completion counts and original join edges co" + _
                "ver source encodings and macro origins. Check a possible missing separator or group an intentional join; no arity/value rewrite."
        Case "FBL-STR-007"
            Return "An original integer literal exceeds the byte range of the selected narrow CHR intrinsic. Includes folded calls and macro expansions; named constants and computed inputs retain their distinct compiler origins."

        Case "FBL-LOOP-003"
            Return "Original compiler-valued integer bounds and the selected converted Step make the inclusive For range empty. Bounds must fit the actual counter storage."

        Case "FBL-LOOP-004"
            Return "A direct or compound assignment writes to a compiler-bound active For counter, including an outer counter in a nested loop."

        Case "FBL-LOOP-008"
            Return "A nested For loop controls the same compiler-bound storage as an active outer counter; independently declared same-named counters are excluded."

        Case "FBL-LOOP-002"
            Return "The Step selected after compiler conversion is zero and cannot advance the numeric For counter. Rounding and narrowing can produce zero. A body exit can still terminate the loop."

        Case "FBL-LOOP-010"
            Return "Compiler-confirmed Single or Double For counter can accumulate rounding error or stop advancing. Uses native statement and symbol ownership, including qualified, continued and expanded headers. No-semantic mode makes no type claim; no automatic rewrite or proof of a particular stall."

        Case "FBL-LOOP-011"
            Return "Narrow For counter may truncate a dynamic bound or wrap at its endpoint."

        Case "FBL-LOOP-012"
            Return "DO/WHILE loop body is empty. Compiler dispatches exclude loop-control tests and closers from the body, including continued, expanded and included forms. Review polling, yielding and condition side effects; no automatic deletion."

        Case "FBL-LOOP-013"
            Return "FOR loop body contains no statements that form a body; verify that only loop-control effects are intended. Compiler ownership supports scalar, pointer and overloaded iterator counters, continued/expanded headers and multi-counter Next. Control expressions and generated cleanup are not body statements; no automatic deletion."

        Case "FBL-LOOP-014"
            Return "Style or opt-in: a built-in numeric For counter has a compiler-valued Step of one, the default. Named constants, computations and continuations are supported; user-defined iterators are excluded."

        Case "FBL-LOOP-015"
            Return "A compiler-resolved numeric For counter omits Step; explicitly include it only when that is the selected style convention."

        Case "FBL-LOOP-016"
            Return "Opt-in: a compiler-selected floating input controls a While or Do/Loop condition. Original predicates, expansions and continuations are supported; integer casts and unevaluated inputs retain their selected meaning."

        Case "FBL-LOOP-017"
            Return "Opt-in: an original loop predicate is a compiler-bound local Boolean with no other physical or generated references, native uses or opaque body code."

        Case "FBL-LOOP-018"
            Return "A compiler-selected write or mutable borrow affects an original FOR start/end variable while a path still reaches NEXT; the running loop keeps its captured range."

        Case "FBL-LOOP-019"
            Return "Style or explicit selection: an accepted DO block has its WHILE/UNTIL condition at LOOP. Complete " + _
                "compiler block/condition receipts cover nesting, expansions, continuations and dialects. " + _
                "--post-test-loop-ignore-macros excludes expanded DO openings only; default false. Physical " + _
                "opening/invocation sites and source-local suppressions are preserved. No automatic rewrite: the first " + _
                "iteration, CONTINUE targets and body-local scope can change."

        Case "FBL-LOOP-020"
            Return "Explicit selection: an accepted CONTINUE transfer targets a post-tested DO condition that the compiler " + _
                "folds to false for LOOP WHILE or true for LOOP UNTIL. Actual native label destinations handle nested and " + _
                "multi-level continues; pre-tested, unconditional and dynamic loops are excluded. Fresh physical sites and " + _
                "atomic refusal are required. No automatic rewrite or source-only approximation."

        Case "FBL-LOOP-021"
            Return "Explicit selection only: compiler-accepted WHILE/WEND and all DO/LOOP forms implement a non-counted-loop " + _
                "convention, including UNTIL, post-tests and unconditional event loops. FOR, comments, strings, inactive " + _
                "code and generated backend loops are excluded. Native pairs and condition coverage, fresh physical/macro " + _
                "sites and atomic refusal are required. Suppress intentional polling/event loops; no termination proof or " + _
                "automatic FOR rewrite."

        Case "FBL-DOC-EMPTY-001", "FBL-DOC-EMPTY-002"
            Return "Explicit selection only. Native accepted apostrophe/REM markers, complete coverage and fresh decoded " + _
                "physical bytes determine empty comments, including preprocessing and macro definitions. EMPTY-001 flags " + _
                "all; EMPTY-002 preserves aligned contiguous own-line comment groups containing text. Nested block " + _
                "comments, strings, inactive text, REM identifiers and synthetic replacement characters are excluded. No " + _
                "automatic deletion."

        Case "FBL-NUM-001"
            Return "Compiler-valued integer arithmetic exceeds the range of its selected result type."

        Case "FBL-NUM-002"
            Return "Compiler-selected integer multiplication uses narrower storage than its accepted numeric destination."

        Case "FBL-NUM-003"
            Return "Compiler-confirmed implicit numeric conversion may lose range, sign, or precision."

        Case "FBL-NUM-005"
            Return "A compiler-valued negative expression is assigned to an unsigned integer destination."

        Case "FBL-NUM-004"
            Return "Compiler-confirmed built-in comparisons may convert a signed integer operand to an unsigned common type. The check follows FreeBASIC integer promotions for direct variable and parameter operands, excludes QB mode and non-built-in operators, and stays conservative when target width is unknown."

        Case "FBL-NUM-007"
            Return "Built-in Boolean And/Or eagerly evaluates a proved safe right-side value. Typed groups, NOT, integral comparisons and logical compounds are followed; calls, indices, dereferences, runtime floating-point/string operations and potentially trapping arithmetic remain unknown. Consider AndAlso/OrElse when short-circuit behavior is intended; no automatic rewrite is offered."

        Case "FBL-NUM-009"
            Return "Compiler-owned integer and floating literals in source expressions, variable initializers, call inputs, loop clauses and array bounds use exact original values and token origins. " + _
                "This extends the built-in comparison check; Const/enumerator values and unevaluated inputs stay quiet. " + _
                "Named scalar macros and generated tokens without an original site are excluded; macro-body expressions require a matching operator or statement origin. " + _
                "Byte/wide string literals remain comparison-only. Configured value/type exemptions apply; no automatic rewrite."

        Case "FBL-NUM-013"
            Return "Compiler-selected built-in floating equality or inequality, including named and folded constants, " + _
                "calls, fields, indexes and implicit enum/UDT conversions. Known zero/infinity, exact SGN results " + _
                "and precisely named equality/NaN routines are exempt. Preserve evaluation and conversions; no automatic rewrite is applied."

        Case "FBL-NUM-014", "FBL408"
            Return "A compiler-valued negative floating operand distinguishes Int floor from Fix truncation toward zero."

        Case "FBL404"
            Return "Compiler-selected floating division is implicitly assigned to an integer destination."

        Case "FBL405"
            Return "Compiler-selected integer division converts a floating operand to integer before dividing."

        Case "FBL406"
            Return "A compiler-valued negative Mod operand requires reviewing remainder conventions when porting."

        Case "FBL407"
            Return "Compiler-selected floating equality outside an exact zero comparison; NUM-013 owns the warning when enabled."

        Case "FBL420"
            Return "Compiler-confirmed implicit numeric assignment may lose range, sign or precision."

        Case "FBL431"
            Return "A compiler-valued Abs operand is the minimum signed integer for its selected operand type."

        Case "FBL805"
            Return "Compiler control flow can lose a local raw allocation before release or ownership transfer."

        Case "FBL806"
            Return "Compiler control flow can release a local pointer again or dereference it after release without an intervening new value."

        Case "FBL-NUM-015"
            Return "Opt-in: built-in Mod uses opposite-sign compiler constants or a selected signed domain with unknown operands. Equality/inequality to compiler-valued zero is exempt by default; allow-modulo-comparison-to-zero=false reviews those sites too. Actual integer conversions, effects and timing behavior are retained; no automatic rewrite."

        Case "FBL-NUM-017"
            Return "The compiler confirms built-in integer division converts a floating operand to integer before dividing. Use / when fractional arithmetic is intended; integer operand rounding precedes division. No intention is inferred from names or unrelated literals."

        Case "FBL-NUM-018"
            Return "Compiler-selected integer conversion adds exact 0.5 before round-to-even conversion."

        Case "FBL-NUM-019"
            Return "A bit-mask comparison is forced to true or false by the mask and constant."

        Case "FBL-NUM-020"
            Return "An integer comparison at or beyond a type boundary is always true or false."

        Case "FBL-NUM-021"
            Return "A built-in comparison repeats the same stable selected value. Floating equality or inequality may intentionally test NaN; review intent without assuming a constant result."

        Case "FBL-NUM-022"
            Return "Selected code performs floating-point arithmetic."

        Case "FBL-NUM-023"
            Return "Explicit selection: a decimal floating literal changes its integral part when it rounds to a whole native value, or an exact whole decimal/exponent value loses precision or overflows in its literal type or accepted floating destination. Uses original compiler input, actual IEEE values and physical literal/macro sites; offers no automatic rewrite."

        Case "FBL-PTR-019"
            Return "A compiler-valued pointer index lies outside the complete element capacity of a stable local allocation."

        Case "FBL-PTR-020"
            Return "Compiler control flow permits a pointer-element read before an observed write. Cleared allocations and prior writes are accepted; escaped storage is outside this proof."

        Case "FBL-PTR-021"
            Return "Stable local raw storage is indexed as a primitive numeric array. Consider a dynamic array with compiler-owned bounds and lifetime."

        Case "FBL-NUM-024"
            Return "Opt-in: a compiler-typed numeric cast may lose range, sign, precision or fractional value. " + _
                "Checks compound operands and target widths; representable compiler constants are accepted."

        Case "FBL-NUM-025"
            Return "Opt-in: signed Abs may encounter its minimum before an unsigned cast or assignment; target promotions and exact constants are checked."

        Case "FBL-NUM-026"
            Return "The compiler reports overflow in a constant conversion."

        Case "FBL426"
            Return "The compiler confirms pointer conversion discards Const qualification."

        Case "FBL428"
            Return "Compiler-owned SizeOf inputs expose pointer storage, constant and nested queries, suspicious ratios, products and comparisons, loop bounds and repeated pointer scaling. FreeBASIC SizeOf(array) returns one element size. Original types and integer boundaries are preserved. No automatic rewrite."

        Case "FBL410"
            Return "Built-in numeric arithmetic is implicitly normalized to a Boolean assignment destination."

        Case "FBL752"
            Return "A selected pointer-to-integer conversion uses fewer bits than the target pointer width."

        Case "FBL422", "FBL910", "FBL911", "FBL912", "FBL913", "FBL914"
            Return "Compiler-defined field layouts and observed raw GET/PUT inputs establish this record policy; type-name spelling does not establish a binary boundary."

        Case "FBL-IO-006", "FBL-IO-007", "FBL-IO-008", "FBL-STR-009"
            Return "Compiler-selected raw GET/PUT inputs establish the transferred storage. Review actual pointer addresses, managed record state, native encodings and fixed-length String field padding."

        Case "FBL-NUM-027"
            Return "Compiler-confirmed integer division discards fractional results."

        Case "FBL-NUM-028"
            Return "Opt-in: a compiler-confirmed integral identity preserves one operand's exact native type and value, with discarded effects and required ByRef copies checked. Covers arithmetic, bitwise masks, zero shifts and constant remainders; no automatic rewrite."

        Case "FBL-NUM-029"
            Return "Opt-in: an original decimal integer literal above nine, other than a power of two or one less than a power of two, is used in built-in And/Or/Xor. Casts and unary/group wrappers retain the literal site. Named/computed constants, other radix spellings, arithmetic, overloads and macro-owned operations stay quiet; no automatic rewrite."

        Case "FBL-NUM-030"
            Return "Opt-in: an integer conversion follows built-in arithmetic, Shl or Not before its selected domain can hold the calculation. Small safe operands, explicit intermediate casts, macros and actual bit-field widths are respected. check-implicit-widening-casts includes implicit destinations; no automatic rewrite."

        Case "FBL-NUM-031"
            Return "Compiler-confirmed integral multiplication or And with selected constant zero, or integer division with a zero numerator, cannot produce a nonzero result. Named, folded and converted constants are supported. Division still requires a nonzero divisor; preserve evaluation, conversions and ByRef copies. No automatic rewrite."

        Case "FBL-NUM-032"
            Return "Opt-in: floating division of compiler-valued zero by zero produces NaN; make intentional NaN construction explicit. Includes named and computed constants, headers and continuations, not runtime variables initialized to zero."

        Case "FBL-NUM-033"
            Return "Compiler-selected integral Mod with a divisor of one returns zero; signed minimum modulo negative one may overflow. Named, folded, converted and compound operands are supported. Preserve evaluation, conversions and ByRef copies. No automatic rewrite."

        Case "FBL-NUM-034"
            Return "Compiler-selected Randomize or an ABI-verified C srand uses a constant or directly time-derived seed. Native REAL entropy is excluded on supported targets; QB retains prior state. Named/folded/converted values are supported. No seed-flow, cryptographic-safety or automatic-fix claim."

        Case "FBL-NUM-035"
            Return "A compiler-valued Or/Xor mask changes only bits below an aligned comparison boundary. " + _
                "Selected integer conversions and signed order are preserved; evaluate operand side effects."

        Case "FBL-NUM-036"
            Return "A compiler-selected signed or floating multiplication uses exact compiler-valued -1. " + _
                "Consider unary negation with the same result type and one operand evaluation. " + _
                "Retain floating multiplication if exception state or NaN representation is intentional; no automatic rewrite."

        Case "FBL-NUM-037"
            Return "A built-in scalar or pointer cast preserves the operand's exact native type, value and storage. " + _
                "Preserve evaluation and grouping when simplifying; no automatic rewrite is applied."

        Case "FBL-NUM-038"
            Return "A compiler-resolved CRT `nan`, `nanf`, or `nanl` call is compared directly; NaN is unordered, so equality is false, inequality is true, and ordered comparisons are false."
        Case "FBL429"
            Return "A selected native memory byte-count parameter consumes wide-character Len without compiler-valued target-width scaling, or UString Len as UTF-8 bytes. ANSI byte lengths, array/type ABI sizes, zero counts and correctly scaled wide counts remain quiet."

        Case "FBL-NUM-039"
            Return "Opt-in policy: report compiler-confirmed built-in integer division and remainder, including compound assignments. Useful when reviewing constant-time requirements, but not proof of a timing leak or timing safety; compiler optimization can remove operations. Floating / and overloads are excluded."

        Case "FBL-IO-019"
            Return "Compiler-confirmed immutable empty text in PRINT, ?, file PRINT or legacy LPRINT item lists. " + _
                "Canonical runtime arguments, literal pools and source locations prove the empty value, including " + _
                "supported macro and folded cases. Preserve other output items, stream evaluation and wide-output " + _
                "hooks when simplifying; no automatic rewrite and no lexical fallback."

        Case "FBL-IO-020"
            Return "An explicit OPEN ACCESS clause conflicts with the read/write capabilities of INPUT, OUTPUT, or APPEND text mode."

        Case "FBL-RET-008"
            Return "A known status-returning function is called as a statement instead of capturing or testing its result."

        Case "FBL-RET-009"
            Return "A ByRef function returns its compiler-confirmed Const ByRef parameter; a caller may bind that parameter to a temporary whose lifetime ends before the returned reference is used."

        Case "FBL-RET-011"
            Return "Explicit-only: a native procedure definition or standalone prototype returns a top-level Const value. " + _
                "ByRef and overriding results are excluded; pointee Const and Const receivers are distinct. Default const-return-ignore-macros=true excludes expanded definition boundaries. " + _
                "Review intentional restrictions on returned temporaries and keep declarations consistent; no automatic signature edit."

        Case "FBL-RET-010"
            Return "Opt-in lint: a compiler-local value is assigned immediately before its Return in the same execution domain. " + _
                "Includes original initializers, strings, enums, pointers and trivial records; physical line layout does not choose matches. " + _
                "Keep destination conversions; escaped storage and observable UDT copies are excluded. No automatic rewrite."

        Case "FBL-STR-013"
            Return "Compiler-selected VAL/casts and ABI-verified C atoi-family or numeric scanf conversions lack a complete conversion-error channel. Constant scanf formats use actual bytes, suppression and scanset grammar. Checking scanf's match count does not establish range safety. No automatic rewrite."

        Case "FBL-ARR-017"
            Return "Explicit-only: review contiguous copies between compatible local one-dimensional arrays. Fixed bounds and one or more unconditional constant-bound dynamic-array REDIMs are supported when the final shape, representation, exposure and copy regions are proved. Unknown resizes, ERASE, calls and unstructured transfers before the final REDIM stay quiet; no automatic rewrite."

        Case "FBL-API-037"
            Return "Explicit-only: an immutable source ByVal aggregate exceeds pass-by-value-size-limit (default256 bytes) and FBC proves its copy is trivial. " + _
                "Original assignments, actual native uses and selected formals retain writes and address escapes. avoid-breaking-exported-api protects external interfaces. " + _
                "Measure copy cost and preserve aliasing, effects and interfaces; no automatic passing-mode change."

        Case "FBL-API-038"
            Return "Explicit-only: a compiler-copyable Const reference fits trivial-copy-size-limit, defaulting to the actual target pointer size. " + _
                "Native reference dependencies preserve aliases, returned references and address observations; source raw pointers suppress the function. " + _
                "avoid-breaking-exported-api protects interfaces. Measure target cost; no automatic passing-mode change."

        Case "FBL-STR-030"
            Return "Explicit-only: SizeOf on a dynamic String expression returns native descriptor bytes, not content length. " + _
                "Original typed size-query inputs and target storage sizes are required; type queries, fixed storage and sizeof-expression ratios stay quiet. " + _
                "Intentional descriptor layout queries are valid; no automatic rewrite."

        Case "FBL-PTR-053"
            Return "Explicit-only: byte sizes used as scaled pointer element offsets. " + _
                "Review byte versus element units; no automatic rewrite."

        Case "FBL-PTR-051"
            Return "Explicit-only: an original pointer cast increases the immediate pointee alignment contract. " + _
                "Target scalar/UDT layout and pointer levels determine the comparison; runtime address alignment is not proved. " + _
                "Any Ptr and unknown-layout inputs stay quiet. Review typed access; no automatic rewrite."

        Case "FBL-NUM-055"
            Return "Explicit-only: an averaging formula can overflow in its selected addition before scaling. " + _
                "Preserve operand evaluation and integer/floating rounding; no automatic rewrite."

        Case "FBL-DESIGN-021"
            Return "Explicit-only: a type declares some but not all of a copy constructor, copy assignment and destructor. " + _
                "Compiler-generated members do not count as user declarations. Review copy ownership and cleanup; no automatic member or ABI rewrite."

        Case "FBL-NUM-056"
            Return "Explicit-only: whole-binding numeric conversion. " + _
                "Review an initialized numeric local whose uses all explicitly convert to one other type; preserve initializer effects; no automatic rewrite."

        Case "FBL-DATA-013"
            Return "Explicit-only: module-private storage has compiler-resolved source references in exactly one ordinary procedure. " + _
                "Review a smaller declaration scope while preserving persistent state, initialization, lifetime, aliases and thread behavior; no automatic move."

        Case "FBL-API-033"
            Return "Explicit-only: a referenced native primitive pointer parameter has no observed pointee writes or mutable address escapes in its accepted body. " + _
                "Original assignments, returns, selected arguments, typed aliases and overload signatures are required. Virtual/opaque interfaces, " + _
                "unused parameters and conflicting overloads stay quiet. Const on the pointee differs from pointer Const; no automatic signature rewrite."

        Case "FBL-METH-008"
            Return "Explicit-only: a complete method body only forwards the same instance, parameters and result to its matching inherited implementation. " + _
                "Actual ancestry, signatures, defaults, access and native lifetime work must agree. " + _
                "Review API and method identity before removal; no automatic rewrite."

        Case "FBL-API-039"
            Return "Explicit-only: a source Sub has one writable ByRef output with a direct write or one known callee that directly writes it. " + _
                "Review input/output behavior, side effects, callers and interface contracts before returning a Function value; no automatic conversion."

        Case "FBL-ENUM-008"
            Return "Explicit-only: OR combines overlapping distinct native enum domains; optional strict mode reviews non-power-of-two " + _
                "literal or automatic members in enums whose complete value set resembles a bitmask. Exact enum identities and original " + _
                "initializer forms are required. Disjoint ranges, consecutive domains and deliberate composites stay quiet; no automatic rewrite."

        Case "FBL-ASSIGN-014"
            Return "Explicit-only: temporary aggregate assignment. " + _
                "Preserve initialization, assignment and cleanup effects; no automatic rewrite."

        Case "FBL-ASSIGN-015"
            Return "Complete native IF/ELSE assignments to an existing ordinary local scalar may use " + _
                "IIF (QB: __IIF). Requires matching native destination and common result types, complete " + _
                "arms, available keyword and unchanged condition/arm cleanup. Honors maximum line length. " + _
                "Side effects are permitted because native IIF evaluates only the selected arm. Advice only."

        Case "FBL-PTR-052"
            Return "Explicit-only: an original one-level UDT pointer cast narrows a proper base to its actual descendant. " + _
                "downcast-strict-mode defaults to true; false restricts advice to polymorphic source interfaces. " + _
                "No dynamic-type proof, invented dynamic_cast intrinsic or automatic rewrite."

        Case "FBL-DECL-035"
            Return "Explicit-only analyzer: an unused compiler-owned incomplete type introduced by a Type alias has " + _
                "a same-named source definition in another namespace. Exact alias selection, ownership, use and physical " + _
                "source evidence are required; macro declarations are excluded and no automatic rewrite is offered."

        Case "FBL-DECL-036"
            Return "Explicit-only: a source local hides the nearest earlier enclosing variable or parameter while its " + _
                "initializer preserves the same storage through grouping or address/dereference changes. Compiler-resolved " + _
                "bindings and initializer ranges are required; no automatic rename."

        Case "FBL-DECL-037"
            Return "Explicit-only: a source local hides the nearest earlier enclosing variable or parameter and its " + _
                "initializer uses that binding. Compiler-resolved bindings and complete initializer ranges are required; " + _
                "no automatic rename."

        Case "FBL-DECL-038"
            Return "Explicit-only: a source local hides the nearest earlier enclosing variable or parameter without using " + _
                "it in its initializer, or has no initializer. Compiler-resolved bindings and complete initializer ranges " + _
                "are required; no automatic rename."

        Case "FBL-DECL-034"
            Return "Explicit-only: a local declaration can obtain its first assigned value directly or from complete IF branches. " + _
                "Preserve type, conversions, scope and lifetime; no automatic rewrite."

        Case "FBL-DECL-039"
            Return "Explicit-only: a source-local explicit default is followed by an IF whose nonempty arms assign that local. " + _
                "Implicit or empty ELSE paths retain the default. Preserve destination conversions, evaluation order, scope and cleanup; " + _
                "no automatic rewrite."

        Case "FBL-IO-025"
            Return "Explicit-only: native numeric byte conversions depend on target byte order. " + _
                "Choose byte order and width for portable formats; no automatic rewrite."

        Case "FBL-DESIGN-024"
            Return "Explicit-only: written type complexity. " + _
                "Measure compiler-retained inline type structure; preserve aliases, signatures and calling conventions; no automatic rewrite."

        Case "FBL-LINK-001"
            Return "Explicit-only: a public source procedure is observed only within its defining compilation unit across every supplied root. " + _
                "External contracts, headers, procedure values, macros and incomplete build graphs stay quiet; no automatic linkage rewrite."

        Case "FBL-STR-014"
            Return "Opt-in: a selected character-buffer length contributes to allocation size after its pointer is advanced by one character. Original grouping preserves the explicit intent boundary; pointer-size LEN queries and same-named user procedures do not establish this behavior."

        Case "FBL802", "FBL-PTR-006"
            Return "Compiler-selected ReAllocate or exact C realloc overwrites its input pointer storage. " + _
                "Native control flow checks retained scalar copies; failure can hide the original allocation. " + _
                "FreeBASIC zero-size release is exempt. No automatic rewrite."

        Case "FBL804"
            Return "Compiler-selected Clear targets storage with owned members or lifetime operations."

        Case "FBL808"
            Return "Compiler-selected Clear uses an original Len query for managed storage."

        Case "FBL-MEM-003"
            Return "A selected runtime or C ABI memory byte count measures pointer storage."

        Case "FBL-PTR-004"
            Return "Compiler-valued allocation bytes are smaller than one selected pointee element."

        Case "FBL-PTR-005"
            Return "An allocation argument contains an original pointer Len/SizeOf query."

        Case "FBL-PTR-007", "FBL-PTR-008"
            Return "Compiler-selected raw allocation or reallocation targets a managed pointee."

        Case "FBL-PTR-009"
            Return "Compiler control flow can release, dereference or otherwise use a local heap pointer after release without an intervening new value."

        Case "FBL-PTR-011", "FBL-PTR-012"
            Return "Compiler-owned local storage address escapes its observed storage lifetime."

        Case "FBL-PTR-025"
            Return "Pointer arithmetic is applied directly to an allocation result; verify the offset belongs in the allocation size."

        Case "FBL-PTR-010", "FBL-PTR-022"
            Return "Compiler-owned stable local storage uses incompatible parsed allocation/release forms or bypasses managed cleanup."

        Case "FBL-PTR-032"
            Return "Compiler-owned New[] storage is released with scalar Delete, or scalar New storage with Delete[]; path-sensitive allocation shape establishes the mismatch."

        Case "FBL-PTR-034"
            Return "Compiler control flow can lose a local New allocation before matching Delete or ownership transfer."

        Case "FBL-PTR-035"
            Return "Compiler control flow permits pointer arithmetic with a null local base and a nonzero or unknown integral offset. Exact zero offsets stay quiet; pointer difference is excluded because FreeBASIC lowers it to integer address arithmetic."

        Case "FBL-BOOL-037"
            Return "A native IF condition tests a bare BOOLEAN PTR address without using the same declaration in a dereference, index, call argument or Delete anywhere in that IF. Explicit comparisons, casts, negations and macro guards are excluded. No automatic dereference or rewrite."

        Case "FBL-PTR-036"
            Return "Native built-in addition, subtraction, compound assignment, pointer difference or indexing uses a pointer to a virtual UDT. Its static stride can be wrong for a different dynamic type. ignore-inherited-virtual-functions requires a local virtual member or compiler-confirmed abstract type. Unevaluated operations are excluded; no dynamic-type proof or automatic rewrite."

        Case "FBL-PTR-037"
            Return "Style/selected policy: an original explicit cast consumes another explicit cast to Any Ptr, with neither the original source nor final destination being Any Ptr. Canonical aliases and qualifiers are recognized; Any Ptr Ptr is not Any Ptr. The inner cast is reported. A required FreeBASIC UDT bridge is not presumed redundant or automatically removed."

        Case "FBL-PTR-038"
            Return "Style/selected policy: an explicit or compiler-inserted pointer conversion consumes a nonpointer integral " + _
                "or enum value other than an original direct integer literal. Assignments, initializers, arguments, " + _
                "returns and defaults use native lowered conversion nodes, folded pointer constants and original source " + _
                "links. Original pointer arithmetic and implicit folded null conversions stay quiet; missing source links " + _
                "refuse. Grouping preserves literal identity; named constants and computations do not. C/LLVM provenance " + _
                "is advisory, not a claim of undefined behavior or universal slowdown. No automatic rewrite."

        Case "FBL-PTR-033"
            Return "A compiler-defined UDT declares an accessible ordinary scalar or array `Operator New`/`Operator Delete` without its matching overload in that owner; placement forms are outside this check."

        Case "FBL-PTR-013"
            Return "Compiler-selected arithmetic offsets an Any Ptr in bytes."

        Case "FBL-PTR-015"
            Return "Accepted casts narrow a pointer representation below the target's native address width."

        Case "FBL-PTR-016", "FBL-PTR-018"
            Return "Original compiler address inputs distinguish dynamic descriptors, character buffers and temporary storage."

        Case "FBL-PTR-017"
            Return "Compiler control flow permits a local StrPtr borrow to be read after an observed descriptor operation may replace its buffer. Reacquisition resets the history; unknown writable calls and escaped storage remain unknown."

        Case "FBL427"
            Return "A compiler-confirmed character-buffer pointer is retained beyond the lifetime of its temporary or local storage owner. Immediate consumption and caller-owned storage remain quiet."

        Case "FBL-PTR-024"
            Return "Raw Clear or MemSet targets a dynamic String or a UDT with compiler-confirmed lifetime operations."

        Case "FBL-PTR-026"
            Return "Implicit conversion between an `Any Ptr` and a typed pointer changes indirection depth; check that no pointer level is lost or invented."

        Case "FBL-PTR-014"
            Return "A compiler-valued nonzero integer is cast to a compiler-confirmed pointer type, including folded constants and aliases; document intended absolute addresses."

        Case "FBL-PTR-027"
            Return "A compiler-selected Clear or C memset call has a compiler-valued zero byte count; review whether fill and size arguments were swapped. CRT calls with known zero or negative fills remain quiet."

        Case "FBL-PTR-028"
            Return "An explicitly selected check for compiler-valued Clear or C memset fills below -128 or above 255. Signed and unsigned byte patterns remain allowed; larger values truncate to one byte."

        Case "FBL-PTR-029"
            Return "An explicitly selected audit of integer casts from compiler-confirmed procedure pointers."

        Case "FBL-PTR-030"
            Return "A procedure pointer is cast to an integer type other than pointer-sized unsigned `UInteger`."

        Case "FBL-PTR-031"
            Return "A built-in dereference cancels an original address of the same typed storage. Fields, arrays, ByRef storage, grouping and repeated dereferences retain their exact types and qualifiers. Remove only the cancelling pair. No automatic edit."

        Case "FBL-PTR-039"
            Return "A built-in address-of cancels a typed pointer dereference. Original pointer expressions, qualifiers and any remaining dereferences are preserved. Casts between the pair, overloaded addressing and unevaluated queries are excluded. No automatic edit."

        Case "FBL-ENUM-001"
            Return "Native enum member order, original initializer identities and exact integer values support none, first-only or " + _
                "all explicit values. Configurable policies cover first zero, sequential values and direct same-enum aliases. " + _
                "Computed values do not become direct references after folding. No automatic renumbering or initializer removal."

        Case "FBL-ENUM-002"
            Return "Opt-in: a compiler-valued cast produces a value absent from the exact enum member set. Computed values, aliases, included declarations and continued casts are supported; probable bit-flag enums are skipped. Unnamed enum values are legal in FreeBASIC."

        Case "FBL-ENUM-003"
            Return "Style or opt-in: compiler-defined enum members have duplicate target values. Check whether the API alias is intentional; values are never automatically renumbered."

        Case "FBL-ENUM-004"
            Return "Compiler-defined default storage or omitted array elements give an enum zero, but the enum has no zero enumerator. ANY, explicit initializers, pointers and user constructors are not inferred to be zero initialization."

        Case "FBL-ENUM-005"
            Return "A compiler-typed enum without a zero enumerator is converted to Boolean; all declared states become TRUE. Constant enum members and non-enum bitwise results are excluded; unnamed zero values remain legal."
        Case "FBL-ENUM-006"
            Return "Style or opt-in: compiler-grouped enum members repeat the enum name, or the complete group shares a " + _
                "whole-word prefix/suffix. The default group threshold is three. avoid-breaking-exported-api exempts " + _
                "public interfaces by default; locals and private groups remain eligible. Original physical spelling " + _
                "distinguishes word/numeric boundaries. Imports and ordinary Const aliases do not count as members. " + _
                "Generated groups/names and foreign APIs are excluded. No renumbering or automatic API rename."

        Case "FBL-PP-001"
            Return "Macro expressions or parameter uses lack parentheses that protect operator precedence."

        Case "FBL-PP-002"
            Return "A repeated macro parameter expands an argument containing a call that may have side effects."

        Case "FBL-PP-003"
            Return "A multi-statement macro may escape a single-line If branch."

        Case "FBL-PP-004"
            Return "Style or opt-in: an actual completed compiler expansion uses a configured global macro identity. Nested/callback uses retain physical invocation anchors; inactive attempts and declarations do not warn. Replacements are review advice only."

        Case "FBL016"
            Return "Nested block statement has incorrect indentation."

        Case "FBL017"
            Return "Branch statement has incorrect indentation."

        Case "FBL018"
            Return "Whitespace appears immediately before a comma."

        Case "FBL019"
            Return "Comma is not followed by whitespace."

        Case "FBL-DOC-SUP-004"
            Return "Suppression comment hides no enabled finding."

        Case "FBL-DOC-SUP-005"
            Return "Line-level lint suppression is missing an explicit reason."

        Case "FBL-DOC-SUP-006"
            Return "Lint suppression command is misspelled or unsupported."

        Case "FBL-DOC-SUP-007"
            Return "An explicitly owned suppression names a rule absent from this linter, including non-FBL spellings. Real decoded line comments and complete lists are required; invalid values do not become wildcards."

        Case "FBL-DOC-SUP-008"
            Return "An accepted native line or next-line suppression disables every linter rule. Use specific rule IDs; decoded source boundaries and complete lists are validated before publication. No compiler-warning or Python-comment interpretation."

        Case "FBL-DOC-COPY-001"
            Return "File is missing its configured copyright notice or required author in the first 4096 bytes."

        Case "FBL-DOC-TODO-001"
            Return "Selected maintenance-comment policy requires author attribution."
        Case "FBL-DOC-TODO-002"
            Return "Selected maintenance-comment policy requires an immediate colon."
        Case "FBL-DOC-TODO-003"
            Return "Selected maintenance-comment policy requires uppercase TODO."
        Case "FBL-DOC-TODO-004"
            Return "Selected maintenance-comment policy requires whitespace after the colon."
        Case "FBL-DOC-TODO-005"
            Return "Selected maintenance-comment policy prefers TODO instead of FIXME or XXX."
        Case "FBL-DOC-TODO-006"
            Return "Selected maintenance-comment policy requires a non-whitespace description."
        Case "FBL-DOC-TODO-007"
            Return "Selected maintenance-comment policy requires a same-line or whitespace-adjacent following issue link."

        Case "FBL-CASE-009"
            Return "A compiler-selected CASE alternative is a built-in bitwise OR tree whose operands are original decimal integer literals. " + _
                "Use comma-separated alternatives; explicit grouping can document an intentional combined mask. Named constants, radix literals, floating values and other expressions are outside this check."

        Case "FBL-DOC-SUP-002"
            Return "A parsed file-level lint suppression uses DISABLE-FILE, IGNORE-FILE or ALLOW-FILE. " + _
                "These forms are unsupported; use a supported line-scoped command instead. No file-wide suppression is applied."

        Case "FBL-NUM-008"
            Return "A compiler-selected built-in numeric bitwise AND/OR has exactly one direct, ungrouped comparison operand. " + _
                "Review the compiler-selected precedence; explicit grouping documents intent, while floating, Boolean and overloaded operations are excluded."

        Case "FBL-PTR-023"
            Return "Managed placement construction has no observed destructor for its stable local result or its original target storage; " + _
                "automatic local cleanup is recognized."

        Case "FBL-ABI-002"
            Return "A compiler-selected LIBRARY prototype has a compiler-recorded dynamic String in its result or a formal. " + _
                "Review the imported ABI: C APIs commonly use ZString Ptr, but the actual contract decides whether this declaration is wrong. Alias-only and non-LIBRARY prototypes are outside this check."

        Case "FBL-ABI-004"
            Return "A compiler-selected LIBRARY prototype has no explicit calling-convention clause in its original header. " + _
                "The analyzer does not infer the imported API convention from its name or platform default; verify the API ABI and declare the matching convention."

        Case "FBL020"
            Return "Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain PROJECT:. Strict-header mode always checks it. The test checks marker presence only and does not validate the project name."

        Case "FBL021"
            Return "Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain FILE:. Strict-header mode always checks it. The test checks marker presence only and does not validate the written filename."

        Case "FBL022"
            Return "Unless relaxed header policy accepts a useful opening comment, the current basename must appear case-insensitively somewhere in the first 60 lines. This substring check is separate from the FILE: marker and does not validate a field value."

        Case "FBL023"
            Return "Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain PURPOSE:. The test checks marker presence only, not whether the following prose explains the file purpose."

        Case "FBL024"
            Return "Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain RESPONSIBILITIES:. The test checks marker presence only, not the listed responsibilities."

        Case "FBL025"
            Return "Unless relaxed header policy accepts a useful opening comment, the first 60 lines must contain THIS FILE INTENTIONALLY DOES NOT CONTAIN:. The test checks the phrase only, not whether the exclusions are complete."

        Case "FBL026"
            Return "The first nonblank source line must begin with an apostrophe comment or a FreeBASIC block-comment opener. This check does not validate the header fields or require the block comment to close there."

        Case "FBL030"
            Return "Strict-header mode requires the last nonblank line to contain END OF followed by the current basename, or a path ending in that basename. C/BASIC closing comment delimiters are stripped when present; comment syntax itself is not required."

        Case "FBL031"
            Return "A recognized apostrophe-style three-line section banner with a comment title must use exactly 73 dashes on both divider lines. C-style block-comment dividers are normalized; compiler-style double-apostrophe banners are handled separately."

        Case "FBL032"
            Return "Files longer than 500 lines need at least one recognized section banner or three simple double-apostrophe headings. Generated headers and external include bindings are excluded; simple headings are short and omit colon, parentheses, TODO and FIXME text."

        Case "FBL314"
            Return "A structured compiler diagnostic rejects a definition whose explicit calling convention differs from the selected procedure declaration. FBL-DECL-014 owns the broader signature mismatch when enabled; FBL314 is the narrower code-41 fallback and requires complete diagnostics for the matching compiler root."

        Case "FBL321"
            Return "The compiler rejects a declaration that combines a variable type suffix with an AS clause. The finding uses the structured compiler diagnostic and physical site; it is not inferred from source text. Specify the type once."

        Case "FBL100"
            Return "A FreeBASIC .bas or .bi source line starts with #INCLUDE without the ONCE modifier. Use #INCLUDE ONCE for reusable modules; other file extensions are outside this check."

        Case "FBL102"
            Return "A compiler-resolved fb_Shell runtime call is selected. Review command construction, input, status handling and execution authority; this advisory does not prove the command is vulnerable or untrusted."

        Case "FBL103"
            Return "When FBL-IO-001 is disabled, a selected disk OPEN in OUTPUT or APPEND mode uses FBL103 if its status is discarded without an immediate compiler-observed ERR read. This narrower legacy rule does not prove the OPEN failed."

        Case "FBL104"
            Return "A compiler-selected DIM group declares more than one symbol and includes a concrete initializer. This is readability advice, not a correctness diagnosis; mixed typing has its own policy."

        Case "FBL110"
            Return "A compiler-owned routine exceeds the configured max-routine-lines count of accepted code lines. The threshold is configurable; the count is not a runtime-cost estimate."

        Case "FBL111"
            Return "A routine exceeds the configured structured-branch complexity score: a base of one plus accepted IF/FOR/DO/WHILE/SELECT blocks. This is not a path-count or McCabe metric, and Boolean operands are not counted."

        Case "FBL112"
            Return "A structured compiler error reports end of source while a procedure remains open in its parser stack. Review a missing or misplaced procedure end; the finding uses the compiler diagnostic and physical location, not a text match."

        Case "FBL113"
            Return "A compiler-selected Select Case has more clauses than max-case-fanout, but only groups whose nested structured-block weight is at least five are measured. It counts accepted clauses, not path complexity or case-body cost."

        Case "FBL317"
            Return "A compiler-valued integer index lies outside the resolved bounds of a source-declared fixed array. If the selected index has no constant receipt, the original compiler value is used only when both types are built-in integers and the value fits the selected type. Dynamic bounds, member or qualified storage and path-sensitive variable ranges remain outside this check."

        Case "FBL318"
            Return "Compiler-tracked local disk-unit ownership may reach routine exit without a known close or transfer, be reused by a new OPEN while still live, or be closed when its known predecessor path proves it unopened or already closed. Opaque aliases, escaped units and unknown effects remain outside the proof."

        Case "FBL319"
            Return "Compiler-tracked ScreenLock and ScreenUnlock operations are unbalanced on a reachable control-flow path within a routine. The check uses selected lock identities and path/nesting facts; changing graphics mode while locked is a separate FBL-PAIR-004 policy."

        Case "FBL500"
            Return "A compiler-valued initializer fills or exceeds the character capacity of a fixed ZString buffer, leaving no room for its terminator. Only complete compiler-owned initializer facts are reported; unknown encodings and conversions stay quiet."

        Case "FBL510"
            Return "A compiler-valued initializer exceeds the capacity of a selected fixed-character copy. The rule compares known copy length with the target character capacity; unknown copy contracts or conversions remain quiet."

        Case "FBL513"
            Return "A selected built-in LEFT/RIGHT count or MID start value is negative and produces no text. Negative MID length, which requests the remaining text, is a distinct accepted case."

        Case "FBL514"
            Return "A selected assignment-MID call uses a compiler-valued replacement count that disagrees with the known source length. Only supported copy contracts and known character conversions are checked; unknown conversions remain quiet."

        Case "FBL516"
            Return "A selected TRIM(ANY) operation removes its character set from both ends. Review whether one-sided trimming better expresses the intended format; the rule reports selected runtime identities only."

        Case "FBL517"
            Return "A selected file INPUT or file-unit WRITE uses BASIC data formatting. Review whether the record format is intended; console WRITE output is excluded and each statement is reported once."

        Case "FBL520"
            Return "A compiler-selected compatibility module contains a DIM, STATIC or REDIM array with implicit lower bounds and no accepted OPTION BASE route. Only implicit bound declarations are considered; modern dialects that reject OPTION BASE and explicit bounds are outside this advice."

        Case "FBL521"
            Return "A compiler-selected REDIM has implicit lower bounds and its module contains no accepted LBOUND/UBOUND query. Query presence is module-wide; it does not prove the query refers to the resized array or validate element accesses."

        Case "FBL522"
            Return "A compiler-selected element access follows ERASE of the same local dynamic array without an intervening known resize on the unique preceding path. The check requires local array identity and accepted control flow; opaque effects, joins or unknown storage do not prove an erased state."

        Case "FBL523"
            Return "A compiler-selected ReDim Preserve inside a loop has valid observed bounds but no upper-bound term with recognized multiplicative or left-shift growth. Review repeated allocation and copying; this does not prove runtime cost. Nested-loop resizing has separate FBL-ARR-008 advice, and upper bounds that add one have separate FBL-LOOP-009 advice."

        Case "FBL700"
            Return "On embedded, NuttX, JS, Android, Wii, Xbox or DOS targets, a compiler-selected Shell runtime call is flagged because the target policy classifies process support as unavailable. This is portability advice; command security is a separate FBL102 check."

        Case "FBL701"
            Return "On embedded, NuttX, JS, DOS, Wii or Xbox targets, a compiler-selected TCP OPEN runtime call is flagged because the target policy classifies TCP support as unavailable. This does not test a host, port or network connection."

        Case "FBL710"
            Return "On embedded, NuttX, JS or DOS targets, compiler-selected thread or mutex runtime calls are flagged because the target policy classifies thread support as unavailable. This is an API-availability review, not a data-race or lock-correctness analysis."

        Case "FBL720"
            Return "On embedded, NuttX, JS, Android, Wii, Xbox or DOS targets, compiler-selected disk OPEN runtime calls are flagged for filesystem support review. This does not prove that a particular OPEN will fail."

        Case "FBL730"
            Return "On embedded, NuttX, JS, Android, Wii, Xbox or DOS targets, compiler-selected graphics mode, resolution or page-selection calls are flagged for backend review. The rule does not prove that the requested mode is unsupported."

        Case "FBL731"
            Return "On embedded, NuttX, JS, Android, Wii, Xbox or DOS targets, compiler-selected mouse, Multikey or Inkey runtime calls are flagged for input-backend review. This is target support advice, not input-validation policy."

        Case "FBL733"
            Return "A compiler-selected ScreenRes discards its status while the same routine has no compiler-selected GfxScreenPtr or GfxScreenInfo call. This routine-level cue does not prove that screen state is unobserved or setup failed."

        Case "FBL734"
            Return "A compiler-selected Screen or Screen QB call uses legacy graphics mode 13. Review target fallbacks; the rule does not establish whether the mode request succeeds."

        Case "FBL737"
            Return "On targets without desktop graphics support, compiler-selected SetMouse coordinates are treated as a cursor-position request unless both are the RTL omitted-coordinate sentinel. Visibility and clipping changes alone are excluded."

        Case "FBL740"
            Return "When embedded policy is enabled, compiler-selected graphics bitmap-load and sound runtime calls are flagged for target and test fallbacks. The rule does not inspect asset availability or fallback handling."

        Case "FBL750"
            Return "When portable rules are enabled, compiler-selected GetEnviron or SetEnviron calls are flagged because environment variables may not exist on the target. Variable names and runtime values are not inspected."

        Case "FBL754"
            Return "On JS, Android, Wii, Xbox, DOS, NuttX or embedded targets, a compiler-selected dynamic-library load is flagged for loader availability review. The rule does not resolve a library name or prove loader absence."

        Case "FBL770"
            Return "On embedded or NuttX targets, a compiler-valued absolute path classified as temporary is flagged for writable-filesystem review. This does not establish that the path is writable or inspect runtime-built paths."

        Case "FBL771"
            Return "On embedded or NuttX targets, selected ScreenRes calls and compiler-declared variables or fields named FRAMEBUFFER are flagged for memory review. The name selects the declaration convention; pixel layout and total framebuffer use are not inferred."

        Case "FBL780"
            Return "On Android or JS targets, a compiler-selected END runtime call is flagged for app or browser lifecycle review. Compiler scaffold calls are excluded; the rule does not infer required teardown steps."

        Case "FBL781"
            Return "On Android or JS targets, compiler-selected INPUT or LINE INPUT calls are flagged because blocking console input may not fit the app or browser input model. The rule does not inspect an asynchronous adapter."

        Case "FBL790"
            Return "On DOS, Wii or Xbox targets, a compiler-selected COMMAND query is flagged for command-line argument support review. This concerns reading the program command line, not Shell execution."

        Case "FBL791"
            Return "On DOS, Wii or Xbox targets, a compiler-valued absolute asset path is flagged for package-relative path review. Runtime-built or unknown path values are not inferred."

        Case "FBL702"
            Return "A compiler-selected TCP server OPEN uses a compiler-valued host of blank or 0.0.0.0 and therefore binds all interfaces. Review exposure deliberately; the rule does not assess network reachability."

        Case "FBL705"
            Return "A compiler-selected TCP PUT sends multi-byte integer storage in native byte order through a connected client handle opened by fb_FileOpenTcp. Define the protocol encoding explicitly; listener handles are outside this check."

        Case "FBL711"
            Return "A compiler-selected thread entry reaches mutable Shared storage while its file header lacks a thread/synchronization term or a mutex/lock term. This asks for ownership documentation; FBL-PAIR-003 separately checks whether tracked access holds a mutex."

        Case "FBL712"
            Return "Compiler-selected mutex operations leave a reachable control-flow path unbalanced. This legacy thread rule uses the selected lock-flow analysis; screen-lock balance is covered by FBL732."

        Case "FBL713"
            Return "A selected Sleep inside a loop polls a compiler-bound shared value. Review a synchronization primitive instead of timing-based coordination; this legacy fallback is used when FBL-PAIR-007 is disabled."

        Case "FBL732"
            Return "Compiler-selected screen locking is unbalanced on a reachable control-flow path. Graphics-mode changes while locked are handled by the separate FBL-PAIR-004 policy."

        Case "FBL751"
            Return "A compiler-valued endian description or BIGENDIAN/LITTLEENDIAN configuration predicate is used without a recognized endian helper. Review an explicit target predicate or conversion helper; arbitrary names are not classified."

        Case "FBL760"
            Return "A compiler-selected disk OPEN uses an immutable, predictable temporary-style filename. Review fixed-name collisions or generate a per-operation name; the finding does not prove a race."

        Case "FBL761"
            Return "A compiler-selected RmDir status is discarded without an immediate compiler-observed ERR check. This does not prove that directory removal failed."

        Case "FBL762"
            Return "Selected text input follows a binary disk OPEN on the same typed file unit along the accepted local flow. Review whether the text/binary format is intended; other units and unknown effects are not matched."

        Case "FBL763"
            Return "A file position or size value flows into native Integer/UInteger storage or conversion. Review an explicit-width file offset type; the finding does not prove overflow for a particular value."

        Case "FBL900"
            Return "A public header has no compiler-observed whole-file guard or #Pragma Once. This checks guard presence, not whether the guard name is unique or whether repeated inclusion is harmful."

        Case "FBL930"
            Return "With portable rules enabled, an accepted external library or linker search-path request has no explicit portable target binding policy. The rule does not resolve the requested library against installed target files."

        Case "FBL931"
            Return "A compiler-resolved external prototype with library or C linkage relies on its default exported name instead of an explicit ALIAS. Review the target symbol-naming contract; the rule does not infer an API exported spelling."

        Case "FBL932"
            Return "An external prototype explicitly selects cdecl or stdcall for a target where this policy requires support review. This does not claim a convention mismatch on the current host."

        Case "FBL950"
            Return "An active header include resolves to a .bas implementation file that the configured implementation policy does not allow. This reports the selected include path, not an include cycle or proof that the implementation is invalid."

        Case "FBL951"
            Return "An accepted source macro definition replaces a common BASIC name such as LEN, OPEN, INPUT, PRINT, TIMER or RND. Review the preprocessor boundary; the rule does not prove that an expansion changes program behavior."

        Case "FBL953"
            Return "An evaluated preprocessor condition uses a target-named configuration input without a recognized platform binding or feature-defined probe. This is configuration portability advice, not proof that a feature is unavailable."

        Case "FBL970"
            Return "A compiler-selected C prototype redeclares a reserved CRT builtin such as memcpy, memset, memcmp or strlen. Use the native CRT binding; memmove is intentionally exempt."

        Case "FBL971"
            Return "A compiler-selected C prototype omits pointee Const for a read-only argument in the supported strlen, memcmp, memcpy or memmove contracts. Only exact compiler-resolved signatures are checked; parameter names do not establish constness."

        Case "FBL972"
            Return "Compiler-confirmed inline assembly has no evaluated surrounding configuration or feature condition. Isolate the target extension behind a recognized build or feature probe; unrelated source text does not count as a gate."

        Case "FBL301"
            Return "A compiler-owned mutable source Shared variable belongs to a module whose file header lacks recognized ownership-boundary documentation. Const, Extern, temporary storage, SDK headers and example/manual sources are excluded; this is documentation advice, not proof of a data race."

        Case "FBL316"
            Return "A compiler-selected call result slot receives the address of callee-local storage that expires before its caller can use it. The check requires compiler-tracked address/alias facts and reachable control flow; unknown pointer provenance stays outside."

        Case "FBL320"
            Return "An external LIBRARY prototype has a return or formal with target-sized Integer/UInteger or opaque pointer storage. Review explicit-width types or document the target ABI; the finding does not prove the declaration violates a particular library contract."

        Case "FBL601"
            Return "A structured compiler diagnostic rejects ON ERROR RESUME NEXT syntax. FreeBASIC uses ON ERROR GOTO and RESUME NEXT inside a handler; the finding comes from complete compiler diagnostics, not source-text matching."

        Case "FBL602"
            Return "A compiler-selected Sleep occurs in a native loop without a recognized FOR or Timer deadline policy or cooperative interval. Review event handling and synchronization; this does not prove the loop cannot terminate."

        Case "FBL603"
            Return "Legacy fallback for compiler-selected pointer or array guards that combine a check and access with eager And/Or. Both operands evaluate, so access may run when the guard fails; use short-circuit AndAlso/OrElse with the correct polarity and order. More specific FBL-BOOL rules take precedence when enabled."

        Case "FBL610"
            Return "A source-owned runtime operation is unreachable from its own procedure entry in the accepted schema-27 graph. Resolved branches, labels, CASE dispatch, END and proven direct local no-return calls participate; unknown flow cannot prove dead execution. Older transports retain limited logical-statement tracking; no automatic deletion."

        Case "FBL613"
            Return "A compiler-selected ERR read is reachable with stale error-flow state and no recognized active handler or filesystem operation on the path. The check uses compiler control flow and handler state; it does not claim an operation failed."

        Case "FBL004"
            Return "The first source byte above ASCII 0x7F in an owned file is reported unless a Unicode BOM or #DEFINE UNICODE source opt-in is present. This asks for encoding agreement review; it does not prove the compiler and editor disagree."

        Case "FBL005"
            Return "A physical source line, after leading whitespace is skipped, begins with <<<<<<<, ======= or >>>>>>>. This flags likely merge-conflict markers; it does not determine whether the marker was left unresolved."

        Case "FBL007"
            Return "Under portable rules, a compiler-valued string has an absolute Windows drive prefix (X:\ or X:/). This is a portability review prompt, not proof of filesystem access; recognized search-pattern literals are excluded."

        Case "FBL008"
            Return "A source line contains PASSWORD, SECRET or API_KEY after string literals are removed. Declaration-only lines, all-uppercase macro-like constant assignments and imported Declare Function comments are quiet. This is a lexical review cue, not proof that a credential value exists or is disclosed."

        Case "FBL012"
            Return "An executable console-style PRINT/WRITE line contains a quote character and lacks the __FB_DEBUG__ marker or output-ownership cues in its header, path or routine name. This heuristic suggests centralized debug logging; it does not prove the text is debug output."

        Case "FBL014"
            Return "A source-defined record type used by a compiler-selected raw GET/PUT transfer lacks a recognized layout marker in its type comment. " + _
                "The accepted markers are LAYOUT:, BINARY LAYOUT:, LAYOUT DOCUMENTED and RECORD SIZE:. This documents native storage layout, not a serialized wire format."

        Case "FBL015"
            Return "On code-bearing lines, leading spaces are not a multiple of the configured indentation width. " + _
                "Tab-indented lines and labels are skipped; the file-level finding reports the total and first offending line. Non-code lines and preprocessor or assembly bodies are outside this count."

        Case "FBL-TEST-002"
            Return "A compiler-selected builtin assertion includes a recognized resource-creation call or a bound name containing USERPATH, PASSWORD, TOKEN, MUTEX or SOCKET. " + _
                "Assertion evaluation can be disabled; keep required validation outside the assertion. This check follows selected expressions and bindings, not arbitrary data flow."

        Case "FBL-TEST-003"
            Return "A compiler-resolved public function returns an opaque pointer, its source name contains FALLIBLE, or a ByRef formal name contains OUTPUT. " + _
                "Review failure and output-error tests; this policy requests coverage and does not inspect test files."

        Case "FBL-TEST-004"
            Return "A block-comment-stripped source line contains LINT:DISABLE but neither TESTED nor TEST: on that same line. " + _
                "This marker check does not locate nearby tests or decide whether the suppressed rule is high risk."

        Case "FBL-TEST-005"
            Return "A block-comment-stripped source line contains EXAMPLE: and a code-fence, @EXAMPLE or double-backslash EXAMPLE marker without TESTED or COVERED on that line. " + _
                "FOR EXAMPLE: prose is exempt; the rule does not inspect test files."

        Case "FBL-RET-002"
            Return "A compiler-selected function assigns its result variable but has a reachable exit path with no result assignment. " + _
                "Complete compiler control flow is required; functions with no result writes or explicit Return values are outside this check."

        Case "FBL-RET-005"
            Return "A compiler-selected function mixes result-variable assignments and Return expressions. " + _
                "One unconditional result assignment before the first Return and before any IF/SELECT is accepted as a default; other mixtures are flagged for consistency review, not proof of incorrect result values."

        Case "FBL-RET-006"
            Return "A compiler-resolved function directly calls itself but has no accepted IF or SELECT branch. " + _
                "Review whether another termination condition is clear; this structural check does not prove infinite recursion or that a base case is absent in every possible form."

        Case "FBL-RET-007"
            Return "A compiler-accepted Exit Sub/Function is before a source label in the same procedure whose name contains CLEANUP or EXIT. " + _
                "This is a naming-based cleanup review prompt; it does not prove the exit bypasses required work or that cleanup is needed."

        Case "FBL-LOOP-001"
            Return "The compiler emits FB_WARNINGMSG_FORENDTOOBIG for a compiler-selected FOR whose end limit is too large for its counter type. " + _
                "Review counter-boundary overflow; the warning does not establish that the loop runs or that a wrap occurred."

        Case "FBL-LOOP-005"
            Return "A structured compiler diagnostic rejects a NEXT counter binding for its associated FOR. " + _
                "The finding uses the compiler physical diagnostic location and complete diagnostic set; source spelling alone is not used to infer a mismatch."

        Case "FBL-LOOP-009"
            Return "A compiler-selected ReDim Preserve occurs inside a loop and an upper-bound expression adds one to an integer expression. " + _
                "Calls with an observed multiplicative or left-shift growth term stay quiet; nested-loop resizing is a separate FBL-ARR-008 policy."

        Case "FBL-IO-003"
            Return "A compiler-observed path after a disk OPEN that could succeed reaches routine exit without a known CLOSE or returned unit. " + _
                "The ownership analysis follows the selected unit and OPEN status; unknown effects and escaped units do not establish a local leak."

        Case "FBL-IO-004"
            Return "An explicit early routine exit can be reached while a successfully opened local disk unit remains unclosed. " + _
                "The finding follows the OPEN successful state and the same compiler-observed path; unknown effects do not establish the leak."

        Case "FBL-IO-017"
            Return "Two selected FreeFile calls store results in different compiler-confirmed source locals with no intervening selected file-session event on a unique predecessor path. " + _
                "FreeFile reports an available unit but does not reserve it, so both calls may return the same number; ambiguous control flow or unknown effects remain unclassified."

        Case "FBL-DECL-001"
            Return "One compiler-selected DIM statement has a mix of symbols with compiler-confirmed implicit and explicit types. " + _
                "This rule reviews that mixed declaration as a group; other declaration kinds and initializer/readability policies remain separate."

        Case "FBL-DECL-003"
            Return "The compiler reports a variable-case-collision: a variable spelling differs only in case from its conflicting native binding. " + _
                "The finding comes from a complete structured compiler diagnostic and its physical location, not a source-text scan."

        Case "FBL-DECL-005"
            Return "A source variable and a type name are declared in the same compiler-owned scope with the same spelling. " + _
                "Compiler symbol ownership establishes the collision; nested local shadowing is a separate FBL-DECL-022 check."

        Case "FBL-DECL-012"
            Return "A compiler-resolved external procedure prototype exposes a callback type without an explicit calling convention. " + _
                "Basic/runtime prototypes and explicitly specified callback conventions are excluded; the check does not infer ABI behavior from source spelling."

        Case "FBL-DECL-014"
            Return "Compiler diagnostics report a rejected procedure declaration whose signature conflicts with its native procedure binding. " + _
                "Complete typed compiler diagnostics and the matching compiler root are required; a code-41 calling-convention mismatch routes to FBL314 when this rule is not selected."

        Case "FBL-DECL-015"
            Return "A comment @returns claim disagrees with the compiler-selected procedure result or its supported built-in type, pointer depth, BYREF or CONST qualifiers. " + _
                "Tags are matched to the native procedure header using comment boundaries and active lexical options; user-defined type names are not resolved and comments are not rewritten."

        Case "FBL-CF-003"
            Return "A compiler-selected unconditional GOTO leaves a successfully acquired local file or raw allocation unreleased on a compiler-observed path to routine exit. " + _
                "Automatic UDT destructor cleanup is not treated as a manual leak; incomplete ownership or control-flow facts do not produce a finding."

        Case "FBL-CF-004"
            Return "A compiler-selected ON ERROR handler label is reachable by ordinary fallthrough from its procedure entry. " + _
                "The check requires accepted handler targets and control-flow data; it does not infer error-handler behavior from source spelling alone."

        Case "FBL-CF-006"
            Return "A compiler-selected GOSUB target label is reachable by ordinary fallthrough from procedure entry. " + _
                "Review whether normal execution can enter the subroutine body before a GOSUB; the compiler dispatch edge itself is not treated as fallthrough."

        Case "FBL-BUILD-001"
            Return "A compiler-valued Shell command invokes the compiler without a recognized output argument (-o or -x) that includes a directory component. " + _
                "Only the selected command text is examined; the compiler default and runtime filesystem effects are not inferred."

        Case "FBL-BUILD-002"
            Return "Recognized package or archive creation in selected Shell text has no earlier cleanup command in that same command value. " + _
                "Cleanup in a separate routine or command is outside this check; review staging contents and order."

        Case "FBL-BUILD-003"
            Return "Recognized package input is a broad wildcard, selected build-artifact glob (*.o, *.obj, *.pdb), or a basename matching the credential-name policy. " + _
                "This is an input-selection review and does not prove a secret is packaged."

        Case "FBL-BUILD-004"
            Return "A selected compiler command has its Shell result discarded or is paired with recognized failure-masking or background syntax. " + _
                "Review whether later steps can proceed after failure; no command execution result is inferred."

        Case "FBL-BUILD-005"
            Return "A compiler-valued Shell command supplies explicit compiler and linter source lists, with a compiler source missing from the linter list and no wildcard expansion. " + _
                "An actual compiler-resolved CI_LINT_TARGET String declaration also requests review against the release source set. The check does not confirm CI execution or sources outside the model."

        Case "FBL-BUILD-006"
            Return "A source line with remaining code contains AUTO-GENERATED FILE, GENERATED FILE, or DO NOT EDIT in its block-comment-stripped raw text. " + _
                "Comment-only marker lines are skipped; the check does not consult file-level generation metadata."

        Case "FBL-SEC-001"
            Return "Selected compiler-bound Shell command is built with built-in string concatenation and contains a runtime string contribution, " + _
                "so the complete command text cannot be statically inspected. Review argument boundaries, quoting and input validation; no automatic rewrite."

        Case "FBL-SEC-002"
            Return "Compiler-valued Shell command uses an executable name or path resolved relative to the working directory or a command search path. " + _
                "Review executable resolution and path trust; runtime search-path contents are not resolved."

        Case "FBL-SEC-003"
            Return "Selected writable OPEN uses a fixed filename under a shared temporary directory or a selected temporary-environment query. " + _
                "The predictable leaf may be vulnerable to races; use exclusive creation and appropriate permissions. The check does not prove a race occurred."

        Case "FBL-SEC-004"
            Return "A non-declaration source line contains PASSWORD, SECRET, API_TOKEN, AUTH_TOKEN, ACCESS_TOKEN or BEARER TOKEN text. " + _
                "This lexical pattern is a review signal; it does not prove that a credential value is present or exposed. No automatic rewrite."

        Case "FBL-SEC-005"
            Return "A selected compiler output operation or a direct output wrapper receives a credential-policy binding whose source name matches the credential vocabulary. " + _
                "Redact or omit the value. The check follows selected string-preserving operations and one direct wrapper layer; it does not infer arbitrary call effects."

        Case "FBL-SEC-006"
            Return "Compiler-selected native inet_addr parses the wildcard address 0.0.0.0 and initializes a socket-address field (sin_addr or IN_ADDR.s_addr). " + _
                "Review interface exposure before binding; this does not prove a bind occurs."

        Case "FBL-SEC-007"
            Return "A compiler-valued Shell command sends a remote fetcher output through a pipe to a command interpreter. " + _
                "Verify the fetched content before execution and trust the source; only command text available to static shell policy is classified."

        Case "FBL-SEC-008"
            Return "Compiler-bound Linux/Android C descriptor calls require atomic close-on-exec review. Native selected flag bits distinguish protection, definite absence and runtime uncertainty; decoded constant fopen modes stop at the C terminator. Local bodies, incompatible prototypes and indirect targets are excluded. No automatic rewrite is applied."

        Case "FBL-SEC-009"
            Return "Compiler-bound C system/popen variants and runtime Shell/Open Pipe use a command processor. Constant commands and runtime text receive distinct guidance; only typed constant null system probes are exempt. Local implementations, incompatible prototypes, indirect calls and the SYSTEM exit statement are excluded. No automatic rewrite is applied."

        Case "FBL-SEC-010"
            Return "Raw source contains hidden controls, bidirectional marks, zero-width space, soft hyphen or word joiner. Checks byte-oriented source and BOM-declared UTF-16/32, aggregates every present kind per physical line, and fails analysis on malformed or oversized wide input. Visible escapes and Chr expressions are not evaluated; no automatic escape rewrite is safe across all dialects."

        Case "FBL-SEC-011"
            Return "Compiler-bound C gets has no input-length bound. Requires the decoded alias, actual C ABI and original call ownership; no name-only fallback or automatic rewrite."

        Case "FBL-SEC-012"
            Return "Compiler-bound C strcpy/strcat and checked variants need destination-capacity review. Copy calls are exempt when original fixed storage and constant C text prove room for the terminating NUL. Runtime buffer sizes and append contents are not inferred; no automatic rewrite."

        Case "FBL-SEC-013"
            Return "Compiler-bound C bcmp/bcopy/bzero calls use obsolete BSD memory APIs. Includes decoded aliases and SUB statements; guidance preserves bcmp's inequality contract and bcopy's source-first overlap semantics. A bzero warning is not proof of secure erasure. No automatic rewrite is applied."

        Case "FBL-SEC-014"
            Return "A source character resembles another character in the pinned 1,585-entry mapping. " + _
                "Checks every candidate using complete Unicode word categories; ordinary Unicode words with an unambiguous letter remain allowed. " + _
                "Explicit scalar allowlists and optional Unicode-to-Unicode mappings are supported. " + _
                "Source-security coverage includes comments, literals, macros and inactive text; no automatic rewrite is made."

        Case "FBL-SEC-015"
            Return "A real source comment or compiler-decoded string literal ends with an unclosed Unicode embedding, override or isolate. Accepts balanced contexts and paragraph/segment resets. Decoded strings require schema-20 compiler values; no escape evaluation or automatic rewrite is performed by the linter."

        Case "FBL-SEC-016"
            Return "Explicit selection: a compiler-owned non-empty string literal is assigned to or compared with a source name whose underscore-delimited parts match Ruff S105's credential vocabulary."

        Case "FBL-SEC-017"
            Return "Explicit selection: a compiler-owned non-empty string literal is passed to the selected formal whose source name matches Ruff S106's credential vocabulary."

        Case "FBL-SEC-018"
            Return "Explicit selection: a source formal whose name matches Ruff S107's credential vocabulary has a compiler-captured non-empty string literal default."

        Case "FBL-THREAD-001"
            Return "`pthread_kill` with `SIGTERM` can terminate the process, not only the selected thread."

        Case "FBL-TEST-001"
            Return "Compiler-selected builtin Assert/AssertWarn condition calls a procedure " + _
                "without the clone-safe contract; disabled assertions omit its evaluation. " + _
                "Review possible effects and preserve required work outside assertions. " + _
                "assertion-mutable-inputs-only=true instead selects known mutable formals. No automatic rewrite."

    End Select

    Return RuleFamilyName(RuleId) + " diagnostic."
End Function

Function RuleHasSafeLayoutFix(ByRef RuleId As String) As Integer
    Select Case UCase(RuleId)
        Case "FBL001", "FBL016", "FBL017", "FBL018", "FBL019"
            Return -1
    End Select

    Return 0
End Function

Sub PrintRuleList()
    Dim As Integer DelimiterPosition
    Dim As Integer StartPosition
    Dim As String RuleId

    Dim As Integer VisibleRules = FBLINT_RULE_CATALOG_COUNT
    If Options.Engine = "lint" Then VisibleRules -= FBLINT_ANALYZER_RULE_COUNT
    If Options.Engine = "analyze" Then VisibleRules = FBLINT_ANALYZER_RULE_COUNT
    Print ProductName + " ruleset " + FBLINT_RULESET_VERSION + " (" + _
        IntegerText(VisibleRules) + " rules)"
    StartPosition = 1

    Do While StartPosition <= Len(FBLINT_RULE_CATALOG)
        DelimiterPosition = InStr(StartPosition, FBLINT_RULE_CATALOG, "|")

        If DelimiterPosition = 0 Then
            RuleId = Mid(FBLINT_RULE_CATALOG, StartPosition)
            StartPosition = Len(FBLINT_RULE_CATALOG) + 1
        Else
            RuleId = Mid(FBLINT_RULE_CATALOG, StartPosition, _
                DelimiterPosition - StartPosition)
            StartPosition = DelimiterPosition + 1
        End If

        If FblintEngineAllowsRule(RuleId) Then
            Print RuleId; Chr(9); RuleFamilyName(RuleId); Chr(9); _
                IIf(RuleHasSafeLayoutFix(RuleId), "safe layout fix", "diagnostic")
        End If
    Loop
End Sub

Sub PrintCheckList()
    Dim As Integer Cursor = 1, EndPosition, Separator, InputSeparator, VisibleChecks
    Dim As String EntryText, CheckName, EngineName, InputName, Quote = Chr(34)
    Do While Cursor <= Len(FBLINT_CHECK_CATALOG)
        EndPosition = InStr(Cursor, FBLINT_CHECK_CATALOG, "|")
        If EndPosition = 0 Then Exit Do
        EntryText = Mid(FBLINT_CHECK_CATALOG, Cursor, EndPosition - Cursor)
        Cursor = EndPosition + 1
        Separator = InStr(EntryText, "=")
        If Separator < 2 Then End 2
        CheckName = Left(EntryText, Separator - 1)
        InputSeparator = InStr(Separator + 1, EntryText, ":")
        If InputSeparator <= Separator + 1 Then End 2
        EngineName = Mid(EntryText, Separator + 1, InputSeparator - Separator - 1)
        InputName = Mid(EntryText, InputSeparator + 1)
        Dim As Integer EngineMask = FBLINT_ENGINE_ALL
        If EngineName = "lint" Then EngineMask = FBLINT_ENGINE_LINT
        If EngineName = "analyze" Then EngineMask = FBLINT_ENGINE_ANALYZE
        If FblintEngineAllowsCheck(EngineMask) = 0 Then Continue Do
        VisibleChecks += 1
        If Options.OutputFormat = OUTPUT_FORMAT_JSONL Then
            Print "{" + Quote + "type" + Quote + ":" + Quote + "check" + Quote + _
                "," + Quote + "name" + Quote + ":" + Quote + CheckName + Quote + _
                "," + Quote + "engine" + Quote + ":" + Quote + EngineName + Quote + _
                "," + Quote + "input" + Quote + ":" + Quote + InputName + Quote + "}"
        Else
            Print CheckName; Chr(9); EngineName; Chr(9); InputName
        End If
    Loop
    If Options.OutputFormat = OUTPUT_FORMAT_JSONL Then
        Print "{" + Quote + "type" + Quote + ":" + Quote + "check-summary" + Quote + _
            "," + Quote + "checks" + Quote + ":" + IntegerText(VisibleChecks) + _
            "," + Quote + "engine" + Quote + ":" + Quote + Options.Engine + Quote + "}"
    End If
End Sub

Sub PrintRuleExplanation(ByRef RequestedRuleId As String)
    Dim As String RuleId

    RuleId = UCase(Trim(RequestedRuleId))

    If RuleCatalogContains(RuleId) = 0 Then
        Print "fb-linter: unknown rule "; RuleId
        End 2
    End If

    Print "Rule: "; RuleId
    Print "Family: "; RuleFamilyName(RuleId)
    Print "Summary: "; RuleSummaryText(RuleId)
    Print "Safe fix: "; IIf(RuleHasSafeLayoutFix(RuleId), "layout", "none")
    Print "Selection: --select "; RuleId
    Print "Suppression: ' FB-LINTER: DISABLE-NEXT-LINE "; RuleId
    Print "Reference: docs/RULES.md"
End Sub

Sub PrintHelp()
    Print "    --min-duplicate-statements <count>  Project clone threshold; default 4, zero disables."
    Print "    --required-include <file>  Require a loaded header; repeatable, relative to process cwd."
    Print "    --clear-required-includes  Clear configured requirements; empty list disables the check."
    Print "    --[no-]unhandled-self-assignment-warn-only-if-suspicious-field  Limit copy policy to pointer/array fields (default on)."
    Print "    --enum-allow-zero-first <true|false>   ENUM-001: explicit first zero (default true)."
    Print "    --enum-allow-sequential <true|false>   ENUM-001: explicit sequential values (default true)."
    Print "    --enum-allow-references <true|false>   ENUM-001: exempt direct same-enum aliases (default false)."
    Print "    --bool-literals-ignore-macros <true|false>  Ignore macro-origin Boolean literals (default true)."
    Print "    --implicit-bool-allow-integer-conditions <true|false>  Allow integer truth conditions (default false)."
    Print "    --implicit-bool-allow-pointer-conditions <true|false>  Allow pointer truth conditions (default false)."
    Print "    --implicit-bool-allow-logical-results <true|false>  Allow AndAlso/OrElse results converted to Boolean (default false)."
    Print "    --allowed-using-namespaces <qualified.names;...>  Exempt exact native namespaces from FBL-INC-015."
    Print "    --qualified-path-max-segments <1..1025>  Limit root namespace path length (FBL-NAME-021, opt-in)."
    Print "    --qualified-path-exempt-namespaces <names;...>  Exempt resolved namespace subtrees."
    Print "    --declaration-order <kinds[+kinds][:alpha];...>  Configure module declaration order (FBL-ORDER-001)."
    Print "    --preferred-includes <old-path|new-path;...>  Configure include replacement advice (FBL-INC-025)."
    Print "    --include-order-groups <path;prefix/;...;*>  Set ordered include groups (FBL-INC-026, opt-in)."
    Print "    --restricted-include-roots <absolute-directories;...>  Restrict physical SDK headers (FBL-INC-027)."
    Print "    --allowed-sdk-includes <glob;!glob;...>  Allow SDK-root-relative headers; last match wins."
    Print "    --identifier-name-patterns <kind=POSIX-ERE;...>  Configure declaration style (FBL-NAME-020)."
    Print "    --deprecated-types <UDT|reason|replacement;...>  Review nominal type uses through aliases (FBL-API-053)."
    Print "    --deprecated-arguments <API#position|reason|replacement;...>  Review supplied deprecated formals (FBL-API-052)."
    Print "                             Positions are one-based, exclude THIS, and apply to matching overloads."
    Print "    --unsafe-functions-defaults <true|false>  Enable the original default APIs (default true)."
    Print "    --unsafe-functions-more <true|false>      Include the original additional APIs (default true)."
    Print "    --unsafe-functions-annex-k <available|unavailable>  Explicit library contract (default unavailable)."
    Print "    --unsafe-functions-custom <regex[,replacement[,reason]];...>  Native symbol policy using POSIX EREs."
    Print "    --mt-unsafe-function-set <any|posix|glibc>  C thread-safety list policy (default any)."
    Print "    --signal-handler-safe-set <minimal|POSIX>  Imported C handler call policy (default POSIX)."
    Print "    --facade-header <file>  Assign a facade role; repeatable, relative to process cwd."
    Print "    --clear-facade-headers  Clear earlier configured facade roles."
    Print "    --[no-]strict-facade-headers  Also reject active includes/USING; CPP metadata stays allowed."
    Select Case ProductDefaultEngine
    Case "lint": Print "fb-lint - FreeBASIC source and semantic linter"
    Case "analyze": Print "fb-analyzer - FreeBASIC stateful static analyzer"
    Case Else: Print "fb-linter - FreeBASIC-native source linter"
    End Select
    Print "    --ignored-include-files-rgx <regexes>  Semicolon-separated case-sensitive filename/path searches."
    Print "    --[no-]const-return-ignore-macros  Ignore expanded value-result definitions. Default: on."
    Print "    --[no-]redundant-declarations-ignore-macros  Ignore current/previous macro redeclarations. Default: on."
    Print "    --external-suppression-prefix <prefix>  Accept foreign suppression codes. Repeatable."
    Print "    --numeric-suffixes <list>  Semicolon-separated preferred native suffix spellings"
    Print "    --[no-]numeric-suffix-ignore-macros  Ignore replacements by default"
    Print "    --boolean-allowed-calls <qualified;qualified>"
    Print "    --method-static-check-empty / --no-method-static-check-empty"
    Print "    --exposed-fields-ignore-all-public / --no-exposed-fields-ignore-all-public"
    Print "    --exposed-fields-ignore-public / --no-exposed-fields-ignore-public"
    Print "    --notes <comma-separated literal tags> / --notes-rgx <PCRE2 regex>"
    Print "    --declaration-names-strict / --no-declaration-names-strict"
    Print "    --declaration-names-ignore-macros / --no-declaration-names-ignore-macros"
    Print "    --override-dummy-names-rgx <initial-match PCRE2 regex>"
    Print "    --[no-]parameter-types-suppress-dummy-args"
    Print "    --[no-]parameter-types-ignore-fully-untyped"
    Print "    --parameter-types-dummy-names-rgx <case-sensitive PCRE2 search>"
    Print "    --dummy-variable-rgx <PCRE2 regex>  Project-marked unused locals (default empty)"
    Print "                             Selected prefix-note policy; --no-notes disables it."
    Print ""
    Print "Usage:"
    Select Case ProductDefaultEngine
    Case "lint": Print "    fb_lint.exe [options] <file-or-directory> ..."
    Case "analyze": Print "    fb_analyzer.exe [options] <file-or-directory> ..."
    Case Else: Print "    fb_linter.exe [options] <file-or-directory> ..."
    End Select
    Print ""
    Print "Options:"
    Print "    --version                Show version, build, and ruleset identity."
    Print "    --list-rules             List diagnostic IDs for the selected engine."
    Print "    --list-checks            List registered providers for the selected engine."
    Print "    --engine <name>          lint, analyze, or all; product default: " + ProductDefaultEngine
    Print "    --explain <rule>         Explain one rule and its fix availability."
    Print "    --format <name>          text, jsonl, or github. Default: text."
    Print "    --output-file <path>     Write primary output to a file."
    Print "    --csv <path>             Also write the legacy CSV report."
    Print "    --target <name>          windows, linux, haiku, bsd, cygwin, embedded, nuttx,"
    Print "                             js, android, dos, wii, xbox."
    Print "  --compiler-target <name>       Select the actual compilation target"
    Print "  --compiler-backend <name>      Select the actual compilation backend"
    Print "  --compiler-main <name>         Select the build's main module (-m)"
    Print "  --compiler-error-check         Enable the build's runtime error checks (-e)"
    Print "  --compiler-multithreaded       Compile with FreeBASIC -mt"
    Print "  --semantic-root <path>         Compile this root for included source inputs"
    Print "  --semantic-bundle <prefix>     Reuse <prefix>.fbcsem and <prefix>.fbcdia"
    Print "  --compiler-include <path>      Add a compiler include directory (repeatable)"
    Print "  --compiler-define <name>       Add a compiler definition (repeatable)"
    Print "  --compiler-link                Check native link bindings for FBL-DECL-013"
    Print "  --compiler-prefix <path>       Select the compiler's native SDK prefix"
    Print "  --compiler-object <path>       Add an object/archive to that link (repeatable)"
    Print "  --compiler-library <name>      Add a native link library (repeatable)"
    Print "  --compiler-library-path <path> Add a native library search path (repeatable)"
    Print "    --compiler <path>        Compiler with -semantic-model support (default: discover)."
    Print "    --no-semantic            Disable compiler-backed parsing; use local approximations."
    Print "    --no-context-rule-cache  Re-run whole-context semantic rules for every input."
    Print "    --no-semantic-core-cache Rebuild all semantic core facts for every input."
    Print "    --semantic-cache <dir>   Store hash-verified compiler artifacts in this directory."
    Print "    --no-semantic-cache      Disable persistent semantic artifacts and results."
    Print "    --no-semantic-result-cache Recheck rules while retaining compiler artifact reuse."
    Print "    --require-semantic       Fail if any .bas root lacks accepted current compiler facts."
    Print "    --assertion-mutable-inputs-only     Limit FBL-TEST-001 to selected mutable formals."
    Print "    --no-assertion-mutable-inputs-only  Use general compiler call-safety advice (default)."
    Print "    --check-implicit-widening-casts       Include implicit conversions in FBL-NUM-030."
    Print "    --no-check-implicit-widening-casts    Review explicit late casts only (default)."
    Print "    --allow-modulo-comparison-to-zero     Exempt Mod equality/inequality to zero (default)."
    Print "    --no-allow-modulo-comparison-to-zero  Review those sites with FBL-NUM-015 too."
    Print "    --show-semantic          Report compiler-fact availability for every input."
    Print "    --profile <name>         strict, portable, qb-compat, embedded, library, style."
    Print "                             Strict reports suppressed findings."
    Print "    --fix                    Apply deterministic repairs, then lint the result."
    Print "    --fix-dry-run            Plan safe repairs without changing source files."
    Print "    --show-fixes             Report exact repairs that were applied or planned."
    Print "    --fix-type <name>        all or layout. Current repairs are safe layout fixes."
    Print "    --unsafe-fixes           Allow unsafe fixes when future rules provide them."
    Print "    --select <list>          Enable rule IDs, prefixes, or categories. Repeatable."
    Print "    --ignore <list>          Disable rule IDs, prefixes, or categories. Repeatable."
    Print "    --exclude <glob>         Exclude matching files or directories. Repeatable."
    Print "    --repeatable-include <glob>  Allow deliberate repeated headers. Repeatable."
    Print "    --quiet                  Only print the summary."
    Print "    --fail-on-warning        Return failure on warnings."
    Print "    --max-warnings <n>       Return failure when warnings exceed this count."
    Print "    --honor-suppressions     Honor narrow line suppressions in strict runs."
    Print "    --no-suppressions        Report findings even when source disables them."
    Print "    --report-unused-suppressions"
    Print "                             Report suppression comments that hide no finding."
    Print "    --config <path>          Read an explicit fblint.toml file."
    Print "    --no-config              Disable upward fblint.toml discovery."
    Print "    --show-settings          Print effective configuration and exit."
    Print "    --stdin                  Read one source file from standard input."
    Print "    --stdin-filename <path>  Logical path used for standard input diagnostics."
    Print "    --timings                Report phase timings."
    Print "    --enable-check-profile   Report context-pass execution timings; rerun cached checks."
    Print "    --no-semantic-call-cache Rebuild native-call projections for each check."
    Print "    --progress               Stream per-file progress to standard error."
    Print "    --jobs <n>               Internal lanes, 1 through 4. Default: " + _
        LTrim(Str(DEFAULT_LINTER_JOBS)) + "."
    Print "                             Extra lanes read frozen semantic or source caches."
    Print "    --strict-headers         Treat header/footer debt as errors."
    Print "    --strict-tabs            Treat tabs as errors."
    Print "    --indent-width <n|auto>  Spaces per indentation level, or infer a stable"
    Print "                             width for each source file. Default: " + _
        LTrim(Str(DEFAULT_INDENT_WIDTH)) + "."
    Print "    --max-line-length <n>    Default: " + _
        LTrim(Str(DEFAULT_MAX_LINE_LENGTH)) + "."
    Print "    --max-display-line-length <n>  Selected display policy, default 88"
    Print "    --max-doc-line-length <n>  Selected documentation policy; 0 disables"
    Print "    --line-tab-width <n>    Display tab stops, 1..255; default 4"
    Print "    --ignore-long-lines <regex>  Whole-line character-budget exemption"
    Print "    --ignore-pattern-in-long-lines <regex>  Remove matching parts before character count"
    Print "    --ignore-overlong-task-comments  Exempt trailing task comments from display budgets"
    Print "    --no-ignore-overlong-task-comments  Restore task-comment measurement"
    Print "    --line-length-task-tags <tags>  Comma-separated case-sensitive task prefixes"
    Print "    --expected-line-ending <any|lf|crlf|cr>"
    Print "                             FMT-008 checks each physical ending; default any."
    Print "    --max-routine-lines <n>  Default: " + _
        LTrim(Str(DEFAULT_MAX_ROUTINE_LENGTH)) + "."
    Print "    --max-module-lines <n>   Default: " + _
        LTrim(Str(DEFAULT_MAX_MODULE_LINES)) + "; zero disables the check."
    Print "    --max-instance-fields <n>"
    Print "                             Direct compiler-counted UDT fields per type. Default: " + _
        LTrim(Str(DEFAULT_MAX_INSTANCE_FIELDS)) + "; zero disables the check."
    Print "    --max-ancestors <n>     Source-defined ancestors per type. Default: " + _
        LTrim(Str(DEFAULT_MAX_ANCESTORS)) + "; zero disables the check."
    Print "    --ignored-parents <name;name>"
    Print "                             Exact qualified parent names, case-insensitive; commas also separate."
    Print "                             Exclude each matching parent and its ancestors. Default: none."
    Print "    --max-public-methods <n>"
    Print "    --const-literal-digits-threshold <n>"
    Print "                             Direct public methods per type. Default: " + _
        LTrim(Str(DEFAULT_MAX_PUBLIC_METHODS)) + "; zero disables the check."
    Print "    --virtual-near-miss-distance <n>"
    Print "                             Name edit distance, 0 to 128. Default: 1; zero disables."
    Print "    --override-visibility-change <any|widening|narrowing>"
    Print "                             Visibility policy for actual overrides. Default: any."
    Print "    --override-check-destructors / --no-override-check-destructors"
    Print "    --override-check-operators / --no-override-check-operators"
    Print "                             Include those override kinds. Defaults: disabled."
    Print "    --override-ignore-destructors / --no-override-ignore-destructors"
    Print "                             Skip destructor marker advice only. Default: false."
    Print "    --override-ignored-functions <regex;regex>"
    Print "                             Ignore qualified base names; case-insensitive POSIX ERE."
    Print "    --raw-memory-set-names <names>  Canonical raw memory API counterparts, separated by semicolons."
    Print "    --raw-memory-copy-names <names>  Canonical raw memory API counterparts, separated by semicolons."
    Print "    --raw-memory-compare-names <names>  Canonical raw memory API counterparts, separated by semicolons."
    Print "    --no-suspicious-string-compare-implicit  Disable implicit comparison-truth advice."
    Print "    --suspicious-string-compare-logical-not  Review logical Not of normalized comparison truth."
    Print "    --decimal-string-types <names>  Assert exact decimal string construction for canonical types, separated by semicolons."
    Print "    --size-empty-equivalent-types <names>  Assert nonnegative count, equivalent emptiness and API effects."
    Print "    --default-empty-equivalent-types <names>  Assert equivalent default-empty comparison truth and effects."
    Print "    --empty-string-equivalent-types <names>  Assert equivalent empty-string comparison truth and effects."
    Print "    --sign-only-compare-functions <names>  Assert sign-only contracts for exact qualified functions."
    Print "    --compare-equality-equivalent-types <names>  Assert equivalent Compare-zero/equality truth and API effects."
    Print "    --data-subscript-equivalent-types <names>  Assert equivalent Data()/[] APIs for exact qualified types."
    Print "    --allowed-confusables <U+xxxx,...>"
    Print "                             Allow intentional Unicode lookalikes. Default: none."
    Print "    --unicode-confusables    Also check Unicode-to-Unicode lookalikes."
    Print "    --no-unicode-confusables Keep only ASCII-target lookalikes."
    Print "    --max-type-complexity <n> Default: 250; written type score, zero reports any nonzero score."
    Print "    --max-complexity <n>     Default: " + _
        LTrim(Str(DEFAULT_MAX_ROUTINE_COMPLEXITY)) + "."
    Print "    --max-returns <n>        Default: " + _
        LTrim(Str(DEFAULT_MAX_RETURNS)) + "; zero reports any explicit exit."
    Print "    --max-statements <n>     Default: " + _
        LTrim(Str(DEFAULT_MAX_STATEMENTS)) + "; zero disables routine statement counting."
    Print "    --max-branches <n>       Default: " + _
        LTrim(Str(DEFAULT_MAX_BRANCHES)) + "; zero reports any written control-flow arm."
    Print "    --max-nesting <n>        Default: 0 (disabled); count structured"
    Print "                             control-block nesting inside routines."
    Print "                             FBL-DESIGN-026 counts namespaces and bodies too."
    Print "    --max-case-fanout <n>    Default: " + _
        LTrim(Str(DEFAULT_MAX_CASE_FANOUT)) + "."
    Print "    --max-procedure-parameters <n>"
    Print "                             Compiler-counted explicit parameters. Default: " + _
        LTrim(Str(DEFAULT_MAX_PROCEDURE_PARAMETERS)) + "."
    Print "    --max-procedure-locals <n>"
    Print "                             Compiler-counted local variables and constants. Default: " + _
        LTrim(Str(DEFAULT_MAX_PROCEDURE_LOCALS)) + "."
    Print "    --max-arguments <n>      Selected API-018; non-ignored formals; default 5."
    Print "    --max-positional-arguments <n>"
    Print "                             Selected API-017; independent positional limit; default 5."
    Print "    --max-procedure-bindings <n>"
    Print "                             Selected DESIGN-007; formals plus body locals; default 15."
    Print "                             These three accept zero to report any counted binding."
    Print "    --ignored-argument-names <regex> / --no-ignored-argument-names"
    Print "                             Case-insensitive POSIX extended pattern, at most 1024 chars."
    Print "                             Default ^(_.*|ignored_|unused_); API-004 is never filtered."
    Print "    --max-boolean-expressions <n>"
    Print "                             Compiler-confirmed Boolean operands per simple If condition. Default: " + _
        LTrim(Str(DEFAULT_MAX_BOOLEAN_EXPRESSIONS)) + "."
    Print "    --max-boolean-parameters <n>"
    Print "                             Scalar Boolean parameters per procedure. Default: " + _
        LTrim(Str(DEFAULT_MAX_BOOLEAN_PARAMETERS)) + "; zero reports any."
    Print "    --max-boolean-fields <n>  Scalar Boolean UDT fields; default 3; zero reports any."
    Print "    --pass-by-value-size-limit <bytes>  Large immutable ByVal copy review. Default: 256."
    Print "    --trivial-copy-size-limit <bytes|auto>  Small immutable reference review. Default: auto target pointer bytes."
    Print "    --[no-]suspicious-enum-strict  Review suspicious bitmask enum values. Default: off."
    Print "    --[no-]tagged-union-strict  Also review more tags than union members. Default: off."
    Print "    --[no-]tagged-union-counting-enum-heuristic"
    Print "                             Treat a final count enumerator as auxiliary. Default: on."
    Print "    --tagged-union-counting-prefixes <affixes>"
    Print "    --tagged-union-counting-suffixes <affixes>"
    Print "                             Semicolon-separated, case-insensitive affixes. Default suffix: count."
    Print "    --signed-byte-ignored-types <names>  Exact typedef names separated by semicolons."
    Print "    --[no-]signed-byte-comparisons  Review Byte/UByte equality. Default: on."
    Print "    --ignored-unnamed-parameter-types <names>"
    Print "                             API-020 scalar tag exemptions; qualified names separated by semicolons."
    Print "    --allow-magic-value-types <json>  NUM-009 exemptions: int, float, str, bytes, wstring."
    Print "    --allow-magic-values <json>       Replace NUM-009 allowed numbers/strings; JSON array."
    Print "    --extend-allow-magic-values <json> Add to NUM-009 allowed numbers/strings."
    Print "    --min-ident-chars <n>     Selected FBL-NAME-006 reports length <= n; 0..128; default 1."
    Print "    --allowed-short-identifiers <names>"
    Print "                             Semicolon-separated exemptions; default i;j;x;y;z;w;n."
    Print "    --disallowed-names <names>"
    Print "                             Exact binding/declaration names for style/selection; default foo;baz;quux."
    Print "                             Semicolon-separated, case-insensitive; use ; to disable."
    Print "    --disallowed-name-patterns <regex;regex> / --allowed-name-patterns <regex;regex>"
    Print "                             Initial-match POSIX extended patterns; empty by default."
    Print "    --banned-api <entries> / --extend-banned-api <entries>  Qualified API bans"
    Print "    --bad-builtins <entries>  Native builtin name|reason|replacement policy (default empty)"
    Print "    --required-includes <spellings>  Required direct source requests; semicolon list"
    Print "    --nested-include-allowlist <spellings>  Exact exceptions for INC-022"
    Print "    --header-guard-extensions <suffixes>  LLVM guard headers (default bi;inc)"
    Print "    --header-guard-root <directory>  Scope and project-relative guard names"
    Print "    --literal-temp-prefix <text>        Replace S108 defaults; repeat for more"
    Print "    --literal-temp-prefix-extend <text> Add S108 prefixes; repeat for more"
    Print "    --unused-nontrivial-include-types <regex;...> (default .*)"
    Print "    --significant-drop-types <names>  Exact qualified destructor-bearing types; semicolon separated."
    Print "    --unused-nontrivial-exclude-types <regex;...>"
    Print "    --disallowed-types <type[|reason|replacement|allow-invalid];...>"
    Print "    --disallowed-fields <entries> / --disallowed-methods <entries>"
    Print "        Exact qualified paths; optional |reason|replacement|allow-invalid."
    Print "        Semicolon separates entries. Uses require compiler-owned identities."
    Print "    --disallowed-macros <entries>"
    Print "    --disallowed-temporary-types <names>"
    Print "                             Exact qualified UDTs separated by semicolons; empty by default."
    Print "    --allowed-name-prefixes <semicolon-separated identifiers>"
    Print "    --allow-exact-name-repetitions / --no-allow-exact-name-repetitions"
    Print "    --enum-variant-name-threshold <non-negative integer>"
    Print "    --upper-case-acronyms-aggressive / --no-upper-case-acronyms-aggressive"
    Print "                             Selected/style NAME-011; acronym runs inside CamelCase; default off."
    Print "    --special-member-ignore-macros / --no-special-member-ignore-macros  Ignore whole macro-defined types. Default: true."
    Print "    --downcast-strict-mode / --no-downcast-strict-mode  Include non-polymorphic hierarchy casts. Default: true."
    Print "    --ignore-inherited-virtual-functions / --no-ignore-inherited-virtual-functions"
    Print "                             PTR-036: require a local virtual member or abstract type; default off."
    Print "    --struct-field-name-threshold <non-negative integer>"
    Print "    --avoid-breaking-exported-api / --no-avoid-breaking-exported-api"
    Print "        Canonical global macro names, with the same optional policy fields."
    Print "    --allowed-names <names>  Exact exemptions take precedence over denied names/patterns."
    Print "    --min-ident-chars-check-overrides / --no-min-ident-chars-check-overrides"
    Print "                             Include unchanged inherited names; default false."
    Print "    --post-test-loop-ignore-macros / --no-post-test-loop-ignore-macros"
    Print "    --max-cognitive-complexity <n> (default: 25)"
    Print "    --cognitive-complexity-ignore-macros / --no-cognitive-complexity-ignore-macros"
    Print "    --trivial-select-ignore-macros / --no-trivial-select-ignore-macros (default: true)"
    Print "                             Exempt expanded DO openings from LOOP-019; default false."
    Print "    --anonymous-header-extensions <suffixes>"
    Print "                             Semicolon-separated physical header suffixes for INC-014; default bi;inc."
    Print "    --global-import-header-extensions <suffixes>"
    Print "                             Main-file header suffixes for INC-016; included files always qualify; default bi;inc."
    Print "    --namespace-short-lines <n>  Inclusive physical namespace span exemption; default 1."
    Print "    --namespace-comment-spaces <n>  Suggested closing-comment gap, 0..64; default 1."
    Print "    --allow-omitting-namespace-comments / --no-allow-omitting-namespace-comments"
    Print "                             Permit missing comments, but still check recognized names; default false."
    Print "    --max-single-char-names <n>"
    Print "                             Distinct letter bindings per lexical scope; default 4."
    Print "    --help                   Show this help."
End Sub

Sub ParseIndentWidthOption(ByRef ArgIndex As Integer)
    Dim As String ValueText

    ValueText = RequiredOptionValue(ArgIndex, _
        "--indent-width", "a positive integer or auto")
    ValueText = LCase(Trim(ValueText))

    If ValueText = "auto" Then
        Options.AutoIndentWidth = -1
    Else
        Options.IndentWidth = ParsePositiveIntegerOption( _
            "--indent-width", ValueText)
        Options.AutoIndentWidth = 0

        /'
            Wider indentation stops being useful as a structural signal and
            is usually an accidental command-line value.
        '/
        If Options.IndentWidth > MAX_INDENT_WIDTH Then
            Print "fb-linter: --indent-width must not exceed "; _
                MAX_INDENT_WIDTH
            End 2
        End If
    End If

    ArgIndex += 2
End Sub

Sub ParseCommandLine()
    Dim As Integer ArgIndex
    Dim As Integer CliExcludeSeen
    Dim As Integer CliRepeatableIncludeSeen
    Dim As Integer CliExternalSuppressionSeen
    Dim As Integer CliIgnoreSeen
    Dim As Integer CliSelectSeen
    Dim As Integer I
    Dim As Integer PathArgumentCount
    Dim As String ArgText
    Dim As String ValueText
    ReDim As String InputPaths(0 To INITIAL_ARRAY_CAPACITY - 1)

    ArgIndex = 1
    PathArgumentCount = 0

    Do While Len(Command(ArgIndex)) <> 0
        ArgText = Command(ArgIndex)

        Select Case LCase(ArgText)
            Case "--enum-allow-zero-first", "--enum-allow-sequential", "--enum-allow-references"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "true or false")
                Dim As Integer EnumSetting
                Select Case LCase(Trim(ValueText))
                Case "true": EnumSetting = -1
                Case "false": EnumSetting = 0
                Case Else
                    Print "fb-linter: "; ArgText; " must be true or false": End 2
                End Select
                Select Case LCase(ArgText)
                Case "--enum-allow-zero-first": Options.EnumAllowZeroFirst = EnumSetting
                Case "--enum-allow-sequential": Options.EnumAllowSequential = EnumSetting
                Case "--enum-allow-references": Options.EnumAllowReferences = EnumSetting
                End Select
                ArgIndex += 2

            Case "--bool-literals-ignore-macros"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "true or false")
                If ConfigureBoolLiteralMacros(ValueText) = 0 Then
                    Print "fb-linter: bool-literals-ignore-macros must be true or false": End 2
                End If
                ArgIndex += 2
            Case "--implicit-bool-allow-integer-conditions"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "true or false")
                If ConfigureImplicitBoolOption(ValueText, Options.ImplicitBoolAllowIntegerConditions) = 0 Then
                    Print "fb-linter: implicit-bool-allow-integer-conditions must be true or false": End 2
                End If
                ArgIndex += 2

            Case "--implicit-bool-allow-pointer-conditions"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "true or false")
                If ConfigureImplicitBoolOption(ValueText, Options.ImplicitBoolAllowPointerConditions) = 0 Then
                    Print "fb-linter: implicit-bool-allow-pointer-conditions must be true or false": End 2
                End If
                ArgIndex += 2

            Case "--implicit-bool-allow-logical-results"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "true or false")
                If ConfigureImplicitBoolOption(ValueText, Options.ImplicitBoolAllowLogicalResults) = 0 Then
                    Print "fb-linter: implicit-bool-allow-logical-results must be true or false": End 2
                End If
                ArgIndex += 2

            Case "--unsafe-functions-defaults"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "true or false")
                If ConfigureUnsafeFunctionsBoolean(ValueText, Options.UnsafeFunctionsDefaults) = 0 Then
                    Print "fb-linter: unsafe-functions-defaults must be true or false": End 2
                End If
                ArgIndex += 2
            Case "--unsafe-functions-more"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "true or false")
                If ConfigureUnsafeFunctionsBoolean(ValueText, Options.UnsafeFunctionsMore) = 0 Then
                    Print "fb-linter: unsafe-functions-more must be true or false": End 2
                End If
                ArgIndex += 2
            Case "--qualified-path-max-segments"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "1..1025")
                Options.QualifiedPathMaxSegments = ParseQualifiedPathMaximum(ArgText, ValueText)
                ArgIndex += 2
            Case "--qualified-path-exempt-namespaces"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified.namespace;...")
                Options.QualifiedPathExemptNamespaces = ParseAllowedUsingNamespaces(ArgText, ValueText)
                ArgIndex += 2
            Case "--allowed-using-namespaces"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified.namespace;...")
                Options.AllowedUsingNamespaces = ParseAllowedUsingNamespaces(ArgText, ValueText)
                ArgIndex += 2
            Case "--declaration-order"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "kinds[+kinds][:alpha];...")
                Options.DeclarationOrder = ParseDeclarationOrder(ArgText, ValueText)
                ArgIndex += 2
            Case "--restricted-include-roots"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "absolute-directories;...")
                Options.RestrictedIncludeRoots = ParseRestrictedIncludeRoots(ArgText, ValueText)
                ArgIndex += 2
            Case "--allowed-sdk-includes"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "glob;!glob;...")
                Options.AllowedSdkIncludes = ParseAllowedSdkIncludes(ArgText, ValueText)
                ArgIndex += 2
            Case "--include-order-groups"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "path;prefix/;...;*")
                Options.IncludeOrderGroups = ParseIncludeOrderGroups(ArgText, ValueText)
                ArgIndex += 2
            Case "--preferred-includes"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "requested-path|replacement-path;...")
                Options.PreferredIncludes = ParsePreferredIncludes(ArgText, ValueText)
                ArgIndex += 2
            Case "--identifier-name-patterns"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "kind=POSIX-ERE;...")
                Options.IdentifierNamePatterns = ParseIdentifierNamePatterns(ArgText, ValueText)
                ArgIndex += 2
            Case "--deprecated-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified UDT[|reason|replacement];...")
                Options.DeprecatedTypes = ParseDeprecatedTypes(ArgText, ValueText)
                ArgIndex += 2
            Case "--deprecated-arguments"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified API#position[|reason|replacement];...")
                Options.DeprecatedArguments = ParseDeprecatedArguments(ArgText, ValueText)
                ArgIndex += 2
            Case "--unsafe-functions-custom"
                Options.UnsafeFunctionsCustom = RequiredOptionValue(ArgIndex, ArgText, "regex[,replacement[,reason]];...")
                ArgIndex += 2
            Case "--unsafe-functions-annex-k"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "available or unavailable")
                If ConfigureUnsafeFunctionsAnnexK(ValueText) = 0 Then
                    Print "fb-linter: unsafe-functions-annex-k must be available or unavailable": End 2
                End If
                ArgIndex += 2

            Case "--mt-unsafe-function-set"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "any, posix or glibc")
                If ConfigureMtUnsafeFunctionSet(ValueText) = 0 Then
                    Print "fb-linter: mt-unsafe-function-set must be any, posix or glibc": End 2
                End If
                ArgIndex += 2

            Case "--signal-handler-safe-set"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "minimal or POSIX")
                If ConfigureSignalHandlerAsyncSafeFunctionSet(ValueText) = 0 Then
                    Print "fb-linter: signal-handler-safe-set must be minimal or POSIX": End 2
                End If
                ArgIndex += 2

            Case "--facade-header"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "host facade file path")
                Options.FacadeHeaderPaths = FacadeHeaderAppend(Options.FacadeHeaderPaths, ValueText)
                ArgIndex += 2

            Case "--clear-facade-headers"
                Options.FacadeHeaderPaths = ""
                ArgIndex += 1

            Case "--strict-facade-headers", "--no-strict-facade-headers"
                Options.StrictFacadeHeaders = (LCase(ArgText) = "--strict-facade-headers")
                ArgIndex += 1

            Case "--required-include"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "host header file path")
                Options.RequiredIncludePaths = RequiredHeaderAppend(Options.RequiredIncludePaths, ValueText)
                ArgIndex += 2

            Case "--clear-required-includes"
                Options.RequiredIncludePaths = ""
                ArgIndex += 1

            Case "--ignored-include-files-rgx"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated filename regexes")
                Options.IgnoredIncludeFilesRegex = NativeIncludeValidateRegex(ArgText, ValueText)
                ArgIndex += 2

            Case "--const-return-ignore-macros", "--no-const-return-ignore-macros"
                Options.ConstReturnIgnoreMacros = (LCase(ArgText) = "--const-return-ignore-macros")
                ArgIndex += 1

            Case "--redundant-declarations-ignore-macros", "--no-redundant-declarations-ignore-macros"
                Options.RedundantDeclarationsIgnoreMacros = (LCase(ArgText) = "--redundant-declarations-ignore-macros")
                ArgIndex += 1

            Case "--external-suppression-prefix"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a literal foreign code prefix")
                If CliExternalSuppressionSeen = 0 Then
                    ExternalSuppressionPrefixCount = 0
                    CliExternalSuppressionSeen = -1
                End If
                AddExternalSuppressionPrefix ValueText, ArgText
                ArgIndex += 2

            Case "--numeric-suffixes"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated native suffix spellings")
                Options.NumericSuffixes = NumericSuffixConfiguration(ArgText, ValueText)
                ArgIndex += 2

            Case "--numeric-suffix-ignore-macros"
                Options.NumericSuffixIgnoreMacros = -1: ArgIndex += 1

            Case "--no-numeric-suffix-ignore-macros"
                Options.NumericSuffixIgnoreMacros = 0: ArgIndex += 1

            Case "--boolean-allowed-calls"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated qualified procedure names")
                Options.BooleanAllowedCalls = ParseBooleanAllowedCalls(ArgText, ValueText)
                ArgIndex += 2

            Case "--method-static-check-empty", "--no-method-static-check-empty"
                Options.MethodStaticCheckEmpty = (LCase(ArgText) = "--method-static-check-empty")
                ArgIndex += 1

            Case "--exposed-fields-ignore-all-public", "--no-exposed-fields-ignore-all-public"
                Options.ExposedFieldsIgnoreAllPublic = (LCase(ArgText) = "--exposed-fields-ignore-all-public")
                ArgIndex += 1

            Case "--exposed-fields-ignore-public", "--no-exposed-fields-ignore-public"
                Options.ExposedFieldsIgnorePublic = (LCase(ArgText) = "--exposed-fields-ignore-public")
                ArgIndex += 1

            Case "--notes", "--notes-rgx"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "note tags or a regex")
                ValueText = PolicyOptionUtf8Value(ArgIndex + 1, ValueText)
                If LCase(ArgText) = "--notes" Then
                    Options.NoteTags = NoteValidateTags(ArgText, ValueText)
                Else
                    Options.NotesRegex = NoteValidateRegex(ArgText, ValueText)
                End If
                ArgIndex += 2

            Case "--declaration-names-strict", "--no-declaration-names-strict"
                Options.DeclarationNamesStrict = (LCase(ArgText) = "--declaration-names-strict")
                ArgIndex += 1

            Case "--declaration-names-ignore-macros", "--no-declaration-names-ignore-macros"
                Options.DeclarationNamesIgnoreMacros = (LCase(ArgText) = "--declaration-names-ignore-macros")
                ArgIndex += 1

            Case "--dummy-variable-rgx"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "dummy local regex")
                Options.DummyVariableRegex = FormalNameValidateRegex(ArgText, ValueText)
                ArgIndex += 2

            Case "--parameter-types-suppress-dummy-args", "--no-parameter-types-suppress-dummy-args"
                Options.ParameterTypesSuppressDummyArgs = (LCase(ArgText) = "--parameter-types-suppress-dummy-args")
                ArgIndex += 1

            Case "--parameter-types-ignore-fully-untyped", "--no-parameter-types-ignore-fully-untyped"
                Options.ParameterTypesIgnoreFullyUntyped = (LCase(ArgText) = "--parameter-types-ignore-fully-untyped")
                ArgIndex += 1

            Case "--parameter-types-dummy-names-rgx"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a regex (use (?:) for an empty match)")
                ValueText = PolicyOptionUtf8Value(ArgIndex + 1, ValueText)
                Options.ParameterTypesDummyNamesRegex = ParameterTypesValidateRegex(ArgText, ValueText)
                ArgIndex += 2

            Case "--override-dummy-names-rgx"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a regex")
                ValueText = PolicyOptionUtf8Value(ArgIndex + 1, ValueText)
                Options.OverrideDummyNamesRegex = FormalNameValidateRegex(ArgText, ValueText)
                ArgIndex += 2

            Case "--no-notes"
                Options.NoteTags = ""
                ArgIndex += 1

            Case "--help", "-h", "/?"
                PrintHelp
                End 0

            Case "--version", "-v"
                Print ProductName; " "; FBLINT_VERSION; _
                    " (ruleset "; FBLINT_RULESET_VERSION; _
                    ", built "; __DATE__; " "; __TIME__; ")"
                End 0

            Case "--list-rules"
                Options.ListRules = -1
                ArgIndex += 1

            Case "--list-checks"
                Options.ListChecks = -1
                ArgIndex += 1

            Case "--engine"
                Dim As String RequestedEngine = RequiredOptionValue(ArgIndex, _
                    "--engine", "lint, analyze or all")
                FblintSetEngine RequestedEngine
                ArgIndex += 2

            Case "--explain"
                Options.ExplainRule = RequiredOptionValue(ArgIndex, _
                    "--explain", "a rule ID")
                ArgIndex += 2

            Case "--format"
                ValueText = LCase(RequiredOptionValue(ArgIndex, _
                    "--format", "text, jsonl, or github"))

                If ValueText <> OUTPUT_FORMAT_TEXT AndAlso _
                   ValueText <> OUTPUT_FORMAT_JSONL AndAlso _
                   ValueText <> OUTPUT_FORMAT_GITHUB Then
                    Print "fb-linter: unknown output format "; ValueText
                    End 2
                End If

                Options.OutputFormat = ValueText
                ArgIndex += 2

            Case "--output-file"
                Options.OutputPath = RequiredOptionValue(ArgIndex, _
                    "--output-file", "a path")
                ArgIndex += 2

            Case "--csv"
                Options.CsvPath = RequiredOptionValue(ArgIndex, "--csv", _
                    "a path")
                ArgIndex += 2

            Case "--compiler"
                Options.CompilerPath = RequiredOptionValue(ArgIndex, _
                    "--compiler", "a compiler executable path")
                ArgIndex += 2

            Case "--compiler-target"
                Options.CompilerTarget = RequiredOptionValue(ArgIndex, ArgText, "a FreeBASIC target")
                ArgIndex += 2

            Case "--compiler-backend"
                Options.CompilerBackend = RequiredOptionValue(ArgIndex, ArgText, "a FreeBASIC backend")
                ArgIndex += 2

            Case "--compiler-main"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a main module name")
                If InStr(ValueText, Chr(10)) OrElse InStr(ValueText, Chr(13)) OrElse InStr(ValueText, Chr(0)) Then
                    Print "fb-linter: compiler main module must be single-line"
                    End 2
                End If
                Options.CompilerMain = ValueText
                ArgIndex += 2

            Case "--compiler-error-check"
                Options.CompilerErrorCheck = -1
                ArgIndex += 1

            Case "--compiler-prefix"
                Options.CompilerPrefix = RequiredOptionValue(ArgIndex, ArgText, "a compiler SDK prefix")
                ArgIndex += 2

            Case "--compiler-multithreaded"
                Options.CompilerMultithreaded = -1
                ArgIndex += 1

            Case "--compiler-link"
                Options.CompilerLink = -1
                ArgIndex += 1

            Case "--compiler-object", "--compiler-library", "--compiler-library-path"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a native link context value")
                If InStr(ValueText, Chr(10)) OrElse InStr(ValueText, Chr(13)) OrElse InStr(ValueText, Chr(0)) Then
                    Print "fb-linter: native link context values must be single-line"
                    End 2
                End If
                Select Case LCase(ArgText)
                Case "--compiler-object"
                    ' An absolute path cannot be interpreted as an FBC option.
                    Options.CompilerObjects += ComparablePath(ValueText) + Chr(10)
                Case "--compiler-library"
                    Options.CompilerLibraries += ValueText + Chr(10)
                Case "--compiler-library-path"
                    Options.CompilerLibraryPaths += ComparablePath(ValueText) + Chr(10)
                End Select
                Options.CompilerLink = -1
                ArgIndex += 2

            Case "--semantic-root"
                Options.SemanticRoot = RequiredOptionValue(ArgIndex, _
                    "--semantic-root", "a compilation root path")
                ArgIndex += 2

            Case "--semantic-bundle"
                Options.SemanticBundle = RequiredOptionValue(ArgIndex, _
                    "--semantic-bundle", "an FBC semantic bundle prefix")
                ArgIndex += 2

            Case "--compiler-include", "--compiler-define"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a compiler context value")
                If InStr(ValueText, Chr(10)) OrElse InStr(ValueText, Chr(13)) Then
                    Print "fb-linter: compiler context values must be single-line"
                    End 2
                End If
                If LCase(ArgText) = "--compiler-include" Then
                    Options.CompilerIncludes += ValueText + Chr(10)
                Else
                    Options.CompilerDefines += ValueText + Chr(10)
                End If
                ArgIndex += 2

            Case "--no-semantic"
                Options.SemanticAnalysis = 0
                ArgIndex += 1

            Case "--assertion-mutable-inputs-only", "--no-assertion-mutable-inputs-only"
                Options.AssertionMutableInputsOnly = (LCase(ArgText) = "--assertion-mutable-inputs-only")
                ArgIndex += 1

            Case "--check-implicit-widening-casts", "--no-check-implicit-widening-casts"
                Options.CheckImplicitWideningCasts = (LCase(ArgText) = "--check-implicit-widening-casts")
                ArgIndex += 1

            Case "--allow-modulo-comparison-to-zero"
                Options.AllowModuloComparisonToZero = -1
                ArgIndex += 1

            Case "--no-allow-modulo-comparison-to-zero"
                Options.AllowModuloComparisonToZero = 0
                ArgIndex += 1

            Case "--context-rule-cache"
                Options.ContextRuleCache = -1
                ArgIndex += 1

            Case "--no-context-rule-cache"
                Options.ContextRuleCache = 0
                ArgIndex += 1

            Case "--semantic-core-cache"
                Options.SemanticCoreCache = -1
                ArgIndex += 1

            Case "--no-semantic-core-cache"
                Options.SemanticCoreCache = 0
                ArgIndex += 1

            Case "--semantic-cache"
                Options.SemanticCachePath = RequiredOptionValue(ArgIndex, ArgText, "a semantic cache directory")
                Options.SemanticDiskCache = -1
                ArgIndex += 2

            Case "--no-semantic-cache"
                Options.SemanticDiskCache = 0
                ArgIndex += 1

            Case "--no-semantic-result-cache"
                Options.SemanticResultCache = 0
                ArgIndex += 1

            Case "--require-semantic"
                Options.RequireSemantic = -1
                ArgIndex += 1

            Case "--show-semantic"
                Options.ShowSemantic = -1
                ArgIndex += 1

            Case "--target"
                ValueText = RequiredOptionValue(ArgIndex, "--target", _
                    "a target name")
                ApplyTarget ValueText
                ArgIndex += 2

            Case "--profile"
                ValueText = RequiredOptionValue(ArgIndex, "--profile", _
                    "a profile name")
                ApplyProfile ValueText
                ArgIndex += 2

            Case "--quiet"
                Options.Quiet = -1
                ArgIndex += 1

            Case "--fix"
                Options.FixSources = -1
                ArgIndex += 1

            Case "--fix-dry-run"
                Options.FixDryRun = -1
                Options.ShowFixes = -1
                ArgIndex += 1

            Case "--show-fixes"
                Options.ShowFixes = -1
                ArgIndex += 1

            Case "--unsafe-fixes"
                Options.UnsafeFixes = -1
                ArgIndex += 1

            Case "--fix-type"
                ValueText = LCase(RequiredOptionValue(ArgIndex, _
                    "--fix-type", "all or layout"))

                If ValueText <> "all" AndAlso ValueText <> "layout" Then
                    Print "fb-linter: unsupported fix type "; ValueText
                    End 2
                End If

                Options.FixType = ValueText
                ArgIndex += 2

            Case "--select"
                ValueText = RequiredOptionValue(ArgIndex, "--select", _
                    "a comma-separated rule, prefix, or category list")

                If CliSelectSeen = 0 Then
                    SelectedRuleCount = 0
                    CliSelectSeen = -1
                End If

                AddCommaSeparatedItems SelectedRules(), SelectedRuleCount, _
                    ValueText
                ArgIndex += 2

            Case "--ignore"
                ValueText = RequiredOptionValue(ArgIndex, "--ignore", _
                    "a comma-separated rule, prefix, or category list")

                If CliIgnoreSeen = 0 Then
                    IgnoredRuleCount = 0
                    CliIgnoreSeen = -1
                End If

                AddCommaSeparatedItems IgnoredRules(), IgnoredRuleCount, _
                    ValueText
                ArgIndex += 2

            Case "--exclude"
                ValueText = RequiredOptionValue(ArgIndex, "--exclude", _
                    "a path glob")

                If CliExcludeSeen = 0 Then
                    ExcludePatternCount = 0
                    CliExcludeSeen = -1
                End If

                AddStringListItem ExcludePatterns(), ExcludePatternCount, _
                    ValueText
                ArgIndex += 2

            Case "--repeatable-include"
                ValueText = RequiredOptionValue(ArgIndex, "--repeatable-include", _
                    "a header path glob")
                If CliRepeatableIncludeSeen = 0 Then
                    RepeatableIncludePatternCount = 0
                    CliRepeatableIncludeSeen = -1
                End If
                AddStringListItem RepeatableIncludePatterns(), _
                    RepeatableIncludePatternCount, ValueText
                ArgIndex += 2

            Case "--fail-on-warning"
                Options.FailOnWarning = -1
                ArgIndex += 1

            Case "--max-warnings"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-warnings", "a non-negative integer")
                Options.MaxWarnings = ParseNonNegativeIntegerOption( _
                    "--max-warnings", ValueText)
                ArgIndex += 2

            Case "--honor-suppressions"
                Options.HonorSuppressions = -1
                Options.SuppressionOptionSeen = -1
                ArgIndex += 1

            Case "--no-suppressions"
                Options.HonorSuppressions = 0
                Options.SuppressionOptionSeen = -1
                ArgIndex += 1

            Case "--report-unused-suppressions"
                Options.ReportUnusedSuppressions = -1
                ArgIndex += 1

            Case "--config"
                Options.ConfigPath = RequiredOptionValue(ArgIndex, _
                    "--config", "a path")
                ArgIndex += 2

            Case "--no-config"
                Options.NoConfig = -1
                ArgIndex += 1

            Case "--show-settings"
                Options.ShowSettings = -1
                ArgIndex += 1

            Case "--stdin"
                Options.StdinMode = -1
                ArgIndex += 1

            Case "--stdin-filename"
                Options.StdinFilename = RequiredOptionValue(ArgIndex, _
                    "--stdin-filename", "a logical source path")
                ArgIndex += 2

            Case "--timings"
                Options.ShowTimings = -1
                ArgIndex += 1

            Case "--enable-check-profile"
                Options.CheckProfile = -1
                ArgIndex += 1

            Case "--no-semantic-call-cache"
                Options.SemanticCallCache = 0
                ArgIndex += 1

            Case "--semantic-call-cache"
                Options.SemanticCallCache = -1
                ArgIndex += 1

            Case "--jobs"
                Options.Jobs = ParsePositiveIntegerOption("--jobs", _
                    RequiredOptionValue(ArgIndex, "--jobs", "1 through 4"))
                If Options.Jobs > MAX_LINTER_JOBS Then
                    Print "fb-linter: --jobs must not exceed " + _
                        LTrim(Str(MAX_LINTER_JOBS))
                    End 2
                End If
                ArgIndex += 2

            Case "--progress"
                Options.Progress = -1
                ArgIndex += 1

            Case "--no-progress"
                Options.Progress = 0
                ArgIndex += 1

            Case "--strict-headers"
                Options.StrictHeaders = -1
                ArgIndex += 1

            Case "--strict-tabs"
                Options.StrictTabs = -1
                ArgIndex += 1

            Case "--indent-width"
                ParseIndentWidthOption ArgIndex

            Case "--expected-line-ending"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--expected-line-ending", "any, lf, crlf or cr")
                Options.ExpectedLineEnding = ParseExpectedLineEnding("--expected-line-ending", ValueText)
                ArgIndex += 2

            Case "--max-line-length"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-line-length", "a positive integer")
                Options.MaxLineLength = ParsePositiveIntegerOption( _
                    "--max-line-length", ValueText)
                ArgIndex += 2

            Case "--max-display-line-length", "--max-doc-line-length", "--line-tab-width"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a numeric line policy limit")
                Select Case LCase(ArgText)
                Case "--max-display-line-length"
                    Options.MaxDisplayLineLength = ParsePositiveIntegerOption(ArgText, ValueText)
                Case "--max-doc-line-length"
                    Options.MaxDocLineLength = ParseNonNegativeIntegerOption(ArgText, ValueText)
                Case Else
                    Options.LineTabWidth = ParsePositiveIntegerOption(ArgText, ValueText)
                    If Options.LineTabWidth > 255 Then Print "fb-linter: line-tab-width must not exceed 255": End 2
                End Select
                ArgIndex += 2

            Case "--ignore-long-lines", "--ignore-pattern-in-long-lines"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a POSIX extended regex")
                ValueText = PolicyOptionUtf8Value(ArgIndex + 1, ValueText)
                ValueText = SourceLengthCheckedPattern(ArgText, ValueText)
                If LCase(ArgText) = "--ignore-long-lines" Then Options.IgnoreLongLines = ValueText Else Options.IgnorePatternInLongLines = ValueText
                ArgIndex += 2

            Case "--line-length-task-tags"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "comma-separated task tags")
                ValueText = PolicyOptionUtf8Value(ArgIndex + 1, ValueText)
                If Len(ValueText) > 4096 OrElse InStr(ValueText, Chr(0)) > 0 Then Print "fb-linter: line-length-task-tags exceeds limit": End 2
                Options.LineLengthTaskTags = ValueText
                ArgIndex += 2

            Case "--ignore-overlong-task-comments"
                Options.IgnoreOverlongTaskComments = -1: ArgIndex += 1

            Case "--no-ignore-overlong-task-comments"
                Options.IgnoreOverlongTaskComments = 0: ArgIndex += 1

            Case "--max-routine-lines"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-routine-lines", "a positive integer")
                Options.MaxRoutineLength = ParsePositiveIntegerOption( _
                    "--max-routine-lines", ValueText)
                ArgIndex += 2

            Case "--max-module-lines"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-module-lines", "a non-negative integer")
                Options.MaxModuleLines = ParseNonNegativeIntegerOption( _
                    "--max-module-lines", ValueText)
                ArgIndex += 2

            Case "--max-instance-fields"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-instance-fields", "a non-negative integer")
                Options.MaxInstanceFields = ParseNonNegativeIntegerOption( _
                    "--max-instance-fields", ValueText)
                ArgIndex += 2

            Case "--max-ancestors"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-ancestors", "a non-negative integer")
                Options.MaxAncestors = ParseNonNegativeIntegerOption( _
                    "--max-ancestors", ValueText)
                ArgIndex += 2

            Case "--max-public-methods"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-public-methods", "a non-negative integer")
                Options.MaxPublicMethods = ParseNonNegativeIntegerOption( _
                    "--max-public-methods", ValueText)
                ArgIndex += 2

            Case "--const-literal-digits-threshold"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--const-literal-digits-threshold", "a non-negative integer")
                Options.ConstLiteralDigitsThreshold = ParseNonNegativeIntegerOption( _
                    "--const-literal-digits-threshold", ValueText)
                ArgIndex += 2

            Case "--ignored-parents"
                ValueText = RequiredOptionValue(ArgIndex, "--ignored-parents", "qualified parent names")
                Options.IgnoredParents = AncestorIgnoreList("--ignored-parents", ValueText)
                ArgIndex += 2

            Case "--banned-api"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "policy entries")
                Options.BannedApis = ParseDeniedApiList(ArgText, ValueText)
                ArgIndex += 2

            Case "--extend-banned-api"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "policy entries")
                Options.ExtendedBannedApis = ParseDeniedApiList(ArgText, ValueText)
                ArgIndex += 2

            Case "--bad-builtins"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "policy entries")
                Options.BadBuiltins = ParseBadBuiltinList(ArgText, ValueText)
                ArgIndex += 2

            Case "--required-includes"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "policy entries")
                Options.RequiredIncludes = ParseRequiredIncludes(ArgText, ValueText)
                ArgIndex += 2

            Case "--nested-include-allowlist"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "policy entries")
                Options.NestedIncludeAllowlist = ParseNestedIncludeAllowlist(ArgText, ValueText)
                ArgIndex += 2

            Case "--header-guard-extensions"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated file suffixes")
                Options.HeaderGuardExtensions = ParseHeaderExtensions(ValueText, "header-guard-extensions")
                ArgIndex += 2

            Case "--header-guard-root"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "header guard root")
                Options.HeaderGuardRoot = ParseHeaderGuardRoot(ValueText)
                ArgIndex += 2

            Case "--literal-temp-prefix", "--literal-temp-prefix-extend"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a UTF-8 literal prefix")
                LiteralSecurityAddPrefix ValueText, LCase(ArgText) = "--literal-temp-prefix-extend", -1
                ArgIndex += 2

            Case "--unused-nontrivial-include-types", "--unused-nontrivial-exclude-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated type regex patterns")
                If LCase(ArgText) = "--unused-nontrivial-include-types" Then
                    Options.UnusedNontrivialIncludeTypes = ValidateUnusedNontrivialTypes(ArgText, ValueText)
                Else
                    Options.UnusedNontrivialExcludeTypes = ValidateUnusedNontrivialTypes(ArgText, ValueText)
                End If
                ArgIndex += 2

            Case "--significant-drop-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated qualified type names")
                Options.SignificantDropTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2

            Case "--disallowed-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified named type entries")
                Options.DisallowedTypes = ParseDeniedApiList(ArgText, ValueText)
                ArgIndex += 2

            Case "--disallowed-fields", "--disallowed-methods"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified API entries")
                If LCase(ArgText) = "--disallowed-fields" Then
                    Options.DisallowedFields = ParseDeniedApiList(ArgText, ValueText)
                Else
                    Options.DisallowedMethods = ParseDeniedApiList(ArgText, ValueText)
                End If
                ArgIndex += 2

            Case "--disallowed-macros"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "global macro entries")
                Options.DisallowedMacros = ParseDeniedMacroList(ArgText, ValueText)
                ArgIndex += 2

            Case "--disallowed-temporary-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified type names")
                Options.DisallowedTemporaryTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2

            Case "--pass-by-value-size-limit"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative byte count")
                Options.PassByValueSizeLimit = ParseLargeByvalLimit(ArgText, ValueText)
                ArgIndex += 2

            Case "--trivial-copy-size-limit"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative byte count")
                Options.TrivialCopySizeLimit = ParseSmallRefLimit(ArgText, ValueText)
                ArgIndex += 2

            Case "--unhandled-self-assignment-warn-only-if-suspicious-field", _
                 "--no-unhandled-self-assignment-warn-only-if-suspicious-field"
                Options.UnhandledSelfAssignmentSuspiciousOnly = _
                    (LCase(ArgText) = "--unhandled-self-assignment-warn-only-if-suspicious-field")
                ArgIndex += 1

            Case "--suspicious-enum-strict", "--no-suspicious-enum-strict"
                Options.SuspiciousEnumStrict = (LCase(ArgText) = "--suspicious-enum-strict")
                ArgIndex += 1

            Case "--tagged-union-strict", "--no-tagged-union-strict"
                Options.TaggedUnionStrict = (LCase(ArgText) = "--tagged-union-strict")
                ArgIndex += 1

            Case "--tagged-union-counting-enum-heuristic", _
                 "--no-tagged-union-counting-enum-heuristic"
                Options.TaggedUnionCountingEnumHeuristic = _
                    (LCase(ArgText) = "--tagged-union-counting-enum-heuristic")
                ArgIndex += 1

            Case "--tagged-union-counting-prefixes"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, _
                    "semicolon-separated identifier affixes")
                Options.TaggedUnionCountingPrefixes = TaggedUnionAffixList( _
                    ArgText, ValueText)
                Options.TaggedUnionCountingPrefixesSet = -1
                ArgIndex += 2

            Case "--tagged-union-counting-suffixes"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, _
                    "semicolon-separated identifier affixes")
                Options.TaggedUnionCountingSuffixes = TaggedUnionAffixList( _
                    ArgText, ValueText)
                Options.TaggedUnionCountingSuffixesSet = -1
                ArgIndex += 2

            Case "--signed-byte-comparisons", "--no-signed-byte-comparisons"
                Options.SignedByteComparisons = (LCase(ArgText) = "--signed-byte-comparisons")
                ArgIndex += 1

            Case "--signed-byte-ignored-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "qualified typedef names")
                Options.SignedByteIgnoredTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2

            Case "--ignored-unnamed-parameter-types"
                ValueText = RequiredOptionValue(ArgIndex, "--ignored-unnamed-parameter-types", "qualified type names")
                Options.IgnoredUnnamedParameterTypes = NamedFormalTypeList("--ignored-unnamed-parameter-types", ValueText)
                ArgIndex += 2

            Case "--virtual-near-miss-distance"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--virtual-near-miss-distance", "an integer from 0 to 128")
                Options.VirtualNearMissDistance = ParseVirtualNearMissDistance( _
                    "--virtual-near-miss-distance", ValueText)
                ArgIndex += 2

            Case "--raw-memory-set-names"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical raw memory API counterparts")
                Options.RawMemorySetNames = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--raw-memory-copy-names"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical raw memory API counterparts")
                Options.RawMemoryCopyNames = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--no-suspicious-string-compare-implicit"
                Options.SuspiciousCompareImplicit = 0
                ArgIndex += 1
            Case "--suspicious-string-compare-logical-not"
                Options.SuspiciousCompareLogicalNot = -1
                ArgIndex += 1
            Case "--decimal-string-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical exact-string decimal type contracts")
                Options.DecimalStringTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--size-empty-equivalent-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical types with equivalent size/emptiness APIs")
                Options.SizeEmptyEquivalentTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--default-empty-equivalent-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical types with equivalent default-empty comparisons")
                Options.DefaultEmptyEquivalentTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--empty-string-equivalent-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical types with equivalent empty-string comparisons")
                Options.EmptyStringEquivalentTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--sign-only-compare-functions"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical sign-only comparison functions")
                Options.SignOnlyCompareFunctions = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--compare-equality-equivalent-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical types with equivalent Compare/equality APIs")
                Options.CompareEqualityEquivalentTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2

            Case "--data-subscript-equivalent-types"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical types with equivalent Data and indexing APIs")
                Options.DataSubscriptEquivalentTypes = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2

            Case "--raw-memory-compare-names"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "canonical raw memory API counterparts")
                Options.RawMemoryCompareNames = NamedFormalTypeList(ArgText, ValueText)
                ArgIndex += 2
            Case "--allowed-confusables"
                ValueText = RequiredOptionValue(ArgIndex, "--allowed-confusables", "comma-separated U+ scalar labels")
                If ConfusableAllowlist(ValueText, Options.AllowedConfusables) = 0 Then
                    Print "fb-linter: --allowed-confusables requires comma-separated U+ scalar labels."
                    End 2
                End If
                ArgIndex += 2

            Case "--override-visibility-change"
                ValueText = RequiredOptionValue(ArgIndex, "--override-visibility-change", "any, widening or narrowing")
                Options.OverrideVisibilityChange = ParseOverrideVisibilityChange("--override-visibility-change", ValueText)
                ArgIndex += 2

            Case "--override-check-destructors", "--no-override-check-destructors"
                Options.OverrideCheckDestructors = (LCase(ArgText) = "--override-check-destructors")
                ArgIndex += 1

            Case "--override-ignore-destructors", "--no-override-ignore-destructors"
                Options.OverrideIgnoreDestructors = (LCase(ArgText) = "--override-ignore-destructors")
                ArgIndex += 1

            Case "--override-check-operators", "--no-override-check-operators"
                Options.OverrideCheckOperators = (LCase(ArgText) = "--override-check-operators")
                ArgIndex += 1

            Case "--override-ignored-functions"
                ValueText = RequiredOptionValue(ArgIndex, "--override-ignored-functions", "semicolon-separated regexes")
                Options.OverrideIgnoredFunctions = ParseOverrideIgnoredFunctions("--override-ignored-functions", ValueText)
                ArgIndex += 2

            Case "--unicode-confusables"
                Options.UnicodeConfusables = -1
                ArgIndex += 1

            Case "--no-unicode-confusables"
                Options.UnicodeConfusables = 0
                ArgIndex += 1

            Case "--max-complexity"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-complexity", "a positive integer")
                Options.MaxRoutineComplexity = ParsePositiveIntegerOption( _
                    "--max-complexity", ValueText)
                ArgIndex += 2

            Case "--max-type-complexity"
                ValueText = RequiredOptionValue(ArgIndex, "--max-type-complexity", "a non-negative integer")
                Options.MaxTypeComplexity = ParseNonNegativeIntegerOption("--max-type-complexity", ValueText)
                ArgIndex += 2

            Case "--max-returns"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-returns", "a non-negative integer")
                Options.MaxReturns = ParseNonNegativeIntegerOption( _
                    "--max-returns", ValueText)
                ArgIndex += 2

            Case "--min-duplicate-statements"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative integer")
                Options.DuplicateCodeMinStatements = ParseNonNegativeIntegerOption("--min-duplicate-statements", ValueText)
                ArgIndex += 2

            Case "--max-statements"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-statements", "a non-negative integer")
                Options.MaxStatements = ParseNonNegativeIntegerOption( _
                    "--max-statements", ValueText)
                ArgIndex += 2

            Case "--max-nesting"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-nesting", "a non-negative integer")
                Options.MaxRoutineNesting = ParseNonNegativeIntegerOption( _
                    "--max-nesting", ValueText)
                ArgIndex += 2

            Case "--max-branches"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-branches", "a non-negative integer")
                Options.MaxBranches = ParseNonNegativeIntegerOption( _
                    "--max-branches", ValueText)
                ArgIndex += 2

            Case "--max-case-fanout"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-case-fanout", "a positive integer")
                Options.MaxCaseFanout = ParsePositiveIntegerOption( _
                    "--max-case-fanout", ValueText)
                ArgIndex += 2

            Case "--max-procedure-parameters"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-procedure-parameters", "a positive integer")
                Options.MaxProcedureParameters = ParsePositiveIntegerOption( _
                    "--max-procedure-parameters", ValueText)
                ArgIndex += 2

            Case "--max-procedure-locals"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-procedure-locals", "a positive integer")
                Options.MaxProcedureLocals = ParsePositiveIntegerOption( _
                    "--max-procedure-locals", ValueText)
                ArgIndex += 2

            Case "--max-arguments", "--max-positional-arguments", "--max-procedure-bindings"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative integer")
                Select Case LCase(ArgText)
                Case "--max-arguments"
                    Options.MaxArguments = ParseNonNegativeIntegerOption(ArgText, ValueText)
                Case "--max-positional-arguments"
                    Options.MaxPositionalArguments = ParseNonNegativeIntegerOption(ArgText, ValueText)
                Case "--max-procedure-bindings"
                    Options.MaxProcedureBindings = ParseNonNegativeIntegerOption(ArgText, ValueText)
                End Select
                ArgIndex += 2

            Case "--ignored-argument-names"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a POSIX extended regular expression")
                Options.IgnoredArgumentNames = ValidateIgnoredArgumentNames(ValueText)
                ArgIndex += 2

            Case "--no-ignored-argument-names"
                Options.IgnoredArgumentNames = ""
                ArgIndex += 1
            Case "--allowed-name-prefixes"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated identifiers")
                ValidateIdentifierList ArgText, ValueText
                Options.AllowedNamePrefixes = ValueText
                ArgIndex += 2
            Case "--allow-exact-name-repetitions", "--no-allow-exact-name-repetitions"
                Options.AllowExactNameRepetitions = (LCase(ArgText) = "--allow-exact-name-repetitions")
                ArgIndex += 1
            Case "--enum-variant-name-threshold"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative integer")
                Options.EnumVariantNameThreshold = ParseNonNegativeIntegerOption(ArgText, ValueText)
                ArgIndex += 2
            Case "--struct-field-name-threshold"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative integer")
                Options.StructFieldNameThreshold = ParseNonNegativeIntegerOption(ArgText, ValueText)
                ArgIndex += 2
            Case "--avoid-breaking-exported-api", "--no-avoid-breaking-exported-api"
                Options.AvoidBreakingExportedApi = (LCase(ArgText) = "--avoid-breaking-exported-api")
                ArgIndex += 1
            Case "--upper-case-acronyms-aggressive", "--no-upper-case-acronyms-aggressive"
                Options.UpperCaseAcronymsAggressive = (LCase(ArgText) = "--upper-case-acronyms-aggressive")
                ArgIndex += 1

            Case "--special-member-ignore-macros", "--no-special-member-ignore-macros"
                Options.SpecialMembersIgnoreMacros = (LCase(ArgText) = "--special-member-ignore-macros")
                ArgIndex += 1

            Case "--downcast-strict-mode", "--no-downcast-strict-mode"
                Options.DowncastStrictMode = (LCase(ArgText) = "--downcast-strict-mode")
                ArgIndex += 1

            Case "--ignore-inherited-virtual-functions", "--no-ignore-inherited-virtual-functions"
                Options.IgnoreInheritedVirtualFunctions = (LCase(ArgText) = "--ignore-inherited-virtual-functions")
                ArgIndex += 1

            Case "--max-boolean-expressions"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-boolean-expressions", "a positive integer")
                Options.MaxBooleanExpressions = ParsePositiveIntegerOption( _
                    "--max-boolean-expressions", ValueText)
                ArgIndex += 2

            Case "--max-boolean-parameters"
                ValueText = RequiredOptionValue(ArgIndex, _
                    "--max-boolean-parameters", "a non-negative integer")
                Options.MaxBooleanParameters = _
                    ParseNonNegativeIntegerOption( _
                        "--max-boolean-parameters", ValueText)
                ArgIndex += 2

            Case "--allow-magic-value-types", "--allow-magic-values", "--extend-allow-magic-values"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a JSON array")
                ValidateMagicOption ArgText, ValueText, LCase(ArgText) = "--allow-magic-value-types"
                Select Case LCase(ArgText)
                Case "--allow-magic-value-types": Options.MagicAllowedTypes = ValueText
                Case "--allow-magic-values": Options.MagicAllowedValues = ValueText
                Case "--extend-allow-magic-values": Options.MagicExtendedValues = ValueText
                End Select
                ArgIndex += 2

            Case "--max-boolean-fields", "--min-ident-chars", "--max-single-char-names", _
                 "--allowed-short-identifiers", "--disallowed-names", "--allowed-names", _
                 "--disallowed-name-patterns", "--allowed-name-patterns"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a value")
                Select Case LCase(ArgText)
                Case "--max-boolean-fields"
                    Options.MaxBooleanFields = ParseNonNegativeIntegerOption(ArgText, ValueText)
                Case "--min-ident-chars"
                    Options.MinIdentChars = ParseIdentifierThreshold(ArgText, ValueText)
                Case "--max-single-char-names"
                    Options.MaxSingleCharNames = ParseNonNegativeIntegerOption(ArgText, ValueText)
                Case "--allowed-short-identifiers"
                    ValidateShortIdentifiers ValueText
                    Options.AllowedShortIdentifiers = ValueText
                Case "--disallowed-names"
                    ValidateIdentifierList "disallowed-names", ValueText, -1
                    Options.DisallowedNames = ValueText
                Case "--allowed-names"
                    ValidateIdentifierList "allowed-names", ValueText, -1
                    Options.AllowedNames = ValueText
                Case "--disallowed-name-patterns"
                    Options.DisallowedNamePatterns = ParseOverrideIgnoredFunctions(ArgText, ValueText)
                Case "--allowed-name-patterns"
                    Options.AllowedNamePatterns = ParseOverrideIgnoredFunctions(ArgText, ValueText)
                End Select
                ArgIndex += 2

            Case "--min-ident-chars-check-overrides", "--no-min-ident-chars-check-overrides"
                Options.MinIdentCharsCheckOverrides = (LCase(ArgText) = "--min-ident-chars-check-overrides")
                ArgIndex += 1

            Case "--post-test-loop-ignore-macros", "--no-post-test-loop-ignore-macros"
                Options.PostTestLoopIgnoreMacros = (LCase(ArgText) = "--post-test-loop-ignore-macros")
                ArgIndex += 1

            Case "--trivial-select-ignore-macros", "--no-trivial-select-ignore-macros"
                Options.TrivialSelectIgnoreMacros = (LCase(ArgText) = "--trivial-select-ignore-macros")
                ArgIndex += 1

            Case "--max-cognitive-complexity"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative integer")
                Options.MaxCognitiveComplexity = ParseNonNegativeIntegerOption(ArgText, ValueText)
                ArgIndex += 2

            Case "--cognitive-complexity-ignore-macros", "--no-cognitive-complexity-ignore-macros"
                Options.CognitiveComplexityIgnoreMacros = (LCase(ArgText) = "--cognitive-complexity-ignore-macros")
                ArgIndex += 1

            Case "--anonymous-header-extensions"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated file suffixes")
                Options.AnonymousHeaderExtensions = ParseAnonymousHeaderExtensions(ValueText)
                ArgIndex += 2

            Case "--global-import-header-extensions"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "semicolon-separated file suffixes")
                Options.GlobalImportHeaderExtensions = ParseHeaderExtensions(ValueText, "global-import-header-extensions")
                ArgIndex += 2

            Case "--namespace-short-lines"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "a non-negative integer")
                Options.NamespaceShortLines = ParseNonNegativeIntegerOption(ArgText, ValueText)
                ArgIndex += 2

            Case "--namespace-comment-spaces"
                ValueText = RequiredOptionValue(ArgIndex, ArgText, "an integer from 0 to 64")
                Options.NamespaceCommentSpaces = ParseNamespaceCommentSpaces(ArgText, ValueText)
                ArgIndex += 2

            Case "--allow-omitting-namespace-comments", "--no-allow-omitting-namespace-comments"
                Options.AllowOmittingNamespaceComments = (LCase(ArgText) = "--allow-omitting-namespace-comments")
                ArgIndex += 1

            Case Else
                If ArgumentLooksLikeOption(ArgText) Then
                    Print "fb-linter: unknown option "; ArgText
                    End 2
                End If

                If PathArgumentCount > UBound(InputPaths) Then
                    ' Command-line storage grows geometrically for amortized linear collection. FB-LINTER: DISABLE-NEXT-LINE FBL523
                    ReDim Preserve InputPaths( _
                        0 To (UBound(InputPaths) * 2) + 16) As String
                End If

                InputPaths(PathArgumentCount) = ArgText
                PathArgumentCount += 1
                ArgIndex += 1
        End Select
    Loop

    If Options.Profile = "strict" And Options.SuppressionOptionSeen = 0 Then
        Options.HonorSuppressions = 0
    End If

    If Options.ListRules <> 0 Then
        PrintRuleList
        End 0
    End If

    If Options.ListChecks <> 0 Then
        PrintCheckList
        End 0
    End If

    If Len(Options.ExplainRule) <> 0 Then
        PrintRuleExplanation Options.ExplainRule
        End 0
    End If

    If Options.FixSources <> 0 AndAlso Options.FixDryRun <> 0 Then
        Print "fb-linter: --fix and --fix-dry-run cannot be used together"
        End 2
    End If

    If Options.StdinMode <> 0 Then
        If PathArgumentCount <> 0 Then
            Print "fb-linter: --stdin cannot be combined with file or directory paths"
            End 2
        End If

        If Len(Options.StdinFilename) = 0 Then
            Print "fb-linter: --stdin requires --stdin-filename"
            End 2
        End If

        If IsSupportedSource(Options.StdinFilename) = 0 Then
            Print "fb-linter: --stdin-filename must end in .bas or .bi"
            End 2
        End If

        If Options.FixSources <> 0 Then
            Print "fb-linter: --fix cannot rewrite standard input; use --fix-dry-run"
            End 2
        End If

        StdinLogicalPath = Options.StdinFilename
        AddSourcePath StdinLogicalPath
    ElseIf Len(Options.StdinFilename) <> 0 Then
        Print "fb-linter: --stdin-filename requires --stdin"
        End 2
    End If

    /'
        A read-only invocation may safely default to the current directory.
        Rewriting requires an explicit path so a bare `--fix` cannot alter an
        unexpectedly broad working tree.
    '/
    If Options.FixSources <> 0 AndAlso PathArgumentCount = 0 AndAlso _
       Options.StdinMode = 0 Then
        Print "fb-linter: --fix requires an explicit file or directory path"
        End 2
    End If

    If Options.FixDryRun <> 0 AndAlso PathArgumentCount = 0 AndAlso _
       Options.StdinMode = 0 Then
        Print "fb-linter: --fix-dry-run requires an explicit file or directory path"
        End 2
    End If

    ' Explicit typed selections require their reviewed input contract even
    ' in the lint product. Default scans remain opportunistic, and an explicit
    ' no-semantic request keeps each provider's existing source-only behavior.
    If FblintExplicitModelRequired() Then Options.RequireSemantic = -1

    If Options.Engine = "analyze" Then
        ' Stateful proofs require authoritative compiler facts. Discovery and
        ' settings above remain usable without launching a compiler.
        Options.RequireSemantic = -1
        If Options.FixSources <> 0 OrElse Options.FixDryRun <> 0 Then
            Print ProductName + ": source repairs belong to the lint engine"
            End 2
        End If
    End If

    If Options.ShowSettings <> 0 Then
        PrintEffectiveSettings
        End 0
    End If

    If Options.RequireSemantic <> 0 Then
        If Options.SemanticAnalysis = 0 OrElse Options.StdinMode <> 0 Then
            Print "fb-linter: --require-semantic requires compiler analysis of .bas files; " + _
                "it cannot be combined with --no-semantic or --stdin"
            End 2
        End If
    End If

    If Len(Options.SemanticBundle) > 0 Then
        If Options.SemanticAnalysis = 0 OrElse Options.StdinMode <> 0 Then
            Print "fb-linter: --semantic-bundle cannot be combined with --no-semantic or --stdin"
            End 2
        End If
        If Len(Options.SemanticRoot) = 0 Then
            Print "fb-linter: --semantic-bundle requires --semantic-root to identify its compilation unit"
            End 2
        End If
    End If

#If __FB_MT__ = 0
    If Options.Jobs > 1 Then
        Print "fb-linter: --jobs greater than 1 requires a linter built with FreeBASIC -mt"
        End 2
    End If
#EndIf

    For I = 0 To PathArgumentCount - 1
        CollectArgumentPath InputPaths(I)
    Next I

    If SourcePathCount = 0 Then
        If Options.StdinMode <> 0 Then
            Print "fb-linter: standard input path was excluded by configuration"
            End 2
        ElseIf PathArgumentCount <> 0 Then
            Print "fb-linter: no supported source files found in supplied path(s)"
            End 2
        End If

        CollectPath "."
    End If

    If Options.RequireSemantic <> 0 Then
        Dim As Integer HasSemanticRoot = 0
        ' An include-only scan still has a real compilation unit when the
        ' caller supplies --semantic-root. Its model must contain that input.
        If Len(Options.SemanticRoot) > 0 AndAlso FileExtensionLower(Options.SemanticRoot) = ".bas" Then _
            HasSemanticRoot = -1
        For I = 0 To SourcePathCount - 1
            If FileExtensionLower(SourcePaths(I)) = ".bas" Then
                HasSemanticRoot = -1
                Exit For
            End If
        Next I
        If HasSemanticRoot = 0 Then
            Print "fb-linter: --require-semantic needs at least one .bas root; " + _
                "standalone .bi files are not compiled"
            End 2
        End If
    End If
End Sub

' -------------------------------------------------------------------------
#Include Once "fb_linter_semantic_result_cache.bi"

' Program entry point
' -------------------------------------------------------------------------

Dim As Integer I
Dim As Integer NextSemanticIndex
Dim As Double PhaseStartedAt
Dim As String NextSemanticPath

TimingStartedAt = Timer
InitializeOptions
LoadProjectConfiguration
ParseCommandLine
TaggedUnionValidateOptions
FblintInitializeSemanticStatuses

If OpenProgressOutput() = 0 Then End 2

If StageStandardInput() = 0 Then End 2

If Options.FixSources <> 0 OrElse Options.FixDryRun <> 0 Then
    PhaseStartedAt = Timer

    For I = 0 To SourcePathCount - 1
        TraceLog "fix file: " + SourcePaths(I)
        ApplySafeSourceFixes SourcePaths(I)
        TraceLog "done fix: " + SourcePaths(I)
    Next I

    TimingFixSeconds = ElapsedTimerSeconds(PhaseStartedAt)
End If

EmitProgress "project-index", "start"
TraceLog "project index build"
PhaseStartedAt = Timer
ProjectIndexBuild
FblintScanCacheInitialize
HeaderDefinitionBeginRun
InternalLinkageBeginRun
DuplicateCodeBeginRun
TimingProjectIndexSeconds = ElapsedTimerSeconds(PhaseStartedAt)
TraceLog "project index done"
EmitProgress "project-index", "complete"

PhaseStartedAt = Timer

For I = 0 To SourcePathCount - 1
    NextSemanticPath = ""
    If Options.Jobs > 1 AndAlso Options.SemanticAnalysis <> 0 AndAlso _
       Len(Options.SemanticRoot) = 0 AndAlso _
       Len(Options.SemanticBundle) = 0 Then
        For NextSemanticIndex = I + 1 To SourcePathCount - 1
            If FileExtensionLower(SourcePaths(NextSemanticIndex)) = ".bas" Then
                NextSemanticPath = SourcePaths(NextSemanticIndex)
                Exit For
            End If
        Next NextSemanticIndex
    End If
    EmitProgress "scan", "start", I + 1, SourcePathCount, SourcePaths(I)
    TraceLog "scan file: " + SourcePaths(I)
    FblintBeginSemanticStatus I
    If HeaderDefinitionRunEnabled() OrElse InternalLinkageRunEnabled() OrElse DuplicateCodeRunEnabled() OrElse FblintScanCacheLoad(SourcePaths(I)) = 0 Then
        Dim As Integer ScanFirstFinding = FindingCount
        Dim As Integer ScanStartingErrors = OperationalErrorCount
        ScanSourceFile SourcePaths(I), NextSemanticPath
        FblintFinishSemanticStatus I
        FblintScanCacheStore SourcePaths(I), ScanFirstFinding, ScanStartingErrors
    End If
    TraceLog "done file: " + SourcePaths(I)
    EmitProgress "scan", "complete", I + 1, SourcePathCount, SourcePaths(I)
Next I

InternalLinkageFinishRun
DuplicateCodeFinishRun

TraceLog "finalize semantic prefetch"
Dim As Double FinalizeStartedAt = Timer
FblintDiscardSemanticPrefetch
TraceLog "finalize semantic prefetch ms=" + LTrim(Str(CLngInt(ElapsedTimerSeconds(FinalizeStartedAt) * 1000.0)))
TraceLog "finalize Boolean replay"
FinalizeStartedAt = Timer
FblintDiscardCompilerBooleanReplay
TraceLog "finalize Boolean replay ms=" + LTrim(Str(CLngInt(ElapsedTimerSeconds(FinalizeStartedAt) * 1000.0)))
TraceLog "finalize context findings"
FinalizeStartedAt = Timer
FblintContextRuleCacheFinishRun
TraceLog "finalize context findings ms=" + LTrim(Str(CLngInt(ElapsedTimerSeconds(FinalizeStartedAt) * 1000.0)))
TraceLog "finalize source revisions"
FinalizeStartedAt = Timer
If FblintContextSourcesFinal() = 0 Then
    RecordAnalysisFailure "fb-linter: semantic context changed while linting"
End If
If FblintScanCacheFinalAudit() = 0 Then
    RecordAnalysisFailure "fb-linter: cached semantic inputs changed while linting"
End If
TraceLog "finalize source revisions ms=" + LTrim(Str(CLngInt(ElapsedTimerSeconds(FinalizeStartedAt) * 1000.0)))
HeaderDefinitionFinishRun
TimingMainScanSeconds = ElapsedTimerSeconds(PhaseStartedAt)
TraceLog "finalize staged input"
FinalizeStartedAt = Timer
CleanupStandardInput
TraceLog "finalize staged input ms=" + LTrim(Str(CLngInt(ElapsedTimerSeconds(FinalizeStartedAt) * 1000.0)))
TraceLog "finalize context model"
FinalizeStartedAt = Timer
FblintClearContextModel
TraceLog "finalize context model ms=" + LTrim(Str(CLngInt(ElapsedTimerSeconds(FinalizeStartedAt) * 1000.0)))

EmitProgress "report", "start"
If OpenPrimaryOutput() = 0 Then End 2

TraceLog "print fixes"
PrintFixReports
FblintPrintSemanticStatuses
TraceLog "print findings"
PrintFindings
TraceLog "write csv"
If WriteCsvReport(Options.CsvPath) = 0 Then
    PrintSummary
    PrintTimings
    FblintPrintCheckProfile
    ClosePrimaryOutput
    End 2
End If
TraceLog "summary"
PrintSummary
PrintTimings
FblintPrintCheckProfile
ClosePrimaryOutput
EmitProgress "report", "complete"
EmitProgress "run", "complete"
CloseProgressOutput

If OperationalErrorCount <> 0 Then
    End 2
End If

If EffectiveFailureCount() <> 0 Then
    End 1
End If

End 0

' end of fb_linter.bas
