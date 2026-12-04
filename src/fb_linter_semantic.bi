' Project: fb-linter
' -----------------
'
' File: fb_linter_semantic.bi
'
' Purpose:
'
'     Use FreeBASIC's own compiler to build and consume a versioned semantic
'     model before the linter applies its source-level checks.
'
' Responsibilities:
'
'     - discover a compiler that supports the semantic-model option
'     - launch it with host-appropriate argument quoting and capture diagnostics
'     - retain bounded compiler-confirmed constant-conversion, parameter-mode,
'       and constness warnings
'     - index compiler-confirmed integer-division nodes on bounded source lines
'     - expose bounded built-in binary-expression spans to source-level rules
'     - validate supported model schemas, record totals, and compiler type facts
'     - validate schema-v8/v9/v12/v14/v17 source bindings and dependencies
'     - retain compiler-resolved binding use for private constants
'     - compare resolved function references with typed AST call context
'     - retain type identities with compiler-emitted lifetime operations
'     - prove a narrow set of private ByRef scalar uses from compiler AST paths
'     - retain compiler symbol attributes needed for reference-lifetime checks
'     - expose compiler binding and procedure-class facts for variadic-call checks
'     - retain opt-in compiler symbol names for nested-scope shadow checks
'     - retain bounded physical expression spans for source-accurate checks
'     - retain folded string-literal ranges across physical continuations
'     - retain separate bounded typed operator ranges for precedence checks
'     - expose compiler type identities for custom expressions
'     - relate typed AST references to scoped and module-level variable facts
'     - match schema-v4/v8/v9/v12/v14/v17 variable-reference type spellings by
'       compiler symbol ID
'     - retain structured compiler diagnostics for rejected source
'     - provide typed variable facts to rules that can use compiler semantics
'     - prove pure local numeric comparisons before duplicate-branch advice
'     - retain local approximations when semantic analysis is unavailable
'
' Resource ownership:
'
'     - compiler processes and pipe handles are closed by the launcher
'     - each source file owns temporary model/object paths until cleanup
'     - the per-file compiler-name table is reset before each analysis
'     - the optional nested-shadow name table is released between root modules
'     - procedure-local symbol indexes are rebuilt from each model's V records
'
' This file intentionally does NOT contain:
'
'     - source parsing or symbol resolution
'     - compiler AST implementation
'     - compiler installation or toolchain replacement
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.

#Ifndef FB_LINTER_SEMANTIC_BI
#Define FB_LINTER_SEMANTIC_BI

#Include Once "fb_linter_semantic_producer.bi"

' -------------------------------------------------------------------------
' Semantic-analysis state and compiler findings
' -------------------------------------------------------------------------

Const FBLINT_SEMANTIC_SCHEMA_V2 As String = "2"
Const FBLINT_SEMANTIC_SCHEMA_V3 As String = "3"
Const FBLINT_SEMANTIC_SCHEMA_V4 As String = "4"
Const FBLINT_SEMANTIC_SCHEMA_V8 As String = "8"
Const FBLINT_SEMANTIC_SCHEMA_V9 As String = "9"
Const FBLINT_SEMANTIC_SCHEMA_V12 As String = "12"
Const FBLINT_SEMANTIC_SCHEMA_V14 As String = "14"
Const FBLINT_SEMANTIC_SCHEMA_V17 As String = "17"
Const FBLINT_SEMANTIC_SCHEMA_V20 As String = "20"
Const FBLINT_SEMANTIC_SCHEMA_V27 As String = "27"

' Both versions retain completed T/F/G/U snapshots and a detail-count footer.
' This describes layout only. The complete graph prepass remains mandatory.
Function FblintSemanticSchemaHasMetadata(ByRef SchemaVersion As String) As Integer
    Return (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V20 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27)
End Function

' Schemas 8, 9, 12, 14, and 17 share the extended record layouts. Schemas 14
' and 17 append new implicit-call kinds without changing the existing records.
Function FblintSemanticSchemaUsesExtendedRecords( _
    ByRef SchemaVersion As String) As Integer
    Return (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V8 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V9 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V12 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V14 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V17 OrElse _
        FblintSemanticSchemaHasMetadata(SchemaVersion))
End Function

' FBC 1.20.4 schemas 14 and 17 retain schema-12 symbol, binding, and AST
' layouts. Later schemas must be audited before adding them to this capability.
Function FblintSemanticSchemaSupportsV12Facts( _
    ByRef SchemaVersion As String) As Integer
    Return (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V12 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V14 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V17 OrElse _
        FblintSemanticSchemaHasMetadata(SchemaVersion))
End Function

' Schemas 4, 8, 9, 12, 14, and 17 N records use AST_NODECLASS_VAR (17) for
' variable references.
Const FBLINT_SEMANTIC_NODE_CLASS_VAR As LongInt = 17
' AST classes and operators match the inspected 1.20.4 ast.bi and ast-op.bi.
' They are private compiler values, so only that producer version is trusted.
Const FBLINT_SEMANTIC_NODE_CLASS_BOP As LongInt = 3
Const FBLINT_SEMANTIC_NODE_CLASS_UOP As LongInt = 4
Const FBLINT_SEMANTIC_NODE_CLASS_CONV As LongInt = 5
Const FBLINT_SEMANTIC_NODE_CLASS_CALL As LongInt = 9
Const FBLINT_SEMANTIC_NODE_CLASS_ADDROF As LongInt = 6
Const FBLINT_SEMANTIC_NODE_CLASS_MEM As LongInt = 12
Const FBLINT_SEMANTIC_NODE_CLASS_CONST As LongInt = 16
' AST_NODECLASS_OFFSET represents a compiler-selected static storage address.
Const FBLINT_SEMANTIC_NODE_CLASS_OFFSET As LongInt = 23
' FBC 1.20.4 lowers AndAlso/OrElse to IIf nodes without a BOP code.
Const FBLINT_SEMANTIC_NODE_CLASS_IIF As LongInt = 26
' FBC symbol classes and flags are private symb.bi values, gated by the producer policy.
Const FBLINT_SEMANTIC_SYMBOL_CLASS_VAR As LongInt = 1
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CONST As LongInt = 2
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PROC As LongInt = 3
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = 4
Const FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE As LongInt = 8
Const FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM As LongInt = 9
Const FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT As LongInt = 10
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS As LongInt = 11
Const FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD As LongInt = 12
' FBC 1.20.4 symb.bi: these flags distinguish local variables and ByRef aliases.
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL As LongInt = &h00000080
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF As LongInt = &h00040000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES As LongInt = 256
Const FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_CHARS As LongInt = 65536
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF As LongInt = &h00010000
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC As LongInt = &h00004000
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL As LongInt = &h00008000
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED As LongInt = &h00000001
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC As LongInt = &h00000002
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP As LongInt = &h00001000
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT As LongInt = &h00020000
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM As LongInt = &h00080000
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN As LongInt = &h00000010
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_PUBLIC As LongInt = &h00000020
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE As LongInt = &h00000040
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT As LongInt = &h00000100
Const FBLINT_SEMANTIC_SYMBOL_ATTRIB_VIS_PRIVATE As LongInt = &h00200000
Const FBLINT_SEMANTIC_PROC_ATTRIB_RETURNBYREF As LongInt = &h00000800
Const FBLINT_SEMANTIC_PROC_ATTRIB_OVERLOADED As LongInt = &h00000001
Const FBLINT_SEMANTIC_PROC_ATTRIB_METHOD As LongInt = &h00000002
Const FBLINT_SEMANTIC_PROC_ATTRIB_CONSTRUCTOR As LongInt = &h00000004
Const FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR1 As LongInt = &h00000008
Const FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR As LongInt = &h00000010
Const FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY As LongInt = &h00000020
Const FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL As LongInt = &h00000100
Const FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT As LongInt = &h00000200
Const FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR0 As LongInt = &h00001000
Const FBLINT_SEMANTIC_DATATYPE_CONST As LongInt = &h00000200
Const FBLINT_SEMANTIC_NODE_CLASS_ASSIGN As LongInt = 2
Const FBLINT_SEMANTIC_NODE_CLASS_DEREF As LongInt = 20
' Generated type initializer trees can exceed a thousand nested AST nodes.
' Keep path retention bounded while covering those compiler-produced trees.
Const FBLINT_SEMANTIC_MAX_AST_PATH_DEPTH As LongInt = 16384
' Enum default traversal uses local worklists and keeps its smaller stack bound.
Const FBLINT_SEMANTIC_MAX_ENUM_PENDING_DEPTH As LongInt = 1024
Const FBLINT_SEMANTIC_OPERATOR_ADD As LongInt = 28
Const FBLINT_SEMANTIC_OPERATOR_SUB As LongInt = 29
Const FBLINT_SEMANTIC_OPERATOR_MUL As LongInt = 30
Const FBLINT_SEMANTIC_OPERATOR_DIV As LongInt = 31
Const FBLINT_SEMANTIC_OPERATOR_INTDIV As LongInt = 32
Const FBLINT_SEMANTIC_OPERATOR_MOD As LongInt = 33
Const FBLINT_SEMANTIC_OPERATOR_AND As LongInt = 34
Const FBLINT_SEMANTIC_OPERATOR_OR As LongInt = 35
Const FBLINT_SEMANTIC_OPERATOR_ANDALSO As LongInt = 36
Const FBLINT_SEMANTIC_OPERATOR_ORELSE As LongInt = 37
Const FBLINT_SEMANTIC_OPERATOR_XOR As LongInt = 38
Const FBLINT_SEMANTIC_OPERATOR_EQV As LongInt = 39
Const FBLINT_SEMANTIC_OPERATOR_IMP As LongInt = 40
Const FBLINT_SEMANTIC_OPERATOR_SHL As LongInt = 41
Const FBLINT_SEMANTIC_OPERATOR_SHR As LongInt = 42
Const FBLINT_SEMANTIC_OPERATOR_POW As LongInt = 43
Const FBLINT_SEMANTIC_OPERATOR_ABS As LongInt = 57
' 1.20.4 AST_OP_MEMFILL is also used for automatic local zero-initialization.
Const FBLINT_SEMANTIC_OPERATOR_MEMFILL As LongInt = 108
Const FBLINT_SEMANTIC_OPERATOR_EQ As LongInt = 45
Const FBLINT_SEMANTIC_OPERATOR_GT As LongInt = 46
Const FBLINT_SEMANTIC_OPERATOR_LT As LongInt = 47
Const FBLINT_SEMANTIC_OPERATOR_NE As LongInt = 48
Const FBLINT_SEMANTIC_OPERATOR_GE As LongInt = 49
Const FBLINT_SEMANTIC_OPERATOR_LE As LongInt = 50
Const FBLINT_SEMANTIC_CONCEPT_OPERATOR_ADD As Integer = 1
Const FBLINT_SEMANTIC_CONCEPT_OPERATOR_CONCATENATE As Integer = 2
Const FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN As Integer = 1
Const FBLINT_SEMANTIC_OPERATOR_KIND_OVERLOADED As Integer = 2
Const FBLINT_SEMANTIC_AST_CODES_VERSION As String = "1.20.4"
' FBC warning numbers are private compiler values, shared by the qualified producers.
Const FBLINT_SEMANTIC_WARNING_CONVOVERFLOW As LongInt = 25
Const FBLINT_SEMANTIC_WARNING_CONSTDISCARD As LongInt = 40
Const FBLINT_SEMANTIC_WARNING_SHIFTCOUNT As LongInt = 33
Const FBLINT_MAX_SEMANTIC_WARNING_LINE As LongInt = 10000000
Const FBLINT_MAX_SEMANTIC_OPERATOR_LINE As LongInt = 10000000
Const FBLINT_MAX_SEMANTIC_COMPILER_WARNINGS As LongInt = 100000
Const FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES As LongInt = _
    (FBLINT_MAX_SEMANTIC_WARNING_LINE \ 8) + 1
' Private FB_DATATYPE values and masks from symb.bi, shared by the qualified producers.
Const FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK As LongInt = &H1F
Const FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK As LongInt = &H1E0
Const FBLINT_SEMANTIC_FBC_DATATYPE_CONST_MASK As LongInt = &H3FE00
Const FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK As LongInt = &H80000
Const FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK As LongInt = &H01F00000
Const FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK As LongInt = &H7E040000
Const FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK As LongInt = &H80000000
Const FBLINT_SEMANTIC_FBC_DATATYPE_VOID As LongInt = 0
Const FBLINT_SEMANTIC_FBC_DATATYPE_XMMWORD As LongInt = 24
Const FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION As Integer = 5
Const FBLINT_SEMANTIC_FBC_DATATYPE_MAX_POINTER_LEVELS As Integer = 8
Const FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN As LongInt = 1
Const FBLINT_SEMANTIC_FBC_DATATYPE_ENUM As LongInt = 10
Const FBLINT_SEMANTIC_FBC_SYMBCLASS_CONST As LongInt = 2
Const FBLINT_SEMANTIC_FBC_SYMBATTRIB_LITERAL As LongInt = &H00000400
Const FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST As LongInt = &H00000800
Const FBLINT_SEMANTIC_FBC_DATATYPE_FUNCTION As LongInt = 22
Const FBLINT_SEMANTIC_FBC_DATATYPE_BYTE As LongInt = 2
Const FBLINT_SEMANTIC_FBC_DATATYPE_UBYTE As LongInt = 3
Const FBLINT_SEMANTIC_FBC_DATATYPE_SHORT As LongInt = 5
Const FBLINT_SEMANTIC_FBC_DATATYPE_USHORT As LongInt = 6
Const FBLINT_SEMANTIC_FBC_DATATYPE_INTEGER As LongInt = 8
Const FBLINT_SEMANTIC_FBC_DATATYPE_UINTEGER As LongInt = 9
Const FBLINT_SEMANTIC_FBC_DATATYPE_LONG As LongInt = 11
Const FBLINT_SEMANTIC_FBC_DATATYPE_ULONG As LongInt = 12
Const FBLINT_SEMANTIC_FBC_DATATYPE_LONGINT As LongInt = 13
Const FBLINT_SEMANTIC_FBC_DATATYPE_ULONGINT As LongInt = 14
Const FBLINT_SEMANTIC_FBC_DATATYPE_SINGLE As LongInt = 15
Const FBLINT_SEMANTIC_FBC_DATATYPE_DOUBLE As LongInt = 16
' Compact internal tags for schema-v4/v8/v9/v12 source type spellings.
Const FBLINT_SEMANTIC_TYPE_UNKNOWN As Integer = 1
Const FBLINT_SEMANTIC_TYPE_BOOLEAN As Integer = 2
Const FBLINT_SEMANTIC_TYPE_BYTE As Integer = 3
Const FBLINT_SEMANTIC_TYPE_UBYTE As Integer = 4
Const FBLINT_SEMANTIC_TYPE_SHORT As Integer = 5
Const FBLINT_SEMANTIC_TYPE_USHORT As Integer = 6
Const FBLINT_SEMANTIC_TYPE_LONG As Integer = 7
Const FBLINT_SEMANTIC_TYPE_ULONG As Integer = 8
Const FBLINT_SEMANTIC_TYPE_LONGINT As Integer = 9
Const FBLINT_SEMANTIC_TYPE_ULONGINT As Integer = 10
Const FBLINT_SEMANTIC_TYPE_SINGLE As Integer = 11
Const FBLINT_SEMANTIC_TYPE_DOUBLE As Integer = 12
Const FBLINT_SEMANTIC_TYPE_INTEGER As Integer = 13
Const FBLINT_SEMANTIC_TYPE_UINTEGER As Integer = 14
Const FBLINT_SEMANTIC_TYPE_STRING As Integer = 15
Const FBLINT_SEMANTIC_TYPE_WSTRING As Integer = 16
Const FBLINT_SEMANTIC_TYPE_ZSTRING As Integer = 17
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const FBLINT_SEMANTIC_SIGNED_MAX_BYTE As LongInt = 127
Const FBLINT_SEMANTIC_SIGNED_MAX_SHORT As LongInt = 32767
Const FBLINT_SEMANTIC_SIGNED_MAX_LONG As LongInt = 2147483647
Const FBLINT_MAX_COMPILER_OUTPUT As Integer = 4194304
Const FBLINT_MAX_SEMANTIC_PATH_DEPTH As Integer = 64
Const FBLINT_MAX_SEMANTIC_VARIABLES As Integer = 100000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS As LongInt = 100000
' Keep identity-indexed analysis aligned with the compiler's 4.5 Mi-node cap.
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 4718592
' Symbol IDs span committed modules and share the producer's model-wide cap.
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
Const FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_BINDING_REFERENCES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_DISCARDED_CALLS As LongInt = 250000
Const FBLINT_PROCESS_BUFFER_SIZE As Integer = 4096
#Ifdef __FB_DOS__
Const FBLINT_SEMANTIC_COMPILER_POINTER As String = "fblint.ptr"
#Else
Const FBLINT_SEMANTIC_COMPILER_POINTER As String = "fb_linter.compiler"
#EndIf
Const FBLINT_MAX_COMPILER_POINTER_BYTES As LongInt = 32767

Type FblintSemanticNameFinding
    LineNumber As Integer
    SymbolName As String
End Type

' Variable IDs can be reused in different procedure symbol tables. Keep AST
' type evidence on the scoped variable fact rather than the file-wide S table.
Type FblintSemanticVariableType
    ProcedureName As String
    VariableName As String
    TypeKind As String
    SymbolId As LongInt
    DataTypeId As LongInt
    SubTypeId As LongInt
    HasTypeIdentity As Integer
    NodeDataTypeId As LongInt
    NodeSubTypeId As LongInt
    HasNodeType As Integer
    NodeTypeAmbiguous As Integer
    NextSameSymbolIndexPlusOne As LongInt
End Type

' V records arrive grouped by procedure. Generations prevent an ID reused by
' the next procedure from resolving to a stale variable; globals have separate
' slots so local lookup can safely fall back to module-level symbols. A global
' AST reference can precede its V record, so its type evidence is held pending.
Type FblintSemanticVariableSymbolIndex
    LocalScopeGeneration As LongInt
    LocalHeadIndexPlusOne As LongInt
    LocalTailIndexPlusOne As LongInt
    LocalAmbiguous As Integer
    GlobalHeadIndexPlusOne As LongInt
    GlobalTailIndexPlusOne As LongInt
    GlobalAmbiguous As Integer
    GlobalNodeDataTypeId As LongInt
    GlobalNodeSubTypeId As LongInt
    GlobalHasNodeType As Integer
    GlobalNodeTypeAmbiguous As Integer
End Type

Type FblintSemanticSymbolType
    DataTypeId As LongInt
    SubTypeId As LongInt
    ClassId As LongInt
    ScopeId As LongInt
    SymbolAttributes As LongInt
    ProcedureAttributes As LongInt
    ParentSymbolId As LongInt
    ElementSizeBytes As LongInt
    LengthBytes As LongInt
    OffsetBytes As LongInt
    IsKnown As Integer
    HasCompilerAttributes As Integer
    HasLayoutFacts As Integer
    LayoutFactsAmbiguous As Integer
    HasElementSize As Integer
    ElementSizeAmbiguous As Integer
    HasImplicitLifetimeOperation As Integer
    HasDestructor As Integer
    HasSourceType As Integer
    SourceTypeCode As Integer
    SourceTypeAmbiguous As Integer
    IsReferenced As Integer
    HasProcedureBody As Integer
    HasRootBindingDeclaration As Integer
    RootBindingDeclarationAmbiguous As Integer
    RootBindingDeclarationLine As LongInt
    RootBindingDeclarationStartColumn As LongInt
    RootBindingDeclarationEndColumn As LongInt
    FirstExternalProcedureDeclarationIndexPlusOne As LongInt
    ExternalProcedureDeclarationAmbiguous As Integer
    ' This per-symbol chain selects nearby declarations without scanning all B facts.
    FirstBindingDeclarationIndexPlusOne As LongInt
    LastBindingDeclarationIndexPlusOne As LongInt
    LastProcedureLocalCountSymbolId As LongInt
    HasNonRootBindingReference As Integer
    FirstRootBindingReferenceIndexPlusOne As LongInt
    DiscardedCallCount As LongInt
    RootDiscardedCallCount As LongInt
    DiscardedCallFactsInvalid As Integer
    ByRefAstProcedureSymbolId As LongInt
    ByRefAstReferenceCount As LongInt
    ByRefAstReferenceSeen As Integer
    ByRefAstReadsOnly As Integer
    LetAstReferenceSeen As Integer
    LetAstHasOtherUse As Integer
    LetAstWriteCount As LongInt
End Type


Type FblintSemanticAstPathNode
    NodeId As LongInt
    NodeClassId As LongInt
    DataTypeId As LongInt
    EdgeKind As Integer
    OperatorKind As Integer
    OperatorCode As LongInt
    OperatorText As String
End Type

Type FblintSemanticBindingDeclaration
    SymbolId As LongInt
    LineNumber As LongInt
    StartColumn As LongInt
    EndColumn As LongInt
    NextOnLine As LongInt
    NextForSymbolIndexPlusOne As LongInt
End Type

Type FblintSemanticExternalProcedureDeclaration
    SymbolId As LongInt
    SourcePath As String
    LineNumber As LongInt
    StartColumn As LongInt
    EndColumn As LongInt
End Type


Type FblintSemanticBindingDeclarationLineBucket
    LineNumber As LongInt
    FirstDeclarationIndex As LongInt
    LastDeclarationIndex As LongInt
End Type

Type FblintSemanticBindingReference
    SymbolId As LongInt
    LineNumber As LongInt
    StartColumn As LongInt
    EndColumn As LongInt
    NextOnLine As LongInt
    NextForSymbolIndexPlusOne As LongInt
End Type

Type FblintSemanticBindingReferenceLineBucket
    LineNumber As LongInt
    FirstReferenceIndex As LongInt
    LastReferenceIndex As LongInt
End Type

Type FblintSemanticProcedureSpan
    SymbolId As LongInt
    ProcedureClassId As LongInt
    DataTypeId As LongInt
    SubTypeId As LongInt
    ProcedureName As String
    StartLine As LongInt
    EndLine As LongInt
    HeaderStartLine As LongInt
End Type

Type FblintSemanticProcedureParameterFact
    SymbolId As LongInt
    DataTypeId As LongInt
    SubTypeId As LongInt
    SymbolAttributes As LongInt
    SourceOffset As LongInt
    SourceLength As LongInt
End Type

Type FblintSemanticExpressionSpan
    LineNumber As LongInt
    StartColumn As LongInt
    EndColumn As LongInt
    NextOnLine As LongInt
    NodeClass As LongInt
    OperatorCode As LongInt
    ConceptOperatorCode As Integer
    OperatorKind As Integer
    IsBooleanExpression As Integer
    SourceTypeCode As Integer
    IsVariableReference As Integer
    SymbolId As LongInt
    DataTypeId As LongInt
    SubTypeId As LongInt
End Type

Type FblintSemanticExpressionLineBucket
    LineNumber As LongInt
    FirstSpanIndex As LongInt
    LastSpanIndex As LongInt
End Type

' Literal folding can span physical lines. Keep those ranges separate from
' the same-line expression index so existing operator queries cannot mistake
' an ending column on another line for a same-line expression boundary.
Type FblintSemanticStringLiteralSpan
    StartLine As LongInt
    StartColumn As LongInt
    EndLine As LongInt
    EndColumn As LongInt
    SymbolId As LongInt
    IsArrayInitializer As Integer
    NextOnLine As LongInt
End Type

Type FblintSemanticCompilerWarningState
    BitsetCapacity As LongInt
    WarningCount As LongInt
    IndexComplete As Integer
    IndexInvalid As Integer
End Type

' The compiler state below is process-local and reset for each source file.
Dim Shared As Integer FblintSemanticAuthoritative
Dim Shared As Integer FblintSemanticCompilerUnsupported
Dim Shared As String FblintSemanticCachedCompiler
Dim Shared As String FblintSemanticAnalyzedFile
Dim Shared As String FblintSemanticCompilerVersion
Dim Shared As String FblintSemanticSchemaVersion
Dim Shared As String FblintSemanticPendingOutput
Dim Shared As Integer FblintSemanticPrecedenceExpressionFactsComplete
' Private compiler-warning cache state belongs to this one linter process. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As FblintSemanticCompilerWarningState _
    FblintSemanticCompilerWarnings
' This bitset is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As UByte FblintSemanticCompilerWarningLines()
' This opt-in index is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As FblintSemanticCompilerWarningState _
    FblintSemanticConstDiscardWarnings
' This opt-in bitset is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As UByte FblintSemanticConstDiscardWarningLines()
Dim Shared As FblintSemanticCompilerWarningState _
    FblintSemanticShiftCountWarnings
' This bitset is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As UByte FblintSemanticShiftCountWarningLines()
' This opt-in index is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As UByte FblintSemanticIntegerDivisionNodeLines()
' This opt-in index is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As LongInt FblintSemanticIntegerDivisionNodeLineCapacity
' This opt-in index is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As Integer FblintSemanticIntegerDivisionNodeIndexInvalid
' Rule selection is fixed for the process. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As Integer FblintSemanticIntegerDivisionCaptureEnabled
' Rule selection is fixed for the process. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As Integer FblintSemanticConstWarningCaptureEnabled
Dim Shared As Integer FblintSemanticAttempted
Dim Shared As Integer FblintSemanticNameFindingsReported
Dim Shared As Integer FblintSemanticNameCount
Dim Shared As FblintSemanticNameFinding FblintSemanticNames()
Dim Shared As Integer FblintSemanticVariableCount
Dim Shared As Integer FblintSemanticVariableCapacity
Dim Shared As FblintSemanticVariableType FblintSemanticVariables()
Dim Shared As LongInt FblintSemanticVariableSymbolIndexCapacity
Dim Shared As FblintSemanticVariableSymbolIndex _
    FblintSemanticVariableSymbolIndexes()
Dim Shared As LongInt FblintSemanticVariableScopeGeneration
Dim Shared As String FblintSemanticVariableScopeName
Dim Shared As LongInt FblintSemanticSymbolTypeCapacity
Dim Shared As Integer FblintSemanticLifetimeTypeFactsInvalid
Dim Shared As Integer FblintSemanticDestructorTypeFactsInvalid
Dim Shared As Integer FblintSemanticCompilerSymbolFactCaptureEnabled
Dim Shared As Integer FblintSemanticCompilerSymbolFactsInvalid
Dim Shared As Integer FblintSemanticExternalProcedureCaptureEnabled
Dim Shared As Integer FblintSemanticExternalProcedureFactsInvalid
Dim Shared As LongInt FblintSemanticExternalProcedureDeclarationCount
Dim Shared As LongInt FblintSemanticExternalProcedureDeclarationCapacity
Dim Shared As FblintSemanticExternalProcedureDeclaration _
    FblintSemanticExternalProcedureDeclarations()
Dim Shared As Integer FblintSemanticByRefAstCaptureEnabled
Dim Shared As Integer FblintSemanticLetAstCaptureEnabled
Dim Shared As Integer FblintSemanticByRefAstFactsInvalid
Dim Shared As LongInt FblintSemanticByRefAstCurrentProcedureId
Dim Shared As LongInt FblintSemanticByRefAstPathCount
Dim Shared As LongInt FblintSemanticByRefAstPathCapacity
Dim Shared As FblintSemanticAstPathNode FblintSemanticByRefAstPath()
Dim Shared As FblintSemanticSymbolType FblintSemanticSymbolTypes()
' Rule selection is fixed for the process. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
' Opt-in names reset between modules. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-005 FBL-INC-006
' The opt-in string check needs the compiler's intrinsic Chr symbol identity.
Dim Shared As LongInt FblintSemanticBuiltinChrSymbolId
Dim Shared As Integer FblintSemanticBuiltinChrSymbolIdInvalid
' The production check uses the compiler's STOP symbol to confirm the dialect.
' Trim(..., Any ...) is checked only against FBC's resolved RTL symbols.
' fblint: disable-next-line FBL-INC-006 -- this run-local semantic state is reset before each analysis.
Dim Shared As LongInt FblintSemanticBuiltinTrimAnySymbolIds(0 To 5)
' fblint: disable-next-line FBL-INC-006 -- this validity flag is reset with the symbol IDs.
Dim Shared As Integer FblintSemanticBuiltinTrimAnySymbolIdsInvalid
Dim Shared As LongInt FblintSemanticBindingDeclarationCount
Dim Shared As LongInt FblintSemanticBindingDeclarationCapacity
Dim Shared As LongInt FblintSemanticBindingDeclarationLineIndexCapacity
Dim Shared As Integer FblintSemanticBindingDeclarationOverflow
Dim Shared As Integer FblintSemanticBindingFactsInvalid
Dim Shared As Integer FblintSemanticBindingFactsComplete
Dim Shared As FblintSemanticBindingDeclaration _
    FblintSemanticBindingDeclarations()
Dim Shared As FblintSemanticBindingDeclarationLineBucket _
    FblintSemanticBindingDeclarationLineIndex()
Dim Shared As LongInt FblintSemanticBindingReferenceCount
Dim Shared As LongInt FblintSemanticBindingReferenceCapacity
' This opt-in index is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As LongInt FblintSemanticBindingReferenceLineIndexCapacity
Dim Shared As Integer FblintSemanticBindingReferenceOverflow
Dim Shared As Integer FblintSemanticBindingReferenceInvalid
Dim Shared As Integer FblintSemanticBindingReferenceFactsComplete
' This opt-in index is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As FblintSemanticBindingReference FblintSemanticBindingReferences()
' This opt-in index is rebuilt for each analyzed root module. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As FblintSemanticBindingReferenceLineBucket _
    FblintSemanticBindingReferenceLineIndex()
' Rule selection is fixed for the process. FB-LINTER: DISABLE-NEXT-LINE FBL-INC-006
Dim Shared As Integer FblintSemanticBindingReferenceCaptureEnabled
Dim Shared As Integer FblintSemanticDiscardedFunctionResultCaptureEnabled
Dim Shared As Integer FblintSemanticDiscardedFunctionResultFactsComplete
Dim Shared As Integer FblintSemanticDiscardedFunctionResultFactsInvalid
' A source-scoped replay retains the already validated whole-program counts
' and adds only the current file's root count.
Dim Shared As Integer FblintSemanticRetainedGlobalReplay
Dim Shared As LongInt FblintSemanticProcedureSpanCount
Dim Shared As LongInt FblintSemanticProcedureSpanCapacity
Dim Shared As Integer FblintSemanticProcedureSpanOverflow
Dim Shared As Integer FblintSemanticProcedureSpanInvalid
Dim Shared As FblintSemanticProcedureSpan FblintSemanticProcedureSpans()
Dim Shared As Integer FblintSemanticBooleanTypeSeen
Dim Shared As Integer FblintSemanticBooleanTypeAmbiguous
Dim Shared As LongInt FblintSemanticBooleanDataTypeId
Dim Shared As LongInt FblintSemanticBooleanSubTypeId
Dim Shared As LongInt FblintSemanticExpressionSpanCount
Dim Shared As LongInt FblintSemanticExpressionSpanCapacity
Dim Shared As Integer FblintSemanticExpressionSpanOverflow
Dim Shared As Integer FblintSemanticExpressionSpanInvalid
Dim Shared As Integer FblintSemanticExpressionSpansComplete
Dim Shared As FblintSemanticExpressionSpan FblintSemanticExpressionSpans()
Dim Shared As LongInt FblintSemanticExpressionLineIndexCapacity
Dim Shared As FblintSemanticExpressionLineBucket _
    FblintSemanticExpressionLineIndex()
Dim Shared As Integer FblintSemanticStringLiteralCaptureEnabled
Dim Shared As Integer FblintSemanticStringLiteralSpansComplete
Dim Shared As Integer FblintSemanticStringLiteralSpanOverflow
Dim Shared As LongInt FblintSemanticStringLiteralSpanCount
Dim Shared As LongInt FblintSemanticStringLiteralSpanCapacity
Dim Shared As FblintSemanticStringLiteralSpan _
    FblintSemanticStringLiteralSpans()
Dim Shared As LongInt FblintSemanticStringLiteralLineIndexCapacity
Dim Shared As FblintSemanticExpressionLineBucket _
    FblintSemanticStringLiteralLineIndex()
Dim Shared As LongInt FblintSemanticPrecedenceExpressionSpanCount
Dim Shared As LongInt FblintSemanticPrecedenceExpressionSpanCapacity
Dim Shared As LongInt FblintSemanticPrecedenceExpressionLineIndexCapacity
Dim Shared As FblintSemanticExpressionSpan _
    FblintSemanticPrecedenceExpressionSpans()
Dim Shared As FblintSemanticExpressionLineBucket _
    FblintSemanticPrecedenceExpressionLineIndex()

Declare Function FblintTsvFieldCount(ByRef LineText As String) As Integer
Declare Function FblintTsvField(ByRef LineText As String, _
    ByVal FieldIndex As Integer) As String
Declare Function FblintParseSemanticInteger(ByRef TextIn As String, _
    ByRef ValueOut As LongInt) As Integer
Declare Function FblintParseSemanticSignedInteger(ByRef TextIn As String, _
    ByRef ValueOut As LongInt) As Integer
Declare Function FblintSemanticDecodeField(ByRef FieldText As String, _
    ByRef DecodedText As String) As Integer
Declare Sub FblintResetSemanticDiscardedFunctionResultFacts()
Declare Function FblintRememberSemanticDiscardedCallNode( _
    ByVal SymbolId As LongInt, ByVal ParentId As LongInt, _
    ByVal OwnerProcedureId As LongInt, ByRef EdgeName As String) As Integer

Function FblintSemanticSourceTypeCode(ByRef SourceType As String) As Integer
    Select Case UCase(Trim(SourceType))
    Case "BOOLEAN"
        Return FBLINT_SEMANTIC_TYPE_BOOLEAN
    Case "BYTE"
        Return FBLINT_SEMANTIC_TYPE_BYTE
    Case "UBYTE"
        Return FBLINT_SEMANTIC_TYPE_UBYTE
    Case "SHORT"
        Return FBLINT_SEMANTIC_TYPE_SHORT
    Case "USHORT"
        Return FBLINT_SEMANTIC_TYPE_USHORT
    Case "LONG"
        Return FBLINT_SEMANTIC_TYPE_LONG
    Case "ULONG"
        Return FBLINT_SEMANTIC_TYPE_ULONG
    Case "LONGINT"
        Return FBLINT_SEMANTIC_TYPE_LONGINT
    Case "ULONGINT"
        Return FBLINT_SEMANTIC_TYPE_ULONGINT
    Case "SINGLE"
        Return FBLINT_SEMANTIC_TYPE_SINGLE
    Case "DOUBLE"
        Return FBLINT_SEMANTIC_TYPE_DOUBLE
    Case "INTEGER"
        Return FBLINT_SEMANTIC_TYPE_INTEGER
    Case "UINTEGER"
        Return FBLINT_SEMANTIC_TYPE_UINTEGER
    Case "STRING"
        Return FBLINT_SEMANTIC_TYPE_STRING
    Case "WSTRING"
        Return FBLINT_SEMANTIC_TYPE_WSTRING
    Case "ZSTRING"
        Return FBLINT_SEMANTIC_TYPE_ZSTRING
    Case Else
        If Len(Trim(SourceType)) = 0 Then Return 0
        Return FBLINT_SEMANTIC_TYPE_UNKNOWN
    End Select
End Function

Function FblintSemanticCompilerNumericTypeCode( _
    ByVal DataTypeId As LongInt) As Integer

    Dim As LongInt CompilerTypeCode

    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse DataTypeId < 0 Then
        Return 0
    End If

    ' These private FB_DATATYPE values and masks are pinned to 1.20.4.
    ' Reject pointer, reference, mangling, invalid, and reserved bits before
    ' translating only the built-in scalar type code.
    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 OrElse _
       (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK) <> 0 OrElse _
       (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK) <> 0 OrElse _
       (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK) <> 0 OrElse _
       (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK) <> 0 Then
        Return 0
    End If

    CompilerTypeCode = _
        DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK
    Select Case CompilerTypeCode
    Case FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN
        Return FBLINT_SEMANTIC_TYPE_BOOLEAN
    Case FBLINT_SEMANTIC_FBC_DATATYPE_BYTE
        Return FBLINT_SEMANTIC_TYPE_BYTE
    Case FBLINT_SEMANTIC_FBC_DATATYPE_UBYTE
        Return FBLINT_SEMANTIC_TYPE_UBYTE
    Case FBLINT_SEMANTIC_FBC_DATATYPE_SHORT
        Return FBLINT_SEMANTIC_TYPE_SHORT
    Case FBLINT_SEMANTIC_FBC_DATATYPE_USHORT
        Return FBLINT_SEMANTIC_TYPE_USHORT
    Case FBLINT_SEMANTIC_FBC_DATATYPE_INTEGER
        Return FBLINT_SEMANTIC_TYPE_INTEGER
    Case FBLINT_SEMANTIC_FBC_DATATYPE_UINTEGER
        Return FBLINT_SEMANTIC_TYPE_UINTEGER
    Case FBLINT_SEMANTIC_FBC_DATATYPE_LONG
        Return FBLINT_SEMANTIC_TYPE_LONG
    Case FBLINT_SEMANTIC_FBC_DATATYPE_ULONG
        Return FBLINT_SEMANTIC_TYPE_ULONG
    Case FBLINT_SEMANTIC_FBC_DATATYPE_LONGINT
        Return FBLINT_SEMANTIC_TYPE_LONGINT
    Case FBLINT_SEMANTIC_FBC_DATATYPE_ULONGINT
        Return FBLINT_SEMANTIC_TYPE_ULONGINT
    Case FBLINT_SEMANTIC_FBC_DATATYPE_SINGLE
        Return FBLINT_SEMANTIC_TYPE_SINGLE
    Case FBLINT_SEMANTIC_FBC_DATATYPE_DOUBLE
        Return FBLINT_SEMANTIC_TYPE_DOUBLE
    End Select

    Return 0
End Function

Function FblintSemanticCompilerPointerTypeInfo( _
    ByVal DataTypeId As LongInt, _
    ByRef BaseTypeCodeOut As LongInt, _
    ByRef PointerDepthOut As Integer) As Integer

    Dim As LongInt BaseTypeCode
    Dim As LongInt PointerDepth

    BaseTypeCodeOut = -1
    PointerDepthOut = 0
    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse DataTypeId < 0 Then
        Return 0
    End If

    If (DataTypeId And _
           (FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK Or _
            FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK Or _
            FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK Or _
            FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK)) <> 0 Then
        Return 0
    End If

    BaseTypeCode = _
        DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK
    PointerDepth = _
        (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) Shr _
            FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION
    If BaseTypeCode > FBLINT_SEMANTIC_FBC_DATATYPE_XMMWORD OrElse _
       PointerDepth < 1 OrElse _
       PointerDepth > FBLINT_SEMANTIC_FBC_DATATYPE_MAX_POINTER_LEVELS Then
        Return 0
    End If

    BaseTypeCodeOut = BaseTypeCode
    PointerDepthOut = PointerDepth
    Return -1
End Function

Function FblintSemanticAnyPointerTypeKnown( _
    ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByRef IsAnyPointerOut As Integer) As Integer

    Dim As LongInt BaseTypeCode
    Dim As LongInt PointerDepth

    IsAnyPointerOut = 0
    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       DataTypeId < 0 OrElse SubTypeId < 0 Then
        Return 0
    End If

    ' FBC represents ANY PTR as a pointer to VOID. Reject unknown encodings
    ' before interpreting its private datatype and pointer-level fields.
    If (DataTypeId And _
        (FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK Or _
         FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK Or _
         FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK)) <> 0 Then
        Return 0
    End If

    BaseTypeCode = _
        DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK
    PointerDepth = _
        (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) Shr _
            FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION
    If BaseTypeCode > FBLINT_SEMANTIC_FBC_DATATYPE_XMMWORD OrElse _
       PointerDepth > FBLINT_SEMANTIC_FBC_DATATYPE_MAX_POINTER_LEVELS Then
        Return 0
    End If

    If BaseTypeCode = FBLINT_SEMANTIC_FBC_DATATYPE_VOID Then
        If SubTypeId <> 0 Then Return 0
        If PointerDepth > 0 Then IsAnyPointerOut = -1
    End If

    Return -1
End Function

Function FblintSemanticCompilerDataTypeIsProcedurePointer( _
    ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt) As Integer

    Dim As LongInt BaseTypeCode
    Dim As Integer PointerDepth

    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse SubTypeId <= 0 OrElse _
       FblintSemanticCompilerPointerTypeInfo(DataTypeId, _
           BaseTypeCode, PointerDepth) = 0 Then
        Return 0
    End If

    If BaseTypeCode <> FBLINT_SEMANTIC_FBC_DATATYPE_FUNCTION OrElse _
       PointerDepth <> 1 Then
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticIntegerTypeWidth(ByVal TypeCode As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Select Case TypeCode
    Case FBLINT_SEMANTIC_TYPE_BYTE, FBLINT_SEMANTIC_TYPE_UBYTE
        Return 8
    Case FBLINT_SEMANTIC_TYPE_SHORT, FBLINT_SEMANTIC_TYPE_USHORT
        Return 16
    Case FBLINT_SEMANTIC_TYPE_LONG, FBLINT_SEMANTIC_TYPE_ULONG
        Return 32
    Case FBLINT_SEMANTIC_TYPE_LONGINT, FBLINT_SEMANTIC_TYPE_ULONGINT
        Return 64
    Case FBLINT_SEMANTIC_TYPE_INTEGER, FBLINT_SEMANTIC_TYPE_UINTEGER
        Return TargetIntegerWidth
    End Select

    Return 0
End Function

Sub FblintResetSemanticIntegerDivisionNodeIndex()
    Erase FblintSemanticIntegerDivisionNodeLines
    FblintSemanticIntegerDivisionNodeLineCapacity = 0
    FblintSemanticIntegerDivisionNodeIndexInvalid = 0
End Sub

Sub FblintInvalidateSemanticIntegerDivisionNodeIndex()
    Erase FblintSemanticIntegerDivisionNodeLines
    FblintSemanticIntegerDivisionNodeLineCapacity = 0
    FblintSemanticIntegerDivisionNodeIndexInvalid = -1
End Sub

Function FblintRememberSemanticIntegerDivisionNodeLine( _
    ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt NewCapacity
    Dim As LongInt BitIndex

    If FblintSemanticIntegerDivisionNodeIndexInvalid <> 0 Then Return 0
    If LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_OPERATOR_LINE Then
        FblintInvalidateSemanticIntegerDivisionNodeIndex
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    If FblintSemanticIntegerDivisionNodeLineCapacity = 0 Then
        FblintSemanticIntegerDivisionNodeLineCapacity = 16
        Do While FblintSemanticIntegerDivisionNodeLineCapacity <= ByteIndex
            FblintSemanticIntegerDivisionNodeLineCapacity *= 2
        Loop
        ReDim FblintSemanticIntegerDivisionNodeLines( _
            0 To FblintSemanticIntegerDivisionNodeLineCapacity - 1) As UByte
    ElseIf ByteIndex >= _
           FblintSemanticIntegerDivisionNodeLineCapacity Then
        NewCapacity = FblintSemanticIntegerDivisionNodeLineCapacity
        Do While NewCapacity <= ByteIndex
            If NewCapacity > _
               ((FBLINT_MAX_SEMANTIC_OPERATOR_LINE \ 8) + 1) \ 2 Then
                NewCapacity = (FBLINT_MAX_SEMANTIC_OPERATOR_LINE \ 8) + 1
            Else
                NewCapacity *= 2
            End If
        Loop
        If NewCapacity <= ByteIndex Then
            FblintInvalidateSemanticIntegerDivisionNodeIndex
            Return 0
        End If
        ReDim Preserve FblintSemanticIntegerDivisionNodeLines( _
            0 To NewCapacity - 1) As UByte
        FblintSemanticIntegerDivisionNodeLineCapacity = NewCapacity
    End If

    BitIndex = LineNumber And 7
    FblintSemanticIntegerDivisionNodeLines(ByteIndex) Or= _
        CByte(1 Shl BitIndex)
    Return -1
End Function

Function FblintSemanticIntegerDivisionNodeAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt BitIndex

    If FblintSemanticIntegerDivisionCaptureEnabled = 0 OrElse _
       FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       ComparablePath(FilePath) <> _
           ComparablePath(FblintSemanticAnalyzedFile) OrElse _
       FblintSemanticIntegerDivisionNodeIndexInvalid <> 0 OrElse _
       LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_OPERATOR_LINE Then
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    If ByteIndex >= FblintSemanticIntegerDivisionNodeLineCapacity Then
        Return 0
    End If

    BitIndex = LineNumber And 7
    If (CInt(FblintSemanticIntegerDivisionNodeLines(ByteIndex)) And _
        (1 Shl BitIndex)) <> 0 Then
        Return -1
    End If

    Return 0
End Function

Function FblintCompilerIsAuthoritative() As Integer
    Return FblintSemanticAuthoritative
End Function

Function FblintEnsureSemanticSymbolTypeCapacity( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt NewUpperBound

    If SymbolId <= 0 OrElse _
       SymbolId > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypeCapacity = 0 Then
        NewUpperBound = 64
        If NewUpperBound > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
            NewUpperBound = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
        End If
        ReDim FblintSemanticSymbolTypes(0 To NewUpperBound - 1) _
            As FblintSemanticSymbolType
        FblintSemanticSymbolTypeCapacity = NewUpperBound
    ElseIf SymbolIndex >= FblintSemanticSymbolTypeCapacity Then
        NewUpperBound = FblintSemanticSymbolTypeCapacity
        Do While NewUpperBound <= SymbolIndex
            If NewUpperBound > _
               FBLINT_MAX_SEMANTIC_SYMBOL_TYPES \ 2 Then
                NewUpperBound = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
            Else
                NewUpperBound *= 2
            End If
        Loop

        If NewUpperBound <= SymbolIndex Then Return 0

        ReDim Preserve FblintSemanticSymbolTypes(0 To NewUpperBound - 1) _
            As FblintSemanticSymbolType
        FblintSemanticSymbolTypeCapacity = NewUpperBound
    End If

    Return -1
End Function


Function FblintRememberSemanticSymbolType(ByVal SymbolId As LongInt, _
    ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt) As Integer

    Dim As LongInt SymbolIndex

    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then Return 0
    SymbolIndex = SymbolId - 1

    FblintSemanticSymbolTypes(SymbolIndex).DataTypeId = DataTypeId
    FblintSemanticSymbolTypes(SymbolIndex).SubTypeId = SubTypeId
    FblintSemanticSymbolTypes(SymbolIndex).IsKnown = -1

    Return -1
End Function

Function FblintRememberSemanticSymbolCompilerAttributes( _
    ByVal SymbolId As LongInt, ByVal ClassId As LongInt, _
    ByVal ScopeId As LongInt, _
    ByVal SymbolAttributes As LongInt, _
    ByVal ProcedureAttributes As LongInt, _
    ByVal LengthBytes As LongInt, ByVal OffsetBytes As LongInt, _
    ByVal ParentSymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As Integer HasCurrentLayout

    If ScopeId < 0 OrElse ParentSymbolId < 0 Then
        FblintSemanticCompilerSymbolFactsInvalid = -1
        Return 0
    End If

    HasCurrentLayout = 0
    If LengthBytes >= 0 Then HasCurrentLayout = -1

    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then
        FblintSemanticCompilerSymbolFactsInvalid = -1
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes <> 0 Then
        If FblintSemanticSymbolTypes(SymbolIndex).ClassId <> ClassId OrElse _
           FblintSemanticSymbolTypes(SymbolIndex).ScopeId <> ScopeId OrElse _
           FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes <> _
               SymbolAttributes OrElse _
           FblintSemanticSymbolTypes(SymbolIndex).ProcedureAttributes <> _
               ProcedureAttributes OrElse _
           FblintSemanticSymbolTypes(SymbolIndex).ParentSymbolId <> _
               ParentSymbolId Then
            FblintSemanticCompilerSymbolFactsInvalid = -1
            Return 0
        End If

        If HasCurrentLayout <> 0 Then
            If FblintSemanticSymbolTypes(SymbolIndex).HasLayoutFacts = 0 OrElse _
               FblintSemanticSymbolTypes(SymbolIndex).LengthBytes <> _
                   LengthBytes OrElse _
               FblintSemanticSymbolTypes(SymbolIndex).OffsetBytes <> _
                   OffsetBytes Then
                FblintSemanticSymbolTypes(SymbolIndex).LayoutFactsAmbiguous = -1
            End If
        ElseIf FblintSemanticSymbolTypes(SymbolIndex).HasLayoutFacts <> 0 Then
            FblintSemanticSymbolTypes(SymbolIndex).LayoutFactsAmbiguous = -1
        End If

        Return -1
    End If

    FblintSemanticSymbolTypes(SymbolIndex).ClassId = ClassId
    FblintSemanticSymbolTypes(SymbolIndex).ScopeId = ScopeId
    FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes = _
        SymbolAttributes
    FblintSemanticSymbolTypes(SymbolIndex).ProcedureAttributes = _
        ProcedureAttributes
    FblintSemanticSymbolTypes(SymbolIndex).LengthBytes = LengthBytes
    FblintSemanticSymbolTypes(SymbolIndex).OffsetBytes = OffsetBytes
    FblintSemanticSymbolTypes(SymbolIndex).ParentSymbolId = ParentSymbolId
    FblintSemanticSymbolTypes(SymbolIndex).HasLayoutFacts = HasCurrentLayout
    FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = -1
    Return -1
End Function

Function FblintSemanticSymbolLayoutForId( _
    ByVal SymbolId As LongInt, ByRef ParentSymbolIdOut As LongInt, _
    ByRef LengthBytesOut As LongInt, _
    ByRef OffsetBytesOut As LongInt) As Integer

    Dim As LongInt SymbolIndex

    ParentSymbolIdOut = 0
    LengthBytesOut = 0
    OffsetBytesOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasLayoutFacts = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).LayoutFactsAmbiguous <> 0 Then
        Return 0
    End If

    ParentSymbolIdOut = _
        FblintSemanticSymbolTypes(SymbolIndex).ParentSymbolId
    LengthBytesOut = _
        FblintSemanticSymbolTypes(SymbolIndex).LengthBytes
    OffsetBytesOut = _
        FblintSemanticSymbolTypes(SymbolIndex).OffsetBytes
    Return -1
End Function

Function FblintSemanticTypeDirectMemberCounts( _
    ByVal TypeSymbolId As LongInt, ByRef FieldCountOut As LongInt, _
    ByRef OtherMemberCountOut As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt TypeIndex

    FieldCountOut = 0
    OtherMemberCountOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       TypeSymbolId <= 0 OrElse _
       TypeSymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    TypeIndex = TypeSymbolId - 1
    If FblintSemanticSymbolTypes(TypeIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(TypeIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(TypeIndex).HasLayoutFacts = 0 OrElse _
       FblintSemanticSymbolTypes(TypeIndex).LayoutFactsAmbiguous <> 0 OrElse _
       (FblintSemanticSymbolTypes(TypeIndex).ClassId <> _
            FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
        FblintSemanticSymbolTypes(TypeIndex).ClassId <> _
            FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS) Then
        Return 0
    End If

    For SymbolIndex = 0 To FblintSemanticSymbolTypeCapacity - 1
        If FblintSemanticSymbolTypes(SymbolIndex).IsKnown <> 0 AndAlso _
           FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes <> 0 AndAlso _
           FblintSemanticSymbolTypes(SymbolIndex).HasLayoutFacts <> 0 AndAlso _
           FblintSemanticSymbolTypes(SymbolIndex).ParentSymbolId = _
               TypeSymbolId Then
            If FblintSemanticSymbolTypes(SymbolIndex).ClassId = _
               FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                FieldCountOut += 1
            Else
                OtherMemberCountOut += 1
            End If
        End If
    Next SymbolIndex

    Return -1
End Function

Function FblintSemanticTypeDirectInstanceFieldCount( _
    ByVal TypeSymbolId As LongInt, _
    ByRef FieldCountOut As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt TypeIndex
    Dim As LongInt ZeroOffsetFieldCount
    Dim As Integer FieldDeclarationState

    FieldCountOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       TypeSymbolId <= 0 OrElse _
       TypeSymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    TypeIndex = TypeSymbolId - 1
    If FblintSemanticSymbolTypes(TypeIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(TypeIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(TypeIndex).HasLayoutFacts = 0 OrElse _
       FblintSemanticSymbolTypes(TypeIndex).LayoutFactsAmbiguous <> 0 OrElse _
       (FblintSemanticSymbolTypes(TypeIndex).ClassId <> _
            FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
        FblintSemanticSymbolTypes(TypeIndex).ClassId <> _
            FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS) Then
        Return 0
    End If

    For SymbolIndex = 0 To FblintSemanticSymbolTypeCapacity - 1
        If FblintSemanticSymbolTypes(SymbolIndex).IsKnown <> 0 AndAlso _
           FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes <> 0 AndAlso _
           FblintSemanticSymbolTypes(SymbolIndex).HasLayoutFacts <> 0 AndAlso _
           FblintSemanticSymbolTypes(SymbolIndex).ParentSymbolId = _
               TypeSymbolId Then
            Select Case FblintSemanticSymbolTypes(SymbolIndex).ClassId
            Case FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, _
                 FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS
                ' Nested aggregates can contain union alternatives that the
                ' current sidecar does not identify as instance fields.
                Return 0

            Case FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD
                If (FblintSemanticSymbolTypes( _
                   SymbolIndex).SymbolAttributes And _
                   FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC) = 0 Then
                    If FblintSemanticSymbolTypes( _
                       SymbolIndex).RootBindingDeclarationAmbiguous <> 0 Then
                        Return 0
                    End If
                    FieldDeclarationState = _
                        FblintSemanticSymbolTypes( _
                            SymbolIndex).HasRootBindingDeclaration
                    If FieldDeclarationState = 0 Then
                        ' FBC represents a base subobject as a zero-length
                        ' synthetic field without a source declaration.
                        If FblintSemanticSymbolTypes( _
                           SymbolIndex).LengthBytes = 0 AndAlso _
                           FblintSemanticSymbolTypes( _
                           SymbolIndex).SubTypeId > 0 Then
                            Continue For
                        End If
                        Return 0
                    End If

                    ' FBC does not export its UNIONFIELD status bit. Multiple
                    ' instance fields at byte offset zero therefore make the
                    ' layout ambiguous for a field-count design check.
                    If FblintSemanticSymbolTypes( _
                       SymbolIndex).OffsetBytes = 0 Then
                        ZeroOffsetFieldCount += 1
                        If ZeroOffsetFieldCount > 1 Then Return 0
                    End If
                    FieldCountOut += 1
                End If
            End Select
        End If
    Next SymbolIndex

    Return -1
End Function




Function FblintSemanticSymbolCompilerAttributesForId( _
    ByVal SymbolId As LongInt, ByRef ClassIdOut As LongInt, _
    ByRef SymbolAttributesOut As LongInt, _
    ByRef ProcedureAttributesOut As LongInt, _
    ByRef DataTypeIdOut As LongInt, _
    ByRef SubTypeIdOut As LongInt) As Integer

    Dim As LongInt SymbolIndex

    ClassIdOut = 0
    SymbolAttributesOut = 0
    ProcedureAttributesOut = 0
    DataTypeIdOut = 0
    SubTypeIdOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 Then
        Return 0
    End If

    ClassIdOut = FblintSemanticSymbolTypes(SymbolIndex).ClassId
    SymbolAttributesOut = _
        FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes
    ProcedureAttributesOut = _
        FblintSemanticSymbolTypes(SymbolIndex).ProcedureAttributes
    DataTypeIdOut = FblintSemanticSymbolTypes(SymbolIndex).DataTypeId
    SubTypeIdOut = FblintSemanticSymbolTypes(SymbolIndex).SubTypeId
    Return -1
End Function

Function FblintRememberSemanticProcedureBodyFact( _
    ByVal SymbolId As LongInt, ByVal HasBody As Integer) As Integer

    Dim As LongInt SymbolIndex

    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If HasBody <> 0 Then
        FblintSemanticSymbolTypes(SymbolIndex).HasProcedureBody = -1
    End If

    Return -1
End Function

Function FblintSemanticExternalProcedureHasNoBody( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex

    ' Complete extended models emit P records for procedure bodies.
    ' Included bodies are also retained, so no body fact means prototype-only.
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExternalProcedureCaptureEnabled = 0 OrElse _
       FblintSemanticExternalProcedureFactsInvalid <> 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasProcedureBody <> 0 Then
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticSymbolRootDeclarationState( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex

    ' Return -1 when declaration facts are incomplete, 0 when the compiler
    ' confirms no declaration in the root source, and 1 when one is present.
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return -1
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).RootBindingDeclarationAmbiguous <> 0 Then
        Return -1
    End If

    If FblintSemanticSymbolTypes( _
       SymbolIndex).HasRootBindingDeclaration <> 0 Then
        Return 1
    End If

    Return 0
End Function

Function FblintSemanticSymbolRootDeclarationLocation( _
    ByVal SymbolId As LongInt, ByRef LineOut As LongInt, _
    ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer

    Dim As LongInt SymbolIndex

    LineOut = 0
    StartColumnOut = 0
    EndColumnOut = 0
    If FblintSemanticSymbolRootDeclarationState(SymbolId) <> 1 Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    LineOut = FblintSemanticSymbolTypes( _
        SymbolIndex).RootBindingDeclarationLine
    StartColumnOut = FblintSemanticSymbolTypes( _
        SymbolIndex).RootBindingDeclarationStartColumn
    EndColumnOut = FblintSemanticSymbolTypes( _
        SymbolIndex).RootBindingDeclarationEndColumn
    If LineOut < 1 OrElse StartColumnOut < 0 OrElse _
       EndColumnOut <= StartColumnOut Then
        LineOut = 0
        StartColumnOut = 0
        EndColumnOut = 0
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticIncludedProcedureDeclarationState( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt DeclarationIndex

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExternalProcedureCaptureEnabled = 0 OrElse _
       FblintSemanticExternalProcedureFactsInvalid <> 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return -1
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 Then
        Return -1
    End If
    If FblintSemanticSymbolTypes(SymbolIndex).ClassId <> _
       FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        Return 0
    End If
    If FblintSemanticSymbolTypes( _
       SymbolIndex).ExternalProcedureDeclarationAmbiguous <> 0 Then
        Return -1
    End If

    DeclarationIndex = FblintSemanticSymbolTypes( _
        SymbolIndex).FirstExternalProcedureDeclarationIndexPlusOne - 1
    If DeclarationIndex < 0 Then Return 0
    If DeclarationIndex >= _
       FblintSemanticExternalProcedureDeclarationCount OrElse _
       FblintSemanticExternalProcedureDeclarations( _
           DeclarationIndex).SymbolId <> SymbolId OrElse _
       Len(FblintSemanticExternalProcedureDeclarations( _
           DeclarationIndex).SourcePath) = 0 Then
        Return -1
    End If

    Return 1
End Function

Function FblintSemanticIncludedProcedureDeclarationLocation( _
    ByVal SymbolId As LongInt, ByRef SourcePathOut As String, _
    ByRef LineOut As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer

    Dim As LongInt DeclarationIndex

    SourcePathOut = ""
    LineOut = 0
    StartColumnOut = 0
    EndColumnOut = 0
    If FblintSemanticIncludedProcedureDeclarationState(SymbolId) <> 1 Then
        Return 0
    End If

    DeclarationIndex = FblintSemanticSymbolTypes( _
        SymbolId - 1).FirstExternalProcedureDeclarationIndexPlusOne - 1
    SourcePathOut = FblintSemanticExternalProcedureDeclarations( _
        DeclarationIndex).SourcePath
    LineOut = FblintSemanticExternalProcedureDeclarations( _
        DeclarationIndex).LineNumber
    StartColumnOut = FblintSemanticExternalProcedureDeclarations( _
        DeclarationIndex).StartColumn
    EndColumnOut = FblintSemanticExternalProcedureDeclarations( _
        DeclarationIndex).EndColumn
    If Len(SourcePathOut) = 0 OrElse LineOut < 1 OrElse _
       StartColumnOut < 0 OrElse EndColumnOut <= StartColumnOut Then
        SourcePathOut = ""
        LineOut = 0
        StartColumnOut = 0
        EndColumnOut = 0
        Return 0
    End If

    Return -1
End Function

' TRUE/FALSE can be shadowed, so this accepts only FBC's global literal.
Function FblintSemanticSymbolIsGlobalBooleanLiteral( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ClassId <> _
           FBLINT_SEMANTIC_FBC_SYMBCLASS_CONST OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ScopeId <> 0 OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes And _
           (FBLINT_SEMANTIC_FBC_SYMBATTRIB_LITERAL Or _
            FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST)) <> _
           (FBLINT_SEMANTIC_FBC_SYMBATTRIB_LITERAL Or _
            FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST) OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).SubTypeId <> 0 OrElse _
       FblintSemanticCompilerNumericTypeCode( _
           FblintSemanticSymbolTypes(SymbolIndex).DataTypeId) <> _
           FBLINT_SEMANTIC_TYPE_BOOLEAN Then
        Return 0
    End If

    Return -1
End Function

Sub FblintResetSemanticByRefAstFacts()
    FblintSemanticByRefAstFactsInvalid = 0
    FblintSemanticByRefAstCurrentProcedureId = 0
    FblintSemanticByRefAstPathCount = 0
    FblintSemanticByRefAstPathCapacity = 0
    Erase FblintSemanticByRefAstPath
End Sub

Function FblintEnsureSemanticByRefAstPathCapacity( _
    ByVal RequiredCount As LongInt) As Integer

    Dim As LongInt NewCapacity

    If RequiredCount < 0 OrElse _
       RequiredCount > FBLINT_SEMANTIC_MAX_AST_PATH_DEPTH Then
        Return 0
    End If

    If RequiredCount <= FblintSemanticByRefAstPathCapacity Then Return -1

    If FblintSemanticByRefAstPathCapacity = 0 Then
        NewCapacity = 32
    Else
        NewCapacity = FblintSemanticByRefAstPathCapacity
    End If

    Do While NewCapacity < RequiredCount
        If NewCapacity >= FBLINT_SEMANTIC_MAX_AST_PATH_DEPTH \ 2 Then
            NewCapacity = FBLINT_SEMANTIC_MAX_AST_PATH_DEPTH
        Else
            NewCapacity *= 2
        End If
    Loop

    ReDim Preserve FblintSemanticByRefAstPath( _
        0 To NewCapacity - 1) As FblintSemanticAstPathNode
    FblintSemanticByRefAstPathCapacity = NewCapacity
    Return -1
End Function

Function FblintSemanticPrivateProcedureForByRefRule( _
    ByVal ProcedureSymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ProcedureAttributes

    If ProcedureSymbolId <= 0 OrElse _
       ProcedureSymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = ProcedureSymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        Return 0
    End If

    ' Public/exported and overloadable signatures have compatibility stakes.
    If (FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes And _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) = 0 OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes And _
            (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
             FBLINT_SEMANTIC_SYMBOL_ATTRIB_PUBLIC Or _
             FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) <> 0 Then
        Return 0
    End If

    ProcedureAttributes = _
        FblintSemanticSymbolTypes(SymbolIndex).ProcedureAttributes
    If (ProcedureAttributes And _
            (FBLINT_SEMANTIC_PROC_ATTRIB_OVERLOADED Or _
             FBLINT_SEMANTIC_PROC_ATTRIB_METHOD)) <> 0 Then
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticByRefAstPathReadsOnly( _
    ByVal ParameterDataTypeId As LongInt) As Integer

    Dim As LongInt I
    Dim As LongInt LastIndex
    Dim As LongInt ParameterPointerTypeId

    ' FBC lowers scalar ByRef reads to a pointer-typed VAR under DEREF.
    ' A direct pointer-typed VAR could instead be address-taking, so require
    ' the DEREF and the enclosing assignment's right-hand expression.
    If FblintSemanticByRefAstPathCount < 3 Then Return 0
    LastIndex = FblintSemanticByRefAstPathCount - 1
    ParameterPointerTypeId = ParameterDataTypeId Or _
        (1 Shl FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_POSITION)

    If FblintSemanticByRefAstPath(0).NodeClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
       FblintSemanticByRefAstPath(0).EdgeKind <> 0 OrElse _
       FblintSemanticByRefAstPath(0).OperatorText <> "assign" OrElse _
       FblintSemanticByRefAstPath(0).OperatorKind <> _
           FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
       FblintSemanticByRefAstPath(LastIndex).NodeClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       FblintSemanticByRefAstPath(LastIndex).DataTypeId <> _
           ParameterPointerTypeId OrElse _
       FblintSemanticByRefAstPath(LastIndex - 1).NodeClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_DEREF OrElse _
       FblintSemanticByRefAstPath(LastIndex - 1).DataTypeId <> _
           ParameterDataTypeId OrElse _
       FblintSemanticByRefAstPath(LastIndex).EdgeKind <> 1 OrElse _
       FblintSemanticByRefAstPath(1).EdgeKind <> 2 Then
        Return 0
    End If

    For I = 1 To LastIndex - 2
        Select Case FblintSemanticByRefAstPath(I).NodeClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP, _
             FBLINT_SEMANTIC_NODE_CLASS_UOP, _
             FBLINT_SEMANTIC_NODE_CLASS_CONV
            If FblintSemanticByRefAstPath(I).OperatorKind <> _
               FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN Then
                Return 0
            End If

        Case Else
            Return 0
        End Select
    Next I

    Return -1
End Function

Function FblintRememberSemanticByRefAstReference( _
    ByVal ParameterSymbolId As LongInt, _
    ByVal ProcedureSymbolId As LongInt, _
    ByVal IsReadOnlyUse As Integer) As Integer

    Dim As LongInt SymbolIndex

    If ParameterSymbolId <= 0 OrElse _
       ParameterSymbolId > FblintSemanticSymbolTypeCapacity OrElse _
       ProcedureSymbolId <= 0 Then
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST reference rejected identity: symbol=" + _
                Str(ParameterSymbolId) + ", procedure=" + Str(ProcedureSymbolId)
        End If
        Return 0
    End If

    SymbolIndex = ParameterSymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes And _
           FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 OrElse _
       FblintSemanticCompilerNumericTypeCode( _
           FblintSemanticSymbolTypes(SymbolIndex).DataTypeId) = 0 OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).DataTypeId And _
           FBLINT_SEMANTIC_DATATYPE_CONST) <> 0 Then
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST reference rejected symbol contract: symbol=" + _
                Str(ParameterSymbolId)
        End If
        Return 0
    End If

    If FblintSemanticSymbolTypes( _
       SymbolIndex).ByRefAstReferenceSeen = 0 Then
        FblintSemanticSymbolTypes( _
            SymbolIndex).ByRefAstProcedureSymbolId = ProcedureSymbolId
        FblintSemanticSymbolTypes( _
            SymbolIndex).ByRefAstReadsOnly = IsReadOnlyUse
        FblintSemanticSymbolTypes( _
            SymbolIndex).ByRefAstReferenceSeen = -1
    ElseIf FblintSemanticSymbolTypes( _
               SymbolIndex).ByRefAstProcedureSymbolId <> ProcedureSymbolId Then
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST reference crossed procedures: symbol=" + _
                Str(ParameterSymbolId) + ", prior=" + _
                Str(FblintSemanticSymbolTypes( _
                    SymbolIndex).ByRefAstProcedureSymbolId) + _
                ", current=" + Str(ProcedureSymbolId)
        End If
        Return 0
    ElseIf IsReadOnlyUse = 0 Then
        FblintSemanticSymbolTypes(SymbolIndex).ByRefAstReadsOnly = 0
    End If

    If FblintSemanticSymbolTypes( _
           SymbolIndex).ByRefAstReferenceCount >= _
       FBLINT_MAX_SEMANTIC_BINDING_REFERENCES Then
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST reference limit reached: symbol=" + _
                Str(ParameterSymbolId) + ", count=" + _
                Str(FblintSemanticSymbolTypes( _
                    SymbolIndex).ByRefAstReferenceCount)
        End If
        Return 0
    End If

    FblintSemanticSymbolTypes( _
        SymbolIndex).ByRefAstReferenceCount += 1
    Return -1
End Function

Sub FblintRememberSemanticLetAstUse(ByVal SymbolId As LongInt, _
    ByVal ProcedureIsValid As Integer)

    Dim As LongInt LastIndex = FblintSemanticByRefAstPathCount - 1
    Dim As Integer IsWrite
    If FblintSemanticLetAstCaptureEnabled = 0 OrElse SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then Exit Sub
    With FblintSemanticSymbolTypes(SymbolId - 1)
        If .IsKnown = 0 OrElse .HasCompilerAttributes = 0 OrElse _
           .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Exit Sub
        .LetAstReferenceSeen = -1
        If ProcedureIsValid = 0 OrElse LastIndex < 1 Then
            .LetAstHasOtherUse = -1
            Exit Sub
        End If
        ' Expanded trees include reads whose macro spelling has no physical
        ' binding range. Only a direct built-in assignment's left VAR is a
        ' proved write here. Compiler-generated clears are writes as well;
        ' ordinary address-taking and opaque calls remain uses.
        IsWrite = (FblintSemanticByRefAstPath(LastIndex).EdgeKind = 1 AndAlso _
            FblintSemanticByRefAstPath(LastIndex - 1).NodeClassId = _
                FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
            FblintSemanticByRefAstPath(LastIndex - 1).OperatorKind = _
                FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN AndAlso _
            FblintSemanticByRefAstPath(LastIndex - 1).OperatorText = "assign")
        If IsWrite = 0 Then
            ' The native backend keeps MEMFILL's destination VAR directly;
            ' the C backend wraps it in ADDROF. Both shapes write the same
            ' destination. A memory-copy source is not accepted as a write.
            IsWrite = (FblintSemanticByRefAstPath(LastIndex).EdgeKind = 1 AndAlso _
                FblintSemanticByRefAstPath(LastIndex - 1).NodeClassId = _
                    FBLINT_SEMANTIC_NODE_CLASS_MEM AndAlso _
                FblintSemanticByRefAstPath(LastIndex - 1).OperatorCode = _
                    FBLINT_SEMANTIC_OPERATOR_MEMFILL)
        End If
        If IsWrite = 0 AndAlso LastIndex >= 2 Then
            IsWrite = (FblintSemanticByRefAstPath(LastIndex).EdgeKind = 1 AndAlso _
                FblintSemanticByRefAstPath(LastIndex - 1).EdgeKind = 1 AndAlso _
                FblintSemanticByRefAstPath(LastIndex - 1).NodeClassId = _
                    FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                FblintSemanticByRefAstPath(LastIndex - 2).NodeClassId = _
                    FBLINT_SEMANTIC_NODE_CLASS_MEM AndAlso _
                FblintSemanticByRefAstPath(LastIndex - 2).OperatorCode = _
                    FBLINT_SEMANTIC_OPERATOR_MEMFILL)
        End If
        If IsWrite = 0 Then
            .LetAstHasOtherUse = -1
        ElseIf .LetAstWriteCount >= FBLINT_MAX_SEMANTIC_BINDING_REFERENCES Then
            .LetAstHasOtherUse = -1
        Else
            .LetAstWriteCount += 1
        End If
    End With
End Sub

Function FblintObserveSemanticByRefAstNode( _
    ByVal NodeId As LongInt, ByVal ParentId As LongInt, _
    ByRef EdgeText As String, ByVal NodeClassId As LongInt, _
    ByRef OperatorText As String, ByRef OperatorKindText As String, _
    ByVal DataTypeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal SourceLine As LongInt, ByRef SourcePath As String, _
    ByRef ExpectedSourcePath As String, _
    ByVal ProcedureSymbolId As LongInt, _
    ByVal ProcedureIsValid As Integer, ByVal OperatorCode As LongInt = -1) As Integer

    Dim As LongInt I
    Dim As LongInt ParentIndex
    Dim As LongInt SymbolIndex
    Dim As Integer EdgeKind
    Dim As Integer OperatorKind
    Dim As Integer IsReadOnlyUse
    Dim As String DecodedSourcePath

    ' N records are emitted in parent-first order; this bounded stack retains
    ' only the current tree path used by ByRef and LET consumers. Their
    ' individual read/write policies are separate from path retention.
    If FblintSemanticByRefAstCaptureEnabled = 0 AndAlso _
       FblintSemanticLetAstCaptureEnabled = 0 Then Return -1
    If FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       NodeId <= 0 OrElse ParentId < 0 OrElse NodeClassId < 0 OrElse _
       DataTypeId < 0 OrElse SymbolId < 0 Then
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST rejected node fields: node=" + Str(NodeId) + _
                ", parent=" + Str(ParentId) + ", edge=" + EdgeText + _
                ", class=" + Str(NodeClassId) + ", type=" + Str(DataTypeId) + _
                ", symbol=" + Str(SymbolId) + ", procedure=" + _
                Str(ProcedureSymbolId)
        End If
        FblintSemanticByRefAstFactsInvalid = -1
        Return 0
    End If

    If ProcedureSymbolId <> FblintSemanticByRefAstCurrentProcedureId Then
        FblintSemanticByRefAstCurrentProcedureId = ProcedureSymbolId
        FblintSemanticByRefAstPathCount = 0
    End If

    Select Case EdgeText
    Case "root"
        EdgeKind = 0
        FblintSemanticByRefAstPathCount = 0
    Case "left"
        EdgeKind = 1
    Case "right"
        EdgeKind = 2
    Case "copyback", "profile-begin", "profile-end"
        ' Validated schema-27 CALLs own these trees outside their l/r operands.
        ' Retain their path, but never treat deferred copyback or profiling as
        ' a scalar read-only argument use.
        EdgeKind = 3
    Case Else
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST rejected edge: node=" + Str(NodeId) + _
                ", parent=" + Str(ParentId) + ", edge=" + EdgeText + _
                ", procedure=" + Str(ProcedureSymbolId)
        End If
        FblintSemanticByRefAstFactsInvalid = -1
        Return 0
    End Select

    If EdgeKind <> 0 Then
        ParentIndex = -1
        For I = FblintSemanticByRefAstPathCount - 1 To 0 Step -1
            If FblintSemanticByRefAstPath(I).NodeId = ParentId Then
                ParentIndex = I
                Exit For
            End If
        Next I

        If ParentIndex < 0 Then
            If FblintSemanticByRefAstFactsInvalid = 0 Then
                TraceLog "ByRef AST parent missing: node=" + Str(NodeId) + _
                    ", parent=" + Str(ParentId) + ", edge=" + EdgeText + _
                    ", procedure=" + Str(ProcedureSymbolId) + ", path-count=" + _
                    Str(FblintSemanticByRefAstPathCount)
            End If
            FblintSemanticByRefAstFactsInvalid = -1
            Return 0
        End If
        FblintSemanticByRefAstPathCount = ParentIndex + 1
    End If

    If FblintEnsureSemanticByRefAstPathCapacity( _
       FblintSemanticByRefAstPathCount + 1) = 0 Then
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST path limit reached: node=" + Str(NodeId) + _
                ", required=" + Str(FblintSemanticByRefAstPathCount + 1) + _
                ", limit=" + Str(FBLINT_SEMANTIC_MAX_AST_PATH_DEPTH)
        End If
        FblintSemanticByRefAstFactsInvalid = -1
        Return 0
    End If

    Select Case OperatorKindText
    Case "builtin"
        OperatorKind = FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN
    Case "overloaded"
        OperatorKind = FBLINT_SEMANTIC_OPERATOR_KIND_OVERLOADED
    Case "none"
        OperatorKind = 0
    Case Else
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST rejected operator kind: node=" + Str(NodeId) + _
                ", kind=" + OperatorKindText
        End If
        FblintSemanticByRefAstFactsInvalid = -1
        Return 0
    End Select

    FblintSemanticByRefAstPath( _
        FblintSemanticByRefAstPathCount).NodeId = NodeId
    FblintSemanticByRefAstPath( _
        FblintSemanticByRefAstPathCount).NodeClassId = NodeClassId
    FblintSemanticByRefAstPath( _
        FblintSemanticByRefAstPathCount).DataTypeId = DataTypeId
    FblintSemanticByRefAstPath( _
        FblintSemanticByRefAstPathCount).EdgeKind = EdgeKind
    FblintSemanticByRefAstPath( _
        FblintSemanticByRefAstPathCount).OperatorKind = OperatorKind
    FblintSemanticByRefAstPath( _
        FblintSemanticByRefAstPathCount).OperatorCode = OperatorCode
    FblintSemanticByRefAstPath( _
        FblintSemanticByRefAstPathCount).OperatorText = OperatorText
    FblintSemanticByRefAstPathCount += 1

    If NodeClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        FblintRememberSemanticLetAstUse SymbolId, ProcedureIsValid
    End If
    If FblintSemanticByRefAstCaptureEnabled = 0 Then Return -1

    If NodeClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       SymbolId = 0 OrElse ProcedureIsValid = 0 OrElse _
       FblintSemanticPrivateProcedureForByRefRule( _
           ProcedureSymbolId) = 0 Then
        Return -1
    End If

    If SymbolId > FblintSemanticSymbolTypeCapacity Then Return -1
    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes And _
           FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 OrElse _
       FblintSemanticCompilerNumericTypeCode( _
           FblintSemanticSymbolTypes(SymbolIndex).DataTypeId) = 0 OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).DataTypeId And _
           FBLINT_SEMANTIC_DATATYPE_CONST) <> 0 Then
        Return -1
    End If

    IsReadOnlyUse = FblintSemanticByRefAstPathReadsOnly( _
        FblintSemanticSymbolTypes(SymbolIndex).DataTypeId)
    If SourceLine < 1 OrElse _
       FblintSemanticDecodeField(SourcePath, DecodedSourcePath) = 0 OrElse _
       ComparablePath(DecodedSourcePath) <> _
           ComparablePath(ExpectedSourcePath) Then
        IsReadOnlyUse = 0
    End If

    If FblintRememberSemanticByRefAstReference( _
       SymbolId, ProcedureSymbolId, IsReadOnlyUse) = 0 Then
        If FblintSemanticByRefAstFactsInvalid = 0 Then
            TraceLog "ByRef AST reference retention failed: symbol=" + _
                Str(SymbolId) + ", procedure=" + Str(ProcedureSymbolId) + _
                ", line=" + Str(SourceLine)
        End If
        FblintSemanticByRefAstFactsInvalid = -1
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticByRefParameterReadsOnly( _
    ByVal ProcedureSymbolId As LongInt, _
    ByVal ParameterSymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ReferenceIndexPlusOne
    Dim As LongInt ReferenceIndex
    Dim As LongInt ReferenceCount
    Dim As LongInt ProcedureClassId
    Dim As LongInt ProcedureAttributes
    Dim As LongInt ProcedureFlags
    Dim As LongInt ProcedureDataTypeId
    Dim As LongInt ProcedureSubTypeId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticByRefAstCaptureEnabled = 0 OrElse _
       FblintSemanticByRefAstFactsInvalid <> 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       FblintSemanticPrivateProcedureForByRefRule( _
           ProcedureSymbolId) = 0 OrElse _
       ParameterSymbolId <= 0 OrElse _
       ParameterSymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    If FblintSemanticSymbolCompilerAttributesForId( _
       ProcedureSymbolId, ProcedureClassId, ProcedureAttributes, _
       ProcedureFlags, ProcedureDataTypeId, ProcedureSubTypeId) = 0 Then
        Return 0
    End If

    If ProcedureClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return 0

    SymbolIndex = ParameterSymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).SymbolAttributes And _
           FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 OrElse _
       (FblintSemanticSymbolTypes(SymbolIndex).DataTypeId And _
           FBLINT_SEMANTIC_DATATYPE_CONST) <> 0 OrElse _
       FblintSemanticCompilerNumericTypeCode( _
           FblintSemanticSymbolTypes(SymbolIndex).DataTypeId) = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).ByRefAstReferenceSeen = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).ByRefAstProcedureSymbolId <> ProcedureSymbolId OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).ByRefAstReadsOnly = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).HasNonRootBindingReference <> 0 Then
        Return 0
    End If

    ReferenceIndexPlusOne = _
        FblintSemanticSymbolTypes( _
            SymbolIndex).FirstRootBindingReferenceIndexPlusOne
    Do While ReferenceIndexPlusOne <> 0
        ReferenceIndex = ReferenceIndexPlusOne - 1
        If ReferenceIndex < 0 OrElse _
           ReferenceIndex >= FblintSemanticBindingReferenceCount OrElse _
           FblintSemanticBindingReferences(ReferenceIndex).SymbolId <> _
               ParameterSymbolId Then
            Return 0
        End If

        ReferenceCount += 1
        If ReferenceCount > FblintSemanticBindingReferenceCount Then
            Return 0
        End If
        ReferenceIndexPlusOne = _
            FblintSemanticBindingReferences( _
                ReferenceIndex).NextForSymbolIndexPlusOne
    Loop

    If ReferenceCount <= 0 OrElse _
       ReferenceCount <> FblintSemanticSymbolTypes( _
           SymbolIndex).ByRefAstReferenceCount Then
        Return 0
    End If

    Return -1
End Function

Function FblintRememberSemanticSymbolElementSize( _
    ByVal SymbolId As LongInt, ByVal SizeBytes As LongInt) As Integer

    Dim As LongInt SymbolIndex

    If SizeBytes <= 0 OrElse _
       FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).HasElementSize <> 0 AndAlso _
       FblintSemanticSymbolTypes(SymbolIndex).ElementSizeBytes <> SizeBytes Then
        FblintSemanticSymbolTypes(SymbolIndex).ElementSizeBytes = 0
        FblintSemanticSymbolTypes(SymbolIndex).HasElementSize = 0
        FblintSemanticSymbolTypes(SymbolIndex).ElementSizeAmbiguous = -1
        Return 0
    End If

    If FblintSemanticSymbolTypes(SymbolIndex).ElementSizeAmbiguous <> 0 Then
        Return 0
    End If

    FblintSemanticSymbolTypes(SymbolIndex).ElementSizeBytes = SizeBytes
    FblintSemanticSymbolTypes(SymbolIndex).HasElementSize = -1
    Return -1
End Function

Function FblintRememberSemanticLifetimeType( _
    ByVal TypeSymbolId As LongInt) As Integer

    Dim As LongInt TypeIndex

    If TypeSymbolId <= 0 OrElse _
       FblintEnsureSemanticSymbolTypeCapacity(TypeSymbolId) = 0 Then
        FblintSemanticLifetimeTypeFactsInvalid = -1
        Return 0
    End If

    TypeIndex = TypeSymbolId - 1
    FblintSemanticSymbolTypes(TypeIndex).HasImplicitLifetimeOperation = -1
    Return -1
End Function

Function FblintSemanticTypeHasLifetimeOperation( _
    ByVal TypeSymbolId As LongInt) As Integer

    Dim As LongInt TypeIndex

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticLifetimeTypeFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       TypeSymbolId <= 0 OrElse _
       TypeSymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    TypeIndex = TypeSymbolId - 1
    Return FblintSemanticSymbolTypes(TypeIndex).HasImplicitLifetimeOperation
End Function

Function FblintRememberSemanticDestructorType( _
    ByVal TypeSymbolId As LongInt) As Integer

    Dim As LongInt TypeIndex

    If TypeSymbolId <= 0 OrElse _
       FblintEnsureSemanticSymbolTypeCapacity(TypeSymbolId) = 0 Then
        FblintSemanticDestructorTypeFactsInvalid = -1
        Return 0
    End If

    TypeIndex = TypeSymbolId - 1
    FblintSemanticSymbolTypes(TypeIndex).HasDestructor = -1
    Return -1
End Function

Function FblintSemanticTypeHasDestructor( _
    ByVal TypeSymbolId As LongInt) As Integer

    Dim As LongInt TypeIndex

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticDestructorTypeFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       TypeSymbolId <= 0 OrElse _
       TypeSymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    TypeIndex = TypeSymbolId - 1
    If FblintSemanticSymbolTypes(TypeIndex).IsKnown = 0 Then Return 0
    Return FblintSemanticSymbolTypes(TypeIndex).HasDestructor
End Function

Function FblintRememberSemanticSymbolSourceType( _
    ByVal SymbolId As LongInt, ByVal SourceTypeCode As Integer) As Integer

    Dim As LongInt SymbolIndex

    If SourceTypeCode = 0 Then Return 0
    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then Return 0
    SymbolIndex = SymbolId - 1

    If FblintSemanticSymbolTypes(SymbolIndex).HasSourceType = 0 Then
        FblintSemanticSymbolTypes(SymbolIndex).HasSourceType = -1
        FblintSemanticSymbolTypes(SymbolIndex).SourceTypeCode = _
            SourceTypeCode
    ElseIf FblintSemanticSymbolTypes(SymbolIndex).SourceTypeCode <> _
           SourceTypeCode Then
        FblintSemanticSymbolTypes(SymbolIndex).SourceTypeAmbiguous = -1
    End If

    Return -1
End Function

Function FblintSemanticSymbolSourceTypeCode( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex

    If SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).HasSourceType = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).SourceTypeAmbiguous <> 0 Then
        Return 0
    End If

    Return FblintSemanticSymbolTypes(SymbolIndex).SourceTypeCode
End Function

Function FblintSemanticSymbolIsFloatingType( _
    ByVal SymbolId As LongInt) As Integer

    Dim As Integer SourceTypeCode

    SourceTypeCode = FblintSemanticSymbolSourceTypeCode(SymbolId)
    If SourceTypeCode = FBLINT_SEMANTIC_TYPE_SINGLE OrElse _
       SourceTypeCode = FBLINT_SEMANTIC_TYPE_DOUBLE Then
        Return -1
    End If

    Return 0
End Function

Function FblintSemanticSymbolTypeForId(ByVal SymbolId As LongInt, _
    ByRef DataTypeIdOut As LongInt, ByRef SubTypeIdOut As LongInt) As Integer

    Dim As LongInt SymbolIndex

    DataTypeIdOut = 0
    SubTypeIdOut = 0
    If SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 Then Return 0

    DataTypeIdOut = FblintSemanticSymbolTypes(SymbolIndex).DataTypeId
    SubTypeIdOut = FblintSemanticSymbolTypes(SymbolIndex).SubTypeId
    Return -1
End Function

Function FblintSemanticSymbolElementSizeForId( _
    ByVal SymbolId As LongInt, ByRef SizeBytesOut As LongInt) As Integer

    Dim As LongInt SymbolIndex

    SizeBytesOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasElementSize = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ElementSizeAmbiguous <> 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ElementSizeBytes <= 0 Then
        Return 0
    End If

    SizeBytesOut = _
        FblintSemanticSymbolTypes(SymbolIndex).ElementSizeBytes
    Return -1
End Function

Sub FblintResetSemanticBindingDeclarations()
    FblintSemanticBindingDeclarationCount = 0
    FblintSemanticBindingDeclarationCapacity = 0
    FblintSemanticBindingDeclarationLineIndexCapacity = 0
    FblintSemanticBindingDeclarationOverflow = 0
    FblintSemanticBindingFactsInvalid = 0
    FblintSemanticBindingFactsComplete = 0
    FblintSemanticExternalProcedureDeclarationCount = 0
    FblintSemanticExternalProcedureDeclarationCapacity = 0
    FblintSemanticExternalProcedureFactsInvalid = 0
    Erase FblintSemanticBindingDeclarations
    Erase FblintSemanticBindingDeclarationLineIndex
    Erase FblintSemanticExternalProcedureDeclarations
End Sub

Sub FblintResetSemanticBindingReferences()
    FblintSemanticBindingReferenceCount = 0
    FblintSemanticBindingReferenceCapacity = 0
    FblintSemanticBindingReferenceLineIndexCapacity = 0
    FblintSemanticBindingReferenceOverflow = 0
    FblintSemanticBindingReferenceInvalid = 0
    FblintSemanticBindingReferenceFactsComplete = 0
    Erase FblintSemanticBindingReferences
    Erase FblintSemanticBindingReferenceLineIndex
End Sub

Sub FblintResetSemanticDiscardedFunctionResultFacts()
    FblintSemanticDiscardedFunctionResultCaptureEnabled = 0
    FblintSemanticDiscardedFunctionResultFactsComplete = 0
    FblintSemanticDiscardedFunctionResultFactsInvalid = 0
End Sub

Sub FblintResetSemanticBuiltinTrimAnySymbols()
    Dim As Integer I

    For I = 0 To 5
        FblintSemanticBuiltinTrimAnySymbolIds(I) = 0
    Next I
    FblintSemanticBuiltinTrimAnySymbolIdsInvalid = 0
End Sub

Function FblintSemanticIsBuiltinTrimAnySymbol( _
    ByVal SymbolId As LongInt) As Integer

    Dim As Integer I

    If SymbolId <= 0 OrElse _
       FblintSemanticBuiltinTrimAnySymbolIdsInvalid <> 0 Then
        Return 0
    End If

    For I = 0 To 5
        If FblintSemanticBuiltinTrimAnySymbolIds(I) = SymbolId Then
            Return -1
        End If
    Next I

    Return 0
End Function

Function FblintRememberSemanticDiscardedCallNode( _
    ByVal SymbolId As LongInt, ByVal ParentId As LongInt, _
    ByVal OwnerProcedureId As LongInt, ByRef EdgeName As String) As Integer

    Dim As LongInt SymbolIndex

    If FblintSemanticDiscardedFunctionResultCaptureEnabled = 0 Then
        Return -1
    End If

    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaUsesExtendedRecords( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES OrElse _
       ParentId <= 0 OrElse OwnerProcedureId <= 0 OrElse _
       (EdgeName <> "root" AndAlso EdgeName <> "left" AndAlso _
        EdgeName <> "right") Then
        FblintSemanticDiscardedFunctionResultFactsInvalid = -1
        Return -1
    End If

    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then
        FblintSemanticDiscardedFunctionResultFactsInvalid = -1
        Return -1
    End If
    SymbolIndex = SymbolId - 1

    If FblintSemanticRetainedGlobalReplay = 0 Then
        If FblintSemanticSymbolTypes(SymbolIndex).DiscardedCallCount >= _
           FBLINT_MAX_SEMANTIC_DISCARDED_CALLS Then
            FblintSemanticSymbolTypes( _
                SymbolIndex).DiscardedCallFactsInvalid = -1
            Return -1
        End If
        FblintSemanticSymbolTypes(SymbolIndex).DiscardedCallCount += 1
    End If

    If EdgeName = "root" AndAlso ParentId = OwnerProcedureId Then
        If FblintSemanticSymbolTypes( _
           SymbolIndex).RootDiscardedCallCount >= _
                FBLINT_MAX_SEMANTIC_DISCARDED_CALLS Then
            FblintSemanticSymbolTypes( _
                SymbolIndex).DiscardedCallFactsInvalid = -1
            Return -1
        End If
        FblintSemanticSymbolTypes(SymbolIndex).RootDiscardedCallCount += 1
    End If

    Return -1
End Function
Function FblintRememberSemanticSymbolReference( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex

    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then Return 0

    SymbolIndex = SymbolId - 1
    FblintSemanticSymbolTypes(SymbolIndex).IsReferenced = -1
    Return -1
End Function

Function FblintRememberSemanticRootBindingReference( _
    ByVal SymbolId As LongInt, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndLine As LongInt, _
    ByVal EndColumn As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt NewCapacity

    If FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 Then
        Return 0
    End If
    If LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndLine < LineNumber OrElse EndColumn < 0 OrElse _
       (EndLine = LineNumber AndAlso EndColumn <= StartColumn) OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE OrElse _
       FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then
        FblintSemanticBindingReferenceInvalid = -1
        Return 0
    End If

    If FblintSemanticBindingReferenceCount >= _
       FBLINT_MAX_SEMANTIC_BINDING_REFERENCES Then
        FblintSemanticBindingReferenceCount = 0
        FblintSemanticBindingReferenceCapacity = 0
        FblintSemanticBindingReferenceOverflow = -1
        Erase FblintSemanticBindingReferences
        Return 0
    End If

    If FblintSemanticBindingReferenceCapacity = 0 Then
        NewCapacity = 64
        ReDim FblintSemanticBindingReferences(0 To NewCapacity - 1) _
            As FblintSemanticBindingReference
        FblintSemanticBindingReferenceCapacity = NewCapacity
    ElseIf FblintSemanticBindingReferenceCount >= _
           FblintSemanticBindingReferenceCapacity Then
        If FblintSemanticBindingReferenceCapacity > _
           FBLINT_MAX_SEMANTIC_BINDING_REFERENCES \ 2 Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_REFERENCES
        Else
            NewCapacity = FblintSemanticBindingReferenceCapacity * 2
        End If
        If NewCapacity > FBLINT_MAX_SEMANTIC_BINDING_REFERENCES Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_REFERENCES
        End If
        ReDim Preserve FblintSemanticBindingReferences( _
            0 To NewCapacity - 1) As FblintSemanticBindingReference
        FblintSemanticBindingReferenceCapacity = NewCapacity
    End If

    SymbolIndex = SymbolId - 1
    FblintSemanticBindingReferences( _
        FblintSemanticBindingReferenceCount).SymbolId = SymbolId
    FblintSemanticBindingReferences( _
        FblintSemanticBindingReferenceCount).LineNumber = LineNumber
    If EndLine = LineNumber Then
        FblintSemanticBindingReferences( _
            FblintSemanticBindingReferenceCount).StartColumn = StartColumn
        FblintSemanticBindingReferences( _
            FblintSemanticBindingReferenceCount).EndColumn = EndColumn
    Else
        ' Multi-line references still count for procedure-use analysis, but
        ' they are not exact single-line identifier ranges for source rules.
        FblintSemanticBindingReferences( _
            FblintSemanticBindingReferenceCount).StartColumn = -1
        FblintSemanticBindingReferences( _
            FblintSemanticBindingReferenceCount).EndColumn = -1
    End If
    FblintSemanticBindingReferences( _
        FblintSemanticBindingReferenceCount).NextOnLine = -1
    FblintSemanticBindingReferences( _
        FblintSemanticBindingReferenceCount).NextForSymbolIndexPlusOne = _
            FblintSemanticSymbolTypes( _
                SymbolIndex).FirstRootBindingReferenceIndexPlusOne
    FblintSemanticSymbolTypes( _
        SymbolIndex).FirstRootBindingReferenceIndexPlusOne = _
            FblintSemanticBindingReferenceCount + 1
    FblintSemanticBindingReferenceCount += 1

    Return -1
End Function

Function FblintSemanticMarkNonRootBindingReference( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex

    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then
        FblintSemanticBindingReferenceInvalid = -1
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    FblintSemanticSymbolTypes( _
        SymbolIndex).HasNonRootBindingReference = -1
    Return -1
End Function

Function FblintRememberSemanticBindingDeclaration( _
    ByVal SymbolId As LongInt, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt NewCapacity
    Dim As LongInt DeclarationIndexPlusOne
    Dim As LongInt DeclarationIndex
    Dim As LongInt NewDeclarationIndex

    If LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn OrElse EndColumn > 2147483647 Then
        Return 0
    End If

    If FblintEnsureSemanticSymbolTypeCapacity(SymbolId) = 0 Then Return 0
    SymbolIndex = SymbolId - 1

    DeclarationIndexPlusOne = FblintSemanticSymbolTypes( _
        SymbolIndex).FirstBindingDeclarationIndexPlusOne
    Do While DeclarationIndexPlusOne <> 0
        DeclarationIndex = DeclarationIndexPlusOne - 1
        If DeclarationIndex < 0 OrElse _
           DeclarationIndex >= FblintSemanticBindingDeclarationCount OrElse _
           FblintSemanticBindingDeclarations(DeclarationIndex).SymbolId <> _
               SymbolId Then
            FblintSemanticBindingFactsInvalid = -1
            Return 0
        End If

        If FblintSemanticBindingDeclarations( _
               DeclarationIndex).LineNumber = LineNumber AndAlso _
           FblintSemanticBindingDeclarations( _
               DeclarationIndex).StartColumn = StartColumn AndAlso _
           FblintSemanticBindingDeclarations( _
               DeclarationIndex).EndColumn = EndColumn Then
            Return -1
        End If

        DeclarationIndexPlusOne = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextForSymbolIndexPlusOne
    Loop

    If FblintSemanticSymbolTypes( _
       SymbolIndex).HasRootBindingDeclaration <> 0 Then
        FblintSemanticSymbolTypes( _
            SymbolIndex).RootBindingDeclarationAmbiguous = -1
    End If

    If FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 Then
        Return 0
    End If

    If FblintSemanticBindingDeclarationCount >= _
       FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS Then
        FblintSemanticBindingDeclarationOverflow = -1
        FblintSemanticBindingDeclarationCount = 0
        FblintSemanticBindingDeclarationCapacity = 0
        Erase FblintSemanticBindingDeclarations
        Return 0
    End If

    If FblintSemanticBindingDeclarationCapacity = 0 Then
        NewCapacity = 64
        If NewCapacity > FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS
        End If
        ReDim FblintSemanticBindingDeclarations(0 To NewCapacity - 1) _
            As FblintSemanticBindingDeclaration
        FblintSemanticBindingDeclarationCapacity = NewCapacity
    ElseIf FblintSemanticBindingDeclarationCount >= _
           FblintSemanticBindingDeclarationCapacity Then
        If FblintSemanticBindingDeclarationCapacity > _
           FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS \ 2 Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS
        Else
            NewCapacity = FblintSemanticBindingDeclarationCapacity * 2
        End If
        If NewCapacity > FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS
        End If
        ReDim Preserve FblintSemanticBindingDeclarations( _
            0 To NewCapacity - 1) As FblintSemanticBindingDeclaration
        FblintSemanticBindingDeclarationCapacity = NewCapacity
    End If

    NewDeclarationIndex = FblintSemanticBindingDeclarationCount
    FblintSemanticBindingDeclarations( _
        NewDeclarationIndex).SymbolId = SymbolId
    FblintSemanticBindingDeclarations( _
        NewDeclarationIndex).LineNumber = LineNumber
    FblintSemanticBindingDeclarations( _
        NewDeclarationIndex).StartColumn = StartColumn
    FblintSemanticBindingDeclarations( _
        NewDeclarationIndex).EndColumn = EndColumn
    FblintSemanticBindingDeclarations( _
        NewDeclarationIndex).NextOnLine = -1
    FblintSemanticBindingDeclarations( _
        NewDeclarationIndex).NextForSymbolIndexPlusOne = 0

    If FblintSemanticSymbolTypes( _
       SymbolIndex).FirstBindingDeclarationIndexPlusOne = 0 Then
        FblintSemanticSymbolTypes( _
            SymbolIndex).FirstBindingDeclarationIndexPlusOne = _
                NewDeclarationIndex + 1
    Else
        DeclarationIndex = FblintSemanticSymbolTypes( _
            SymbolIndex).LastBindingDeclarationIndexPlusOne - 1
        If DeclarationIndex < 0 OrElse _
           DeclarationIndex >= FblintSemanticBindingDeclarationCount OrElse _
           FblintSemanticBindingDeclarations(DeclarationIndex).SymbolId <> _
               SymbolId Then
            FblintSemanticBindingFactsInvalid = -1
            Return 0
        End If
        FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextForSymbolIndexPlusOne = _
                NewDeclarationIndex + 1
    End If

    FblintSemanticSymbolTypes( _
        SymbolIndex).LastBindingDeclarationIndexPlusOne = _
            NewDeclarationIndex + 1
    FblintSemanticBindingDeclarationCount += 1

    If FblintSemanticSymbolTypes( _
       SymbolIndex).HasRootBindingDeclaration = 0 Then
        FblintSemanticSymbolTypes( _
            SymbolIndex).HasRootBindingDeclaration = -1
        FblintSemanticSymbolTypes( _
            SymbolIndex).RootBindingDeclarationLine = LineNumber
        FblintSemanticSymbolTypes( _
            SymbolIndex).RootBindingDeclarationStartColumn = StartColumn
        FblintSemanticSymbolTypes( _
            SymbolIndex).RootBindingDeclarationEndColumn = EndColumn
    End If

    Return -1
End Function

Function FblintRememberSemanticExternalProcedureDeclaration( _
    ByVal SymbolId As LongInt, ByRef SourcePath As String, _
    ByVal LineNumber As LongInt, ByVal StartColumn As LongInt, _
    ByVal EndColumn As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ExistingIndex
    Dim As LongInt NewCapacity
    Dim As LongInt NewDeclarationIndex

    If Len(SourcePath) = 0 OrElse LineNumber < 1 OrElse _
       StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
       EndColumn > 2147483647 OrElse SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        FblintSemanticExternalProcedureFactsInvalid = -1
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasCompilerAttributes = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).ClassId <> _
           FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
        FblintSemanticExternalProcedureFactsInvalid = -1
        Return 0
    End If

    If FblintSemanticSymbolTypes( _
       SymbolIndex).FirstExternalProcedureDeclarationIndexPlusOne <> 0 Then
        ExistingIndex = FblintSemanticSymbolTypes( _
            SymbolIndex).FirstExternalProcedureDeclarationIndexPlusOne - 1
        If ExistingIndex < 0 OrElse _
           ExistingIndex >= FblintSemanticExternalProcedureDeclarationCount OrElse _
           FblintSemanticExternalProcedureDeclarations( _
               ExistingIndex).SymbolId <> SymbolId Then
            FblintSemanticExternalProcedureFactsInvalid = -1
            Return 0
        End If

        If ComparablePath(FblintSemanticExternalProcedureDeclarations( _
           ExistingIndex).SourcePath) = ComparablePath(SourcePath) AndAlso _
           FblintSemanticExternalProcedureDeclarations( _
               ExistingIndex).LineNumber = LineNumber AndAlso _
           FblintSemanticExternalProcedureDeclarations( _
               ExistingIndex).StartColumn = StartColumn AndAlso _
           FblintSemanticExternalProcedureDeclarations( _
               ExistingIndex).EndColumn = EndColumn Then
            Return -1
        End If

        FblintSemanticSymbolTypes( _
            SymbolIndex).ExternalProcedureDeclarationAmbiguous = -1
        Return -1
    End If

    If FblintSemanticExternalProcedureFactsInvalid <> 0 Then Return 0
    If FblintSemanticExternalProcedureDeclarationCount >= _
       FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS Then
        FblintSemanticExternalProcedureFactsInvalid = -1
        FblintSemanticExternalProcedureDeclarationCount = 0
        FblintSemanticExternalProcedureDeclarationCapacity = 0
        Erase FblintSemanticExternalProcedureDeclarations
        Return 0
    End If

    If FblintSemanticExternalProcedureDeclarationCapacity = 0 Then
        NewCapacity = 32
        If NewCapacity > FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS
        End If
        ReDim FblintSemanticExternalProcedureDeclarations( _
            0 To NewCapacity - 1) As FblintSemanticExternalProcedureDeclaration
        FblintSemanticExternalProcedureDeclarationCapacity = NewCapacity
    ElseIf FblintSemanticExternalProcedureDeclarationCount >= _
           FblintSemanticExternalProcedureDeclarationCapacity Then
        If FblintSemanticExternalProcedureDeclarationCapacity > _
           FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS \ 2 Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS
        Else
            NewCapacity = _
                FblintSemanticExternalProcedureDeclarationCapacity * 2
        End If
        If NewCapacity > FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_BINDING_DECLARATIONS
        End If
        ReDim Preserve FblintSemanticExternalProcedureDeclarations( _
            0 To NewCapacity - 1) As FblintSemanticExternalProcedureDeclaration
        FblintSemanticExternalProcedureDeclarationCapacity = NewCapacity
    End If

    NewDeclarationIndex = FblintSemanticExternalProcedureDeclarationCount
    FblintSemanticExternalProcedureDeclarations( _
        NewDeclarationIndex).SymbolId = SymbolId
    FblintSemanticExternalProcedureDeclarations( _
        NewDeclarationIndex).SourcePath = SourcePath
    FblintSemanticExternalProcedureDeclarations( _
        NewDeclarationIndex).LineNumber = LineNumber
    FblintSemanticExternalProcedureDeclarations( _
        NewDeclarationIndex).StartColumn = StartColumn
    FblintSemanticExternalProcedureDeclarations( _
        NewDeclarationIndex).EndColumn = EndColumn
    FblintSemanticSymbolTypes( _
        SymbolIndex).FirstExternalProcedureDeclarationIndexPlusOne = _
            NewDeclarationIndex + 1
    FblintSemanticExternalProcedureDeclarationCount += 1

    Return -1
End Function

Function FblintSemanticLatestBindingDeclarationLine( _
    ByVal SymbolId As LongInt, ByVal BeforeOrAtLine As LongInt) As LongInt

    Dim As LongInt SymbolIndex
    Dim As LongInt DeclarationIndexPlusOne
    Dim As LongInt DeclarationIndex
    Dim As LongInt LatestLine

    If SymbolId <= 0 OrElse BeforeOrAtLine < 1 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 Then
        Return -1
    End If

    SymbolIndex = SymbolId - 1
    DeclarationIndexPlusOne = FblintSemanticSymbolTypes( _
        SymbolIndex).FirstBindingDeclarationIndexPlusOne

    Do While DeclarationIndexPlusOne <> 0
        DeclarationIndex = DeclarationIndexPlusOne - 1
        If DeclarationIndex < 0 OrElse _
           DeclarationIndex >= FblintSemanticBindingDeclarationCount OrElse _
           FblintSemanticBindingDeclarations(DeclarationIndex).SymbolId <> _
               SymbolId Then
            Return -1
        End If

        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).LineNumber <= BeforeOrAtLine Then
            If FblintSemanticBindingDeclarations( _
               DeclarationIndex).LineNumber > LatestLine Then
                LatestLine = FblintSemanticBindingDeclarations( _
                    DeclarationIndex).LineNumber
            ElseIf FblintSemanticBindingDeclarations( _
                       DeclarationIndex).LineNumber = LatestLine Then
                Return -1
            End If
        End If

        DeclarationIndexPlusOne = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextForSymbolIndexPlusOne
    Loop

    Return LatestLine
End Function

Function FblintBuildSemanticBindingDeclarationLineIndex() As Integer
    Dim As LongInt I
    Dim As LongInt NewCapacity
    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    FblintSemanticBindingDeclarationLineIndexCapacity = 0
    Erase FblintSemanticBindingDeclarationLineIndex
    If FblintSemanticBindingDeclarationCount = 0 Then Return -1

    NewCapacity = 16
    Do While NewCapacity < FblintSemanticBindingDeclarationCount * 2
        NewCapacity *= 2
    Loop
    ReDim FblintSemanticBindingDeclarationLineIndex( _
        0 To NewCapacity - 1) As FblintSemanticBindingDeclarationLineBucket
    FblintSemanticBindingDeclarationLineIndexCapacity = NewCapacity

    For I = 0 To FblintSemanticBindingDeclarationCount - 1
        BucketIndex = FblintSemanticBindingDeclarations(I).LineNumber Mod _
            FblintSemanticBindingDeclarationLineIndexCapacity
        ProbeCount = 0

        Do While FblintSemanticBindingDeclarationLineIndex( _
            BucketIndex).LineNumber <> 0 AndAlso _
            FblintSemanticBindingDeclarationLineIndex( _
                BucketIndex).LineNumber <> _
                    FblintSemanticBindingDeclarations(I).LineNumber
            BucketIndex += 1
            If BucketIndex >= FblintSemanticBindingDeclarationLineIndexCapacity Then
                BucketIndex = 0
            End If
            ProbeCount += 1
            If ProbeCount >= _
               FblintSemanticBindingDeclarationLineIndexCapacity Then
                FblintSemanticBindingDeclarationLineIndexCapacity = 0
                Erase FblintSemanticBindingDeclarationLineIndex
                Return 0
            End If
        Loop

        ' Full-table probe failure erases the index and returns above. FB-LINTER: DISABLE-NEXT-LINE FBL522 REASON: this access is reachable only when the index remains allocated.
        If FblintSemanticBindingDeclarationLineIndex( _
           BucketIndex).LineNumber = 0 Then
            FblintSemanticBindingDeclarationLineIndex( _
                BucketIndex).LineNumber = _
                    FblintSemanticBindingDeclarations(I).LineNumber
            FblintSemanticBindingDeclarationLineIndex( _
                BucketIndex).FirstDeclarationIndex = I
            FblintSemanticBindingDeclarationLineIndex( _
                BucketIndex).LastDeclarationIndex = I
        Else
            FblintSemanticBindingDeclarations( _
                FblintSemanticBindingDeclarationLineIndex( _
                    BucketIndex).LastDeclarationIndex).NextOnLine = I
            FblintSemanticBindingDeclarationLineIndex( _
                BucketIndex).LastDeclarationIndex = I
        End If
    Next I

    Return -1
End Function

Function FblintSemanticBindingDeclarationHead( _
    ByVal LineNumber As LongInt) As LongInt

    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    If LineNumber < 1 OrElse _
       FblintSemanticBindingDeclarationLineIndexCapacity = 0 Then
        Return -1
    End If

    BucketIndex = LineNumber Mod _
        FblintSemanticBindingDeclarationLineIndexCapacity
    ProbeCount = 0

    Do While ProbeCount < _
             FblintSemanticBindingDeclarationLineIndexCapacity
        If FblintSemanticBindingDeclarationLineIndex( _
           BucketIndex).LineNumber = 0 Then
            Return -1
        End If
        If FblintSemanticBindingDeclarationLineIndex( _
           BucketIndex).LineNumber = LineNumber Then
            Return FblintSemanticBindingDeclarationLineIndex( _
                BucketIndex).FirstDeclarationIndex
        End If

        BucketIndex += 1
        If BucketIndex >= FblintSemanticBindingDeclarationLineIndexCapacity Then
            BucketIndex = 0
        End If
        ProbeCount += 1
    Loop

    Return -1
End Function

Function FblintBuildSemanticBindingReferenceLineIndex() As Integer
    Dim As LongInt I
    Dim As LongInt NewCapacity
    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    FblintSemanticBindingReferenceLineIndexCapacity = 0
    Erase FblintSemanticBindingReferenceLineIndex
    If FblintSemanticBindingReferenceCount = 0 Then Return -1

    NewCapacity = 16
    Do While NewCapacity < FblintSemanticBindingReferenceCount * 2
        NewCapacity *= 2
    Loop
    ReDim FblintSemanticBindingReferenceLineIndex( _
        0 To NewCapacity - 1) As FblintSemanticBindingReferenceLineBucket
    FblintSemanticBindingReferenceLineIndexCapacity = NewCapacity

    For I = 0 To FblintSemanticBindingReferenceCount - 1
        If FblintSemanticBindingReferences(I).StartColumn >= 0 AndAlso _
           FblintSemanticBindingReferences(I).EndColumn > _
               FblintSemanticBindingReferences(I).StartColumn Then
            BucketIndex = FblintSemanticBindingReferences(I).LineNumber Mod _
                FblintSemanticBindingReferenceLineIndexCapacity
            ProbeCount = 0

            Do While FblintSemanticBindingReferenceLineIndex( _
                BucketIndex).LineNumber <> 0 AndAlso _
                FblintSemanticBindingReferenceLineIndex( _
                    BucketIndex).LineNumber <> _
                        FblintSemanticBindingReferences(I).LineNumber
                BucketIndex += 1
                If BucketIndex >= _
                   FblintSemanticBindingReferenceLineIndexCapacity Then
                    BucketIndex = 0
                End If
                ProbeCount += 1
                If ProbeCount >= _
                   FblintSemanticBindingReferenceLineIndexCapacity Then
                    FblintSemanticBindingReferenceLineIndexCapacity = 0
                    Erase FblintSemanticBindingReferenceLineIndex
                    Return 0
                End If
            Loop

            ' Full-table failure erases the index and returns above. FB-LINTER: DISABLE-NEXT-LINE FBL522 REASON: this access is reachable only after successful allocation and probing.
            If FblintSemanticBindingReferenceLineIndex( _
               BucketIndex).LineNumber = 0 Then
                FblintSemanticBindingReferenceLineIndex( _
                    BucketIndex).LineNumber = _
                        FblintSemanticBindingReferences(I).LineNumber
                FblintSemanticBindingReferenceLineIndex( _
                    BucketIndex).FirstReferenceIndex = I
                FblintSemanticBindingReferenceLineIndex( _
                    BucketIndex).LastReferenceIndex = I
            Else
                FblintSemanticBindingReferences( _
                    FblintSemanticBindingReferenceLineIndex( _
                        BucketIndex).LastReferenceIndex).NextOnLine = I
                FblintSemanticBindingReferenceLineIndex( _
                    BucketIndex).LastReferenceIndex = I
            End If
        End If
    Next I

    Return -1
End Function

Function FblintSemanticBindingReferenceHead( _
    ByVal LineNumber As LongInt) As LongInt

    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    If LineNumber < 1 OrElse _
       FblintSemanticBindingReferenceLineIndexCapacity = 0 Then
        Return -1
    End If

    BucketIndex = LineNumber Mod _
        FblintSemanticBindingReferenceLineIndexCapacity
    ProbeCount = 0

    Do While ProbeCount < _
             FblintSemanticBindingReferenceLineIndexCapacity
        If FblintSemanticBindingReferenceLineIndex( _
           BucketIndex).LineNumber = 0 Then
            Return -1
        End If
        If FblintSemanticBindingReferenceLineIndex( _
           BucketIndex).LineNumber = LineNumber Then
            Return FblintSemanticBindingReferenceLineIndex( _
                BucketIndex).FirstReferenceIndex
        End If

        BucketIndex += 1
        If BucketIndex >= FblintSemanticBindingReferenceLineIndexCapacity Then
            BucketIndex = 0
        End If
        ProbeCount += 1
    Loop

    Return -1
End Function

Function FblintSemanticBindingReferenceSymbolIdAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As LongInt

    Dim As LongInt ReferenceIndex
    Dim As LongInt SymbolId
    Dim As LongInt MatchedSymbolId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    ReferenceIndex = FblintSemanticBindingReferenceHead(LineNumber)
    If ReferenceIndex < 0 Then Return 0

    Do While ReferenceIndex >= 0 AndAlso _
             ReferenceIndex < FblintSemanticBindingReferenceCount
        If FblintSemanticBindingReferences(ReferenceIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticBindingReferences(ReferenceIndex).StartColumn = _
               StartColumn AndAlso _
           FblintSemanticBindingReferences(ReferenceIndex).EndColumn = _
               EndColumn Then
            SymbolId = FblintSemanticBindingReferences( _
                ReferenceIndex).SymbolId
            If SymbolId <= 0 OrElse _
               SymbolId > FblintSemanticSymbolTypeCapacity Then
                Return 0
            End If
            If MatchedSymbolId <> 0 AndAlso _
               MatchedSymbolId <> SymbolId Then
                Return 0
            End If
            MatchedSymbolId = SymbolId
        End If

        ReferenceIndex = FblintSemanticBindingReferences( _
            ReferenceIndex).NextOnLine
    Loop

    Return MatchedSymbolId
End Function

Function FblintSemanticBoundSymbolAtSourcePositions(ByRef FilePath As String, _
    ByVal StartPosition As LongInt, ByVal EndPosition As LongInt, _
    OriginLines() As LongInt, OriginColumns() As LongInt, _
    ByRef SymbolClass As LongInt) As LongInt

    Dim As LongInt SymbolId
    Dim As LongInt Attributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId

    ' A logical token must map to one physical identifier before its binding
    ' can be reused. Joining continued source must never fabricate a range.
    If StartPosition < 1 OrElse EndPosition <= StartPosition OrElse _
       EndPosition > UBound(OriginLines) + 1 OrElse _
       EndPosition > UBound(OriginColumns) + 1 Then Return 0
    If OriginLines(StartPosition) < 1 OrElse _
       OriginLines(StartPosition) <> OriginLines(EndPosition - 1) Then Return 0
    SymbolId = FblintSemanticBindingReferenceSymbolIdAtRange(FilePath, _
        OriginLines(StartPosition), OriginColumns(StartPosition) - 1, _
        OriginColumns(EndPosition - 1))
    If SymbolId <= 0 OrElse FblintSemanticSymbolCompilerAttributesForId( _
       SymbolId, SymbolClass, Attributes, ProcedureAttributes, _
       DataTypeId, SubTypeId) = 0 Then Return 0
    Return SymbolId
End Function

Function FblintSemanticBindingReferenceIsLastUseAtRange( _
    ByRef FilePath As String, ByVal SymbolId As LongInt, _
    ByVal LineNumber As LongInt, ByVal StartColumn As LongInt, _
    ByVal EndColumn As LongInt, _
    ByRef ReferenceCountOut As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ReferenceIndexPlusOne
    Dim As LongInt ReferenceIndex
    Dim As LongInt ReferenceCount
    Dim As Integer CurrentReferenceSeen
    Dim As Integer LaterReferenceSeen

    ReferenceCountOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    If FblintSemanticBindingReferenceSymbolIdAtRange( _
       FilePath, LineNumber, StartColumn, EndColumn) <> SymbolId Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasNonRootBindingReference <> 0 Then
        Return 0
    End If

    ReferenceIndexPlusOne = _
        FblintSemanticSymbolTypes( _
            SymbolIndex).FirstRootBindingReferenceIndexPlusOne
    Do While ReferenceIndexPlusOne <> 0
        ReferenceIndex = ReferenceIndexPlusOne - 1
        If ReferenceIndex < 0 OrElse _
           ReferenceIndex >= FblintSemanticBindingReferenceCount OrElse _
           FblintSemanticBindingReferences(ReferenceIndex).SymbolId <> _
               SymbolId Then
            Return 0
        End If

        ReferenceCount += 1
        If ReferenceCount > FblintSemanticBindingReferenceCount Then
            Return 0
        End If

        If FblintSemanticBindingReferences(ReferenceIndex).LineNumber = _
               LineNumber AndAlso _
           FblintSemanticBindingReferences(ReferenceIndex).StartColumn = _
               StartColumn AndAlso _
           FblintSemanticBindingReferences(ReferenceIndex).EndColumn = _
               EndColumn Then
            CurrentReferenceSeen = -1
        ElseIf FblintSemanticBindingReferences(ReferenceIndex).LineNumber > _
                   LineNumber OrElse _
               (FblintSemanticBindingReferences(ReferenceIndex).LineNumber = _
                    LineNumber AndAlso _
                FblintSemanticBindingReferences(ReferenceIndex).StartColumn >= _
                    EndColumn) Then
            LaterReferenceSeen = -1
        End If

        ReferenceIndexPlusOne = _
            FblintSemanticBindingReferences( _
                ReferenceIndex).NextForSymbolIndexPlusOne
    Loop

    If CurrentReferenceSeen = 0 OrElse LaterReferenceSeen <> 0 Then
        Return 0
    End If

    ReferenceCountOut = ReferenceCount
    Return -1
End Function







Function FblintSemanticRootBindingReferenceCountForSymbol( _
    ByVal SymbolId As LongInt, _
    ByRef ReferenceCountOut As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ReferenceIndexPlusOne
    Dim As LongInt ReferenceIndex

    ReferenceCountOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).HasNonRootBindingReference <> 0 Then
        Return 0
    End If

    ReferenceIndexPlusOne = _
        FblintSemanticSymbolTypes( _
            SymbolIndex).FirstRootBindingReferenceIndexPlusOne
    Do While ReferenceIndexPlusOne <> 0
        ReferenceIndex = ReferenceIndexPlusOne - 1
        If ReferenceIndex < 0 OrElse _
           ReferenceIndex >= FblintSemanticBindingReferenceCount OrElse _
           FblintSemanticBindingReferences(ReferenceIndex).SymbolId <> _
               SymbolId Then
            Return 0
        End If

        ReferenceCountOut += 1
        If ReferenceCountOut > FblintSemanticBindingReferenceCount Then
            Return 0
        End If
        ReferenceIndexPlusOne = _
            FblintSemanticBindingReferences( _
                ReferenceIndex).NextForSymbolIndexPlusOne
    Loop

    Return -1
End Function

Function FblintSemanticBindingDeclarationCountOnLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As LongInt

    Dim As LongInt DeclarationIndex
    Dim As LongInt DeclarationCount

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticSchemaUsesExtendedRecords( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse LineNumber < 1 Then
        Return -1
    End If

    DeclarationIndex = FblintSemanticBindingDeclarationHead(LineNumber)
    If DeclarationIndex < 0 Then Return 0

    Do While DeclarationIndex >= 0 AndAlso _
             DeclarationIndex < FblintSemanticBindingDeclarationCount
        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).LineNumber <> LineNumber Then
            Exit Do
        End If

        DeclarationCount += 1
        DeclarationIndex = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextOnLine
    Loop

    Return DeclarationCount
End Function


Function FblintSemanticNextNameStyleDeclarationOnLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef LineText As String, ByRef Cursor As LongInt, _
    ByRef RuleIdOut As String, ByRef NameOut As String, _
    ByRef ColumnOut As LongInt) As Integer

    Dim As LongInt DeclarationIndex
    Dim As LongInt NextDeclarationIndex
    Dim As LongInt SymbolId
    Dim As LongInt ClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As LongInt StartColumn
    Dim As LongInt EndColumn
    Dim As LongInt NameIndex
    Dim As Integer ChecksAmbiguousName
    Dim As Integer ChecksUnderscoreDigitName
    Dim As Integer NameIsUnderscoreDigitOnly
    Dim As String CandidateName
    Dim As String NameForCheck
    Dim As String NameCharacter

    RuleIdOut = ""
    NameOut = ""
    ColumnOut = 0
    If Cursor < 0 OrElse FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       LineNumber < 1 Then
        Return 0
    End If

    If Cursor = 0 Then
        DeclarationIndex = _
            FblintSemanticBindingDeclarationHead(LineNumber)
    Else
        DeclarationIndex = Cursor - 1
    End If

    Do While DeclarationIndex >= 0 AndAlso _
             DeclarationIndex < FblintSemanticBindingDeclarationCount
        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).LineNumber <> LineNumber Then
            Exit Do
        End If

        NextDeclarationIndex = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextOnLine
        If NextDeclarationIndex < 0 Then
            Cursor = -1
        Else
            Cursor = NextDeclarationIndex + 1
        End If

        SymbolId = FblintSemanticBindingDeclarations( _
            DeclarationIndex).SymbolId
        If FblintSemanticSymbolCompilerAttributesForId( _
           SymbolId, ClassId, SymbolAttributes, ProcedureAttributes, _
           DataTypeId, SubTypeId) = 0 Then
            Cursor = -1
            Return 0
        End If

        RuleIdOut = ""
        ChecksAmbiguousName = 0
        ChecksUnderscoreDigitName = 0
        Select Case ClassId
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR
            ChecksAmbiguousName = -1
            ChecksUnderscoreDigitName = -1
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_CONST
            ChecksAmbiguousName = -1
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM
            ChecksAmbiguousName = -1
            ChecksUnderscoreDigitName = -1
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, _
             FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS, _
             FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
            ChecksAmbiguousName = -1
        End Select

        If ChecksAmbiguousName <> 0 OrElse _
           ChecksUnderscoreDigitName <> 0 Then
            StartColumn = FblintSemanticBindingDeclarations( _
                DeclarationIndex).StartColumn
            EndColumn = FblintSemanticBindingDeclarations( _
                DeclarationIndex).EndColumn
            If StartColumn < 0 OrElse EndColumn <= StartColumn OrElse _
               EndColumn > Len(LineText) OrElse EndColumn > 32767 OrElse _
               StartColumn >= Len(LineText) OrElse StartColumn >= 32767 Then
                Cursor = -1
                Return 0
            End If

            CandidateName = Mid(LineText, StartColumn + 1, _
                EndColumn - StartColumn)
            NameForCheck = CandidateName
            If Len(NameForCheck) > 1 AndAlso _
               InStr("%&!#$", Right(NameForCheck, 1)) <> 0 Then
                NameForCheck = Left(NameForCheck, Len(NameForCheck) - 1)
            End If

            NameForCheck = UCase(NameForCheck)
            If ChecksAmbiguousName <> 0 Then
                Select Case ClassId
                Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR, _
                     FBLINT_SEMANTIC_SYMBOL_CLASS_CONST, _
                     FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM
                    If NameForCheck = "I" OrElse NameForCheck = "L" OrElse _
                       NameForCheck = "O" Then
                        RuleIdOut = "FBL-NAME-001"
                    End If
                Case FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, _
                     FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS
                    If NameForCheck = "I" OrElse NameForCheck = "L" OrElse _
                       NameForCheck = "O" Then
                        RuleIdOut = "FBL-NAME-002"
                    End If
                Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
                    If NameForCheck = "I" OrElse NameForCheck = "L" OrElse _
                       NameForCheck = "O" Then
                        RuleIdOut = "FBL-NAME-003"
                    End If
                End Select
            End If

            If Len(RuleIdOut) = 0 AndAlso _
               ChecksUnderscoreDigitName <> 0 AndAlso _
               Len(NameForCheck) > 0 Then
                NameIsUnderscoreDigitOnly = -1
                For NameIndex = 1 To Len(NameForCheck)
                    NameCharacter = Mid(NameForCheck, NameIndex, 1)
                    If InStr("0123456789_", NameCharacter) = 0 Then
                        NameIsUnderscoreDigitOnly = 0
                        Exit For
                    End If
                Next NameIndex

                If NameIsUnderscoreDigitOnly <> 0 Then
                    RuleIdOut = "FBL-NAME-004"
                End If
            End If



            If Len(RuleIdOut) <> 0 Then
                NameOut = CandidateName
                ColumnOut = StartColumn + 1
                Return -1
            End If
        End If

        DeclarationIndex = NextDeclarationIndex
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticNextUnreferencedBindingDeclarationOnLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As LongInt

    Dim As LongInt DeclarationIndex
    Dim As LongInt NextDeclarationIndex
    Dim As LongInt SymbolId
    Dim As LongInt SymbolIndex

    StartColumnOut = 0
    EndColumnOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticSchemaUsesExtendedRecords( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        DeclarationIndex = _
            FblintSemanticBindingDeclarationHead(LineNumber)
    Else
        DeclarationIndex = Cursor - 1
    End If

    Do While DeclarationIndex >= 0 AndAlso _
             DeclarationIndex < FblintSemanticBindingDeclarationCount
        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).LineNumber <> LineNumber Then
            Exit Do
        End If

        NextDeclarationIndex = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextOnLine
        If NextDeclarationIndex < 0 Then
            Cursor = -1
        Else
            Cursor = NextDeclarationIndex + 1
        End If

        SymbolId = FblintSemanticBindingDeclarations( _
            DeclarationIndex).SymbolId
        If SymbolId > 0 AndAlso _
           SymbolId <= FblintSemanticSymbolTypeCapacity Then
            SymbolIndex = SymbolId - 1
            If FblintSemanticSymbolTypes(SymbolIndex).IsKnown <> 0 AndAlso _
               FblintSemanticSymbolTypes( _
                   SymbolIndex).IsReferenced = 0 AndAlso _
               FblintSemanticSymbolTypes( _
                   SymbolIndex).HasRootBindingDeclaration <> 0 AndAlso _
               FblintSemanticSymbolTypes( _
                   SymbolIndex).RootBindingDeclarationAmbiguous = 0 Then
                StartColumnOut = _
                    FblintSemanticBindingDeclarations( _
                        DeclarationIndex).StartColumn
                EndColumnOut = _
                    FblintSemanticBindingDeclarations( _
                        DeclarationIndex).EndColumn
                Return SymbolId
            End If
        End If

        DeclarationIndex = NextDeclarationIndex
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticBindingSymbolIdAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As LongInt

    Dim As LongInt DeclarationIndex
    Dim As LongInt SymbolId
    Dim As LongInt MatchedSymbolId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticSchemaUsesExtendedRecords( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    DeclarationIndex = FblintSemanticBindingDeclarationHead(LineNumber)
    If DeclarationIndex < 0 Then Return 0

    Do While DeclarationIndex >= 0 AndAlso _
             DeclarationIndex < FblintSemanticBindingDeclarationCount
        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).LineNumber <> LineNumber Then
            Exit Do
        End If

        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).StartColumn = StartColumn AndAlso _
           FblintSemanticBindingDeclarations( _
               DeclarationIndex).EndColumn = EndColumn Then
            SymbolId = FblintSemanticBindingDeclarations( _
                DeclarationIndex).SymbolId
            If SymbolId <= 0 OrElse _
               SymbolId > FblintSemanticSymbolTypeCapacity OrElse _
               FblintSemanticSymbolTypes(SymbolId - 1).IsKnown = 0 Then
                Return 0
            End If
            If MatchedSymbolId <> 0 AndAlso _
               MatchedSymbolId <> SymbolId Then
                Return 0
            End If
            MatchedSymbolId = SymbolId
        End If

        DeclarationIndex = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextOnLine
    Loop

    Return MatchedSymbolId
End Function

Function FblintSemanticBindingReferenceStateAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As Integer

    Dim As LongInt DeclarationIndex
    Dim As LongInt SymbolId
    Dim As LongInt MatchedSymbolId
    Dim As LongInt SymbolIndex

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    DeclarationIndex = _
        FblintSemanticBindingDeclarationHead(LineNumber)
    If DeclarationIndex < 0 Then Return 0

    Do While DeclarationIndex >= 0 AndAlso _
             DeclarationIndex < FblintSemanticBindingDeclarationCount
        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).LineNumber <> LineNumber Then
            Exit Do
        End If

        If FblintSemanticBindingDeclarations( _
           DeclarationIndex).StartColumn = StartColumn AndAlso _
           FblintSemanticBindingDeclarations( _
               DeclarationIndex).EndColumn = EndColumn Then
            SymbolId = FblintSemanticBindingDeclarations( _
                DeclarationIndex).SymbolId
            If SymbolId <= 0 OrElse _
               SymbolId > FblintSemanticSymbolTypeCapacity Then
                Return 0
            End If
            If MatchedSymbolId <> 0 AndAlso _
               MatchedSymbolId <> SymbolId Then
                Return 0
            End If
            MatchedSymbolId = SymbolId
        End If

        DeclarationIndex = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextOnLine
    Loop

    If MatchedSymbolId = 0 Then Return 0

    SymbolIndex = MatchedSymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).HasRootBindingDeclaration = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).RootBindingDeclarationAmbiguous <> 0 Then
        Return 0
    End If

    If FblintSemanticSymbolTypes(SymbolIndex).IsReferenced <> 0 Then
        Return -1
    End If

    Return 1
End Function

Sub FblintResetSemanticVariableSymbolIndexes()
    FblintSemanticVariableSymbolIndexCapacity = 0
    FblintSemanticVariableScopeGeneration = 0
    FblintSemanticVariableScopeName = ""
    Erase FblintSemanticVariableSymbolIndexes
End Sub

Function FblintEnsureSemanticVariableSymbolIndexCapacity( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt NewUpperBound

    If SymbolId <= 0 OrElse _
       SymbolId > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticVariableSymbolIndexCapacity = 0 Then
        NewUpperBound = 64
        Do While NewUpperBound <= SymbolIndex
            If NewUpperBound > _
               FBLINT_MAX_SEMANTIC_SYMBOL_TYPES \ 2 Then
                NewUpperBound = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
            Else
                NewUpperBound *= 2
            End If
        Loop

        If NewUpperBound <= SymbolIndex Then Return 0

        ReDim FblintSemanticVariableSymbolIndexes( _
            0 To NewUpperBound - 1) As FblintSemanticVariableSymbolIndex
        FblintSemanticVariableSymbolIndexCapacity = NewUpperBound
    ElseIf SymbolIndex >= FblintSemanticVariableSymbolIndexCapacity Then
        NewUpperBound = FblintSemanticVariableSymbolIndexCapacity
        Do While NewUpperBound <= SymbolIndex
            If NewUpperBound > _
               FBLINT_MAX_SEMANTIC_SYMBOL_TYPES \ 2 Then
                NewUpperBound = FBLINT_MAX_SEMANTIC_SYMBOL_TYPES
            Else
                NewUpperBound *= 2
            End If
        Loop

        If NewUpperBound <= SymbolIndex Then Return 0

        ReDim Preserve FblintSemanticVariableSymbolIndexes( _
            0 To NewUpperBound - 1) As FblintSemanticVariableSymbolIndex
        FblintSemanticVariableSymbolIndexCapacity = NewUpperBound
    End If

    Return -1
End Function

Function FblintSemanticVariableSymbolIndexHead(ByVal SymbolId As LongInt, _
    ByRef ProcedureName As String) As LongInt

    Dim As LongInt SymbolIndex

    If SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticVariableSymbolIndexCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If Len(ProcedureName) <> 0 AndAlso _
       FblintSemanticVariableScopeGeneration > 0 AndAlso _
       UCase(ProcedureName) = _
           UCase(FblintSemanticVariableScopeName) AndAlso _
       FblintSemanticVariableSymbolIndexes( _
           SymbolIndex).LocalScopeGeneration = _
           FblintSemanticVariableScopeGeneration Then
        If FblintSemanticVariableSymbolIndexes( _
           SymbolIndex).LocalAmbiguous <> 0 Then
            Return -1
        End If

        Return FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalHeadIndexPlusOne
    End If

    If FblintSemanticVariableSymbolIndexes( _
       SymbolIndex).GlobalAmbiguous <> 0 Then
        Return -1
    End If

    Return FblintSemanticVariableSymbolIndexes( _
        SymbolIndex).GlobalHeadIndexPlusOne
End Function

Sub FblintSetSemanticVariableNodeType(ByVal VariableIndex As Integer, _
    ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByVal IsAmbiguous As Integer)

    If VariableIndex < 0 OrElse _
       VariableIndex >= FblintSemanticVariableCount Then
        Return
    End If

    If IsAmbiguous <> 0 Then
        FblintSemanticVariables(VariableIndex).NodeTypeAmbiguous = -1
        Return
    End If

    If FblintSemanticVariables(VariableIndex).HasNodeType = 0 Then
        FblintSemanticVariables(VariableIndex).NodeDataTypeId = DataTypeId
        FblintSemanticVariables(VariableIndex).NodeSubTypeId = SubTypeId
        FblintSemanticVariables(VariableIndex).HasNodeType = -1
    ElseIf FblintSemanticVariables(VariableIndex).NodeDataTypeId <> _
           DataTypeId OrElse _
           FblintSemanticVariables(VariableIndex).NodeSubTypeId <> _
           SubTypeId Then
        FblintSemanticVariables(VariableIndex).NodeTypeAmbiguous = -1
    End If
End Sub

Function FblintRememberSemanticVariableSymbolIndex( _
    ByVal SymbolId As LongInt, ByRef ProcedureName As String, _
    ByRef VariableName As String, ByRef TypeKind As String, _
    ByVal VariableIndex As Integer) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ExistingIndexPlusOne
    Dim As Integer ExistingIndex

    If FblintEnsureSemanticVariableSymbolIndexCapacity(SymbolId) = 0 Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If Len(ProcedureName) = 0 Then
        ExistingIndexPlusOne = FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).GlobalHeadIndexPlusOne
        If ExistingIndexPlusOne = 0 Then
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalHeadIndexPlusOne = VariableIndex + 1
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalTailIndexPlusOne = VariableIndex + 1
            If FblintSemanticVariableSymbolIndexes( _
               SymbolIndex).GlobalHasNodeType <> 0 Then
                FblintSetSemanticVariableNodeType(VariableIndex, _
                    FblintSemanticVariableSymbolIndexes( _
                        SymbolIndex).GlobalNodeDataTypeId, _
                    FblintSemanticVariableSymbolIndexes( _
                        SymbolIndex).GlobalNodeSubTypeId, _
                    FblintSemanticVariableSymbolIndexes( _
                        SymbolIndex).GlobalNodeTypeAmbiguous)
            End If
            Return -1
        End If

        ExistingIndex = ExistingIndexPlusOne - 1
        If ExistingIndex < 0 OrElse _
           ExistingIndex >= FblintSemanticVariableCount Then
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalAmbiguous = -1
            Return -1
        End If
        If UCase(FblintSemanticVariables(ExistingIndex).VariableName) <> _
               UCase(VariableName) OrElse _
           FblintSemanticVariables(ExistingIndex).TypeKind <> TypeKind Then
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalAmbiguous = -1
        End If

        ExistingIndexPlusOne = FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).GlobalTailIndexPlusOne
        If ExistingIndexPlusOne <= 0 OrElse _
           ExistingIndexPlusOne > FblintSemanticVariableCount Then
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalAmbiguous = -1
        Else
            ExistingIndex = ExistingIndexPlusOne - 1
            FblintSemanticVariables(ExistingIndex). _
                NextSameSymbolIndexPlusOne = VariableIndex + 1
        End If
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).GlobalTailIndexPlusOne = VariableIndex + 1
        If FblintSemanticVariableSymbolIndexes( _
           SymbolIndex).GlobalHasNodeType <> 0 Then
            FblintSetSemanticVariableNodeType(VariableIndex, _
                FblintSemanticVariableSymbolIndexes( _
                    SymbolIndex).GlobalNodeDataTypeId, _
                FblintSemanticVariableSymbolIndexes( _
                    SymbolIndex).GlobalNodeSubTypeId, _
                FblintSemanticVariableSymbolIndexes( _
                    SymbolIndex).GlobalNodeTypeAmbiguous)
        End If
        Return -1
    End If

    If UCase(FblintSemanticVariableScopeName) <> UCase(ProcedureName) Then
        If FblintSemanticVariableScopeGeneration >= _
           FBLINT_MAX_SEMANTIC_VARIABLES Then
            Return 0
        End If
        FblintSemanticVariableScopeGeneration += 1
        FblintSemanticVariableScopeName = ProcedureName
    End If

    If FblintSemanticVariableSymbolIndexes( _
       SymbolIndex).LocalScopeGeneration <> _
       FblintSemanticVariableScopeGeneration Then
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalScopeGeneration = _
            FblintSemanticVariableScopeGeneration
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalHeadIndexPlusOne = VariableIndex + 1
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalTailIndexPlusOne = VariableIndex + 1
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalAmbiguous = 0
        Return -1
    End If

    ExistingIndexPlusOne = FblintSemanticVariableSymbolIndexes( _
        SymbolIndex).LocalHeadIndexPlusOne
    If ExistingIndexPlusOne <= 0 OrElse _
       ExistingIndexPlusOne > FblintSemanticVariableCount Then
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalAmbiguous = -1
        Return -1
    End If

    ExistingIndex = ExistingIndexPlusOne - 1
    If UCase(FblintSemanticVariables(ExistingIndex).VariableName) <> _
           UCase(VariableName) OrElse _
       FblintSemanticVariables(ExistingIndex).TypeKind <> TypeKind Then
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalAmbiguous = -1
    End If

    ExistingIndexPlusOne = FblintSemanticVariableSymbolIndexes( _
        SymbolIndex).LocalTailIndexPlusOne
    If ExistingIndexPlusOne <= 0 OrElse _
       ExistingIndexPlusOne > FblintSemanticVariableCount Then
        FblintSemanticVariableSymbolIndexes( _
            SymbolIndex).LocalAmbiguous = -1
    Else
        ExistingIndex = ExistingIndexPlusOne - 1
        FblintSemanticVariables(ExistingIndex). _
            NextSameSymbolIndexPlusOne = VariableIndex + 1
    End If
    FblintSemanticVariableSymbolIndexes( _
        SymbolIndex).LocalTailIndexPlusOne = VariableIndex + 1

    Return -1
End Function

Function FblintRememberSemanticNodeType(ByVal SymbolId As LongInt, _
    ByRef ProcedureName As String, ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt) As Integer

    Dim As Integer StepCount
    Dim As Integer VariableIndex
    Dim As LongInt VariableIndexPlusOne
    Dim As LongInt SymbolIndex

    If SymbolId <= 0 OrElse _
       SymbolId > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
        Return 0
    End If

    VariableIndexPlusOne = FblintSemanticVariableSymbolIndexHead( _
        SymbolId, ProcedureName)
    If VariableIndexPlusOne = 0 Then
        If FblintEnsureSemanticVariableSymbolIndexCapacity(SymbolId) = 0 Then
            Return 0
        End If

        SymbolIndex = SymbolId - 1
        If FblintSemanticVariableSymbolIndexes( _
           SymbolIndex).GlobalHasNodeType = 0 Then
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalNodeDataTypeId = DataTypeId
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalNodeSubTypeId = SubTypeId
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalHasNodeType = -1
        ElseIf FblintSemanticVariableSymbolIndexes( _
                   SymbolIndex).GlobalNodeDataTypeId <> DataTypeId OrElse _
               FblintSemanticVariableSymbolIndexes( _
                   SymbolIndex).GlobalNodeSubTypeId <> SubTypeId Then
            FblintSemanticVariableSymbolIndexes( _
                SymbolIndex).GlobalNodeTypeAmbiguous = -1
        End If

        Return -1
    End If
    If VariableIndexPlusOne < 0 Then Return 0

    Do While VariableIndexPlusOne > 0
        StepCount += 1
        If StepCount > FblintSemanticVariableCount Then Return 0

        VariableIndex = VariableIndexPlusOne - 1
        If VariableIndex < 0 OrElse _
           VariableIndex >= FblintSemanticVariableCount Then
            Return 0
        End If

        FblintSetSemanticVariableNodeType(VariableIndex, DataTypeId, _
            SubTypeId, 0)

        VariableIndexPlusOne = FblintSemanticVariables( _
            VariableIndex).NextSameSymbolIndexPlusOne
    Loop

    Return -1
End Function

Function FblintSemanticVariableNodeTypeIsBoolean( _
    ByVal VariableIndex As Integer) As Integer

    If VariableIndex < 0 OrElse _
       VariableIndex >= FblintSemanticVariableCount Then
        Return 0
    End If

    ' Schemas 8, 9, and 12 export declaration type identities even when a variable is
    ' referenced only by a macro that produced no runtime AST node.
    If FblintSemanticSchemaUsesExtendedRecords( _
       FblintSemanticSchemaVersion) <> 0 AndAlso _
       FblintSemanticVariables(VariableIndex).HasTypeIdentity <> 0 Then
        If FblintSemanticCompilerNumericTypeCode( _
           FblintSemanticVariables(VariableIndex).DataTypeId) = _
           FBLINT_SEMANTIC_TYPE_BOOLEAN Then
            Return -1
        End If
        Return 0
    End If

    If FblintSemanticBooleanTypeSeen = 0 OrElse _
       FblintSemanticBooleanTypeAmbiguous <> 0 OrElse _
       FblintSemanticVariables(VariableIndex).HasNodeType = 0 OrElse _
       FblintSemanticVariables(VariableIndex).NodeTypeAmbiguous <> 0 Then
        Return 0
    End If

    If FblintSemanticVariables(VariableIndex).NodeDataTypeId = _
       FblintSemanticBooleanDataTypeId AndAlso _
       FblintSemanticVariables(VariableIndex).NodeSubTypeId = _
       FblintSemanticBooleanSubTypeId Then
        Return -1
    End If

    Return 0
End Function

Function FblintSemanticVariableKind(ByRef ProcedureName As String, _
    ByRef VariableName As String) As String

    Dim As Integer I
    Dim As String LocalKind
    Dim As String GlobalKind

    If FblintSemanticAuthoritative = 0 OrElse _
       Len(Trim(VariableName)) = 0 Then
        Return ""
    End If

    For I = 0 To FblintSemanticVariableCount - 1
        If UCase(FblintSemanticVariables(I).VariableName) = _
           UCase(Trim(VariableName)) Then
            If UCase(FblintSemanticVariables(I).ProcedureName) = _
               UCase(ProcedureName) Then
                If Len(LocalKind) = 0 Then
                    LocalKind = FblintSemanticVariables(I).TypeKind
                ElseIf LocalKind <> FblintSemanticVariables(I).TypeKind Then
                    Return "ambiguous"
                End If
            ElseIf Len(FblintSemanticVariables(I).ProcedureName) = 0 Then
                If Len(GlobalKind) = 0 Then
                    GlobalKind = FblintSemanticVariables(I).TypeKind
                ElseIf GlobalKind <> FblintSemanticVariables(I).TypeKind Then
                    GlobalKind = "ambiguous"
                End If
            End If
        End If
    Next I

    If Len(LocalKind) <> 0 Then Return LocalKind
    Return GlobalKind
End Function

Function FblintSemanticVariableInfoForScope( _
    ByRef ProcedureName As String, ByRef VariableName As String, _
    ByRef SymbolIdOut As LongInt, ByRef DataTypeIdOut As LongInt, _
    ByRef SubTypeIdOut As LongInt, ByRef TypeKindOut As String) As Integer

    Dim As Integer I
    Dim As Integer VariableSeen
    Dim As Integer HasTypeIdentity

    SymbolIdOut = 0
    DataTypeIdOut = 0
    SubTypeIdOut = 0
    TypeKindOut = ""

    If FblintSemanticAuthoritative = 0 OrElse _
       Len(Trim(VariableName)) = 0 OrElse _
       ProcedureName = "ambiguous" Then
        Return 0
    End If

    For I = 0 To FblintSemanticVariableCount - 1
        If UCase(FblintSemanticVariables(I).VariableName) = _
               UCase(Trim(VariableName)) AndAlso _
           UCase(FblintSemanticVariables(I).ProcedureName) = _
               UCase(ProcedureName) Then
            If VariableSeen = 0 Then
                SymbolIdOut = FblintSemanticVariables(I).SymbolId
                DataTypeIdOut = FblintSemanticVariables(I).DataTypeId
                SubTypeIdOut = FblintSemanticVariables(I).SubTypeId
                TypeKindOut = FblintSemanticVariables(I).TypeKind
                HasTypeIdentity = _
                    FblintSemanticVariables(I).HasTypeIdentity
                VariableSeen = -1
            ElseIf SymbolIdOut <> FblintSemanticVariables(I).SymbolId OrElse _
                   DataTypeIdOut <> FblintSemanticVariables(I).DataTypeId OrElse _
                   SubTypeIdOut <> FblintSemanticVariables(I).SubTypeId OrElse _
                   TypeKindOut <> FblintSemanticVariables(I).TypeKind OrElse _
                   HasTypeIdentity <> _
                       FblintSemanticVariables(I).HasTypeIdentity Then
                SymbolIdOut = 0
                DataTypeIdOut = 0
                SubTypeIdOut = 0
                TypeKindOut = ""
                Return 0
            End If
        End If
    Next I

    If VariableSeen = 0 OrElse SymbolIdOut <= 0 OrElse _
       HasTypeIdentity = 0 Then
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticDynamicStringVariableSymbol( _
    ByVal SymbolId As LongInt) As Integer

    Dim As Integer I
    Dim As Integer VariableSeen
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       SymbolId <= 0 Then
        Return 0
    End If

    For I = 0 To FblintSemanticVariableCount - 1
        If FblintSemanticVariables(I).SymbolId = SymbolId Then
            If FblintSemanticVariables(I).TypeKind <> "dynamic-string" OrElse _
               FblintSemanticVariables(I).HasTypeIdentity = 0 Then
                Return 0
            End If

            If VariableSeen = 0 Then
                DataTypeId = FblintSemanticVariables(I).DataTypeId
                SubTypeId = FblintSemanticVariables(I).SubTypeId
                VariableSeen = -1
            ElseIf DataTypeId <> FblintSemanticVariables(I).DataTypeId OrElse _
                   SubTypeId <> FblintSemanticVariables(I).SubTypeId Then
                Return 0
            End If
        End If
    Next I

    Return VariableSeen
End Function

Function FblintSemanticLocalVariableKind(ByRef ProcedureName As String, _
    ByRef VariableName As String) As String

    Dim As Integer I
    Dim As String LocalKind

    If FblintSemanticAuthoritative = 0 OrElse _
       Len(Trim(ProcedureName)) = 0 OrElse _
       Len(Trim(VariableName)) = 0 Then
        Return ""
    End If

    For I = 0 To FblintSemanticVariableCount - 1
        If UCase(FblintSemanticVariables(I).VariableName) = _
           UCase(Trim(VariableName)) AndAlso _
           UCase(FblintSemanticVariables(I).ProcedureName) = _
           UCase(ProcedureName) Then
            If Len(LocalKind) = 0 Then
                LocalKind = FblintSemanticVariables(I).TypeKind
            ElseIf LocalKind <> FblintSemanticVariables(I).TypeKind Then
                Return "ambiguous"
            End If
        End If
    Next I

    Return LocalKind
End Function

Function FblintSemanticVariableTypeIdentity(ByRef ProcedureName As String, _
    ByRef VariableName As String) As String

    Dim As Integer I
    Dim As Integer LocalSeen
    Dim As Integer GlobalSeen
    Dim As String LocalIdentity
    Dim As String GlobalIdentity
    Dim As String CurrentIdentity

    If FblintSemanticAuthoritative = 0 OrElse _
       Len(Trim(VariableName)) = 0 Then
        Return ""
    End If

    For I = 0 To FblintSemanticVariableCount - 1
        If UCase(FblintSemanticVariables(I).VariableName) = _
           UCase(Trim(VariableName)) Then
            CurrentIdentity = ""
            If FblintSemanticVariables(I).HasTypeIdentity <> 0 Then
                CurrentIdentity = _
                    LTrim(Str(FblintSemanticVariables(I).DataTypeId)) + ":" + _
                    LTrim(Str(FblintSemanticVariables(I).SubTypeId))
            End If

            If UCase(FblintSemanticVariables(I).ProcedureName) = _
               UCase(ProcedureName) Then
                If LocalSeen = 0 Then
                    LocalSeen = -1
                    LocalIdentity = CurrentIdentity
                ElseIf LocalIdentity <> CurrentIdentity Then
                    LocalIdentity = "ambiguous"
                End If
            ElseIf Len(FblintSemanticVariables(I).ProcedureName) = 0 Then
                If GlobalSeen = 0 Then
                    GlobalSeen = -1
                    GlobalIdentity = CurrentIdentity
                ElseIf GlobalIdentity <> CurrentIdentity Then
                    GlobalIdentity = "ambiguous"
                End If
            End If
        End If
    Next I

    If LocalSeen <> 0 Then Return LocalIdentity
    Return GlobalIdentity
End Function

Sub FblintDiscardSemanticProcedureSpans()
    FblintSemanticProcedureSpanCount = 0
    FblintSemanticProcedureSpanCapacity = 0
    Erase FblintSemanticProcedureSpans
End Sub

Sub FblintResetSemanticProcedureSpans()
    FblintDiscardSemanticProcedureSpans
    FblintSemanticProcedureSpanOverflow = 0
    FblintSemanticProcedureSpanInvalid = 0
End Sub

Sub FblintInvalidateSemanticProcedureSpans()
    FblintDiscardSemanticProcedureSpans
    FblintSemanticProcedureSpanInvalid = -1
End Sub

Function FblintRememberSemanticProcedureSpan( _
    ByVal SymbolId As LongInt, ByRef ProcedureName As String, _
    ByVal StartLine As LongInt, ByVal EndLine As LongInt, _
    ByVal HeaderStartLine As LongInt, _
    ByVal ProcedureClassId As LongInt, _
    ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt) As Integer

    Dim As LongInt NewCapacity

    If FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 Then
        Return 0
    End If

    If ProcedureName = "{MODLEVEL}" Then
        Return -1
    End If
    If SymbolId <= 0 OrElse StartLine < 1 OrElse EndLine < StartLine OrElse _
       HeaderStartLine < 0 OrElse HeaderStartLine > StartLine OrElse _
       (HeaderStartLine > 0 AndAlso _
        StartLine - HeaderStartLine >= _
            FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES) Then
        Return 0
    End If

    If FblintSemanticProcedureSpanCount >= _
       FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS Then
        FblintDiscardSemanticProcedureSpans
        FblintSemanticProcedureSpanOverflow = -1
        Return 0
    End If

    If FblintSemanticProcedureSpanCapacity = 0 Then
        NewCapacity = 64
        ReDim FblintSemanticProcedureSpans(0 To NewCapacity - 1) _
            As FblintSemanticProcedureSpan
        FblintSemanticProcedureSpanCapacity = NewCapacity
    ElseIf FblintSemanticProcedureSpanCount >= _
           FblintSemanticProcedureSpanCapacity Then
        If FblintSemanticProcedureSpanCapacity > _
           FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS \ 2 Then
            NewCapacity = FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS
        Else
            NewCapacity = FblintSemanticProcedureSpanCapacity * 2
        End If
        If NewCapacity > FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS
        End If
        ReDim Preserve FblintSemanticProcedureSpans( _
            0 To NewCapacity - 1) As FblintSemanticProcedureSpan
        FblintSemanticProcedureSpanCapacity = NewCapacity
    End If

    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).SymbolId = SymbolId
    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).ProcedureClassId = _
            ProcedureClassId
    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).DataTypeId = DataTypeId
    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).SubTypeId = SubTypeId
    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).ProcedureName = ProcedureName
    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).StartLine = StartLine
    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).EndLine = EndLine
    FblintSemanticProcedureSpans( _
        FblintSemanticProcedureSpanCount).HeaderStartLine = HeaderStartLine
    FblintSemanticProcedureSpanCount += 1

    Return -1
End Function

Function FblintSemanticHeaderIdentifierCharacter( _
    ByRef CharacterText As String) As Integer

    If Len(CharacterText) <> 1 Then Return 0

    If (CharacterText >= "A" AndAlso CharacterText <= "Z") OrElse _
       (CharacterText >= "a" AndAlso CharacterText <= "z") OrElse _
       (CharacterText >= "0" AndAlso CharacterText <= "9") OrElse _
       CharacterText = "_" Then
        Return -1
    End If

    Return 0
End Function

Function FblintSemanticParameterBooleanTypeKnown( _
    ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByVal SymbolAttributes As LongInt, _
    ByRef IsBooleanOut As Integer) As Integer

    IsBooleanOut = 0
    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       DataTypeId < 0 OrElse SubTypeId < 0 Then
        Return 0
    End If

    If (DataTypeId And _
        (FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK Or _
         FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK Or _
         FBLINT_SEMANTIC_FBC_DATATYPE_MANGLE_MASK)) <> 0 Then
        Return 0
    End If

    ' Descriptor arrays and pointers are not scalar Boolean flags.
    If (SymbolAttributes And _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC) <> 0 OrElse _
       (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 OrElse _
       SubTypeId <> 0 Then
        Return -1
    End If

    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK) <> 0 AndAlso _
       (SymbolAttributes And _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 Then
        Return 0
    End If

    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK) = _
       FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN Then
        IsBooleanOut = -1
    End If

    Return -1
End Function

Function FblintSemanticParameterHasArrayDeclarator( _
    ByRef HeaderText As String, ByVal SourceOffset As LongInt, _
    ByVal SourceLength As LongInt) As Integer

    Dim As LongInt Position
    Dim As String CharacterText

    ' The schema records the array element type; the physical declaration is
    ' needed to distinguish a descriptor from a scalar of that same type.
    If SourceOffset < 1 OrElse SourceLength < 1 OrElse _
       SourceOffset > Len(HeaderText) OrElse _
       SourceLength > Len(HeaderText) - SourceOffset + 1 Then
        Return 0
    End If

    Position = SourceOffset + SourceLength
    Do While Position <= Len(HeaderText)
        CharacterText = Mid(HeaderText, Position, 1)
        If CharacterText <> " " AndAlso CharacterText <> Chr(9) Then
            Exit Do
        End If
        Position += 1
    Loop

    If Position <= Len(HeaderText) AndAlso _
       Mid(HeaderText, Position, 1) = "(" Then
        Return -1
    End If

    Return 0
End Function

Function FblintSemanticProcedureParameterFlags( _
    ByRef HeaderText As String, _
    ParameterFacts() As FblintSemanticProcedureParameterFact, _
    ByVal ParameterFactCount As LongInt, _
    ByVal ParameterFactIndex As LongInt, _
    ByRef BooleanTypeKnownOut As Integer, _
    ByRef IsBooleanOut As Integer, _
    ByRef AnyPointerTypeKnownOut As Integer, _
    ByRef IsAnyPointerOut As Integer) As Integer

    BooleanTypeKnownOut = 0
    IsBooleanOut = 0
    AnyPointerTypeKnownOut = 0
    IsAnyPointerOut = 0

    If ParameterFactCount < 0 OrElse _
       ParameterFactCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
       ParameterFactIndex < 0 OrElse _
       ParameterFactIndex >= ParameterFactCount Then
        Return 0
    End If

    If FblintSemanticParameterHasArrayDeclarator( _
       HeaderText, ParameterFacts(ParameterFactIndex).SourceOffset, _
       ParameterFacts(ParameterFactIndex).SourceLength) <> 0 Then
        BooleanTypeKnownOut = -1
        AnyPointerTypeKnownOut = -1
        Return -1
    End If

    BooleanTypeKnownOut = FblintSemanticParameterBooleanTypeKnown( _
        ParameterFacts(ParameterFactIndex).DataTypeId, _
        ParameterFacts(ParameterFactIndex).SubTypeId, _
        ParameterFacts(ParameterFactIndex).SymbolAttributes, IsBooleanOut)
    AnyPointerTypeKnownOut = FblintSemanticAnyPointerTypeKnown( _
        ParameterFacts(ParameterFactIndex).DataTypeId, _
        ParameterFacts(ParameterFactIndex).SubTypeId, IsAnyPointerOut)

    Return -1
End Function

Function FblintSemanticCountProcedureParameterTypes( _
    ByRef HeaderText As String, _
    ParameterFacts() As FblintSemanticProcedureParameterFact, _
    ByVal ParameterFactCount As LongInt, _
    ParameterFactIndexes() As LongInt, _
    ByVal DirectParameterCount As LongInt, _
    ByRef BooleanParameterCountOut As LongInt, _
    ByRef BooleanFactsCompleteOut As Integer, _
    ByRef AnyPointerParameterCountOut As LongInt, _
    ByRef AnyPointerFactsCompleteOut As Integer) As Integer

    Dim As LongInt I
    Dim As LongInt ParameterFactIndex
    Dim As LongInt BooleanParameterCount
    Dim As LongInt AnyPointerParameterCount
    Dim As Integer BooleanTypeKnown
    Dim As Integer ParameterIsBoolean
    Dim As Integer AnyPointerTypeKnown
    Dim As Integer ParameterIsAnyPointer

    BooleanParameterCountOut = 0
    BooleanFactsCompleteOut = 0
    AnyPointerParameterCountOut = 0
    AnyPointerFactsCompleteOut = 0
    If ParameterFactCount < 0 OrElse _
       ParameterFactCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS OrElse _
       DirectParameterCount < 0 OrElse _
       DirectParameterCount > ParameterFactCount Then
        Return 0
    End If

    BooleanFactsCompleteOut = -1
    AnyPointerFactsCompleteOut = -1
    For I = 0 To DirectParameterCount - 1
        ParameterFactIndex = ParameterFactIndexes(I)
        If FblintSemanticProcedureParameterFlags( _
           HeaderText, ParameterFacts(), ParameterFactCount, _
           ParameterFactIndex, BooleanTypeKnown, ParameterIsBoolean, _
           AnyPointerTypeKnown, ParameterIsAnyPointer) = 0 Then
            BooleanFactsCompleteOut = 0
            AnyPointerFactsCompleteOut = 0
            Return 0
        End If

        If BooleanTypeKnown = 0 Then
            BooleanFactsCompleteOut = 0
        ElseIf ParameterIsBoolean <> 0 Then
            BooleanParameterCount += 1
        End If

        If AnyPointerTypeKnown = 0 Then
            AnyPointerFactsCompleteOut = 0
        ElseIf ParameterIsAnyPointer <> 0 Then
            AnyPointerParameterCount += 1
        End If
    Next I

    BooleanParameterCountOut = BooleanParameterCount
    AnyPointerParameterCountOut = AnyPointerParameterCount
    Return -1
End Function

Function FblintSemanticHeaderSkipTrivia( _
    ByRef HeaderText As String, ByVal EndPosition As LongInt, _
    ByRef Position As LongInt) As Integer

    Dim As LongInt BlockCommentDepth
    Dim As String CharacterText
    Dim As String PairText

    If EndPosition < 0 OrElse EndPosition > Len(HeaderText) OrElse _
       Position < 1 Then
        Return 0
    End If

    Do While Position <= EndPosition
        CharacterText = Mid(HeaderText, Position, 1)
        If CharacterText = " " OrElse CharacterText = Chr(9) OrElse _
           CharacterText = Chr(10) OrElse CharacterText = Chr(13) Then
            Position += 1
            Continue Do
        End If

        If CharacterText = "'" Then
            Do While Position <= EndPosition
                If Mid(HeaderText, Position, 1) = Chr(10) Then Exit Do
                Position += 1
            Loop
            Continue Do
        End If

        PairText = ""
        If Position < EndPosition Then
            PairText = Mid(HeaderText, Position, 2)
        End If
        If PairText <> "/'" Then Exit Do

        BlockCommentDepth = 1
        Position += 2
        Do While Position <= EndPosition AndAlso BlockCommentDepth > 0
            PairText = ""
            If Position < EndPosition Then
                PairText = Mid(HeaderText, Position, 2)
            End If

            If PairText = "/'" Then
                BlockCommentDepth += 1
                Position += 2
            ElseIf PairText = "'/" Then
                BlockCommentDepth -= 1
                Position += 2
            Else
                Position += 1
            End If
        Loop
        If BlockCommentDepth <> 0 Then Return 0
    Loop

    Return -1
End Function

Function FblintSemanticHeaderBooleanLiteralOffset( _
    ByRef HeaderText As String, ByVal ValueStart As LongInt, _
    ByVal ValueEnd As LongInt, _
    ByRef LiteralLengthOut As LongInt) As LongInt

    Dim As LongInt Position
    Dim As LongInt GroupDepth
    Dim As LongInt TokenStart
    Dim As LongInt TokenEnd
    Dim As String TokenText

    LiteralLengthOut = 0
    If ValueStart < 1 OrElse ValueEnd < ValueStart OrElse _
       ValueEnd > Len(HeaderText) Then
        Return 0
    End If

    Position = ValueStart
    If FblintSemanticHeaderSkipTrivia( _
       HeaderText, ValueEnd, Position) = 0 Then
        Return 0
    End If

    Do While Position <= ValueEnd
        If Mid(HeaderText, Position, 1) <> "(" Then Exit Do
        GroupDepth += 1
        If GroupDepth > FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES Then
            Return 0
        End If
        Position += 1
        If FblintSemanticHeaderSkipTrivia( _
           HeaderText, ValueEnd, Position) = 0 Then
            Return 0
        End If
    Loop

    If Position > ValueEnd OrElse _
       FblintSemanticHeaderIdentifierCharacter( _
           Mid(HeaderText, Position, 1)) = 0 Then
        Return 0
    End If

    TokenStart = Position
    TokenEnd = Position + 1
    Do While TokenEnd <= ValueEnd
        If FblintSemanticHeaderIdentifierCharacter( _
           Mid(HeaderText, TokenEnd, 1)) = 0 Then
            Exit Do
        End If
        TokenEnd += 1
    Loop
    TokenText = UCase(Mid(HeaderText, TokenStart, TokenEnd - TokenStart))
    If TokenText <> "TRUE" AndAlso TokenText <> "FALSE" AndAlso _
       TokenText <> "__TRUE" AndAlso TokenText <> "__FALSE" Then
        Return 0
    End If
    Position = TokenEnd

    If FblintSemanticHeaderSkipTrivia( _
       HeaderText, ValueEnd, Position) = 0 Then
        Return 0
    End If
    Do While GroupDepth > 0
        If Position > ValueEnd OrElse _
           Mid(HeaderText, Position, 1) <> ")" Then
            Return 0
        End If
        GroupDepth -= 1
        Position += 1
        If FblintSemanticHeaderSkipTrivia( _
           HeaderText, ValueEnd, Position) = 0 Then
            Return 0
        End If
    Loop

    If Position <= ValueEnd Then Return 0
    LiteralLengthOut = TokenEnd - TokenStart
    Return TokenStart
End Function

Function FblintSemanticCommitProcedureHeaderParameter( _
    ByRef HeaderText As String, ByVal SegmentEndOffset As LongInt, _
    ByVal RequireParameterText As Integer, _
    ByVal SegmentHasText As Integer, ByVal SegmentDotCount As LongInt, _
    ByVal SegmentHasNonDot As Integer, _
    ByVal SegmentDirectCount As LongInt, _
    ByVal SegmentParameterFact As LongInt, _
    ByVal SegmentDefaultValueStart As LongInt, _
    DirectParameterFacts() As LongInt, _
    DirectParameterBooleanDefaultOffsets() As LongInt, _
    DirectParameterBooleanDefaultLengths() As LongInt, _
    ByRef DirectParameterFactCount As LongInt, _
    ByRef ParameterCount As LongInt) As Integer

    If SegmentHasText = 0 Then
        If SegmentDirectCount <> 0 OrElse RequireParameterText <> 0 Then
            Return 0
        End If
        Return -1
    End If

    If SegmentDotCount = 3 AndAlso SegmentHasNonDot = 0 Then
        If SegmentDirectCount <> 0 Then Return 0
        Return -1
    End If

    If SegmentDirectCount <> 1 OrElse _
       DirectParameterFactCount >= _
           FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
        Return 0
    End If

    DirectParameterBooleanDefaultOffsets(DirectParameterFactCount) = _
        FblintSemanticHeaderBooleanLiteralOffset( _
            HeaderText, SegmentDefaultValueStart, SegmentEndOffset, _
            DirectParameterBooleanDefaultLengths( _
                DirectParameterFactCount))
    DirectParameterFacts(DirectParameterFactCount) = SegmentParameterFact
    DirectParameterFactCount += 1
    ParameterCount += 1
    Return -1
End Function

Function FblintSemanticHeaderSourcePosition( _
    ByRef HeaderText As String, ByVal SourceOffset As LongInt, _
    ByVal HeaderStartLine As LongInt, _
    ByRef SourceLineOut As LongInt, _
    ByRef SourceColumnOut As LongInt) As Integer

    Dim As LongInt Position

    SourceLineOut = 0
    SourceColumnOut = 0
    If SourceOffset < 1 OrElse SourceOffset > Len(HeaderText) OrElse _
       HeaderStartLine < 1 Then
        Return 0
    End If

    SourceLineOut = HeaderStartLine
    SourceColumnOut = 1
    For Position = 1 To SourceOffset - 1
        If Mid(HeaderText, Position, 1) = Chr(10) Then
            SourceLineOut += 1
            SourceColumnOut = 1
        Else
            SourceColumnOut += 1
        End If
    Next Position

    Return -1
End Function

Function FblintSemanticConsumeProcedureHeaderLexicalState( _
    ByRef HeaderText As String, ByVal CharacterText As String, _
    ByVal PairText As String, ByRef Position As LongInt, _
    ByRef InString As Integer, ByRef EscapedString As Integer, _
    ByRef InLineComment As Integer, ByRef BlockCommentDepth As Integer, _
    ByVal ParameterListSeen As Integer, _
    ByVal ParenthesisDepth As LongInt, ByVal BraceDepth As LongInt, _
    ByVal SquareDepth As LongInt, _
    ByRef SegmentHasText As Integer, _
    ByRef SegmentHasNonDot As Integer) As Integer

    If BlockCommentDepth > 0 Then
        If PairText = "/'" Then
            BlockCommentDepth += 1
            Position += 1
        ElseIf PairText = "'/" Then
            BlockCommentDepth -= 1
            Position += 1
        End If
        Return 1
    End If

    If InLineComment <> 0 Then
        If CharacterText = Chr(10) Then InLineComment = 0
        Return 1
    End If

    If InString <> 0 Then
        If CharacterText = Chr(10) Then Return 0
        If EscapedString <> 0 AndAlso CharacterText = "\" Then
            Position += 1
        ElseIf CharacterText = Chr(34) Then
            If EscapedString = 0 AndAlso _
               Position < Len(HeaderText) AndAlso _
               Mid(HeaderText, Position + 1, 1) = Chr(34) Then
                Position += 1
            Else
                InString = 0
                EscapedString = 0
            End If
        End If
        Return 1
    End If

    If CharacterText = Chr(34) Then
        InString = -1
        If Position > 1 AndAlso Mid(HeaderText, Position - 1, 1) = "!" Then
            EscapedString = -1
        End If
        If ParameterListSeen <> 0 AndAlso ParenthesisDepth = 1 AndAlso _
           BraceDepth = 0 AndAlso SquareDepth = 0 Then
            SegmentHasText = -1
            SegmentHasNonDot = -1
        End If
        Return 1
    End If

    If CharacterText = "'" Then
        InLineComment = -1
        Return 1
    End If

    If PairText = "/'" Then
        BlockCommentDepth = 1
        Position += 1
        Return 1
    End If

    Return -1
End Function

Function FblintSemanticConsumeProcedureHeaderPrefix( _
    ByRef HeaderText As String, ByRef Position As LongInt, _
    ByVal CharacterText As String, ByRef ParameterListSeen As Integer, _
    ByRef ParenthesisDepth As LongInt, _
    ByRef NextParameterFact As LongInt, _
    ByVal ParameterFactCount As LongInt, _
    ByRef BooleanFactsCompleteOut As Integer, _
    ByRef AnyPointerFactsCompleteOut As Integer) As Integer

    Dim As LongInt TokenEnd
    Dim As String TokenText

    If CharacterText = "(" Then
        ParameterListSeen = -1
        ParenthesisDepth = 1
        Return -1
    End If

    If FblintSemanticHeaderIdentifierCharacter(CharacterText) Then
        TokenEnd = Position + 1
        Do While TokenEnd <= Len(HeaderText)
            If FblintSemanticHeaderIdentifierCharacter( _
               Mid(HeaderText, TokenEnd, 1)) = 0 Then
                Exit Do
            End If
            TokenEnd += 1
        Loop
        TokenText = UCase(Mid(HeaderText, Position, TokenEnd - Position))
        If TokenText = "AS" Then
            If NextParameterFact <> ParameterFactCount Then Return 0
            BooleanFactsCompleteOut = -1
            AnyPointerFactsCompleteOut = -1
            Return 1
        End If
        Position = TokenEnd - 1
    End If

    Return -1
End Function

Function FblintSemanticRecordProcedureHeaderDefaultStart( _
    ByVal ParenthesisDepth As LongInt, ByVal BraceDepth As LongInt, _
    ByVal SquareDepth As LongInt, ByVal CharacterText As String, _
    ByVal PairText As String, ByVal Position As LongInt, _
    ByRef SegmentDefaultValueStart As LongInt) As Integer

    If ParenthesisDepth = 1 AndAlso BraceDepth = 0 AndAlso _
       SquareDepth = 0 AndAlso CharacterText = "=" AndAlso _
       SegmentDefaultValueStart = 0 Then
        SegmentDefaultValueStart = Position + 1
        If PairText = "=>" Then SegmentDefaultValueStart += 1
    End If

    Return -1
End Function

Function FblintSemanticCountProcedureHeaderParameters( _
    ByRef HeaderText As String, ByVal ProcedureNameEndOffset As LongInt, _
    ParameterFacts() As FblintSemanticProcedureParameterFact, _
    ByVal ParameterFactCount As LongInt, _
    ParameterFactIndexesOut() As LongInt, _
    ParameterBooleanDefaultOffsetsOut() As LongInt, _
    ParameterBooleanDefaultLengthsOut() As LongInt, _
    ByRef ParameterFactIndexCountOut As LongInt, _
    ByRef ParameterCountOut As LongInt, _
    ByRef BooleanParameterCountOut As LongInt, _
    ByRef BooleanFactsCompleteOut As Integer, _
    ByRef AnyPointerParameterCountOut As LongInt, _
    ByRef AnyPointerFactsCompleteOut As Integer) As Integer

    Dim As LongInt Position
    Dim As LongInt NextParameterFact
    Dim As LongInt SegmentParameterFact
    Dim As LongInt I
    Dim As LongInt DirectParameterFactCount
    Dim As LongInt SegmentDirectCount
    Dim As LongInt ParenthesisDepth
    Dim As LongInt BraceDepth
    Dim As LongInt SquareDepth
    Dim As LongInt ParameterCount
    Dim As LongInt SegmentDefaultValueStart
    Dim As Integer LexicalState
    Dim As Integer PrefixState
    Dim As Integer InString
    Dim As Integer EscapedString
    Dim As Integer InLineComment
    Dim As Integer BlockCommentDepth
    Dim As Integer ParameterListSeen
    Dim As Integer ParameterListClosed
    Dim As Integer SegmentHasText
    Dim As Integer SegmentHasNonDot
    Dim As Integer SegmentDotCount
    Dim As String CharacterText
    Dim As String PairText
    Dim As LongInt DirectParameterFacts( _
        0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
    Dim As LongInt DirectParameterBooleanDefaultOffsets( _
        0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
    Dim As LongInt DirectParameterBooleanDefaultLengths( _
        0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)

    ' Schema 12 binds nested callback parameters but does not link each formal
    ' to a parent procedure. Match those bindings by source offset, then count
    ' only names at the outer signature's delimiter depth.
    ParameterCountOut = 0
    ParameterFactIndexCountOut = 0
    BooleanParameterCountOut = 0
    BooleanFactsCompleteOut = 0
    AnyPointerParameterCountOut = 0
    AnyPointerFactsCompleteOut = 0
    If ProcedureNameEndOffset < 1 OrElse _
       ProcedureNameEndOffset >= Len(HeaderText) OrElse _
       ParameterFactCount < 0 OrElse _
       ParameterFactCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
        Return 0
    End If
    ' Internal callers supply the fixed maximum-sized fact-index array.

    NextParameterFact = 0
    For Position = ProcedureNameEndOffset + 1 To Len(HeaderText)
        CharacterText = Mid(HeaderText, Position, 1)
        PairText = ""
        If Position < Len(HeaderText) Then
            PairText = Mid(HeaderText, Position, 2)
        End If

        LexicalState = FblintSemanticConsumeProcedureHeaderLexicalState( _
            HeaderText, CharacterText, PairText, Position, InString, _
            EscapedString, InLineComment, BlockCommentDepth, _
            ParameterListSeen, ParenthesisDepth, BraceDepth, SquareDepth, _
            SegmentHasText, SegmentHasNonDot)
        If LexicalState = 0 Then Return 0
        If LexicalState = 1 Then Continue For

        If NextParameterFact < ParameterFactCount Then
            If ParameterFacts(NextParameterFact).SourceOffset < Position Then
                Return 0
            End If
            If ParameterFacts(NextParameterFact).SourceOffset = Position Then
                If ParameterListSeen = 0 OrElse ParenthesisDepth = 0 Then
                    Return 0
                End If
                If ParenthesisDepth = 1 AndAlso BraceDepth = 0 AndAlso _
                   SquareDepth = 0 Then
                    SegmentDirectCount += 1
                    SegmentParameterFact = NextParameterFact
                    SegmentHasText = -1
                    SegmentHasNonDot = -1
                End If
                NextParameterFact += 1
            End If
        End If

        If ParameterListSeen = 0 Then
            PrefixState = FblintSemanticConsumeProcedureHeaderPrefix( _
                HeaderText, Position, CharacterText, ParameterListSeen, _
                ParenthesisDepth, NextParameterFact, ParameterFactCount, _
                BooleanFactsCompleteOut, AnyPointerFactsCompleteOut)
            If PrefixState = 0 Then Return 0
            If PrefixState = 1 Then Return -1
            Continue For
        End If

        If CharacterText = "(" Then
            If ParenthesisDepth = 1 AndAlso BraceDepth = 0 AndAlso _
               SquareDepth = 0 Then
                SegmentHasText = -1
                SegmentHasNonDot = -1
            End If
            ParenthesisDepth += 1
            Continue For
        End If

        If CharacterText = ")" Then
            If ParenthesisDepth <= 0 Then Return 0
            If ParenthesisDepth > 1 Then
                ParenthesisDepth -= 1
                Continue For
            End If

            If BraceDepth <> 0 OrElse SquareDepth <> 0 Then Return 0
            If FblintSemanticCommitProcedureHeaderParameter( _
               HeaderText, Position - 1, 0, SegmentHasText, _
               SegmentDotCount, SegmentHasNonDot, SegmentDirectCount, _
               SegmentParameterFact, SegmentDefaultValueStart, _
               DirectParameterFacts(), _
               DirectParameterBooleanDefaultOffsets(), _
               DirectParameterBooleanDefaultLengths(), _
               DirectParameterFactCount, ParameterCount) = 0 Then
                Return 0
            End If

            ParenthesisDepth = 0
            ParameterListClosed = -1
            Exit For
        End If

        If ParenthesisDepth = 1 AndAlso BraceDepth = 0 AndAlso _
           SquareDepth = 0 AndAlso CharacterText = "," Then
            If FblintSemanticCommitProcedureHeaderParameter( _
               HeaderText, Position - 1, -1, SegmentHasText, _
               SegmentDotCount, SegmentHasNonDot, SegmentDirectCount, _
               SegmentParameterFact, SegmentDefaultValueStart, _
               DirectParameterFacts(), _
               DirectParameterBooleanDefaultOffsets(), _
               DirectParameterBooleanDefaultLengths(), _
               DirectParameterFactCount, ParameterCount) = 0 Then
                Return 0
            End If
            SegmentHasText = 0
            SegmentHasNonDot = 0
            SegmentDotCount = 0
            SegmentDirectCount = 0
            SegmentParameterFact = 0
            SegmentDefaultValueStart = 0
            Continue For
        End If

        FblintSemanticRecordProcedureHeaderDefaultStart( _
            ParenthesisDepth, BraceDepth, SquareDepth, CharacterText, _
            PairText, Position, SegmentDefaultValueStart)

        If ParenthesisDepth = 1 AndAlso BraceDepth = 0 AndAlso _
           SquareDepth = 0 AndAlso CharacterText <> " " AndAlso _
           CharacterText <> Chr(9) AndAlso CharacterText <> Chr(13) AndAlso _
           CharacterText <> Chr(10) Then
            SegmentHasText = -1
            If SegmentHasNonDot = 0 AndAlso SegmentDotCount < 3 AndAlso _
               CharacterText = "." Then
                SegmentDotCount += 1
            Else
                SegmentHasNonDot = -1
            End If
        End If

        If ParenthesisDepth = 1 AndAlso CharacterText = "{" Then
            BraceDepth += 1
        ElseIf ParenthesisDepth = 1 AndAlso CharacterText = "}" Then
            If BraceDepth = 0 Then Return 0
            BraceDepth -= 1
        ElseIf ParenthesisDepth = 1 AndAlso CharacterText = "[" Then
            SquareDepth += 1
        ElseIf ParenthesisDepth = 1 AndAlso CharacterText = "]" Then
            If SquareDepth = 0 Then Return 0
            SquareDepth -= 1
        End If
    Next Position

    If ParameterListSeen = 0 Then
        If ParameterFactCount <> 0 Then Return 0
        BooleanFactsCompleteOut = -1
        AnyPointerFactsCompleteOut = -1
    ElseIf ParameterListClosed = 0 OrElse _
           NextParameterFact <> ParameterFactCount Then
        Return 0
    Else
        If FblintSemanticCountProcedureParameterTypes( _
           HeaderText, ParameterFacts(), ParameterFactCount, _
           DirectParameterFacts(), DirectParameterFactCount, _
           BooleanParameterCountOut, BooleanFactsCompleteOut, _
           AnyPointerParameterCountOut, AnyPointerFactsCompleteOut) = 0 Then
            Return 0
        End If
    End If

    For I = 0 To DirectParameterFactCount - 1
        ParameterFactIndexesOut(I) = DirectParameterFacts(I)
        ParameterBooleanDefaultOffsetsOut(I) = _
            DirectParameterBooleanDefaultOffsets(I)
        ParameterBooleanDefaultLengthsOut(I) = _
            DirectParameterBooleanDefaultLengths(I)
    Next I
    ParameterFactIndexCountOut = DirectParameterFactCount
    ParameterCountOut = ParameterCount
    Return -1
End Function

Function FblintSemanticParameterDuplicateCheckAvailable( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal ParameterSymbolId As LongInt) As Integer

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 OrElse _
       ParameterSymbolId <= 0 OrElse LineNumber < 1 Then
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticFindUniqueProcedureHeaderSpan( _
    ByVal LineNumber As LongInt, ByRef SpanIndexOut As LongInt) As Integer

    Dim As LongInt I

    SpanIndexOut = -1
    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If FblintSemanticProcedureSpans(I).HeaderStartLine < 1 OrElse _
           FblintSemanticProcedureSpans(I).StartLine < _
               FblintSemanticProcedureSpans(I).HeaderStartLine OrElse _
           FblintSemanticProcedureSpans(I).StartLine - _
               FblintSemanticProcedureSpans(I).HeaderStartLine >= _
                   FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES Then
            Continue For
        End If

        If LineNumber >= _
               FblintSemanticProcedureSpans(I).HeaderStartLine AndAlso _
           LineNumber <= FblintSemanticProcedureSpans(I).StartLine Then
            If SpanIndexOut >= 0 Then
                SpanIndexOut = -1
                Return 0
            End If
            SpanIndexOut = I
        End If
    Next I

    If SpanIndexOut < 0 Then Return 0
    Return -1
End Function

Function FblintSemanticHeaderLineCanBeAnalyzed( _
    ByRef HeaderText As String, ByRef HeaderLine As String) As Integer

    Dim As LongInt CharacterIndex

    If Len(HeaderText) + Len(HeaderLine) + 1 > _
       FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_CHARS OrElse _
       Left(LTrim(HeaderLine), 1) = "#" Then
        Return 0
    End If

    For CharacterIndex = 1 To Len(HeaderLine)
        If Asc(Mid(HeaderLine, CharacterIndex, 1)) > 127 OrElse _
           Asc(Mid(HeaderLine, CharacterIndex, 1)) = 0 Then
            Return 0
        End If
    Next CharacterIndex

    Return -1
End Function

Function FblintSemanticCollectHeaderParameterFactsOnLine( _
    ByVal LineCursor As LongInt, ByVal HeaderStartLine As LongInt, _
    ByVal LineBaseOffset As LongInt, ByRef HeaderLine As String, _
    ByVal ProcedureSymbolId As LongInt, _
    ByRef ProcedureNameEndOffset As LongInt, _
    ByRef ProcedureNameBindingSeen As Integer, _
    ByRef ParameterFactCount As LongInt, _
    ParameterFacts() As FblintSemanticProcedureParameterFact) As Integer

    Dim As LongInt DeclarationIndex
    Dim As LongInt DeclarationSymbolId
    Dim As LongInt ClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId

    DeclarationIndex = _
        FblintSemanticBindingDeclarationHead(LineCursor)
    Do While DeclarationIndex >= 0
        If DeclarationIndex >= FblintSemanticBindingDeclarationCount OrElse _
           FblintSemanticBindingDeclarations( _
               DeclarationIndex).LineNumber <> LineCursor Then
            Return 0
        End If

        DeclarationSymbolId = _
            FblintSemanticBindingDeclarations(DeclarationIndex).SymbolId
        If FblintSemanticSymbolCompilerAttributesForId( _
           DeclarationSymbolId, ClassId, SymbolAttributes, _
           ProcedureAttributes, DataTypeId, SubTypeId) = 0 Then
            Return 0
        End If

        If LineCursor = HeaderStartLine AndAlso _
           DeclarationSymbolId = ProcedureSymbolId Then
            If ProcedureNameBindingSeen <> 0 OrElse _
               FblintSemanticBindingDeclarations( _
                   DeclarationIndex).EndColumn <= 0 OrElse _
               FblintSemanticBindingDeclarations( _
                   DeclarationIndex).EndColumn > Len(HeaderLine) Then
                Return 0
            End If
            ProcedureNameEndOffset = LineBaseOffset + _
                FblintSemanticBindingDeclarations( _
                    DeclarationIndex).EndColumn
            ProcedureNameBindingSeen = -1
        End If

        If ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
            If ParameterFactCount >= _
               FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
                Return 0
            End If
            If FblintSemanticBindingDeclarations( _
               DeclarationIndex).StartColumn < 0 OrElse _
               FblintSemanticBindingDeclarations( _
               DeclarationIndex).EndColumn <= _
                   FblintSemanticBindingDeclarations( _
                       DeclarationIndex).StartColumn OrElse _
               FblintSemanticBindingDeclarations( _
               DeclarationIndex).EndColumn > Len(HeaderLine) Then
                Return 0
            End If

            ParameterFacts(ParameterFactCount).SymbolId = _
                DeclarationSymbolId
            ParameterFacts(ParameterFactCount).DataTypeId = DataTypeId
            ParameterFacts(ParameterFactCount).SubTypeId = SubTypeId
            ParameterFacts(ParameterFactCount).SymbolAttributes = _
                SymbolAttributes
            ParameterFacts(ParameterFactCount).SourceOffset = _
                LineBaseOffset + _
                FblintSemanticBindingDeclarations( _
                    DeclarationIndex).StartColumn + 1
            ParameterFacts(ParameterFactCount).SourceLength = _
                FblintSemanticBindingDeclarations( _
                    DeclarationIndex).EndColumn - _
                FblintSemanticBindingDeclarations( _
                    DeclarationIndex).StartColumn
            ParameterFactCount += 1
        End If

        DeclarationIndex = FblintSemanticBindingDeclarations( _
            DeclarationIndex).NextOnLine
    Loop

    Return -1
End Function



Function FblintSemanticProcedureParameterCountsAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef ParameterCountOut As LongInt, _
    ByRef BooleanParameterCountOut As LongInt, _
    ByRef BooleanFactsCompleteOut As Integer, _
    ByRef AnyPointerParameterCountOut As LongInt, _
    ByRef AnyPointerFactsCompleteOut As Integer, _
    ByRef HeaderStartLineOut As LongInt, _
    ByVal RequestedParameterIndex As LongInt, _
    ByRef RequestedParameterIsBooleanOut As Integer, _
    ByRef RequestedParameterSourceLineOut As LongInt, _
    ByRef RequestedParameterSourceColumnOut As LongInt, _
    ByRef RequestedBooleanDefaultSourceLineOut As LongInt, _
    ByRef RequestedBooleanDefaultSourceColumnOut As LongInt, _
    ByRef RequestedBooleanDefaultLengthOut As LongInt) As Integer

    Dim As LongInt I
    Dim As LongInt ProcedureSymbolId
    Dim As LongInt HeaderStartLine
    Dim As LongInt LineCursor
    Dim As LongInt LineBaseOffset
    Dim As LongInt CacheIndex
    Dim As LongInt CacheResult
    Dim As LongInt SourceLineIndex
    Dim As LongInt ProcedureNameEndOffset
    Dim As LongInt ParameterFactCount
    Dim As LongInt ParameterFactIndexCount
    Dim As LongInt FactIndex
    Dim As LongInt ShiftIndex
    Dim As LongInt SourceLineCursor
    Dim As LongInt SourceColumnCursor
    Dim As LongInt BooleanDefaultOffset
    Dim As Integer ProcedureNameBindingSeen
    Dim As Integer RequestedBooleanTypeKnown
    Dim As Integer RequestedParameterIsBoolean
    Dim As Integer RequestedAnyPointerTypeKnown
    Dim As Integer RequestedParameterIsAnyPointer
    Dim As String HeaderText
    Dim As String HeaderLine
    Dim As FblintSemanticProcedureParameterFact CurrentParameterFact
    Dim As FblintSemanticProcedureParameterFact ParameterFacts( _
        0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
    Dim As LongInt ParameterFactIndexes( _
        0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
    Dim As LongInt ParameterBooleanDefaultOffsets( _
        0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)
    Dim As LongInt ParameterBooleanDefaultLengths( _
        0 To FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS - 1)

    ParameterCountOut = 0
    BooleanParameterCountOut = 0
    BooleanFactsCompleteOut = 0
    AnyPointerParameterCountOut = 0
    AnyPointerFactsCompleteOut = 0
    HeaderStartLineOut = 0
    RequestedParameterIsBooleanOut = 0
    RequestedParameterSourceLineOut = 0
    RequestedParameterSourceColumnOut = 0
    RequestedBooleanDefaultSourceLineOut = 0
    RequestedBooleanDefaultSourceColumnOut = 0
    RequestedBooleanDefaultLengthOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 OrElse LineNumber < 1 OrElse _
       RequestedParameterIndex < -1 Then
        Return 0
    End If

    ProcedureSymbolId = 0
    HeaderStartLine = 0
    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If FblintSemanticProcedureSpans(I).StartLine = LineNumber Then
            If ProcedureSymbolId = 0 Then
                ProcedureSymbolId = FblintSemanticProcedureSpans(I).SymbolId
                HeaderStartLine = FblintSemanticProcedureSpans(I).HeaderStartLine
            ElseIf ProcedureSymbolId <> _
                   FblintSemanticProcedureSpans(I).SymbolId OrElse _
                   HeaderStartLine <> _
                       FblintSemanticProcedureSpans(I).HeaderStartLine Then
                Return 0
            End If
        End If
    Next I

    If ProcedureSymbolId <= 0 OrElse HeaderStartLine < 1 OrElse _
       HeaderStartLine > LineNumber OrElse _
       LineNumber - HeaderStartLine >= _
           FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES Then
        Return 0
    End If

    CacheResult = SourceCacheLoad(FilePath)
    If CacheResult <= 0 Then Return 0
    CacheIndex = CacheResult - 1
    If CacheIndex < 0 OrElse CacheIndex >= SourceCacheFileCount OrElse _
       SourceCacheFiles(CacheIndex).Valid = 0 OrElse _
       SourceCacheFiles(CacheIndex).HasNulBytes <> 0 Then
        Return 0
    End If

    For LineCursor = HeaderStartLine To LineNumber
        SourceLineIndex = SourceCacheFiles(CacheIndex).FirstLineIndex + _
            LineCursor - 1
        If SourceLineIndex < 0 OrElse _
           SourceLineIndex >= SourceCacheLineCount OrElse _
           LineCursor > SourceCacheFiles(CacheIndex).LineCount Then
            Return 0
        End If

        HeaderLine = SourceCacheLines(SourceLineIndex)
        LineBaseOffset = Len(HeaderText)
        If FblintSemanticHeaderLineCanBeAnalyzed( _
           HeaderText, HeaderLine) = 0 OrElse _
           FblintSemanticCollectHeaderParameterFactsOnLine( _
               LineCursor, HeaderStartLine, LineBaseOffset, HeaderLine, _
               ProcedureSymbolId, ProcedureNameEndOffset, _
               ProcedureNameBindingSeen, ParameterFactCount, _
               ParameterFacts()) = 0 Then
            Return 0
        End If

        HeaderText += HeaderLine + Chr(10)
    Next LineCursor

    If ProcedureNameBindingSeen = 0 Then Return 0

    For FactIndex = 1 To ParameterFactCount - 1
        CurrentParameterFact = ParameterFacts(FactIndex)
        ShiftIndex = FactIndex - 1
        Do While ShiftIndex >= 0
            If ParameterFacts(ShiftIndex).SourceOffset <= _
               CurrentParameterFact.SourceOffset Then
                Exit Do
            End If
            ParameterFacts(ShiftIndex + 1) = ParameterFacts(ShiftIndex)
            ShiftIndex -= 1
        Loop
        ParameterFacts(ShiftIndex + 1) = CurrentParameterFact
    Next FactIndex

    For FactIndex = 1 To ParameterFactCount - 1
        If ParameterFacts(FactIndex - 1).SourceOffset = _
           ParameterFacts(FactIndex).SourceOffset Then
            Return 0
        End If
    Next FactIndex

    If FblintSemanticCountProcedureHeaderParameters( _
       HeaderText, ProcedureNameEndOffset, ParameterFacts(), _
       ParameterFactCount, ParameterFactIndexes(), _
       ParameterBooleanDefaultOffsets(), ParameterBooleanDefaultLengths(), _
       ParameterFactIndexCount, ParameterCountOut, _
       BooleanParameterCountOut, BooleanFactsCompleteOut, _
       AnyPointerParameterCountOut, AnyPointerFactsCompleteOut) = 0 Then
        ParameterCountOut = 0
        BooleanParameterCountOut = 0
        BooleanFactsCompleteOut = 0
        AnyPointerParameterCountOut = 0
        AnyPointerFactsCompleteOut = 0
        Return 0
    End If

    If RequestedParameterIndex >= 0 Then
        If RequestedParameterIndex >= ParameterFactIndexCount Then Return 0
        FactIndex = ParameterFactIndexes(RequestedParameterIndex)
        If FactIndex < 0 OrElse FactIndex >= ParameterFactCount OrElse _
           FblintSemanticProcedureParameterFlags( _
               HeaderText, ParameterFacts(), ParameterFactCount, FactIndex, _
               RequestedBooleanTypeKnown, RequestedParameterIsBoolean, _
               RequestedAnyPointerTypeKnown, _
               RequestedParameterIsAnyPointer) = 0 OrElse _
           RequestedBooleanTypeKnown = 0 Then
            Return 0
        End If
        RequestedParameterIsBooleanOut = RequestedParameterIsBoolean

        If FblintSemanticHeaderSourcePosition( _
           HeaderText, ParameterFacts(FactIndex).SourceOffset, _
           HeaderStartLine, SourceLineCursor, SourceColumnCursor) = 0 Then
            Return 0
        End If

        RequestedParameterSourceLineOut = SourceLineCursor
        RequestedParameterSourceColumnOut = SourceColumnCursor

        BooleanDefaultOffset = _
            ParameterBooleanDefaultOffsets(RequestedParameterIndex)
        If BooleanDefaultOffset > 0 Then
            If FblintSemanticHeaderSourcePosition( _
               HeaderText, BooleanDefaultOffset, HeaderStartLine, _
               RequestedBooleanDefaultSourceLineOut, _
               RequestedBooleanDefaultSourceColumnOut) = 0 Then
                Return 0
            End If
            RequestedBooleanDefaultLengthOut = _
                ParameterBooleanDefaultLengths(RequestedParameterIndex)
        End If
    End If

    HeaderStartLineOut = HeaderStartLine
    Return -1
End Function

Function FblintSemanticProcedureParameterCountAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef ParameterCountOut As LongInt) As Integer

    Dim As LongInt BooleanParameterCount
    Dim As Integer BooleanFactsComplete
    Dim As LongInt AnyPointerParameterCount
    Dim As Integer AnyPointerFactsComplete
    Dim As LongInt HeaderStartLine
    Dim As LongInt RequestedParameterSourceLine
    Dim As LongInt RequestedParameterSourceColumn
    Dim As LongInt RequestedBooleanDefaultSourceLine
    Dim As LongInt RequestedBooleanDefaultSourceColumn
    Dim As LongInt RequestedBooleanDefaultLength
    Dim As Integer RequestedParameterIsBoolean

    Return FblintSemanticProcedureParameterCountsAtLine( _
        FilePath, LineNumber, ParameterCountOut, _
        BooleanParameterCount, BooleanFactsComplete, _
        AnyPointerParameterCount, AnyPointerFactsComplete, HeaderStartLine, _
        -1, RequestedParameterIsBoolean, _
        RequestedParameterSourceLine, RequestedParameterSourceColumn, _
        RequestedBooleanDefaultSourceLine, _
        RequestedBooleanDefaultSourceColumn, RequestedBooleanDefaultLength)
End Function

Function FblintSemanticProcedureBooleanParameterCountAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef BooleanParameterCountOut As LongInt) As Integer

    Dim As LongInt ParameterCount
    Dim As Integer BooleanFactsComplete
    Dim As LongInt AnyPointerParameterCount
    Dim As Integer AnyPointerFactsComplete
    Dim As LongInt HeaderStartLine
    Dim As LongInt RequestedParameterSourceLine
    Dim As LongInt RequestedParameterSourceColumn
    Dim As LongInt RequestedBooleanDefaultSourceLine
    Dim As LongInt RequestedBooleanDefaultSourceColumn
    Dim As LongInt RequestedBooleanDefaultLength
    Dim As Integer RequestedParameterIsBoolean

    If FblintSemanticProcedureParameterCountsAtLine( _
       FilePath, LineNumber, ParameterCount, BooleanParameterCountOut, _
       BooleanFactsComplete, AnyPointerParameterCount, _
       AnyPointerFactsComplete, HeaderStartLine, -1, _
       RequestedParameterIsBoolean, RequestedParameterSourceLine, _
       RequestedParameterSourceColumn, RequestedBooleanDefaultSourceLine, _
       RequestedBooleanDefaultSourceColumn, RequestedBooleanDefaultLength) = 0 OrElse _
       BooleanFactsComplete = 0 Then
        BooleanParameterCountOut = 0
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticProcedureCallParameterBooleanType( _
    ByRef FilePath As String, ByVal ProcedureSymbolId As LongInt, _
    ByVal ParameterIndex As LongInt, _
    ByRef IsBooleanOut As Integer, _
    ByRef ParameterSourceLineOut As LongInt, _
    ByRef ParameterSourceColumnOut As LongInt) As Integer

    Dim As LongInt I
    Dim As LongInt ProcedureStartLine
    Dim As LongInt ParameterCount
    Dim As LongInt BooleanParameterCount
    Dim As LongInt AnyPointerParameterCount
    Dim As LongInt HeaderStartLine
    Dim As Integer BooleanFactsComplete
    Dim As Integer AnyPointerFactsComplete
    Dim As LongInt BooleanDefaultSourceLine
    Dim As LongInt BooleanDefaultSourceColumn
    Dim As LongInt BooleanDefaultLength

    IsBooleanOut = 0
    ParameterSourceLineOut = 0
    ParameterSourceColumnOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 OrElse _
       ProcedureSymbolId <= 0 OrElse ParameterIndex < 0 Then
        Return 0
    End If

    ProcedureStartLine = 0
    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If FblintSemanticProcedureSpans(I).SymbolId = ProcedureSymbolId Then
            If ProcedureStartLine <> 0 Then Return 0
            ProcedureStartLine = FblintSemanticProcedureSpans(I).StartLine
        End If
    Next I
    If ProcedureStartLine < 1 Then Return 0

    If FblintSemanticProcedureParameterCountsAtLine( _
       FilePath, ProcedureStartLine, ParameterCount, _
       BooleanParameterCount, BooleanFactsComplete, _
       AnyPointerParameterCount, AnyPointerFactsComplete, HeaderStartLine, _
       ParameterIndex, IsBooleanOut, ParameterSourceLineOut, _
       ParameterSourceColumnOut, BooleanDefaultSourceLine, _
       BooleanDefaultSourceColumn, BooleanDefaultLength) = 0 OrElse _
       BooleanFactsComplete = 0 OrElse ParameterIndex >= ParameterCount Then
        IsBooleanOut = 0
        ParameterSourceLineOut = 0
        ParameterSourceColumnOut = 0
        Return 0
    End If

    Return -1
End Function

Function FblintSemanticProcedureCallParameterBooleanDefault( _
    ByRef FilePath As String, ByVal ProcedureSymbolId As LongInt, _
    ByVal ParameterIndex As LongInt, _
    ByRef HasBooleanDefaultOut As Integer, _
    ByRef ParameterSourceLineOut As LongInt, _
    ByRef ParameterSourceColumnOut As LongInt) As Integer

    Dim As LongInt I
    Dim As LongInt ProcedureStartLine
    Dim As LongInt ParameterCount
    Dim As LongInt BooleanParameterCount
    Dim As LongInt AnyPointerParameterCount
    Dim As LongInt HeaderStartLine
    Dim As LongInt BooleanDefaultSourceLine
    Dim As LongInt BooleanDefaultSourceColumn
    Dim As LongInt BooleanDefaultLength
    Dim As LongInt DefaultSymbolId
    Dim As LongInt SymbolClass
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer BooleanFactsComplete
    Dim As Integer AnyPointerFactsComplete
    Dim As Integer IsBooleanParameter

    HasBooleanDefaultOut = 0
    ParameterSourceLineOut = 0
    ParameterSourceColumnOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 OrElse _
       ProcedureSymbolId <= 0 OrElse ParameterIndex < 0 Then
        Return 0
    End If

    ProcedureStartLine = 0
    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If FblintSemanticProcedureSpans(I).SymbolId = ProcedureSymbolId Then
            If ProcedureStartLine <> 0 Then Return 0
            ProcedureStartLine = FblintSemanticProcedureSpans(I).StartLine
        End If
    Next I
    If ProcedureStartLine < 1 Then Return 0

    If FblintSemanticProcedureParameterCountsAtLine( _
       FilePath, ProcedureStartLine, ParameterCount, _
       BooleanParameterCount, BooleanFactsComplete, _
       AnyPointerParameterCount, AnyPointerFactsComplete, HeaderStartLine, _
       ParameterIndex, IsBooleanParameter, ParameterSourceLineOut, _
       ParameterSourceColumnOut, BooleanDefaultSourceLine, _
       BooleanDefaultSourceColumn, BooleanDefaultLength) = 0 OrElse _
       BooleanFactsComplete = 0 OrElse ParameterIndex >= ParameterCount Then
        ParameterSourceLineOut = 0
        ParameterSourceColumnOut = 0
        Return 0
    End If

    If BooleanDefaultSourceLine = 0 Then Return -1
    If BooleanDefaultSourceColumn < 1 OrElse BooleanDefaultLength < 1 OrElse _
       BooleanDefaultSourceColumn - 1 + BooleanDefaultLength > 32767 Then
        Return 0
    End If

    DefaultSymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
        FilePath, BooleanDefaultSourceLine, _
        BooleanDefaultSourceColumn - 1, _
        BooleanDefaultSourceColumn - 1 + BooleanDefaultLength)
    If DefaultSymbolId <= 0 OrElse _
       FblintSemanticSymbolCompilerAttributesForId( _
           DefaultSymbolId, SymbolClass, SymbolAttributes, _
           ProcedureAttributes, DataTypeId, SubTypeId) = 0 Then
        Return 0
    End If

    If SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST AndAlso _
       SubTypeId = 0 AndAlso _
       (SymbolAttributes And _
        (FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST Or _
         FBLINT_SEMANTIC_FBC_SYMBATTRIB_LITERAL)) = _
            (FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST Or _
             FBLINT_SEMANTIC_FBC_SYMBATTRIB_LITERAL) AndAlso _
       FblintSemanticCompilerNumericTypeCode(DataTypeId) = _
           FBLINT_SEMANTIC_TYPE_BOOLEAN Then
        HasBooleanDefaultOut = -1
    End If

    Return -1
End Function

Function FblintSemanticProcedureAnyPointerFactsAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef AnyPointerParameterCountOut As LongInt, _
    ByRef AnyPointerResultOut As Integer) As Integer

    Dim As LongInt ProcedureSymbolId
    Dim As LongInt ParameterCount
    Dim As LongInt BooleanParameterCount
    Dim As LongInt AnyPointerParameterCount
    Dim As LongInt HeaderStartLine
    Dim As LongInt ClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As Integer BooleanFactsComplete
    Dim As Integer AnyPointerFactsComplete
    Dim As Integer ResultIsAnyPointer
    Dim As Integer RequestedParameterIsBoolean
    Dim As LongInt RequestedParameterSourceLine
    Dim As LongInt RequestedParameterSourceColumn
    Dim As LongInt RequestedBooleanDefaultSourceLine
    Dim As LongInt RequestedBooleanDefaultSourceColumn
    Dim As LongInt RequestedBooleanDefaultLength

    AnyPointerParameterCountOut = 0
    AnyPointerResultOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 Then
        Return 0
    End If

    ProcedureSymbolId = FblintSemanticProcedureSymbolIdAtLine( _
        FilePath, LineNumber)
    If ProcedureSymbolId <= 0 OrElse _
       FblintSemanticSymbolCompilerAttributesForId( _
           ProcedureSymbolId, ClassId, SymbolAttributes, _
           ProcedureAttributes, DataTypeId, SubTypeId) = 0 OrElse _
       ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       ProcedureAttributes < 0 Then
        Return 0
    End If

    ' Imported and exported signatures are intentionally allowed to preserve
    ' an external ABI. The opt-in check applies to implementation-owned APIs.
    If (SymbolAttributes And _
        (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
         FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) <> 0 Then
        Return -1
    End If

    If FblintSemanticProcedureParameterCountsAtLine( _
       FilePath, LineNumber, ParameterCount, BooleanParameterCount, _
       BooleanFactsComplete, AnyPointerParameterCount, _
       AnyPointerFactsComplete, HeaderStartLine, -1, _
       RequestedParameterIsBoolean, RequestedParameterSourceLine, _
       RequestedParameterSourceColumn, RequestedBooleanDefaultSourceLine, _
       RequestedBooleanDefaultSourceColumn, RequestedBooleanDefaultLength) = 0 OrElse _
       AnyPointerFactsComplete = 0 OrElse _
       FblintSemanticAnyPointerTypeKnown( _
           DataTypeId, SubTypeId, ResultIsAnyPointer) = 0 Then
        Return 0
    End If

    AnyPointerParameterCountOut = AnyPointerParameterCount
    AnyPointerResultOut = ResultIsAnyPointer
    Return -1
End Function

Function FblintCountSemanticProcedureLocalSymbol( _
    ByVal SymbolId As LongInt, ByVal ProcedureSymbolId As LongInt, _
    ByRef LocalCountOut As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ClassId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As LongInt ExcludedAttributes

    If FblintSemanticSymbolCompilerAttributesForId( _
       SymbolId, ClassId, SymbolAttributes, ProcedureAttributes, _
       DataTypeId, SubTypeId) = 0 Then
        Return 0
    End If

    If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
       ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST Then
        Return -1
    End If

    SymbolIndex = SymbolId - 1
    ' A parameter's ByVal/ByRef alias may also appear as a scoped VAR symbol.
    ExcludedAttributes = _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM
    If FblintSemanticSymbolTypes(SymbolIndex).ScopeId <= 0 OrElse _
       (SymbolAttributes And ExcludedAttributes) <> 0 Then
        Return -1
    End If

    If FblintSemanticSymbolTypes( _
       SymbolIndex).LastProcedureLocalCountSymbolId <> ProcedureSymbolId Then
        If LocalCountOut >= FBLINT_SEMANTIC_MAX_INTEGER Then Return 0
        LocalCountOut += 1
        FblintSemanticSymbolTypes( _
            SymbolIndex).LastProcedureLocalCountSymbolId = ProcedureSymbolId
    End If

    Return -1
End Function

Function FblintSemanticProcedureLocalCountAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef LocalCountOut As LongInt, _
    ByRef HeaderStartLineOut As LongInt) As Integer

    Dim As LongInt I
    Dim As LongInt ProcedureSymbolId
    Dim As LongInt ProcedureClassId
    Dim As LongInt ProcedureDataTypeId
    Dim As LongInt ProcedureSubTypeId
    Dim As LongInt ProcedureStartLine
    Dim As LongInt ProcedureEndLine
    Dim As LongInt HeaderStartLine
    Dim As LongInt LineCursor
    Dim As LongInt DeclarationIndex
    Dim As LongInt ReferenceIndex
    Dim As LongInt SymbolId

    LocalCountOut = 0
    HeaderStartLineOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticCompilerSymbolFactCaptureEnabled = 0 OrElse _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 OrElse _
       LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        Return 0
    End If

    ProcedureSymbolId = 0
    ProcedureStartLine = 0
    ProcedureEndLine = 0
    HeaderStartLine = 0
    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If FblintSemanticProcedureSpans(I).StartLine = LineNumber Then
            If ProcedureSymbolId = 0 Then
                ProcedureSymbolId = FblintSemanticProcedureSpans(I).SymbolId
                ProcedureStartLine = FblintSemanticProcedureSpans(I).StartLine
                ProcedureEndLine = FblintSemanticProcedureSpans(I).EndLine
                HeaderStartLine = _
                    FblintSemanticProcedureSpans(I).HeaderStartLine
            ElseIf ProcedureSymbolId <> _
                   FblintSemanticProcedureSpans(I).SymbolId OrElse _
                   ProcedureEndLine <> _
                       FblintSemanticProcedureSpans(I).EndLine OrElse _
                   HeaderStartLine <> _
                       FblintSemanticProcedureSpans(I).HeaderStartLine Then
                Return 0
            End If
        End If
    Next I

    If ProcedureSymbolId <= 0 OrElse ProcedureStartLine < 1 OrElse _
       ProcedureEndLine < ProcedureStartLine OrElse _
       ProcedureEndLine > FBLINT_MAX_SEMANTIC_WARNING_LINE OrElse _
       HeaderStartLine < 1 OrElse HeaderStartLine > ProcedureStartLine OrElse _
       ProcedureStartLine - HeaderStartLine >= _
           FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES Then
        Return 0
    End If

    For LineCursor = ProcedureStartLine To ProcedureEndLine
        ' Declarations include never-read locals; references also include
        ' implicit locals that have no separate Dim statement.
        DeclarationIndex = FblintSemanticBindingDeclarationHead(LineCursor)
        Do While DeclarationIndex >= 0
            If DeclarationIndex >= FblintSemanticBindingDeclarationCount OrElse _
               FblintSemanticBindingDeclarations( _
                   DeclarationIndex).LineNumber <> LineCursor Then
                Return 0
            End If

            SymbolId = FblintSemanticBindingDeclarations( _
                DeclarationIndex).SymbolId
            If FblintCountSemanticProcedureLocalSymbol( _
               SymbolId, ProcedureSymbolId, LocalCountOut) = 0 Then
                Return 0
            End If

            DeclarationIndex = FblintSemanticBindingDeclarations( _
                DeclarationIndex).NextOnLine
        Loop

        ReferenceIndex = FblintSemanticBindingReferenceHead(LineCursor)
        Do While ReferenceIndex >= 0
            If ReferenceIndex >= FblintSemanticBindingReferenceCount OrElse _
               FblintSemanticBindingReferences( _
                   ReferenceIndex).LineNumber <> LineCursor Then
                Return 0
            End If

            SymbolId = FblintSemanticBindingReferences( _
                ReferenceIndex).SymbolId
            If FblintCountSemanticProcedureLocalSymbol( _
               SymbolId, ProcedureSymbolId, LocalCountOut) = 0 Then
                Return 0
            End If

            ReferenceIndex = FblintSemanticBindingReferences( _
                ReferenceIndex).NextOnLine
        Loop
    Next LineCursor

    HeaderStartLineOut = HeaderStartLine
    Return -1
End Function

Function FblintSemanticProcedureNameAtLine(ByRef FilePath As String, _
    ByVal LineNumber As LongInt) As String

    Dim As LongInt I
    Dim As LongInt CurrentRange
    Dim As LongInt BestRange = FBLINT_SEMANTIC_MAX_INTEGER
    Dim As String BestName

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 Then
        Return "ambiguous"
    End If

    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If LineNumber >= FblintSemanticProcedureSpans(I).StartLine AndAlso _
           LineNumber <= FblintSemanticProcedureSpans(I).EndLine Then
            CurrentRange = FblintSemanticProcedureSpans(I).EndLine - _
                FblintSemanticProcedureSpans(I).StartLine
            If CurrentRange < BestRange Then
                BestRange = CurrentRange
                BestName = FblintSemanticProcedureSpans(I).ProcedureName
            ElseIf CurrentRange = BestRange AndAlso _
                   UCase(BestName) <> _
                       UCase(FblintSemanticProcedureSpans(I).ProcedureName) Then
                Return "ambiguous"
            End If
        End If
    Next I

    If BestRange <> FBLINT_SEMANTIC_MAX_INTEGER AndAlso _
       Len(BestName) = 0 Then
        Return "ambiguous"
    End If

    Return BestName
End Function

Function FblintSemanticProcedureExistsAtLine(ByRef FilePath As String, _
    ByVal LineNumber As LongInt) As Integer

    Dim As LongInt I

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 Then
        Return 0
    End If

    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If LineNumber >= FblintSemanticProcedureSpans(I).StartLine AndAlso _
           LineNumber <= FblintSemanticProcedureSpans(I).EndLine Then
            Return -1
        End If
    Next I

    Return 0
End Function

Function FblintSemanticProcedureSymbolIdAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As LongInt

    Dim As LongInt I
    Dim As LongInt CurrentRange
    Dim As LongInt BestRange = FBLINT_SEMANTIC_MAX_INTEGER
    Dim As LongInt BestSymbolId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 Then
        Return -1
    End If

    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If LineNumber >= FblintSemanticProcedureSpans(I).StartLine AndAlso _
           LineNumber <= FblintSemanticProcedureSpans(I).EndLine Then
            CurrentRange = FblintSemanticProcedureSpans(I).EndLine - _
                FblintSemanticProcedureSpans(I).StartLine
            If CurrentRange < BestRange Then
                BestRange = CurrentRange
                BestSymbolId = FblintSemanticProcedureSpans(I).SymbolId
            ElseIf CurrentRange = BestRange AndAlso _
                   BestSymbolId <> _
                       FblintSemanticProcedureSpans(I).SymbolId Then
                Return -1
            End If
        End If
    Next I

    If BestRange = FBLINT_SEMANTIC_MAX_INTEGER Then Return 0
    If BestSymbolId <= 0 Then Return -1
    Return BestSymbolId
End Function

Function FblintSemanticProcedureStartLineAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As LongInt

    Dim As LongInt I
    Dim As LongInt CurrentRange
    Dim As LongInt BestRange = FBLINT_SEMANTIC_MAX_INTEGER
    Dim As LongInt BestStartLine
    Dim As LongInt BestSymbolId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 Then
        Return -1
    End If

    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If LineNumber >= FblintSemanticProcedureSpans(I).StartLine AndAlso _
           LineNumber <= FblintSemanticProcedureSpans(I).EndLine Then
            CurrentRange = FblintSemanticProcedureSpans(I).EndLine - _
                FblintSemanticProcedureSpans(I).StartLine
            If CurrentRange < BestRange Then
                BestRange = CurrentRange
                BestStartLine = FblintSemanticProcedureSpans(I).StartLine
                BestSymbolId = FblintSemanticProcedureSpans(I).SymbolId
            ElseIf CurrentRange = BestRange AndAlso _
                   (BestStartLine <> _
                        FblintSemanticProcedureSpans(I).StartLine OrElse _
                    BestSymbolId <> _
                        FblintSemanticProcedureSpans(I).SymbolId) Then
                Return -1
            End If
        End If
    Next I

    If BestRange = FBLINT_SEMANTIC_MAX_INTEGER Then Return 0
    If BestStartLine < 1 OrElse BestSymbolId <= 0 Then Return -1
    Return BestStartLine
End Function

Function FblintSemanticProcedureReturnTypeAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef ProcedureClassIdOut As LongInt, _
    ByRef DataTypeIdOut As LongInt, _
    ByRef SubTypeIdOut As LongInt) As Integer

    Dim As LongInt I
    Dim As LongInt CurrentRange
    Dim As LongInt BestRange = FBLINT_SEMANTIC_MAX_INTEGER
    Dim As LongInt BestSymbolId
    Dim As LongInt BestProcedureClassId
    Dim As LongInt BestDataTypeId
    Dim As LongInt BestSubTypeId

    ProcedureClassIdOut = 0
    DataTypeIdOut = 0
    SubTypeIdOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 Then
        Return 0
    End If

    For I = 0 To FblintSemanticProcedureSpanCount - 1
        If LineNumber >= FblintSemanticProcedureSpans(I).StartLine AndAlso _
           LineNumber <= FblintSemanticProcedureSpans(I).EndLine Then
            CurrentRange = FblintSemanticProcedureSpans(I).EndLine - _
                FblintSemanticProcedureSpans(I).StartLine
            If CurrentRange < BestRange Then
                BestRange = CurrentRange
                BestSymbolId = FblintSemanticProcedureSpans(I).SymbolId
                BestProcedureClassId = _
                    FblintSemanticProcedureSpans(I).ProcedureClassId
                BestDataTypeId = FblintSemanticProcedureSpans(I).DataTypeId
                BestSubTypeId = FblintSemanticProcedureSpans(I).SubTypeId
            ElseIf CurrentRange = BestRange AndAlso _
                   (BestSymbolId <> _
                        FblintSemanticProcedureSpans(I).SymbolId OrElse _
                    BestProcedureClassId <> _
                        FblintSemanticProcedureSpans(I).ProcedureClassId OrElse _
                    BestDataTypeId <> _
                        FblintSemanticProcedureSpans(I).DataTypeId OrElse _
                    BestSubTypeId <> _
                        FblintSemanticProcedureSpans(I).SubTypeId) Then
                Return 0
            End If
        End If
    Next I

    If BestRange = FBLINT_SEMANTIC_MAX_INTEGER OrElse _
       BestSymbolId <= 0 Then
        Return 0
    End If

    ProcedureClassIdOut = BestProcedureClassId
    DataTypeIdOut = BestDataTypeId
    SubTypeIdOut = BestSubTypeId
    Return -1
End Function

Function FblintSemanticProcedureReferenceState( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ReferenceIndexPlusOne
    Dim As LongInt ReferenceIndex
    Dim As LongInt ReferenceCount
    Dim As LongInt OwnerSymbolId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 OrElse _
       FblintSemanticSchemaUsesExtendedRecords( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 Then Return 0
    If FblintSemanticSymbolTypes( _
       SymbolIndex).HasNonRootBindingReference <> 0 Then
        Return -1
    End If

    ReferenceIndexPlusOne = _
        FblintSemanticSymbolTypes( _
            SymbolIndex).FirstRootBindingReferenceIndexPlusOne
    Do While ReferenceIndexPlusOne <> 0
        ReferenceIndex = ReferenceIndexPlusOne - 1
        If ReferenceIndex < 0 OrElse _
           ReferenceIndex >= FblintSemanticBindingReferenceCount OrElse _
           FblintSemanticBindingReferences(ReferenceIndex).SymbolId <> _
               SymbolId Then
            Return 0
        End If

        OwnerSymbolId = FblintSemanticProcedureSymbolIdAtLine( _
            FblintSemanticAnalyzedFile, _
            FblintSemanticBindingReferences(ReferenceIndex).LineNumber)
        If OwnerSymbolId <> SymbolId Then Return -1

        ReferenceIndexPlusOne = _
            FblintSemanticBindingReferences( _
                ReferenceIndex).NextForSymbolIndexPlusOne
        ReferenceCount += 1
        If ReferenceCount > FblintSemanticBindingReferenceCount Then
            Return 0
        End If
    Loop

    Return 1
End Function

Function FblintSemanticDiscardedFunctionResultState( _
    ByVal SymbolId As LongInt) As Integer

    Dim As LongInt SymbolIndex
    Dim As LongInt ReferenceIndexPlusOne
    Dim As LongInt ReferenceIndex
    Dim As LongInt ReferenceCount
    Dim As LongInt TotalCallCount

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticDiscardedFunctionResultCaptureEnabled = 0 OrElse _
       FblintSemanticDiscardedFunctionResultFactsComplete = 0 OrElse _
       FblintSemanticDiscardedFunctionResultFactsInvalid <> 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticBindingReferenceOverflow <> 0 OrElse _
       FblintSemanticBindingReferenceInvalid <> 0 OrElse _
       FblintSemanticBindingFactsComplete = 0 OrElse _
       FblintSemanticBindingFactsInvalid <> 0 OrElse _
       FblintSemanticProcedureSpanOverflow <> 0 OrElse _
       FblintSemanticProcedureSpanInvalid <> 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaUsesExtendedRecords( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       SymbolId <= 0 OrElse _
       SymbolId > FblintSemanticSymbolTypeCapacity Then
        Return 0
    End If

    SymbolIndex = SymbolId - 1
    If FblintSemanticSymbolTypes(SymbolIndex).IsKnown = 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).DataTypeId = 0 OrElse _
       FblintSemanticSymbolTypes( _
           SymbolIndex).DiscardedCallFactsInvalid <> 0 OrElse _
       FblintSemanticSymbolTypes(SymbolIndex).HasNonRootBindingReference <> 0 Then
        Return 0
    End If

    TotalCallCount = _
        FblintSemanticSymbolTypes(SymbolIndex).DiscardedCallCount
    If TotalCallCount <= 0 OrElse _
       TotalCallCount <> FblintSemanticSymbolTypes( _
            SymbolIndex).RootDiscardedCallCount Then
        Return 0
    End If

    ReferenceIndexPlusOne = _
        FblintSemanticSymbolTypes( _
            SymbolIndex).FirstRootBindingReferenceIndexPlusOne
    Do While ReferenceIndexPlusOne <> 0
        ReferenceIndex = ReferenceIndexPlusOne - 1
        If ReferenceIndex < 0 OrElse _
           ReferenceIndex >= FblintSemanticBindingReferenceCount OrElse _
           FblintSemanticBindingReferences(ReferenceIndex).SymbolId <> _
               SymbolId Then
            Return 0
        End If

        ReferenceIndexPlusOne = _
            FblintSemanticBindingReferences( _
                ReferenceIndex).NextForSymbolIndexPlusOne
        ReferenceCount += 1
        If ReferenceCount > FblintSemanticBindingReferenceCount Then
            Return 0
        End If
    Loop

    If ReferenceCount <> TotalCallCount Then Return 0
    Return -1
End Function
Sub FblintResetSemanticBooleanType()
    FblintSemanticBooleanTypeSeen = 0
    FblintSemanticBooleanTypeAmbiguous = 0
    FblintSemanticBooleanDataTypeId = 0
    FblintSemanticBooleanSubTypeId = 0
End Sub

Sub FblintRememberSemanticBooleanType(ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt)

    If FblintSemanticBooleanTypeSeen = 0 Then
        FblintSemanticBooleanTypeSeen = -1
        FblintSemanticBooleanDataTypeId = DataTypeId
        FblintSemanticBooleanSubTypeId = SubTypeId
    ElseIf FblintSemanticBooleanDataTypeId <> DataTypeId OrElse _
           FblintSemanticBooleanSubTypeId <> SubTypeId Then
        FblintSemanticBooleanTypeAmbiguous = -1
    End If
End Sub

Function FblintSemanticVariableIsBooleanAtLine(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef VariableName As String) As Integer

    Dim As Integer I
    Dim As Integer LocalSeen
    Dim As Integer GlobalSeen
    Dim As Integer LocalIsBoolean
    Dim As Integer GlobalIsBoolean
    Dim As String ProcedureName

    If FblintSemanticAuthoritative = 0 OrElse _
       (FblintSemanticSchemaUsesExtendedRecords( _
            FblintSemanticSchemaVersion) = 0 AndAlso _
        (FblintSemanticBooleanTypeSeen = 0 OrElse _
         FblintSemanticBooleanTypeAmbiguous <> 0)) Then
        Return 0
    End If

    ProcedureName = FblintSemanticProcedureNameAtLine(FilePath, LineNumber)
    If ProcedureName = "ambiguous" Then Return 0

    For I = 0 To FblintSemanticVariableCount - 1
        If UCase(FblintSemanticVariables(I).VariableName) = _
           UCase(Trim(VariableName)) Then
            If UCase(FblintSemanticVariables(I).ProcedureName) = _
               UCase(ProcedureName) Then
                If LocalSeen = 0 Then
                    LocalSeen = -1
                    LocalIsBoolean = _
                        FblintSemanticVariableNodeTypeIsBoolean(I)
                ElseIf FblintSemanticVariableNodeTypeIsBoolean(I) = 0 Then
                    LocalIsBoolean = 0
                End If
            ElseIf Len(FblintSemanticVariables(I).ProcedureName) = 0 Then
                If GlobalSeen = 0 Then
                    GlobalSeen = -1
                    GlobalIsBoolean = _
                        FblintSemanticVariableNodeTypeIsBoolean(I)
                ElseIf FblintSemanticVariableNodeTypeIsBoolean(I) = 0 Then
                    GlobalIsBoolean = 0
                End If
            End If
        End If
    Next I

    If LocalSeen <> 0 Then Return LocalIsBoolean
    If GlobalSeen <> 0 Then Return GlobalIsBoolean

    Return 0
End Function

Function FblintSemanticVariableIsFloatingAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef VariableName As String) As Integer

    Dim As Integer I
    Dim As Integer LocalSeen
    Dim As Integer GlobalSeen
    Dim As Integer LocalIsFloating
    Dim As Integer GlobalIsFloating
    Dim As String ProcedureName
    Dim As Integer VariableIsFloating

    If FblintSemanticAuthoritative = 0 OrElse _
       Len(Trim(VariableName)) = 0 Then
        Return 0
    End If

    ProcedureName = FblintSemanticProcedureNameAtLine(FilePath, LineNumber)
    If ProcedureName = "ambiguous" Then Return 0

    For I = 0 To FblintSemanticVariableCount - 1
        If UCase(FblintSemanticVariables(I).VariableName) = _
           UCase(Trim(VariableName)) Then
            VariableIsFloating = FblintSemanticSymbolIsFloatingType( _
                FblintSemanticVariables(I).SymbolId)

            If UCase(FblintSemanticVariables(I).ProcedureName) = _
               UCase(ProcedureName) Then
                If LocalSeen = 0 Then
                    LocalSeen = -1
                    LocalIsFloating = VariableIsFloating
                ElseIf LocalIsFloating = 0 OrElse _
                       VariableIsFloating = 0 Then
                    LocalIsFloating = 0
                End If
            ElseIf Len(FblintSemanticVariables(I).ProcedureName) = 0 Then
                If GlobalSeen = 0 Then
                    GlobalSeen = -1
                    GlobalIsFloating = VariableIsFloating
                ElseIf GlobalIsFloating = 0 OrElse _
                       VariableIsFloating = 0 Then
                    GlobalIsFloating = 0
                End If
            End If
        End If
    Next I

    If LocalSeen <> 0 Then Return LocalIsFloating
    If GlobalSeen <> 0 Then Return GlobalIsFloating

    Return 0
End Function

Function FblintSemanticVariableNumericTypeCodeAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef VariableName As String) As Integer

    Dim As Integer I
    Dim As Integer LocalSeen
    Dim As Integer GlobalSeen
    Dim As Integer LocalAmbiguous
    Dim As Integer GlobalAmbiguous
    Dim As Integer LocalTypeCode
    Dim As Integer GlobalTypeCode
    Dim As Integer CandidateTypeCode
    Dim As String ProcedureName

    If FblintSemanticAuthoritative = 0 OrElse _
       Len(Trim(VariableName)) = 0 Then
        Return 0
    End If

    ProcedureName = FblintSemanticProcedureNameAtLine(FilePath, LineNumber)
    If ProcedureName = "ambiguous" Then Return 0

    For I = 0 To FblintSemanticVariableCount - 1
        If UCase(FblintSemanticVariables(I).VariableName) = _
           UCase(Trim(VariableName)) Then
            CandidateTypeCode = 0
            If FblintSemanticVariables(I).TypeKind = "numeric" Then
                CandidateTypeCode = FblintSemanticSymbolSourceTypeCode( _
                    FblintSemanticVariables(I).SymbolId)
                If CandidateTypeCode = 0 OrElse _
                   CandidateTypeCode = FBLINT_SEMANTIC_TYPE_UNKNOWN Then
                    CandidateTypeCode = 0
                    If FblintSemanticVariables(I).HasNodeType <> 0 AndAlso _
                       FblintSemanticVariables(I).NodeTypeAmbiguous = 0 Then
                        CandidateTypeCode = _
                            FblintSemanticCompilerNumericTypeCode( _
                                FblintSemanticVariables(I).NodeDataTypeId)
                    End If
                    If CandidateTypeCode = 0 AndAlso _
                       FblintSemanticVariables(I).HasTypeIdentity <> 0 Then
                        CandidateTypeCode = _
                            FblintSemanticCompilerNumericTypeCode( _
                                FblintSemanticVariables(I).DataTypeId)
                    End If
                End If
            End If

            If UCase(FblintSemanticVariables(I).ProcedureName) = _
               UCase(ProcedureName) Then
                If LocalSeen = 0 Then
                    LocalSeen = -1
                    LocalTypeCode = CandidateTypeCode
                ElseIf CandidateTypeCode = 0 OrElse _
                       CandidateTypeCode <> LocalTypeCode Then
                    LocalAmbiguous = -1
                End If
            ElseIf Len(FblintSemanticVariables(I).ProcedureName) = 0 Then
                If GlobalSeen = 0 Then
                    GlobalSeen = -1
                    GlobalTypeCode = CandidateTypeCode
                ElseIf CandidateTypeCode = 0 OrElse _
                       CandidateTypeCode <> GlobalTypeCode Then
                    GlobalAmbiguous = -1
                End If
            End If
        End If
    Next I

    If LocalSeen <> 0 Then
        If LocalAmbiguous = 0 Then Return LocalTypeCode
        Return 0
    End If

    If GlobalSeen <> 0 AndAlso GlobalAmbiguous = 0 Then
        Return GlobalTypeCode
    End If

    Return 0
End Function

Function FblintRememberSemanticVariable(ByRef ProcedureName As String, _
    ByRef VariableName As String, ByRef TypeKind As String, _
    ByVal SymbolId As LongInt, _
    ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByVal HasTypeIdentity As Integer) As Integer

    Dim As Integer NewUpperBound
    Dim As Integer VariableIndex

    If FblintSemanticVariableCount >= FBLINT_MAX_SEMANTIC_VARIABLES Then
        Return 0
    End If

    If FblintSemanticVariableCapacity = 0 Then
        ReDim FblintSemanticVariables(0 To 63) As FblintSemanticVariableType
        FblintSemanticVariableCapacity = 64
    ElseIf FblintSemanticVariableCount >= _
           FblintSemanticVariableCapacity Then
        If FblintSemanticVariableCapacity > _
           FBLINT_MAX_SEMANTIC_VARIABLES \ 2 Then
            NewUpperBound = FBLINT_MAX_SEMANTIC_VARIABLES
        Else
            NewUpperBound = FblintSemanticVariableCapacity * 2
        End If
        If NewUpperBound > FBLINT_MAX_SEMANTIC_VARIABLES Then
            NewUpperBound = FBLINT_MAX_SEMANTIC_VARIABLES
        End If
        ReDim Preserve FblintSemanticVariables(0 To NewUpperBound - 1) _
            As FblintSemanticVariableType
        FblintSemanticVariableCapacity = NewUpperBound
    End If

    VariableIndex = FblintSemanticVariableCount
    FblintSemanticVariables(VariableIndex).ProcedureName = _
        ProcedureName
    FblintSemanticVariables(VariableIndex).VariableName = _
        VariableName
    FblintSemanticVariables(VariableIndex).TypeKind = TypeKind
    FblintSemanticVariables(VariableIndex).SymbolId = SymbolId
    FblintSemanticVariables(VariableIndex).DataTypeId = _
        DataTypeId
    FblintSemanticVariables(VariableIndex).SubTypeId = _
        SubTypeId
    FblintSemanticVariables(VariableIndex).HasTypeIdentity = _
        HasTypeIdentity
    FblintSemanticVariableCount += 1

    If SymbolId <= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then
        If FblintRememberSemanticVariableSymbolIndex(SymbolId, _
           ProcedureName, VariableName, TypeKind, VariableIndex) = 0 Then
            Return 0
        End If
    End If

    Return -1
End Function

Function FblintCompilerReportedName(ByVal SourceLine As Integer, _
    ByRef IdentifierText As String) As Integer

    Dim As Integer I

    For I = 0 To FblintSemanticNameCount - 1
        If FblintSemanticNames(I).LineNumber = SourceLine AndAlso _
           UCase(FblintSemanticNames(I).SymbolName) = _
               UCase(IdentifierText) Then
            Return -1
        End If
    Next I

    Return 0
End Function

Sub FblintRememberCompilerName(ByVal SourceLine As Integer, _
    ByRef IdentifierText As String)

    Dim As Integer NewUpperBound

    If FblintSemanticNameCount = 0 Then
        ReDim FblintSemanticNames(0 To 31) As FblintSemanticNameFinding
    ElseIf FblintSemanticNameCount > UBound(FblintSemanticNames) Then
        NewUpperBound = UBound(FblintSemanticNames) * 2 + 1
        ReDim Preserve FblintSemanticNames(0 To NewUpperBound) _
            As FblintSemanticNameFinding
    End If

    FblintSemanticNames(FblintSemanticNameCount).LineNumber = SourceLine
    FblintSemanticNames(FblintSemanticNameCount).SymbolName = IdentifierText
    FblintSemanticNameCount += 1
End Sub

' -------------------------------------------------------------------------
' Versioned model validation
' -------------------------------------------------------------------------

#Include "fb_linter_semantic_wire.bi"

Function FblintRememberSemanticIntegerDivisionNode( _
    ByRef LineText As String, ByRef ExpectedSourcePath As String, _
    ByRef SchemaVersion As String) As Integer

    Dim As LongInt NodeClass
    Dim As LongInt OperatorCode
    Dim As LongInt DataTypeId
    Dim As LongInt SourceLine
    Dim As Integer SourceTypeCode
    Dim As Integer DataTypeField
    Dim As Integer SourceLineField
    Dim As Integer SourcePathField
    Dim As String OperatorText
    Dim As String NodeSourcePath
    Dim As String DecodedNodeSourcePath

    If FblintSemanticIntegerDivisionCaptureEnabled = 0 OrElse _
       (SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V4 AndAlso _
        FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) = 0) Then
        Return -1
    End If

    If FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) <> 0 Then
        If FblintTsvFieldCount(LineText) <> 13 Then
            FblintInvalidateSemanticIntegerDivisionNodeIndex
            Return 0
        End If
        DataTypeField = 8
        SourceLineField = 11
        SourcePathField = 12
    Else
        If FblintTsvFieldCount(LineText) <> 11 Then
            FblintInvalidateSemanticIntegerDivisionNodeIndex
            Return 0
        End If
        DataTypeField = 6
        SourceLineField = 9
        SourcePathField = 10
    End If

    OperatorText = FblintTsvField(LineText, 5)
    If OperatorText = "-1" Then Return -1
    If FblintParseSemanticInteger(OperatorText, OperatorCode) = 0 Then
        FblintInvalidateSemanticIntegerDivisionNodeIndex
        Return 0
    End If
    If OperatorCode <> FBLINT_SEMANTIC_OPERATOR_INTDIV Then Return -1

    If FblintParseSemanticInteger(FblintTsvField(LineText, 4), _
           NodeClass) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, DataTypeField), _
           DataTypeId) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, SourceLineField), _
           SourceLine) = 0 Then
        FblintInvalidateSemanticIntegerDivisionNodeIndex
        Return 0
    End If

    If NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return -1
    SourceTypeCode = FblintSemanticCompilerNumericTypeCode(DataTypeId)
    If FblintSemanticIntegerTypeWidth(SourceTypeCode, 32) = 0 Then
        Return -1
    End If

    NodeSourcePath = FblintTsvField(LineText, SourcePathField)
    If FblintSemanticDecodeField(NodeSourcePath, _
       DecodedNodeSourcePath) = 0 Then
        FblintInvalidateSemanticIntegerDivisionNodeIndex
        Return 0
    End If
    If ComparablePath(DecodedNodeSourcePath) <> ExpectedSourcePath Then
        Return -1
    End If
    If SourceLine < 1 Then Return -1

    Return FblintRememberSemanticIntegerDivisionNodeLine(SourceLine)
End Function

Sub FblintDiscardSemanticExpressionSpans()
    FblintSemanticExpressionSpanCount = 0
    FblintSemanticExpressionSpanCapacity = 0
    FblintSemanticExpressionLineIndexCapacity = 0
    Erase FblintSemanticExpressionSpans
    Erase FblintSemanticExpressionLineIndex
End Sub

Sub FblintResetSemanticExpressionSpans()
    FblintDiscardSemanticExpressionSpans
    FblintSemanticExpressionSpanOverflow = 0
    FblintSemanticExpressionSpanInvalid = 0
    FblintSemanticExpressionSpansComplete = 0
    FblintSemanticStringLiteralCaptureEnabled = 0
    FblintSemanticStringLiteralSpansComplete = 0
    FblintSemanticStringLiteralSpanOverflow = 0
    FblintSemanticStringLiteralSpanCount = 0
    FblintSemanticStringLiteralSpanCapacity = 0
    FblintSemanticStringLiteralLineIndexCapacity = 0
    Erase FblintSemanticStringLiteralSpans
    Erase FblintSemanticStringLiteralLineIndex
End Sub

Declare Function FblintSemanticIsArrayInitializer(ByVal ExpressionId As LongInt) As Integer

Sub FblintRememberSemanticStringLiteralSpan( _
    ByVal StartLine As LongInt, ByVal StartColumn As LongInt, _
    ByVal EndLine As LongInt, ByVal EndColumn As LongInt, _
    ByVal SymbolId As LongInt, ByVal ExpressionId As LongInt)

    Dim As LongInt NewCapacity

    If FblintSemanticStringLiteralSpanOverflow <> 0 Then Exit Sub
    If FblintSemanticStringLiteralSpanCount >= _
       FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
        FblintSemanticStringLiteralSpanOverflow = -1
        Exit Sub
    End If
    If FblintSemanticStringLiteralSpanCount >= _
       FblintSemanticStringLiteralSpanCapacity Then
        NewCapacity = FblintSemanticStringLiteralSpanCapacity * 2
        If NewCapacity = 0 Then NewCapacity = 16
        If NewCapacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        End If
        ReDim Preserve FblintSemanticStringLiteralSpans( _
            0 To NewCapacity - 1) As FblintSemanticStringLiteralSpan
        FblintSemanticStringLiteralSpanCapacity = NewCapacity
    End If

    With FblintSemanticStringLiteralSpans( _
        FblintSemanticStringLiteralSpanCount)
        .StartLine = StartLine
        .StartColumn = StartColumn
        .EndLine = EndLine
        .EndColumn = EndColumn
        .SymbolId = SymbolId
        ' The validated original input owns this range. Grouped inputs retain
        ' their outer parentheses, so an inner literal cannot claim their role.
        .IsArrayInitializer = FblintSemanticIsArrayInitializer(ExpressionId)
        .NextOnLine = -1
    End With
    FblintSemanticStringLiteralSpanCount += 1
End Sub

Function FblintBuildSemanticStringLiteralLineIndex() As Integer
    Dim As LongInt I
    Dim As LongInt NewCapacity
    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    If FblintSemanticStringLiteralSpanOverflow <> 0 Then Return 0
    If FblintSemanticStringLiteralSpanCount = 0 Then Return -1
    NewCapacity = 16
    Do While NewCapacity < FblintSemanticStringLiteralSpanCount * 2
        NewCapacity *= 2
    Loop
    ReDim FblintSemanticStringLiteralLineIndex(0 To NewCapacity - 1) _
        As FblintSemanticExpressionLineBucket
    FblintSemanticStringLiteralLineIndexCapacity = NewCapacity

    For I = 0 To FblintSemanticStringLiteralSpanCount - 1
        BucketIndex = FblintSemanticStringLiteralSpans(I).StartLine Mod _
            NewCapacity
        ProbeCount = 0
        Do While FblintSemanticStringLiteralLineIndex( _
            BucketIndex).LineNumber <> 0 AndAlso _
            FblintSemanticStringLiteralLineIndex( _
                BucketIndex).LineNumber <> _
                    FblintSemanticStringLiteralSpans(I).StartLine
            BucketIndex += 1
            If BucketIndex >= NewCapacity Then BucketIndex = 0
            ProbeCount += 1
            If ProbeCount >= NewCapacity Then Return 0
        Loop
        With FblintSemanticStringLiteralLineIndex(BucketIndex)
            If .LineNumber = 0 Then
                .LineNumber = FblintSemanticStringLiteralSpans(I).StartLine
                .FirstSpanIndex = I
            Else
                FblintSemanticStringLiteralSpans( _
                    .LastSpanIndex).NextOnLine = I
            End If
            .LastSpanIndex = I
        End With
    Next I
    Return -1
End Function

Function FblintSemanticStringLiteralSymbolIdAtRange( _
    ByRef FilePath As String, ByVal StartLine As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndLine As LongInt, _
    ByVal EndColumn As LongInt, ByVal RequireArrayInitializer As Integer = 0) As LongInt

    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount
    Dim As LongInt SpanIndex
    Dim As LongInt SymbolId

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticStringLiteralSpansComplete = 0 OrElse _
       FblintSemanticStringLiteralLineIndexCapacity = 0 OrElse _
       StartLine < 1 OrElse StartColumn < 0 OrElse _
       EndLine < StartLine OrElse EndColumn < 0 OrElse _
       (EndLine = StartLine AndAlso EndColumn <= StartColumn) Then Return 0

    BucketIndex = StartLine Mod _
        FblintSemanticStringLiteralLineIndexCapacity
    Do While FblintSemanticStringLiteralLineIndex( _
        BucketIndex).LineNumber <> StartLine
        If FblintSemanticStringLiteralLineIndex( _
           BucketIndex).LineNumber = 0 Then Return 0
        BucketIndex += 1
        If BucketIndex >= FblintSemanticStringLiteralLineIndexCapacity Then
            BucketIndex = 0
        End If
        ProbeCount += 1
        If ProbeCount >= FblintSemanticStringLiteralLineIndexCapacity Then
            Return 0
        End If
    Loop
    SpanIndex = FblintSemanticStringLiteralLineIndex( _
        BucketIndex).FirstSpanIndex
    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticStringLiteralSpanCount
        With FblintSemanticStringLiteralSpans(SpanIndex)
            If .StartLine = StartLine AndAlso _
               .StartColumn = StartColumn AndAlso .EndLine = EndLine AndAlso _
               .EndColumn = EndColumn Then
                If RequireArrayInitializer = 0 OrElse .IsArrayInitializer <> 0 Then
                    If SymbolId > 0 AndAlso SymbolId <> .SymbolId Then Return 0
                    SymbolId = .SymbolId
                End If
            End If
            SpanIndex = .NextOnLine
        End With
    Loop
    Return SymbolId
End Function

Sub FblintResetSemanticPrecedenceExpressionSpans()
    FblintSemanticPrecedenceExpressionSpanCount = 0
    FblintSemanticPrecedenceExpressionSpanCapacity = 0
    FblintSemanticPrecedenceExpressionLineIndexCapacity = 0
    FblintSemanticPrecedenceExpressionFactsComplete = 0
    Erase FblintSemanticPrecedenceExpressionSpans
    Erase FblintSemanticPrecedenceExpressionLineIndex
End Sub

Function FblintRememberSemanticPrecedenceExpressionSpan( _
    ByVal LineNumber As LongInt, ByVal StartColumn As LongInt, _
    ByVal EndColumn As LongInt, ByVal NodeClass As LongInt, _
    ByVal OperatorCode As LongInt, _
    ByVal ConceptOperatorCode As Integer, _
    ByVal OperatorKind As Integer, ByVal SourceTypeCode As Integer) _
    As Integer

    Dim As LongInt NewCapacity

    If LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn OrElse _
       NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       OperatorCode = 0 OrElse SourceTypeCode = 0 OrElse _
       SourceTypeCode = FBLINT_SEMANTIC_TYPE_UNKNOWN OrElse _
       FblintSemanticPrecedenceExpressionSpanCount >= _
           FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
        Return 0
    End If

    If FblintSemanticPrecedenceExpressionSpanCapacity = 0 Then
        NewCapacity = 64
        If NewCapacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        End If
        ReDim FblintSemanticPrecedenceExpressionSpans( _
            0 To NewCapacity - 1) As FblintSemanticExpressionSpan
        FblintSemanticPrecedenceExpressionSpanCapacity = NewCapacity
    ElseIf FblintSemanticPrecedenceExpressionSpanCount >= _
           FblintSemanticPrecedenceExpressionSpanCapacity Then
        If FblintSemanticPrecedenceExpressionSpanCapacity > _
           FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS \ 2 Then
            NewCapacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        Else
            NewCapacity = _
                FblintSemanticPrecedenceExpressionSpanCapacity * 2
        End If
        If NewCapacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        End If
        ReDim Preserve FblintSemanticPrecedenceExpressionSpans( _
            0 To NewCapacity - 1) As FblintSemanticExpressionSpan
        FblintSemanticPrecedenceExpressionSpanCapacity = NewCapacity
    End If

    With FblintSemanticPrecedenceExpressionSpans( _
        FblintSemanticPrecedenceExpressionSpanCount)
        .LineNumber = LineNumber
        .StartColumn = StartColumn
        .EndColumn = EndColumn
        .NextOnLine = -1
        .NodeClass = NodeClass
        .OperatorCode = OperatorCode
        .ConceptOperatorCode = ConceptOperatorCode
        .OperatorKind = OperatorKind
        .SourceTypeCode = SourceTypeCode
    End With
    FblintSemanticPrecedenceExpressionSpanCount += 1
    Return -1
End Function

Function FblintBuildSemanticPrecedenceExpressionLineIndex() As Integer
    Dim As LongInt I
    Dim As LongInt NewCapacity
    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    FblintSemanticPrecedenceExpressionLineIndexCapacity = 0
    Erase FblintSemanticPrecedenceExpressionLineIndex
    If FblintSemanticPrecedenceExpressionSpanCount = 0 Then Return -1

    NewCapacity = 16
    Do While NewCapacity < _
        FblintSemanticPrecedenceExpressionSpanCount * 2
        NewCapacity *= 2
    Loop
    ReDim FblintSemanticPrecedenceExpressionLineIndex( _
        0 To NewCapacity - 1) As FblintSemanticExpressionLineBucket
    FblintSemanticPrecedenceExpressionLineIndexCapacity = NewCapacity

    For I = 0 To FblintSemanticPrecedenceExpressionSpanCount - 1
        BucketIndex = _
            FblintSemanticPrecedenceExpressionSpans(I).LineNumber Mod _
                FblintSemanticPrecedenceExpressionLineIndexCapacity
        ProbeCount = 0
        Do While FblintSemanticPrecedenceExpressionLineIndex( _
            BucketIndex).LineNumber <> 0 AndAlso _
            FblintSemanticPrecedenceExpressionLineIndex( _
                BucketIndex).LineNumber <> _
                FblintSemanticPrecedenceExpressionSpans(I).LineNumber
            BucketIndex += 1
            If BucketIndex >= _
               FblintSemanticPrecedenceExpressionLineIndexCapacity Then
                BucketIndex = 0
            End If
            ProbeCount += 1
            If ProbeCount >= _
               FblintSemanticPrecedenceExpressionLineIndexCapacity Then
                FblintResetSemanticPrecedenceExpressionSpans
                Return 0
            End If
        Loop

        If FblintSemanticPrecedenceExpressionLineIndex( _
           BucketIndex).LineNumber = 0 Then
            FblintSemanticPrecedenceExpressionLineIndex( _
                BucketIndex).LineNumber = _
                    FblintSemanticPrecedenceExpressionSpans(I).LineNumber
            FblintSemanticPrecedenceExpressionLineIndex( _
                BucketIndex).FirstSpanIndex = I
            FblintSemanticPrecedenceExpressionLineIndex( _
                BucketIndex).LastSpanIndex = I
        Else
            FblintSemanticPrecedenceExpressionSpans( _
                FblintSemanticPrecedenceExpressionLineIndex( _
                    BucketIndex).LastSpanIndex).NextOnLine = I
            FblintSemanticPrecedenceExpressionLineIndex( _
                BucketIndex).LastSpanIndex = I
        End If
    Next I

    Return -1
End Function

Function FblintSemanticPrecedenceExpressionSpanHead( _
    ByVal LineNumber As LongInt) As LongInt

    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    If LineNumber < 1 OrElse _
       FblintSemanticPrecedenceExpressionLineIndexCapacity = 0 Then
        Return -1
    End If

    BucketIndex = LineNumber Mod _
        FblintSemanticPrecedenceExpressionLineIndexCapacity
    ProbeCount = 0
    Do While ProbeCount < _
        FblintSemanticPrecedenceExpressionLineIndexCapacity
        If FblintSemanticPrecedenceExpressionLineIndex( _
           BucketIndex).LineNumber = 0 Then
            Return -1
        End If
        If FblintSemanticPrecedenceExpressionLineIndex( _
           BucketIndex).LineNumber = LineNumber Then
            Return FblintSemanticPrecedenceExpressionLineIndex( _
                BucketIndex).FirstSpanIndex
        End If
        BucketIndex += 1
        If BucketIndex >= _
           FblintSemanticPrecedenceExpressionLineIndexCapacity Then
            BucketIndex = 0
        End If
        ProbeCount += 1
    Loop

    Return -1
End Function

Function FblintSemanticNextPrecedenceBinaryExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt, ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer, _
    ByRef OperatorKindOut As Integer) As Integer

    Dim As LongInt SpanIndex

    StartColumnOut = 0
    EndColumnOut = 0
    OperatorCodeOut = 0
    SourceTypeCodeOut = 0
    OperatorKindOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticPrecedenceExpressionFactsComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticPrecedenceExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticPrecedenceExpressionSpanCount
        If FblintSemanticPrecedenceExpressionSpans( _
           SpanIndex).LineNumber <> LineNumber Then
            Exit Do
        End If

        If FblintSemanticPrecedenceExpressionSpans( _
           SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = FblintSemanticPrecedenceExpressionSpans( _
                SpanIndex).NextOnLine + 1
        End If

        StartColumnOut = _
            FblintSemanticPrecedenceExpressionSpans(SpanIndex).StartColumn
        EndColumnOut = _
            FblintSemanticPrecedenceExpressionSpans(SpanIndex).EndColumn
        OperatorCodeOut = _
            FblintSemanticPrecedenceExpressionSpans(SpanIndex).OperatorCode
        SourceTypeCodeOut = _
            FblintSemanticPrecedenceExpressionSpans(SpanIndex).SourceTypeCode
        OperatorKindOut = _
            FblintSemanticPrecedenceExpressionSpans(SpanIndex).OperatorKind
        Return -1
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintRememberSemanticExpressionSpan(ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal NodeClass As LongInt, ByVal OperatorCode As LongInt, _
    ByVal ConceptOperatorCode As Integer, ByVal OperatorKind As Integer, _
    ByVal IsBooleanExpression As Integer, _
    ByVal SourceTypeCode As Integer, _
    ByVal IsVariableReference As Integer, _
    ByVal SymbolId As LongInt, ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt) As Integer

    Dim As LongInt NewCapacity

    If FblintSemanticExpressionSpanOverflow <> 0 OrElse _
       FblintSemanticExpressionSpanInvalid <> 0 Then
        TraceLog "precedence expression capture preconditions failed"
        Return 0
    End If

    If FblintSemanticExpressionSpanCount >= _
       FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
        FblintSemanticExpressionSpanOverflow = -1
        FblintDiscardSemanticExpressionSpans
        FblintSemanticExpressionSpanOverflow = -1
        Return 0
    End If

    If FblintSemanticExpressionSpanCapacity = 0 Then
        NewCapacity = 64
        If NewCapacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        End If
        ReDim FblintSemanticExpressionSpans(0 To NewCapacity - 1) _
            As FblintSemanticExpressionSpan
        FblintSemanticExpressionSpanCapacity = NewCapacity
    ElseIf FblintSemanticExpressionSpanCount >= _
           FblintSemanticExpressionSpanCapacity Then
        If FblintSemanticExpressionSpanCapacity > _
           FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS \ 2 Then
            NewCapacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        Else
            NewCapacity = FblintSemanticExpressionSpanCapacity * 2
        End If
        If NewCapacity > FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
            NewCapacity = FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS
        End If
        ReDim Preserve FblintSemanticExpressionSpans(0 To NewCapacity - 1) _
            As FblintSemanticExpressionSpan
        FblintSemanticExpressionSpanCapacity = NewCapacity
    End If

    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).LineNumber = LineNumber
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).StartColumn = StartColumn
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).EndColumn = EndColumn
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).NextOnLine = -1
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).NodeClass = NodeClass
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).OperatorCode = OperatorCode
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).ConceptOperatorCode = _
            ConceptOperatorCode
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).OperatorKind = OperatorKind
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).IsBooleanExpression = _
            IsBooleanExpression
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).SourceTypeCode = SourceTypeCode
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).IsVariableReference = _
            IsVariableReference
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).SymbolId = SymbolId
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).DataTypeId = DataTypeId
    FblintSemanticExpressionSpans( _
        FblintSemanticExpressionSpanCount).SubTypeId = SubTypeId
    FblintSemanticExpressionSpanCount += 1

    Return -1
End Function

Function FblintBuildSemanticExpressionLineIndex() As Integer
    Dim As LongInt I
    Dim As LongInt NewCapacity
    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    FblintSemanticExpressionLineIndexCapacity = 0
    Erase FblintSemanticExpressionLineIndex
    If FblintSemanticExpressionSpanCount = 0 Then Return -1

    NewCapacity = 16
    Do While NewCapacity < FblintSemanticExpressionSpanCount * 2
        NewCapacity *= 2
    Loop
    ReDim FblintSemanticExpressionLineIndex(0 To NewCapacity - 1) _
        As FblintSemanticExpressionLineBucket
    FblintSemanticExpressionLineIndexCapacity = NewCapacity

    For I = 0 To FblintSemanticExpressionSpanCount - 1
        BucketIndex = FblintSemanticExpressionSpans(I).LineNumber Mod _
            FblintSemanticExpressionLineIndexCapacity
        ProbeCount = 0

        Do While FblintSemanticExpressionLineIndex( _
            BucketIndex).LineNumber <> 0 AndAlso _
            FblintSemanticExpressionLineIndex( _
                BucketIndex).LineNumber <> _
                    FblintSemanticExpressionSpans(I).LineNumber
            BucketIndex += 1
            If BucketIndex >= FblintSemanticExpressionLineIndexCapacity Then
                BucketIndex = 0
            End If
            ProbeCount += 1
            If ProbeCount >= FblintSemanticExpressionLineIndexCapacity Then
                FblintDiscardSemanticExpressionSpans
                FblintSemanticExpressionSpanInvalid = -1
                Return 0
            End If
        Loop

        If FblintSemanticExpressionLineIndex( _
           BucketIndex).LineNumber = 0 Then
            FblintSemanticExpressionLineIndex( _
                BucketIndex).LineNumber = _
                    FblintSemanticExpressionSpans(I).LineNumber
            FblintSemanticExpressionLineIndex( _
                BucketIndex).FirstSpanIndex = I
            FblintSemanticExpressionLineIndex( _
                BucketIndex).LastSpanIndex = I
        Else
            FblintSemanticExpressionSpans( _
                FblintSemanticExpressionLineIndex( _
                    BucketIndex).LastSpanIndex).NextOnLine = I
            FblintSemanticExpressionLineIndex( _
                BucketIndex).LastSpanIndex = I
        End If
    Next I

    Return -1
End Function

Function FblintSemanticExpressionSpanHead(ByVal LineNumber As LongInt) _
    As LongInt

    Dim As LongInt BucketIndex
    Dim As LongInt ProbeCount

    If LineNumber < 1 OrElse _
       FblintSemanticExpressionLineIndexCapacity = 0 Then
        Return -1
    End If

    BucketIndex = LineNumber Mod FblintSemanticExpressionLineIndexCapacity
    ProbeCount = 0

    Do While ProbeCount < FblintSemanticExpressionLineIndexCapacity
        If FblintSemanticExpressionLineIndex( _
           BucketIndex).LineNumber = 0 Then
            Return -1
        End If

        If FblintSemanticExpressionLineIndex( _
           BucketIndex).LineNumber = LineNumber Then
            Return FblintSemanticExpressionLineIndex( _
                BucketIndex).FirstSpanIndex
        End If

        BucketIndex += 1
        If BucketIndex >= FblintSemanticExpressionLineIndexCapacity Then
            BucketIndex = 0
        End If
        ProbeCount += 1
    Loop

    Return -1
End Function

Function FblintSemanticExpressionInfoAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByRef NodeClassOut As LongInt, _
    ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer, _
    ByRef SymbolIdOut As LongInt, ByRef DataTypeIdOut As LongInt, _
    ByRef SubTypeIdOut As LongInt, _
    ByRef OperatorKindOut As Integer) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt CandidateNodeClass
    Dim As LongInt CandidateOperatorCode
    Dim As LongInt CandidateSymbolId
    Dim As LongInt CandidateDataTypeId
    Dim As LongInt CandidateSubTypeId
    Dim As Integer CandidateSourceTypeCode
    Dim As Integer CandidateConceptOperatorCode
    Dim As Integer CandidateOperatorKind
    Dim As Integer ExactSpanSeen
    Dim As Integer NodeAmbiguous

    NodeClassOut = 0
    OperatorCodeOut = 0
    SourceTypeCodeOut = 0
    SymbolIdOut = 0
    DataTypeIdOut = 0
    SubTypeIdOut = 0
    OperatorKindOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
               StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn = EndColumn Then
            If ExactSpanSeen = 0 Then
                CandidateNodeClass = _
                    FblintSemanticExpressionSpans(SpanIndex).NodeClass
                CandidateOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorCode
                CandidateSourceTypeCode = _
                    FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
                CandidateSymbolId = _
                    FblintSemanticExpressionSpans(SpanIndex).SymbolId
                CandidateDataTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).DataTypeId
                CandidateSubTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).SubTypeId
                CandidateConceptOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).ConceptOperatorCode
                CandidateOperatorKind = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorKind
                ExactSpanSeen = -1
            ElseIf CandidateNodeClass <> _
                       FblintSemanticExpressionSpans(SpanIndex).NodeClass OrElse _
                   CandidateOperatorCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorCode OrElse _
                   CandidateSourceTypeCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode OrElse _
                   CandidateSymbolId <> _
                       FblintSemanticExpressionSpans(SpanIndex).SymbolId OrElse _
                   CandidateDataTypeId <> _
                       FblintSemanticExpressionSpans(SpanIndex).DataTypeId OrElse _
                   CandidateSubTypeId <> _
                       FblintSemanticExpressionSpans(SpanIndex).SubTypeId OrElse _
                   CandidateConceptOperatorCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).ConceptOperatorCode OrElse _
                   CandidateOperatorKind <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorKind Then
                NodeAmbiguous = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If ExactSpanSeen = 0 OrElse NodeAmbiguous <> 0 OrElse _
       CandidateSourceTypeCode = 0 OrElse _
       CandidateSourceTypeCode = FBLINT_SEMANTIC_TYPE_UNKNOWN Then
        Return 0
    End If

    NodeClassOut = CandidateNodeClass
    OperatorCodeOut = CandidateOperatorCode
    SourceTypeCodeOut = CandidateSourceTypeCode
    SymbolIdOut = CandidateSymbolId
    DataTypeIdOut = CandidateDataTypeId
    SubTypeIdOut = CandidateSubTypeId
    OperatorKindOut = CandidateOperatorKind
    Return -1
End Function

Function FblintSemanticExpressionCompilerTypeAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByRef NodeClassOut As LongInt, ByRef OperatorCodeOut As LongInt, _
    ByRef SymbolIdOut As LongInt, ByRef DataTypeIdOut As LongInt, _
    ByRef SubTypeIdOut As LongInt, _
    ByRef OperatorKindOut As Integer) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt CandidateNodeClass
    Dim As LongInt CandidateOperatorCode
    Dim As LongInt CandidateSymbolId
    Dim As LongInt CandidateDataTypeId
    Dim As LongInt CandidateSubTypeId
    Dim As Integer CandidateOperatorKind
    Dim As Integer ExactSpanSeen
    Dim As Integer SpanAmbiguous

    NodeClassOut = 0
    OperatorCodeOut = 0
    SymbolIdOut = 0
    DataTypeIdOut = 0
    SubTypeIdOut = 0
    OperatorKindOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
               StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn = EndColumn Then
            If ExactSpanSeen = 0 Then
                CandidateNodeClass = _
                    FblintSemanticExpressionSpans(SpanIndex).NodeClass
                CandidateOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorCode
                CandidateSymbolId = _
                    FblintSemanticExpressionSpans(SpanIndex).SymbolId
                CandidateDataTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).DataTypeId
                CandidateSubTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).SubTypeId
                CandidateOperatorKind = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorKind
                ExactSpanSeen = -1
            ElseIf CandidateNodeClass <> _
                       FblintSemanticExpressionSpans(SpanIndex).NodeClass OrElse _
                   CandidateOperatorCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorCode OrElse _
                   CandidateSymbolId <> _
                       FblintSemanticExpressionSpans(SpanIndex).SymbolId OrElse _
                   CandidateDataTypeId <> _
                       FblintSemanticExpressionSpans(SpanIndex).DataTypeId OrElse _
                   CandidateSubTypeId <> _
                       FblintSemanticExpressionSpans(SpanIndex).SubTypeId OrElse _
                   CandidateOperatorKind <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorKind Then
                SpanAmbiguous = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If ExactSpanSeen = 0 OrElse SpanAmbiguous <> 0 OrElse _
       CandidateDataTypeId < 0 Then
        Return 0
    End If

    NodeClassOut = CandidateNodeClass
    OperatorCodeOut = CandidateOperatorCode
    SymbolIdOut = CandidateSymbolId
    DataTypeIdOut = CandidateDataTypeId
    SubTypeIdOut = CandidateSubTypeId
    OperatorKindOut = CandidateOperatorKind
    Return -1
End Function

Function FblintSemanticExpressionIsProcedurePointerAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt CandidateNodeClass
    Dim As LongInt CandidateOperatorCode
    Dim As LongInt CandidateSymbolId
    Dim As LongInt CandidateDataTypeId
    Dim As LongInt CandidateSubTypeId
    Dim As Integer CandidateOperatorKind
    Dim As Integer SpanSeen
    Dim As Integer SpanAmbiguous

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
               StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn = EndColumn Then
            If SpanSeen = 0 Then
                CandidateNodeClass = _
                    FblintSemanticExpressionSpans(SpanIndex).NodeClass
                CandidateOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorCode
                CandidateOperatorKind = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorKind
                CandidateSymbolId = _
                    FblintSemanticExpressionSpans(SpanIndex).SymbolId
                CandidateDataTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).DataTypeId
                CandidateSubTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).SubTypeId
                SpanSeen = -1
            ElseIf CandidateNodeClass <> _
                       FblintSemanticExpressionSpans(SpanIndex).NodeClass OrElse _
                   CandidateOperatorCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorCode OrElse _
                   CandidateOperatorKind <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorKind OrElse _
                   CandidateSymbolId <> _
                       FblintSemanticExpressionSpans(SpanIndex).SymbolId OrElse _
                   CandidateDataTypeId <> _
                       FblintSemanticExpressionSpans(SpanIndex).DataTypeId OrElse _
                   CandidateSubTypeId <> _
                       FblintSemanticExpressionSpans(SpanIndex).SubTypeId Then
                SpanAmbiguous = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If SpanSeen = 0 OrElse SpanAmbiguous <> 0 Then Return 0
    Return FblintSemanticCompilerDataTypeIsProcedurePointer( _
        CandidateDataTypeId, CandidateSubTypeId)
End Function

Function FblintSemanticLocalNumericSymbolForProcedure( _
    ByVal SymbolId As LongInt, ByRef ProcedureName As String) As Integer

    Dim As Integer I
    Dim As Integer SymbolSeen

    If SymbolId <= 0 OrElse Len(ProcedureName) = 0 OrElse _
       ProcedureName = "ambiguous" OrElse _
       FblintSemanticAuthoritative = 0 Then
        Return 0
    End If

    For I = 0 To FblintSemanticVariableCount - 1
        If FblintSemanticVariables(I).SymbolId = SymbolId Then
            If UCase(FblintSemanticVariables(I).ProcedureName) <> _
                   UCase(ProcedureName) OrElse _
               FblintSemanticVariables(I).TypeKind <> "numeric" OrElse _
               FblintSemanticVariables(I).HasTypeIdentity = 0 Then
                Return 0
            End If
            SymbolSeen = -1
        End If
    Next I

    Return SymbolSeen
End Function

Function FblintSemanticPureLocalNumericComparisonAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt) As Integer

    Dim As LongInt BindingIndex
    Dim As LongInt BindingSymbolId
    Dim As LongInt RootNodeClass
    Dim As LongInt RootOperatorCode
    Dim As LongInt RootSymbolId
    Dim As LongInt RootDataTypeId
    Dim As LongInt RootSubTypeId
    Dim As LongInt SpanIndex
    Dim As Integer RootSourceType
    Dim As Integer RootOperatorKind
    Dim As Integer NodeFound
    Dim As Integer RootSeen
    Dim As Integer BindingSeen
    Dim As String ProcedureName

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticBindingReferenceCaptureEnabled = 0 OrElse _
       FblintSemanticBindingReferenceFactsComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       StartColumn < 0 OrElse EndColumn <= StartColumn Then
        Return 0
    End If

    ProcedureName = FblintSemanticProcedureNameAtLine(FilePath, LineNumber)
    If Len(ProcedureName) = 0 OrElse _
       ProcedureName = "ambiguous" OrElse _
       ProcedureName = "{MODLEVEL}" Then
        Return 0
    End If

    NodeFound = FblintSemanticExpressionInfoAtRange( _
        FilePath, LineNumber, StartColumn, EndColumn, RootNodeClass, _
        RootOperatorCode, RootSourceType, RootSymbolId, RootDataTypeId, _
        RootSubTypeId, RootOperatorKind)
    If NodeFound = 0 OrElse _
       RootNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       RootOperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
       (RootOperatorCode <> FBLINT_SEMANTIC_OPERATOR_EQ AndAlso _
        RootOperatorCode <> FBLINT_SEMANTIC_OPERATOR_NE AndAlso _
        RootOperatorCode <> FBLINT_SEMANTIC_OPERATOR_LT AndAlso _
        RootOperatorCode <> FBLINT_SEMANTIC_OPERATOR_LE AndAlso _
        RootOperatorCode <> FBLINT_SEMANTIC_OPERATOR_GT AndAlso _
        RootOperatorCode <> FBLINT_SEMANTIC_OPERATOR_GE) OrElse _
       RootSourceType < FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
       RootSourceType > FBLINT_SEMANTIC_TYPE_UINTEGER Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn < EndColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn > StartColumn Then
            If FblintSemanticExpressionSpans(SpanIndex).StartColumn < _
                   StartColumn OrElse _
               FblintSemanticExpressionSpans(SpanIndex).EndColumn > EndColumn Then
                Return 0
            End If

            Select Case FblintSemanticExpressionSpans(SpanIndex).NodeClass
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If FblintSemanticExpressionSpans(SpanIndex).OperatorKind <> _
                       FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).OperatorCode <= 0 OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode < _
                       FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode > _
                       FBLINT_SEMANTIC_TYPE_UINTEGER Then
                    Return 0
                End If
                If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
                       StartColumn AndAlso _
                   FblintSemanticExpressionSpans(SpanIndex).EndColumn = _
                       EndColumn AndAlso _
                   FblintSemanticExpressionSpans(SpanIndex).OperatorCode = _
                       RootOperatorCode Then
                    RootSeen = -1
                End If

            Case FBLINT_SEMANTIC_NODE_CLASS_UOP, _
                 FBLINT_SEMANTIC_NODE_CLASS_CONV
                If FblintSemanticExpressionSpans(SpanIndex).OperatorKind <> _
                       FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode < _
                       FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode > _
                       FBLINT_SEMANTIC_TYPE_UINTEGER Then
                    Return 0
                End If

            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                If FblintSemanticExpressionSpans(SpanIndex).IsVariableReference = 0 OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SymbolId <= 0 OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode < _
                       FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode > _
                       FBLINT_SEMANTIC_TYPE_UINTEGER OrElse _
                   FblintSemanticLocalNumericSymbolForProcedure( _
                       FblintSemanticExpressionSpans(SpanIndex).SymbolId, _
                       ProcedureName) = 0 Then
                    Return 0
                End If
                BindingSymbolId = FblintSemanticBindingReferenceSymbolIdAtRange( _
                    FilePath, LineNumber, _
                    FblintSemanticExpressionSpans(SpanIndex).StartColumn, _
                    FblintSemanticExpressionSpans(SpanIndex).EndColumn)
                If BindingSymbolId <> _
                       FblintSemanticExpressionSpans(SpanIndex).SymbolId Then
                    Return 0
                End If

            Case FBLINT_SEMANTIC_NODE_CLASS_CONST
                If FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode < _
                       FBLINT_SEMANTIC_TYPE_BOOLEAN OrElse _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode > _
                       FBLINT_SEMANTIC_TYPE_UINTEGER Then
                    Return 0
                End If

            Case Else
                Return 0
            End Select
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    BindingIndex = FblintSemanticBindingReferenceHead(LineNumber)
    If BindingIndex < 0 Then Return 0

    Do While BindingIndex >= 0 AndAlso _
             BindingIndex < FblintSemanticBindingReferenceCount
        If FblintSemanticBindingReferences(BindingIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticBindingReferences(BindingIndex).StartColumn < EndColumn AndAlso _
           FblintSemanticBindingReferences(BindingIndex).EndColumn > StartColumn Then
            If FblintSemanticBindingReferences(BindingIndex).StartColumn < _
                   StartColumn OrElse _
               FblintSemanticBindingReferences(BindingIndex).EndColumn > EndColumn OrElse _
               FblintSemanticLocalNumericSymbolForProcedure( _
                   FblintSemanticBindingReferences(BindingIndex).SymbolId, _
                   ProcedureName) = 0 Then
                Return 0
            End If
            BindingSeen = -1
        End If

        BindingIndex = FblintSemanticBindingReferences( _
            BindingIndex).NextOnLine
    Loop

    If RootSeen = 0 OrElse BindingSeen = 0 Then Return 0
    Return -1
End Function

Function FblintSemanticExpressionPointerBinaryOperatorAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByRef OperatorCodeOut As LongInt) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt CandidateNodeClass
    Dim As LongInt CandidateOperatorCode
    Dim As LongInt CandidateDataTypeId
    Dim As Integer CandidateOperatorKind
    Dim As Integer ExactSpanSeen
    Dim As Integer NodeAmbiguous

    OperatorCodeOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
               StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn = EndColumn Then
            If ExactSpanSeen = 0 Then
                CandidateNodeClass = _
                    FblintSemanticExpressionSpans(SpanIndex).NodeClass
                CandidateOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorCode
                CandidateOperatorKind = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorKind
                CandidateDataTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).DataTypeId
                ExactSpanSeen = -1
            ElseIf CandidateNodeClass <> _
                       FblintSemanticExpressionSpans(SpanIndex).NodeClass OrElse _
                   CandidateOperatorCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorCode OrElse _
                   CandidateOperatorKind <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorKind OrElse _
                   CandidateDataTypeId <> _
                       FblintSemanticExpressionSpans(SpanIndex).DataTypeId Then
                NodeAmbiguous = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If ExactSpanSeen = 0 OrElse NodeAmbiguous <> 0 OrElse _
       CandidateNodeClass <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       (CandidateOperatorCode <> FBLINT_SEMANTIC_OPERATOR_ADD AndAlso _
        CandidateOperatorCode <> FBLINT_SEMANTIC_OPERATOR_SUB) OrElse _
       CandidateOperatorKind <> FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN OrElse _
       CandidateDataTypeId < 0 OrElse _
       (CandidateDataTypeId And _
           (FBLINT_SEMANTIC_FBC_DATATYPE_REFERENCE_MASK Or _
            FBLINT_SEMANTIC_FBC_DATATYPE_RESERVED_MASK Or _
            FBLINT_SEMANTIC_FBC_DATATYPE_INVALID_MASK)) <> 0 OrElse _
       (CandidateDataTypeId And _
           FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) = 0 Then
        Return 0
    End If

    OperatorCodeOut = CandidateOperatorCode
    Return -1
End Function

Function FblintSemanticExpressionInfoAtStart( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByRef EndColumnOut As LongInt, _
    ByRef NodeClassOut As LongInt, _
    ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer, _
    ByRef SymbolIdOut As LongInt, ByRef DataTypeIdOut As LongInt, _
    ByRef SubTypeIdOut As LongInt, _
    ByRef ConceptOperatorCodeOut As Integer, _
    ByRef OperatorKindOut As Integer) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt CandidateEndColumn
    Dim As LongInt CandidateNodeClass
    Dim As LongInt CandidateOperatorCode
    Dim As LongInt CandidateSymbolId
    Dim As LongInt CandidateDataTypeId
    Dim As LongInt CandidateSubTypeId
    Dim As Integer CandidateSourceTypeCode
    Dim As Integer CandidateConceptOperatorCode
    Dim As Integer CandidateOperatorKind
    Dim As Integer BestSpanSeen
    Dim As Integer SpanAmbiguous

    EndColumnOut = 0
    NodeClassOut = 0
    OperatorCodeOut = 0
    SourceTypeCodeOut = 0
    SymbolIdOut = 0
    DataTypeIdOut = 0
    SubTypeIdOut = 0
    ConceptOperatorCodeOut = 0
    OperatorKindOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
       LineNumber < 1 OrElse StartColumn < 0 Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
           StartColumn Then
            If BestSpanSeen = 0 OrElse _
               FblintSemanticExpressionSpans(SpanIndex).EndColumn > _
                   CandidateEndColumn Then
                CandidateEndColumn = _
                    FblintSemanticExpressionSpans(SpanIndex).EndColumn
                CandidateNodeClass = _
                    FblintSemanticExpressionSpans(SpanIndex).NodeClass
                CandidateOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorCode
                CandidateSourceTypeCode = _
                    FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
                CandidateSymbolId = _
                    FblintSemanticExpressionSpans(SpanIndex).SymbolId
                CandidateDataTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).DataTypeId
                CandidateSubTypeId = _
                    FblintSemanticExpressionSpans(SpanIndex).SubTypeId
                CandidateConceptOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).ConceptOperatorCode
                CandidateOperatorKind = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorKind
                BestSpanSeen = -1
                SpanAmbiguous = 0
            ElseIf FblintSemanticExpressionSpans(SpanIndex).EndColumn = _
                   CandidateEndColumn AndAlso _
                   (CandidateNodeClass <> _
                        FblintSemanticExpressionSpans(SpanIndex).NodeClass OrElse _
                    CandidateOperatorCode <> _
                        FblintSemanticExpressionSpans(SpanIndex).OperatorCode OrElse _
                    CandidateSourceTypeCode <> _
                        FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode OrElse _
                    CandidateSymbolId <> _
                        FblintSemanticExpressionSpans(SpanIndex).SymbolId OrElse _
                    CandidateDataTypeId <> _
                        FblintSemanticExpressionSpans(SpanIndex).DataTypeId OrElse _
                    CandidateSubTypeId <> _
                        FblintSemanticExpressionSpans(SpanIndex).SubTypeId OrElse _
                    CandidateConceptOperatorCode <> _
                        FblintSemanticExpressionSpans(SpanIndex).ConceptOperatorCode OrElse _
                    CandidateOperatorKind <> _
                        FblintSemanticExpressionSpans(SpanIndex).OperatorKind) Then
                SpanAmbiguous = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If BestSpanSeen = 0 OrElse SpanAmbiguous <> 0 OrElse _
       CandidateSourceTypeCode = 0 OrElse _
       CandidateSourceTypeCode = FBLINT_SEMANTIC_TYPE_UNKNOWN OrElse _
       CandidateEndColumn <= StartColumn Then
        Return 0
    End If

    EndColumnOut = CandidateEndColumn
    NodeClassOut = CandidateNodeClass
    OperatorCodeOut = CandidateOperatorCode
    SourceTypeCodeOut = CandidateSourceTypeCode
    SymbolIdOut = CandidateSymbolId
    DataTypeIdOut = CandidateDataTypeId
    SubTypeIdOut = CandidateSubTypeId
    ConceptOperatorCodeOut = CandidateConceptOperatorCode
    OperatorKindOut = CandidateOperatorKind
    Return -1
End Function

Function FblintSemanticExpressionNodeAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByRef NodeClassOut As LongInt, _
    ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer) As Integer

    Dim As LongInt IgnoredSymbolId
    Dim As LongInt IgnoredDataTypeId
    Dim As LongInt IgnoredSubTypeId
    Dim As Integer IgnoredOperatorKind

    Return FblintSemanticExpressionInfoAtRange(FilePath, LineNumber, _
        StartColumn, EndColumn, NodeClassOut, OperatorCodeOut, _
        SourceTypeCodeOut, IgnoredSymbolId, IgnoredDataTypeId, _
        IgnoredSubTypeId, IgnoredOperatorKind)
End Function

Function FblintSemanticExpressionNumericTypeCodeAtStart( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, _
    ByRef HasVariableReferenceOut As Integer) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt BestEndColumn
    Dim As Integer BestTypeCode
    Dim As Integer BestSpanSeen
    Dim As Integer TypeAmbiguous

    HasVariableReferenceOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse StartColumn < 0 Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
           StartColumn Then
            If FblintSemanticExpressionSpans(SpanIndex).EndColumn > _
               BestEndColumn Then
                BestEndColumn = _
                    FblintSemanticExpressionSpans(SpanIndex).EndColumn
                BestTypeCode = _
                    FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
                BestSpanSeen = -1
                TypeAmbiguous = 0
            ElseIf FblintSemanticExpressionSpans(SpanIndex).EndColumn = _
                   BestEndColumn AndAlso _
                   FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode <> _
                       BestTypeCode Then
                TypeAmbiguous = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If BestSpanSeen = 0 OrElse TypeAmbiguous <> 0 OrElse _
       BestTypeCode = 0 OrElse _
       BestTypeCode = FBLINT_SEMANTIC_TYPE_UNKNOWN Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).IsVariableReference <> 0 AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).StartColumn >= _
               StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn <= _
               BestEndColumn Then
            HasVariableReferenceOut = -1
            Exit Do
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Return BestTypeCode
End Function

Function FblintSemanticExpressionHasNarrowIntegerMultiplicationInRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByVal TargetWidth As Integer, _
    ByVal TargetIntegerWidth As Integer) As Integer

    Dim As LongInt SpanIndex
    Dim As Integer ExpressionWidth

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn OrElse TargetWidth <= 0 Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn >= _
               StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn <= _
               EndColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
               FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).OperatorCode = _
               FBLINT_SEMANTIC_OPERATOR_MUL Then
            ExpressionWidth = FblintSemanticIntegerTypeWidth( _
                FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode, _
                TargetIntegerWidth)
            If ExpressionWidth > 0 AndAlso _
               ExpressionWidth < TargetWidth Then
                Return -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Return 0
End Function

Function FblintSemanticExpressionRangeIsBoolean(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByVal StartColumn As LongInt, _
    ByVal EndColumn As LongInt) As Integer

    Dim As LongInt SpanIndex
    Dim As Integer ExactSpanSeen
    Dim As Integer NonBooleanSpanSeen

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
           StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn = EndColumn Then
            ExactSpanSeen = -1
            If FblintSemanticExpressionSpans( _
               SpanIndex).IsBooleanExpression = 0 Then
                NonBooleanSpanSeen = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If ExactSpanSeen <> 0 AndAlso NonBooleanSpanSeen = 0 Then Return -1

    Return 0
End Function

Function FblintSemanticNextComparisonExpression(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef Cursor As LongInt, _
    ByRef StartColumnOut As LongInt, ByRef EndColumnOut As LongInt, _
    ByRef OperatorCodeOut As LongInt) As Integer

    Dim As LongInt SpanIndex

    StartColumnOut = 0
    EndColumnOut = 0
    OperatorCodeOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = _
                FblintSemanticExpressionSpans(SpanIndex).NextOnLine + 1
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
               FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).OperatorCode >= _
               FBLINT_SEMANTIC_OPERATOR_EQ AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).OperatorCode <= _
               FBLINT_SEMANTIC_OPERATOR_LE Then
            StartColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).StartColumn
            EndColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).EndColumn
            OperatorCodeOut = _
                FblintSemanticExpressionSpans(SpanIndex).OperatorCode
            Return -1
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticNextLogicalExpression(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef Cursor As LongInt, _
    ByRef StartColumnOut As LongInt, ByRef EndColumnOut As LongInt, _
    ByRef NodeClassOut As LongInt, _
    ByRef OperatorCodeOut As LongInt) As Integer

    Dim As LongInt SpanIndex

    StartColumnOut = 0
    EndColumnOut = 0
    NodeClassOut = 0
    OperatorCodeOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = _
                FblintSemanticExpressionSpans(SpanIndex).NextOnLine + 1
        End If

        If (FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
                FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
            (FblintSemanticExpressionSpans(SpanIndex).OperatorCode = _
                FBLINT_SEMANTIC_OPERATOR_AND OrElse _
            FblintSemanticExpressionSpans(SpanIndex).OperatorCode = _
                FBLINT_SEMANTIC_OPERATOR_OR OrElse _
            FblintSemanticExpressionSpans(SpanIndex).OperatorCode = _
                FBLINT_SEMANTIC_OPERATOR_ANDALSO OrElse _
            FblintSemanticExpressionSpans(SpanIndex).OperatorCode = _
                FBLINT_SEMANTIC_OPERATOR_ORELSE)) OrElse _
           FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
                FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            StartColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).StartColumn
            EndColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).EndColumn
            NodeClassOut = _
                FblintSemanticExpressionSpans(SpanIndex).NodeClass
            OperatorCodeOut = _
                FblintSemanticExpressionSpans(SpanIndex).OperatorCode
            Return -1
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticNextFloatingArithmeticExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt, _
    ByRef OperatorCodeOut As LongInt) As Integer

    Dim As LongInt SpanIndex
    Dim As LongInt OperatorCode
    Dim As Integer SourceTypeCode

    StartColumnOut = 0
    EndColumnOut = 0
    OperatorCodeOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = _
                FblintSemanticExpressionSpans(SpanIndex).NextOnLine + 1
        End If

        OperatorCode = _
            FblintSemanticExpressionSpans(SpanIndex).OperatorCode
        SourceTypeCode = _
            FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
        If FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
               FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           (OperatorCode = FBLINT_SEMANTIC_OPERATOR_ADD OrElse _
            OperatorCode = FBLINT_SEMANTIC_OPERATOR_SUB OrElse _
            OperatorCode = FBLINT_SEMANTIC_OPERATOR_MUL OrElse _
            OperatorCode = FBLINT_SEMANTIC_OPERATOR_DIV) AndAlso _
           (SourceTypeCode = FBLINT_SEMANTIC_TYPE_SINGLE OrElse _
            SourceTypeCode = FBLINT_SEMANTIC_TYPE_DOUBLE) Then
            StartColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).StartColumn
            EndColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).EndColumn
            OperatorCodeOut = OperatorCode
            Return -1
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticNextIntegerDivisionExpression( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByRef Cursor As LongInt, ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer

    Dim As LongInt SpanIndex
    Dim As Integer SourceTypeCode

    StartColumnOut = 0
    EndColumnOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = _
                FblintSemanticExpressionSpans(SpanIndex).NextOnLine + 1
        End If

        SourceTypeCode = _
            FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
        If FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
               FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).OperatorCode = _
               FBLINT_SEMANTIC_OPERATOR_INTDIV AndAlso _
           FblintSemanticIntegerTypeWidth(SourceTypeCode, 32) > 0 Then
            StartColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).StartColumn
            EndColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).EndColumn
            Return -1
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticNextBinaryExpression(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef Cursor As LongInt, _
    ByRef StartColumnOut As LongInt, ByRef EndColumnOut As LongInt, _
    ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer) As Integer

    Dim As LongInt SpanIndex

    StartColumnOut = 0
    EndColumnOut = 0
    OperatorCodeOut = 0
    SourceTypeCodeOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = _
                FblintSemanticExpressionSpans(SpanIndex).NextOnLine + 1
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
               FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).OperatorCode <> 0 AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode <> 0 AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode <> _
               FBLINT_SEMANTIC_TYPE_UNKNOWN Then
            StartColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).StartColumn
            EndColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).EndColumn
            OperatorCodeOut = _
                FblintSemanticExpressionSpans(SpanIndex).OperatorCode
            SourceTypeCodeOut = _
                FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
            Return -1
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticNextExpression(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef Cursor As LongInt, _
    ByRef StartColumnOut As LongInt, ByRef EndColumnOut As LongInt, _
    ByRef NodeClassOut As LongInt, _
    ByRef OperatorCodeOut As LongInt, _
    ByRef SourceTypeCodeOut As Integer) As Integer

    Dim As LongInt SpanIndex

    StartColumnOut = 0
    EndColumnOut = 0
    NodeClassOut = 0
    OperatorCodeOut = 0
    SourceTypeCodeOut = 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = _
                FblintSemanticExpressionSpans(SpanIndex).NextOnLine + 1
        End If

        If FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode <> 0 AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode <> _
               FBLINT_SEMANTIC_TYPE_UNKNOWN Then
            StartColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).StartColumn
            EndColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).EndColumn
            NodeClassOut = _
                FblintSemanticExpressionSpans(SpanIndex).NodeClass
            OperatorCodeOut = _
                FblintSemanticExpressionSpans(SpanIndex).OperatorCode
            SourceTypeCodeOut = _
                FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
            Return -1
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticNextConstantExpression(ByRef FilePath As String, _
    ByVal LineNumber As LongInt, ByRef Cursor As LongInt, _
    ByRef StartColumnOut As LongInt, _
    ByRef EndColumnOut As LongInt) As Integer

    Dim As LongInt SpanIndex

    StartColumnOut = 0
    EndColumnOut = 0

    ' Constant-folded comparisons keep their source range after losing BOP.
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse Cursor < 0 Then
        Return 0
    End If

    If Cursor = 0 Then
        SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    Else
        SpanIndex = Cursor - 1
    End If

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NextOnLine < 0 Then
            Cursor = -1
        Else
            Cursor = _
                FblintSemanticExpressionSpans(SpanIndex).NextOnLine + 1
        End If

        If FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
           FBLINT_SEMANTIC_NODE_CLASS_CONST Then
            StartColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).StartColumn
            EndColumnOut = _
                FblintSemanticExpressionSpans(SpanIndex).EndColumn
            Return -1
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    Cursor = -1
    Return 0
End Function

Function FblintSemanticExpressionBinaryOperatorAtRange( _
    ByRef FilePath As String, ByVal LineNumber As LongInt, _
    ByVal StartColumn As LongInt, ByVal EndColumn As LongInt, _
    ByRef SourceTypeCodeOut As Integer) As LongInt

    Dim As LongInt SpanIndex
    Dim As LongInt BestOperatorCode
    Dim As Integer BestSourceTypeCode
    Dim As Integer ExactSpanSeen
    Dim As Integer OperatorAmbiguous

    SourceTypeCodeOut = 0
    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticAnalyzedFile <> FilePath OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       LineNumber < 1 OrElse StartColumn < 0 OrElse _
       EndColumn <= StartColumn Then
        Return 0
    End If

    SpanIndex = FblintSemanticExpressionSpanHead(LineNumber)
    If SpanIndex < 0 Then Return 0

    Do While SpanIndex >= 0 AndAlso _
             SpanIndex < FblintSemanticExpressionSpanCount
        If FblintSemanticExpressionSpans(SpanIndex).LineNumber <> _
           LineNumber Then
            Exit Do
        End If

        If FblintSemanticExpressionSpans(SpanIndex).StartColumn = _
               StartColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).EndColumn = EndColumn AndAlso _
           FblintSemanticExpressionSpans(SpanIndex).NodeClass = _
               FBLINT_SEMANTIC_NODE_CLASS_BOP Then
            If ExactSpanSeen = 0 Then
                BestOperatorCode = _
                    FblintSemanticExpressionSpans(SpanIndex).OperatorCode
                BestSourceTypeCode = _
                    FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode
                ExactSpanSeen = -1
            ElseIf BestOperatorCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).OperatorCode OrElse _
                   BestSourceTypeCode <> _
                       FblintSemanticExpressionSpans(SpanIndex).SourceTypeCode Then
                OperatorAmbiguous = -1
            End If
        End If

        SpanIndex = FblintSemanticExpressionSpans(SpanIndex).NextOnLine
    Loop

    If ExactSpanSeen = 0 OrElse OperatorAmbiguous <> 0 Then Return 0

    SourceTypeCodeOut = BestSourceTypeCode
    Return BestOperatorCode
End Function

Function FblintValidateSemanticExpressionRecord(ByRef LineText As String, _
    ByRef SchemaVersion As String, _
    ByRef ExpectedSourcePath As String, _
    ByRef ExpressionCount As LongInt, _
    ByVal CapturePrecedenceOperators As Integer = 0, _
    ByVal ValidateOnly As Integer = 0) As Integer

    Dim As LongInt ExpressionId
    Dim As LongInt ExpressionFieldValue
    Dim As LongInt ExpressionPhysicalRange
    Dim As LongInt ExpressionDataTypeId
    Dim As LongInt ExpressionNodeClass
    Dim As LongInt ExpressionOperatorCode
    Dim As LongInt ExpressionSymbolId
    Dim As LongInt ExpressionSubTypeId
    Dim As LongInt ExpressionStartLine
    Dim As LongInt ExpressionStartColumn
    Dim As LongInt ExpressionEndLine
    Dim As LongInt ExpressionEndColumn
    Dim As Integer ExpressionFieldIndex
    Dim As Integer ExpressionSourceTypeField
    Dim As Integer IsBooleanExpression
    Dim As Integer ExpressionSourceTypeCode
    Dim As Integer ExpressionConceptOperatorCode
    Dim As Integer ExpressionOperatorKind
    Dim As String ExpressionSourcePath
    Dim As String DecodedExpressionSourcePath
    Dim As String DecodedOperatorCode
    Dim As String DecodedOperatorKind
    Dim As String ExpressionSourceType

    If (SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V3 AndAlso _
        SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V4 AndAlso _
        FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) = 0) OrElse _
       (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V3 AndAlso _
        FblintTsvFieldCount(LineText) <> 13) OrElse _
       (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V4 AndAlso _
        FblintTsvFieldCount(LineText) <> 14) OrElse _
       (FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) <> 0 AndAlso _
        FblintTsvFieldCount(LineText) <> 16) OrElse _
       FblintParseSemanticInteger( _
           FblintTsvField(LineText, 1), ExpressionId) = 0 OrElse _
       ExpressionId = 0 Then
        Return 0
    End If

    If FblintTsvField(LineText, 2) = "-1" Then
        ExpressionPhysicalRange = -1
    ElseIf FblintParseSemanticInteger( _
        FblintTsvField(LineText, 2), ExpressionPhysicalRange) = 0 Then
        Return 0
    End If

    If ExpressionPhysicalRange <> 0 AndAlso _
       ExpressionPhysicalRange <> 1 AndAlso _
       ExpressionPhysicalRange <> -1 Then
        Return 0
    End If

    ExpressionStartLine = 0
    ExpressionStartColumn = 0
    ExpressionEndLine = 0
    ExpressionEndColumn = 0
    ExpressionDataTypeId = 0
    ExpressionNodeClass = 0
    ExpressionOperatorCode = 0
    ExpressionSymbolId = 0
    ExpressionSubTypeId = 0
    ExpressionSourceTypeCode = 0
    ExpressionConceptOperatorCode = 0
    ExpressionOperatorKind = 0
    For ExpressionFieldIndex = 4 To 9
        If ExpressionFieldIndex = 9 AndAlso _
           FblintTsvField(LineText, ExpressionFieldIndex) = "-1" Then
            ' FBC uses -1 when a conversion AST node has no operator code.
            ExpressionFieldValue = -1
        ElseIf FblintParseSemanticInteger( _
               FblintTsvField(LineText, ExpressionFieldIndex), _
               ExpressionFieldValue) = 0 Then
            Return 0
        End If

        Select Case ExpressionFieldIndex
            Case 4
                ExpressionStartLine = ExpressionFieldValue
            Case 5
                ExpressionStartColumn = ExpressionFieldValue
            Case 6
                ExpressionEndLine = ExpressionFieldValue
            Case 7
                ExpressionEndColumn = ExpressionFieldValue
            Case 8
                ExpressionNodeClass = ExpressionFieldValue
            Case 9
                ExpressionOperatorCode = ExpressionFieldValue
        End Select
    Next ExpressionFieldIndex

    If FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) <> 0 Then
        If FblintSemanticDecodeField(FblintTsvField(LineText, 10), _
           DecodedOperatorCode) = 0 OrElse _
           FblintSemanticDecodeField(FblintTsvField(LineText, 11), _
               DecodedOperatorKind) = 0 OrElse _
           FblintParseSemanticInteger(FblintTsvField(LineText, 12), _
               ExpressionDataTypeId) = 0 OrElse _
           FblintParseSemanticInteger(FblintTsvField(LineText, 13), _
               ExpressionSymbolId) = 0 OrElse _
           FblintParseSemanticInteger(FblintTsvField(LineText, 14), _
               ExpressionSubTypeId) = 0 Then
            Return 0
        End If
        Select Case LCase(DecodedOperatorCode)
        Case "add"
            ExpressionConceptOperatorCode = _
                FBLINT_SEMANTIC_CONCEPT_OPERATOR_ADD
        Case "concatenate"
            ExpressionConceptOperatorCode = _
                FBLINT_SEMANTIC_CONCEPT_OPERATOR_CONCATENATE
        End Select
        Select Case LCase(DecodedOperatorKind)
        Case "builtin"
            ExpressionOperatorKind = _
                FBLINT_SEMANTIC_OPERATOR_KIND_BUILTIN
        Case "overloaded"
            ExpressionOperatorKind = _
                FBLINT_SEMANTIC_OPERATOR_KIND_OVERLOADED
        End Select
        ExpressionSourceTypeField = 15
    Else
        For ExpressionFieldIndex = 10 To 12
            If FblintParseSemanticInteger( _
               FblintTsvField(LineText, ExpressionFieldIndex), _
               ExpressionFieldValue) = 0 Then
                Return 0
            End If

            Select Case ExpressionFieldIndex
            Case 10
                ExpressionDataTypeId = ExpressionFieldValue
            Case 11
                ExpressionSymbolId = ExpressionFieldValue
            Case 12
                ExpressionSubTypeId = ExpressionFieldValue
            End Select
        Next ExpressionFieldIndex
        If SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V4 Then
            ExpressionSourceTypeField = 13
        End If
    End If

    If ExpressionStartLine < 1 OrElse _
       ExpressionEndLine < ExpressionStartLine OrElse _
       (ExpressionEndLine = ExpressionStartLine AndAlso _
        ExpressionEndColumn <= ExpressionStartColumn) Then
        Return 0
    End If

    IsBooleanExpression = 0
    If ExpressionSourceTypeField > 0 Then
        If FblintSemanticDecodeField( _
           FblintTsvField(LineText, ExpressionSourceTypeField), _
           ExpressionSourceType) <> 0 Then
            ExpressionSourceTypeCode = _
                FblintSemanticSourceTypeCode(ExpressionSourceType)

            If ValidateOnly = 0 AndAlso _
               CapturePrecedenceOperators = 0 Then
                ' Source spellings avoid interpreting compiler-private dtype IDs.
                Select Case UCase(Trim(ExpressionSourceType))
                Case "BOOLEAN"
                    IsBooleanExpression = -1
                    FblintRememberSemanticBooleanType( _
                        ExpressionDataTypeId, ExpressionSubTypeId)
                End Select

                If ExpressionNodeClass = _
                       FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   ExpressionSymbolId > 0 Then
                    FblintRememberSemanticSymbolSourceType _
                        ExpressionSymbolId, ExpressionSourceTypeCode
                End If
            End If
        End If
    End If

    If ValidateOnly = 0 AndAlso CapturePrecedenceOperators = 0 AndAlso _
       FblintSemanticStringLiteralCaptureEnabled <> 0 AndAlso _
       ExpressionPhysicalRange <> 0 AndAlso _
       ExpressionNodeClass = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
       ExpressionSymbolId > 0 AndAlso _
       (ExpressionSourceTypeCode = FBLINT_SEMANTIC_TYPE_ZSTRING OrElse _
        ExpressionSourceTypeCode = FBLINT_SEMANTIC_TYPE_WSTRING) Then
        If FblintSemanticDecodeField(FblintTsvField(LineText, 3), _
           DecodedExpressionSourcePath) = 0 Then Return 0
        If Len(ExpectedSourcePath) <> 0 AndAlso _
           ComparablePath(DecodedExpressionSourcePath) = _
               ExpectedSourcePath Then
            FblintRememberSemanticStringLiteralSpan _
                ExpressionStartLine, ExpressionStartColumn, _
                ExpressionEndLine, ExpressionEndColumn, ExpressionSymbolId, ExpressionId
        End If
    End If

    If ExpressionPhysicalRange <> 0 AndAlso _
       FblintSemanticExpressionSpanOverflow = 0 AndAlso _
       FblintSemanticExpressionSpanInvalid = 0 Then
        ExpressionSourcePath = FblintTsvField(LineText, 3)
        If FblintSemanticDecodeField(ExpressionSourcePath, _
           DecodedExpressionSourcePath) = 0 Then
            If CapturePrecedenceOperators <> 0 OrElse ValidateOnly <> 0 Then
                Return 0
            End If
            FblintDiscardSemanticExpressionSpans
            FblintSemanticExpressionSpanInvalid = -1
        ElseIf Len(ExpectedSourcePath) <> 0 AndAlso _
               ComparablePath(DecodedExpressionSourcePath) = _
                   ExpectedSourcePath AndAlso _
               ExpressionStartLine = ExpressionEndLine Then
            If ValidateOnly = 0 Then
                If CapturePrecedenceOperators <> 0 Then
                    If ExpressionNodeClass = _
                           FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
                       FblintRememberSemanticPrecedenceExpressionSpan( _
                           ExpressionStartLine, ExpressionStartColumn, _
                           ExpressionEndColumn, ExpressionNodeClass, _
                           ExpressionOperatorCode, _
                           ExpressionConceptOperatorCode, _
                           ExpressionOperatorKind, _
                           ExpressionSourceTypeCode) = 0 Then
                        Return 0
                    End If
                Else
                    FblintRememberSemanticExpressionSpan( _
                        ExpressionStartLine, ExpressionStartColumn, _
                        ExpressionEndColumn, ExpressionNodeClass, _
                        ExpressionOperatorCode, _
                        ExpressionConceptOperatorCode, _
                        ExpressionOperatorKind, IsBooleanExpression, _
                        ExpressionSourceTypeCode, _
                        (ExpressionNodeClass = _
                            FBLINT_SEMANTIC_NODE_CLASS_VAR), _
                        ExpressionSymbolId, ExpressionDataTypeId, _
                        ExpressionSubTypeId)
                End If
            End If
        End If
    End If

    ExpressionCount += 1
    Return -1
End Function

Function FblintAppendSemanticPrecedenceExpressions( _
    ByRef ModelPath As String, ByRef SourcePath As String) As Integer

    Dim As FbcSemReader ExpressionReader
    Dim As Integer FileNumber
    Dim As Integer PassIndex
    Dim As Integer IsFirstLine
    Dim As Integer FooterSeen
    Dim As Integer ModelValid
    Dim As Integer ModuleCount
    Dim As Integer DependencyCount
    Dim As Integer FieldIndex
    Dim As LongInt ExpressionCount
    Dim As LongInt ExpectedExpressionCount
    Dim As LongInt FooterValue
    Dim As String LineText
    Dim As String RecordType
    Dim As String SchemaVersion
    Dim As String ExpectedSourcePath
    Dim As String DecodedPath

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 OrElse _
       FblintSemanticSchemaSupportsV12Facts( _
           FblintSemanticSchemaVersion) = 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpanOverflow <> 0 OrElse _
       FblintSemanticExpressionSpanInvalid <> 0 Then
        Return 0
    End If

    FblintResetSemanticPrecedenceExpressionSpans
    ExpectedSourcePath = ComparablePath(SourcePath)
    ExpectedExpressionCount = 0

    For PassIndex = 0 To 1
        FileNumber = FreeFile
        If FbcSemLoad(ExpressionReader, ModelPath) = 0 Then
            TraceLog "precedence expression model could not be opened"
            FblintResetSemanticPrecedenceExpressionSpans
            Return 0
        End If

        IsFirstLine = -1
        FooterSeen = 0
        ModelValid = -1
        ModuleCount = 0
        DependencyCount = 0
        ExpressionCount = 0
        SchemaVersion = ""

        Do While FbcSemNext(ExpressionReader, LineText) <> 0

            If IsFirstLine <> 0 Then
                IsFirstLine = 0
                If FblintTsvFieldCount(LineText) <> 3 OrElse _
                   FblintTsvField(LineText, 0) <> "FBCSEM" Then
                    TraceLog "invalid precedence expression model header"
                    ModelValid = 0
                    Exit Do
                End If

                SchemaVersion = FblintTsvField(LineText, 1)
                If SchemaVersion <> FblintSemanticSchemaVersion OrElse _
                   FblintSemanticSchemaSupportsV12Facts( _
                       SchemaVersion) = 0 OrElse _
                   FblintTsvField(LineText, 2) <> _
                       FblintSemanticCompilerVersion Then
                    TraceLog "precedence expression model version mismatch"
                    ModelValid = 0
                    Exit Do
                End If
                Continue Do
            End If

            If FooterSeen <> 0 Then
                TraceLog "precedence expression model has trailing records"
                ModelValid = 0
                Exit Do
            End If

            RecordType = FblintTsvField(LineText, 0)
            Select Case RecordType
            Case "M"
                If FblintTsvFieldCount(LineText) <> 2 OrElse _
                   FblintSemanticDecodeField( _
                       FblintTsvField(LineText, 1), DecodedPath) = 0 OrElse _
                   ComparablePath(DecodedPath) <> ExpectedSourcePath Then
                    TraceLog "invalid precedence expression module record"
                    ModelValid = 0
                    Exit Do
                End If
                ModuleCount += 1

            Case "D"
                If FblintTsvFieldCount(LineText) <> 2 OrElse _
                   FblintSemanticDecodeField( _
                       FblintTsvField(LineText, 1), DecodedPath) = 0 OrElse _
                   Len(DecodedPath) = 0 Then
                    TraceLog "invalid precedence expression dependency record"
                    ModelValid = 0
                    Exit Do
                End If
                DependencyCount += 1

            Case "E"
                If FblintValidateSemanticExpressionRecord( _
                   LineText, SchemaVersion, ExpectedSourcePath, _
                   ExpressionCount, -1, (PassIndex = 0)) = 0 Then
                    TraceLog "invalid precedence expression record: " + LineText
                    ModelValid = 0
                    Exit Do
                End If

            Case "END"
                If FblintTsvFieldCount(LineText) <> _
                       IIf(FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0, 13, 12) OrElse _
                   FblintTsvField(LineText, 1) <> SchemaVersion Then
                    TraceLog "invalid precedence expression footer shape"
                    ModelValid = 0
                    Exit Do
                End If

                For FieldIndex = 2 To FblintTsvFieldCount(LineText) - 1
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, FieldIndex), _
                       FooterValue) = 0 Then
                        ModelValid = 0
                        Exit For
                    End If

                    Select Case FieldIndex
                    Case 2
                        If FooterValue <> ModuleCount Then _
                            ModelValid = 0
                    Case 3 To 6, 8, 9
                        If FooterValue <> 0 Then ModelValid = 0
                    Case 7
                        If FooterValue <> ExpressionCount Then _
                            ModelValid = 0
                    Case 10
                        If FooterValue <> DependencyCount Then _
                            ModelValid = 0
                    Case 11
                        If FooterValue <> 0 AndAlso FooterValue <> 1 Then _
                            ModelValid = 0
                    Case 12
                        ' Expression-only exports have no detail metadata.
                        If FooterValue <> 0 Then ModelValid = 0
                    End Select

                    If ModelValid = 0 Then Exit For
                Next FieldIndex

                If ModelValid = 0 OrElse ModuleCount <> 1 Then
                    TraceLog "precedence expression footer counts mismatch"
                    ModelValid = 0
                    Exit Do
                End If
                FooterSeen = -1

            Case Else
                TraceLog "unknown precedence expression record: " + LineText
                ModelValid = 0
                Exit Do
            End Select
        Loop

        If Len(ExpressionReader.Failure) Then ModelValid = 0

        If IsFirstLine <> 0 OrElse FooterSeen = 0 OrElse _
           ModelValid = 0 Then
            TraceLog "precedence expression model incomplete in pass " + _
                Str(PassIndex)
            FblintResetSemanticPrecedenceExpressionSpans
            Return 0
        End If

        If PassIndex = 0 Then
            ExpectedExpressionCount = ExpressionCount
            TraceLog "precedence expression records validated=" + _
                Str(ExpectedExpressionCount)
            If ExpectedExpressionCount > _
               FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
                FblintResetSemanticPrecedenceExpressionSpans
                Return 0
            End If
        ElseIf ExpressionCount <> ExpectedExpressionCount Then
            FblintResetSemanticPrecedenceExpressionSpans
            Return 0
        End If
    Next PassIndex

    If FblintBuildSemanticPrecedenceExpressionLineIndex() = 0 Then
        TraceLog "precedence expression line index failed"
        FblintResetSemanticPrecedenceExpressionSpans
        Return 0
    End If

    FblintSemanticPrecedenceExpressionFactsComplete = -1
    Return -1
End Function

Function FblintRememberSemanticProcedureRecord(ByRef LineText As String, _
    ByRef ExpectedSourcePath As String, _
    ByRef CurrentNodeProcedureName As String, _
    ByRef CurrentNodeProcedureValid As Integer, _
    ByRef CurrentNodeProcedureSymbolId As LongInt) As Integer

    Dim As LongInt ProcedureSymbolId
    Dim As LongInt ProcedureClassId
    Dim As LongInt ProcedureDataTypeId
    Dim As LongInt ProcedureSubTypeId
    Dim As LongInt ProcedureStartLine
    Dim As LongInt ProcedureEndLine
    Dim As LongInt ProcedureHeaderStartLine
    Dim As Integer ProcedureHasBody
    Dim As String ProcedureName
    Dim As String ProcedureSourcePath
    Dim As String DecodedProcedureSourcePath

    CurrentNodeProcedureName = ""
    CurrentNodeProcedureValid = 0
    CurrentNodeProcedureSymbolId = 0
    If FblintTsvFieldCount(LineText) <> 9 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 1), _
           ProcedureSymbolId) = 0 OrElse ProcedureSymbolId <= 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 3), _
           ProcedureClassId) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 4), _
           ProcedureDataTypeId) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 5), _
           ProcedureSubTypeId) = 0 Then
        Return 0
    End If
    CurrentNodeProcedureSymbolId = ProcedureSymbolId

    ProcedureName = FblintTsvField(LineText, 2)
    ProcedureSourcePath = FblintTsvField(LineText, 8)
    If FblintSemanticDecodeField(ProcedureSourcePath, _
       DecodedProcedureSourcePath) = 0 Then
        If FblintSemanticExternalProcedureCaptureEnabled <> 0 Then
            FblintSemanticExternalProcedureFactsInvalid = -1
        End If
        If ProcedureName <> "{MODLEVEL}" Then
            FblintInvalidateSemanticProcedureSpans
        End If
        Return -1
    End If

    If FblintSemanticExternalProcedureCaptureEnabled <> 0 Then
        If FblintParseSemanticInteger(FblintTsvField(LineText, 6), _
               ProcedureStartLine) = 0 OrElse _
           FblintParseSemanticInteger(FblintTsvField(LineText, 7), _
               ProcedureEndLine) = 0 Then
            FblintSemanticExternalProcedureFactsInvalid = -1
        ElseIf ProcedureStartLine = 0 AndAlso ProcedureEndLine = 0 Then
            ProcedureHasBody = 0
            If FblintRememberSemanticProcedureBodyFact( _
               ProcedureSymbolId, ProcedureHasBody) = 0 Then
                FblintSemanticExternalProcedureFactsInvalid = -1
            End If
        ElseIf ProcedureStartLine < 1 OrElse _
               ProcedureEndLine < ProcedureStartLine Then
            FblintSemanticExternalProcedureFactsInvalid = -1
        Else
            ProcedureHasBody = -1
            If FblintRememberSemanticProcedureBodyFact( _
               ProcedureSymbolId, ProcedureHasBody) = 0 Then
                FblintSemanticExternalProcedureFactsInvalid = -1
            End If
        End If
    End If

    If ComparablePath(DecodedProcedureSourcePath) <> ExpectedSourcePath Then
        Return -1
    End If

    If ProcedureName <> "{MODLEVEL}" Then
        CurrentNodeProcedureName = ProcedureName
    End If
    CurrentNodeProcedureValid = -1

    If ProcedureName = "{MODLEVEL}" Then Return -1

    If FblintParseSemanticInteger(FblintTsvField(LineText, 6), _
       ProcedureStartLine) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 7), _
       ProcedureEndLine) = 0 Then
        FblintInvalidateSemanticProcedureSpans
    ElseIf ProcedureStartLine = 0 AndAlso ProcedureEndLine = 0 Then
        ' Prototypes with no body cannot own local source lines.
    Else
        ' P starts at the final signature line; the nearest procedure binding recovers a multiline header start.
        ProcedureHeaderStartLine = FblintSemanticLatestBindingDeclarationLine( _
            ProcedureSymbolId, ProcedureStartLine)
        If ProcedureHeaderStartLine < 1 OrElse _
           ProcedureHeaderStartLine > ProcedureStartLine OrElse _
           ProcedureStartLine - ProcedureHeaderStartLine >= _
               FBLINT_MAX_SEMANTIC_PROCEDURE_HEADER_LINES Then
            ProcedureHeaderStartLine = 0
        End If

        If ProcedureStartLine < 1 OrElse _
           ProcedureEndLine < ProcedureStartLine OrElse _
           FblintRememberSemanticProcedureSpan(ProcedureSymbolId, _
               ProcedureName, ProcedureStartLine, ProcedureEndLine, _
               ProcedureHeaderStartLine, ProcedureClassId, _
               ProcedureDataTypeId, ProcedureSubTypeId) = 0 Then
            If FblintSemanticProcedureSpanOverflow = 0 Then
                FblintInvalidateSemanticProcedureSpans
            End If
        End If
    End If

    Return -1
End Function

Function FblintValidateSemanticImplicitCallRecord(ByRef LineText As String, _
    ByRef SchemaVersion As String) As Integer

    Dim As LongInt OwnerId
    Dim As LongInt TargetId
    Dim As LongInt OwnerTypeId
    Dim As LongInt Physical
    Dim As LongInt StartLine
    Dim As LongInt StartColumn
    Dim As LongInt EndLine
    Dim As LongInt EndColumn
    Dim As String CallKind
    Dim As String SourcePath
    Dim As String DecodedSourcePath
    Dim As String Signature
    Dim As String DecodedSignature

    If FblintTsvFieldCount(LineText) <> 12 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 1), OwnerId) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 2), TargetId) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 3), OwnerTypeId) = 0 OrElse _
       OwnerId = 0 OrElse TargetId = 0 OrElse OwnerTypeId = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 5), Physical) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 7), StartLine) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 8), StartColumn) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 9), EndLine) = 0 OrElse _
       FblintParseSemanticInteger(FblintTsvField(LineText, 10), EndColumn) = 0 Then
        Return 0
    End If

    CallKind = FblintTsvField(LineText, 4)
    Select Case CallKind
    Case "default-constructor", "initializer-constructor", _
         "new-constructor", "destructor-call"
        ' Present in schema 12 and retained by later append-only versions.
    Case "argument-constructor", "temporary-destructor"
        If SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V14 AndAlso _
           SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V17 AndAlso _
           FblintSemanticSchemaHasMetadata(SchemaVersion) = 0 Then
            Return 0
        End If
    Case "redim-constructor"
        If SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V27 Then Return 0
    Case "scope-exit-destructor", "delete-destructor", _
         "return-constructor"
        If SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V17 AndAlso _
           FblintSemanticSchemaHasMetadata(SchemaVersion) = 0 Then Return 0
    Case Else
        Return 0
    End Select

    If (Physical <> 0 AndAlso Physical <> 1) OrElse _
       StartLine < 1 OrElse StartColumn < 0 OrElse _
       EndLine < StartLine OrElse EndColumn < 0 OrElse _
       (EndLine = StartLine AndAlso EndColumn <= StartColumn) Then
        Return 0
    End If

    SourcePath = FblintTsvField(LineText, 6)
    Signature = FblintTsvField(LineText, 11)
    If FblintSemanticDecodeField(SourcePath, DecodedSourcePath) = 0 OrElse _
       Len(DecodedSourcePath) = 0 OrElse _
       FblintSemanticDecodeField(Signature, DecodedSignature) = 0 OrElse _
       Len(DecodedSignature) = 0 Then
        Return 0
    End If

    Return -1
End Function

Function FblintValidateSemanticBindingRecord(ByRef LineText As String, _
    ByRef SchemaVersion As String, ByRef ExpectedSourcePath As String, _
    ByVal CaptureEnabled As Integer) As Integer

    Dim As LongInt SymbolId
    Dim As LongInt BindingPhysical
    Dim As LongInt BindingStartLine
    Dim As LongInt BindingStartColumn
    Dim As LongInt BindingEndLine
    Dim As LongInt BindingEndColumn
    Dim As String BindingKind
    Dim As String BindingSourcePath
    Dim As String DecodedBindingSourcePath

    If FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) = 0 OrElse _
       FblintTsvFieldCount(LineText) <> 9 OrElse _
       FblintParseSemanticInteger( _
           FblintTsvField(LineText, 1), SymbolId) = 0 OrElse _
       SymbolId <= 0 Then
        Return 0
    End If

    BindingKind = FblintTsvField(LineText, 2)
    If BindingKind <> "declaration" AndAlso _
       BindingKind <> "reference" Then
        Return 0
    End If

    BindingSourcePath = FblintTsvField(LineText, 4)
    If FblintSemanticDecodeField(BindingSourcePath, _
       DecodedBindingSourcePath) = 0 OrElse _
       Len(DecodedBindingSourcePath) = 0 OrElse _
       FblintParseSemanticInteger( _
           FblintTsvField(LineText, 3), BindingPhysical) = 0 OrElse _
       FblintParseSemanticInteger( _
           FblintTsvField(LineText, 5), BindingStartLine) = 0 OrElse _
       FblintParseSemanticInteger( _
           FblintTsvField(LineText, 6), BindingStartColumn) = 0 OrElse _
       FblintParseSemanticInteger( _
           FblintTsvField(LineText, 7), BindingEndLine) = 0 OrElse _
       FblintParseSemanticInteger( _
           FblintTsvField(LineText, 8), BindingEndColumn) = 0 OrElse _
       (BindingPhysical <> 0 AndAlso BindingPhysical <> 1) OrElse _
       BindingStartLine < 1 OrElse BindingStartColumn < 0 OrElse _
       BindingEndLine < BindingStartLine OrElse BindingEndColumn < 0 OrElse _
       (BindingEndLine = BindingStartLine AndAlso _
        BindingEndColumn <= BindingStartColumn) Then
        Return 0
    End If

    If CaptureEnabled <> 0 AndAlso _
       FblintSemanticBindingFactsInvalid = 0 Then
        If BindingKind = "reference" Then
            If FblintRememberSemanticSymbolReference(SymbolId) = 0 Then
                FblintSemanticBindingFactsInvalid = -1
            ElseIf FblintSemanticBindingReferenceCaptureEnabled <> 0 Then
                If BindingPhysical <> 0 AndAlso _
                   ComparablePath(DecodedBindingSourcePath) = _
                       ExpectedSourcePath Then
                    If FblintRememberSemanticRootBindingReference( _
                       SymbolId, BindingStartLine, BindingStartColumn, _
                       BindingEndLine, BindingEndColumn) = 0 Then
                        If FblintSemanticBindingReferenceOverflow = 0 Then
                            FblintSemanticBindingReferenceInvalid = -1
                        End If
                    End If
                ElseIf FblintSemanticMarkNonRootBindingReference( _
                       SymbolId) = 0 Then
                    FblintSemanticBindingFactsInvalid = -1
                End If
            End If
        ElseIf BindingPhysical <> 0 AndAlso _
               BindingStartLine = BindingEndLine Then
            If ComparablePath(DecodedBindingSourcePath) = _
               ExpectedSourcePath Then
                If FblintRememberSemanticBindingDeclaration( _
                   SymbolId, BindingStartLine, BindingStartColumn, _
                   BindingEndColumn) = 0 Then
                    FblintSemanticBindingFactsInvalid = -1
                End If
            ElseIf FblintSemanticExternalProcedureCaptureEnabled <> 0 AndAlso _
                   SymbolId <= FblintSemanticSymbolTypeCapacity Then
                If FblintSemanticSymbolTypes(SymbolId - 1).HasCompilerAttributes <> 0 AndAlso _
                   FblintSemanticSymbolTypes(SymbolId - 1).ClassId = _
                       FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                   If FblintRememberSemanticExternalProcedureDeclaration( _
                       SymbolId, DecodedBindingSourcePath, _
                       BindingStartLine, BindingStartColumn, _
                       BindingEndColumn) = 0 Then
                        FblintSemanticExternalProcedureFactsInvalid = -1
                    End If
                End If
            End If
        End If
    End If

    Return -1
End Function

#Include "fb_linter_semantic_schema20.bi"
#Include "fb_linter_semantic_schema27.bi"

Function FblintSemanticIsArrayInitializer(ByVal ExpressionId As LongInt) As Integer
    Return (Schema27Find("K", "expression", LTrim(Str(ExpressionId)), _
        "array-initializer-symbol") > 0)
End Function
#Include "fb_linter_semantic_core_cache.bi"

Function FblintIndexSchema27PrecedenceExpressions(ByRef SourcePath As String) As Integer
    Dim As String ExpectedSourcePath = ComparablePath(SourcePath)
    Dim As String LineText
    Dim As LongInt RowIndex = Schema27First("E")
    Dim As LongInt ExpressionCount
    FblintResetSemanticPrecedenceExpressionSpans
    If Schema27FactsComplete = 0 OrElse FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticSchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V27 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       FblintSemanticExpressionSpansComplete = 0 Then Return 0

    ' Schema 27 retains completed precedence results in the full model. Its
    ' graph prepass has already checked these records and their provenance.
    ' Reuse that index without replacing it with a second, reduced model.
    Do While RowIndex > 0
        LineText = Schema27LineText(RowIndex)
        If ExpressionCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS OrElse _
           FblintValidateSemanticExpressionRecord(LineText, _
               FblintSemanticSchemaVersion, ExpectedSourcePath, ExpressionCount, -1) = 0 Then
            FblintResetSemanticPrecedenceExpressionSpans
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If FblintBuildSemanticPrecedenceExpressionLineIndex() = 0 Then
        FblintResetSemanticPrecedenceExpressionSpans
        Return 0
    End If
    FblintSemanticPrecedenceExpressionFactsComplete = -1
    Return -1
End Function
#Include "fb_linter_semantic_contracts.bi"
#Include "fb_linter_semantic_includes.bi"
#Include "fb_linter_semantic_c_formats.bi"
#Include "fb_linter_semantic_constants.bi"

' The context cache retains validated, source-independent graph metadata.
' Rule indexes are rebuilt for each physical source. The analyzer verifies
' every source and the artifact hash before allowing this metadata to persist.
Dim Shared As String ContextRetainedModelPath
Dim Shared ContextLatestTypes() As String
Dim Shared ContextCanonicalIds() As LongInt
Dim Shared As LongInt ContextRetainedSemanticFactsNonce

Sub FblintResetRetainedSemanticLocalFacts()
    ' Whole-program symbol types and usage totals remain valid for the
    ' immutable model. These fields describe only the physical source being
    ' analyzed and must be rebuilt before any local rule can read them.
    For SymbolIndex As LongInt = 0 To _
        FblintSemanticSymbolTypeCapacity - 1
        With FblintSemanticSymbolTypes(SymbolIndex)
            .HasRootBindingDeclaration = 0
            .RootBindingDeclarationAmbiguous = 0
            .RootBindingDeclarationLine = 0
            .RootBindingDeclarationStartColumn = 0
            .RootBindingDeclarationEndColumn = 0
            .FirstExternalProcedureDeclarationIndexPlusOne = 0
            .ExternalProcedureDeclarationAmbiguous = 0
            .FirstBindingDeclarationIndexPlusOne = 0
            .LastBindingDeclarationIndexPlusOne = 0
            .LastProcedureLocalCountSymbolId = 0
            .HasNonRootBindingReference = 0
            .FirstRootBindingReferenceIndexPlusOne = 0
            .RootDiscardedCallCount = 0
            .ByRefAstProcedureSymbolId = 0
            .ByRefAstReferenceCount = 0
            .ByRefAstReferenceSeen = 0
            .ByRefAstReadsOnly = 0
            .LetAstReferenceSeen = 0
            .LetAstHasOtherUse = 0
            .LetAstWriteCount = 0
        End With
    Next SymbolIndex
End Sub

Function FblintValidateSemanticModel(ByRef ModelPath As String, _
    ByRef SourcePath As String, _
    ByRef SymbolCountOut As Integer, ByRef ProcedureCountOut As Integer, _
    ByRef TypeFactCountOut As Integer, ByRef NodeCountOut As LongInt, _
    ByRef ImplicitCallCountOut As Integer) As Integer

    Dim As Integer FileNumber
    Dim As Double ValidationStartedAt = Timer
    Dim As Double CoreImportStartedAt
    Dim As Double PostIndexStartedAt
    Dim As Long CoreRows(), CoreCursor, CoreCount
    Dim As Long CoreLineIndex
    Dim As Integer BuildSemanticCoreCache
    Dim As Integer ReplaySemanticCoreCache
    Dim As Integer SemanticCoreSourceSlot
    Dim As Integer IsFirstLine
    Dim As Integer HeaderSeen
    Dim As Integer FooterSeen
    Dim As Integer ModuleCount
    Dim As Integer SymbolCount
    Dim As Integer ProcedureCount
    Dim As Integer TypeFactCount
    Dim As Integer BindingCount
    Dim As Integer BindingCaptureEnabled
    Dim As Integer DependencyCount
    Dim As Integer ImplicitCallCount
    Dim As Integer DependencyCountField
    Dim As Integer DependenciesCompleteField
    Dim As LongInt NodeCount
    Dim As LongInt FooterValue
    Dim As LongInt SymbolId
    Dim As LongInt NodeId
    Dim As LongInt NodeSymbolId
    Dim As LongInt NodeClassId
    Dim As LongInt NodeOperatorCode
    Dim As LongInt NodeParentId
    Dim As LongInt CurrentNodeProcedureSymbolId
    Dim As Integer NodeDataTypeField
    Dim As Integer NodeSymbolField
    Dim As Integer NodeSubTypeField
    Dim As Integer NodeSourceLineField
    Dim As Integer NodeSourcePathField
    Dim As LongInt DependenciesComplete
    Dim As LongInt DataTypeId
    Dim As LongInt SubTypeId
    Dim As LongInt SymbolClassId
    Dim As LongInt SymbolScopeId
    Dim As LongInt SymbolAttributes
    Dim As LongInt ProcedureAttributes
    Dim As LongInt SymbolSizeBytes
    Dim As LongInt SymbolLengthBytes
    Dim As LongInt SymbolOffsetBytes
    Dim As LongInt SymbolParentId
    Dim As LongInt NodeDataTypeId
    Dim As LongInt NodeSubTypeId
    Dim As LongInt NodeSourceLine
    Dim As LongInt ExpressionCount
    Dim As LongInt DetailCount
    Dim As LongInt CanonicalIds()
    Dim As String LatestTypes()
    Dim As Integer HasTypeIdentity
    Dim As Integer CurrentNodeProcedureValid
    Dim As Integer BuiltinTrimAnyIndex
    Dim As String LineText
    Dim As String RecordType
    Dim As String SchemaVersion
    Dim As String ProcedureName
    Dim As String CurrentNodeProcedureName
    Dim As String VariableName
    Dim As String TypeKind
    Dim As String DecodedDependencyPath
    Dim As String ExpectedSourcePath
    Dim As String NodeSourcePath
    Dim As String DecodedNodeSourcePath
    Dim As String NodeEdgeName
    Dim As String NodeOperatorText
    Dim As String NodeOperatorKindText
    Dim As String ByRefAstParseFailure

    SymbolCountOut = 0
    ProcedureCountOut = 0
    TypeFactCountOut = 0
    NodeCountOut = 0
    ImplicitCallCountOut = 0
    ExpressionCount = 0
    FblintSemanticCompilerVersion = ""
    FblintSemanticSchemaVersion = ""
    If ModelPath <> ContextRetainedModelPath OrElse Schema27FactsComplete = 0 Then ResetSchema27Facts
    ExpectedSourcePath = ComparablePath(SourcePath)
    FblintSemanticRetainedGlobalReplay = _
        (Options.SemanticCoreCache <> 0 AndAlso _
         ModelPath = ContextRetainedModelPath AndAlso _
         Schema27FactsComplete <> 0 AndAlso Schema27IndexNonce > 0 AndAlso _
         ContextRetainedSemanticFactsNonce = Schema27IndexNonce AndAlso _
         Schema27CoreReplayComplete <> 0 AndAlso _
         Schema27CoreReplayOwner = Schema27IndexNonce)
    If FblintSemanticRetainedGlobalReplay = 0 Then
        ResetSemanticContracts
        ResetSemanticCFormats
        ResetSemanticConstants
    End If
    FblintResetSemanticExpressionSpans
    ' Original literal policies use the shared native expression/receipt indexes.
    FblintResetSemanticBindingDeclarations
    FblintResetSemanticIntegerDivisionNodeIndex
    FblintResetSemanticProcedureSpans
    FblintResetSemanticBindingReferences
    FblintResetSemanticDiscardedFunctionResultFacts
    If FblintSemanticRetainedGlobalReplay = 0 Then _
        FblintResetSemanticBooleanType
    CurrentNodeProcedureValid = 0
    CurrentNodeProcedureName = ""
    CurrentNodeProcedureSymbolId = 0
    FblintSemanticVariableCount = 0
    FblintSemanticVariableCapacity = 0
    Erase FblintSemanticVariables
    FblintResetSemanticVariableSymbolIndexes
    If FblintSemanticRetainedGlobalReplay <> 0 Then
        FblintResetRetainedSemanticLocalFacts
    Else
        FblintSemanticSymbolTypeCapacity = 0
        Erase FblintSemanticSymbolTypes
        FblintSemanticLifetimeTypeFactsInvalid = 0
        FblintSemanticDestructorTypeFactsInvalid = 0
    End If
    FblintSemanticCompilerSymbolFactCaptureEnabled = 0
    If FblintSemanticRetainedGlobalReplay = 0 Then _
        FblintSemanticCompilerSymbolFactsInvalid = 0
    FblintSemanticExternalProcedureCaptureEnabled = 0
    FblintSemanticExternalProcedureFactsInvalid = 0
    FblintSemanticByRefAstCaptureEnabled = 0
    FblintSemanticLetAstCaptureEnabled = 0
    FblintResetSemanticByRefAstFacts
    If FblintSemanticRetainedGlobalReplay = 0 Then
        FblintSemanticBuiltinChrSymbolId = 0
        FblintSemanticBuiltinChrSymbolIdInvalid = 0
        FblintResetSemanticBuiltinTrimAnySymbols
    End If
    FblintSemanticBindingReferenceCaptureEnabled = 0
    If RuleIsEnabled("FBL428", "type-safety") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL101", "maintainability") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-STYLE-004", "style") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-METH-002", "method") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DATA-005", "data-flow") Then
        FblintSemanticDiscardedFunctionResultCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       (RuleIsEnabled("FBL-DATA-003", "data-flow") OrElse _
        RuleIsEnabled("FBL-DATA-006", "data-flow") OrElse _
        FblintSemanticDiscardedFunctionResultCaptureEnabled <> 0) Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-STR-008", "str") OrElse _
       RuleIsEnabled("FBL-STR-015", "str") OrElse _
       RuleIsEnabled("FBL-STR-017", "str") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-NUM-034", "num") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-NUM-038", "num") Then
        FblintSemanticExternalProcedureCaptureEnabled = -1
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-NUM-004", "num") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-NUM-007", "num") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-ENUM-002", "enum") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DATA-007", "data-flow") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-SEC-011", "sec") OrElse _
       RuleIsEnabled("FBL-SEC-012", "sec") OrElse _
       RuleIsEnabled("FBL-SEC-013", "sec") Then
        FblintSemanticExternalProcedureCaptureEnabled = -1
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DECL-025", "decl") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DECL-026", "decl") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL503", "strings") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-RET-009", "ret") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-RET-010", "ret") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL524", "arrays") OrElse _
       RuleIsEnabled("FBL525", "arrays") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If


    If (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-FMT-004", "format") OrElse _
        RuleIsEnabled("FBL-FMT-005", "format") OrElse _
        RuleIsEnabled("FBL-FMT-006", "format") OrElse _
        RuleIsEnabled("FBL-FMT-007", "format")) Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
        FblintSemanticExternalProcedureCaptureEnabled = -1
    End If
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-NAME-001", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-002", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-003", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-004", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-005", "naming")) Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DESIGN-001", "design") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-DESIGN-004", "design") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-DESIGN-005", "design") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DESIGN-002", "design") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If (Options.Profile = "style" AndAlso SelectedRuleCount = 0) OrElse _
       (SelectedRuleCount > 0 AndAlso _
        (RuleIsEnabled("FBL-LOOP-014", "loop") OrElse _
         RuleIsEnabled("FBL-LOOP-015", "loop-step-style"))) Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-LOOP-002", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-003", "loop") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-LOOP-004", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-008", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-018", "loop") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-LOOP-017", "loop") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-ASSIGN-001", "assignment") OrElse RuleIsEnabled("FBL-ASSIGN-005", "assignment") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-ASSIGN-007", "assignment") OrElse _
        RuleIsEnabled("FBL-DATA-008", "data-flow")) Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
        If RuleIsEnabled("FBL-DATA-008", "data-flow") Then FblintSemanticLetAstCaptureEnabled = -1
    End If
    If SemanticDeniedApiRulesEnabled() Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SemanticDeniedMacroRulesEnabled() OrElse SemanticVariadicRulesEnabled() OrElse _
       SemanticNameRepetitionRulesEnabled() OrElse SemanticEnumNameRulesEnabled() OrElse _
       SemanticFieldNameRulesEnabled() OrElse SemanticAcronymNameRulesEnabled() OrElse _
       SemanticTypedPointerRulesEnabled() Then FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    If SemanticHardcodedCredentialRulesEnabled() Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-BOOL-018", "bool") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-BOOL-008", "bool") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-BOOL-019", "bool") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-BOOL-009", "bool") OrElse RuleIsEnabled("FBL-BOOL-020", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-022", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-023", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-024", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-025", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-033", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-034", "bool") OrElse _
       RuleIsEnabled("FBL-BOOL-035", "bool") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-PTR-026", "ptr") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-PTR-031", "ptr") OrElse RuleIsEnabled("FBL-PTR-039", "ptr") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-PTR-032", "ptr") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-PTR-024", "ptr") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    BindingCaptureEnabled = RuleIsEnabled( _
        "FBL-DATA-002", "data-flow") OrElse _
        RuleIsEnabled("FBL-DATA-007", "data-flow") OrElse _
        ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
         RuleIsEnabled("FBL-DESIGN-004", "design")) OrElse _
        ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
         RuleIsEnabled("FBL-DESIGN-005", "design")) OrElse _
        (SelectedRuleCount > 0 AndAlso _
         RuleIsEnabled("FBL-METH-002", "method")) OrElse _
        RuleIsEnabled("FBL-NUM-034", "num") OrElse _
        RuleIsEnabled("FBL-CF-002", "cf") OrElse _
        RuleIsEnabled("FBL101", "maintainability") OrElse _
        RuleIsEnabled("FBL524", "arrays") OrElse _
        RuleIsEnabled("FBL525", "arrays") OrElse _
        ((Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso _
         RuleIsEnabled("FBL-DECL-002", "decl")) OrElse _
        ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
         RuleIsEnabled("FBL-DECL-016", "decl")) OrElse _
        (SelectedRuleCount > 0 AndAlso _
         (RuleIsEnabled("FBL-DECL-018", "decl") OrElse _
          RuleIsEnabled("FBL-DECL-021", "decl") OrElse _
          RuleIsEnabled("FBL-DECL-025", "decl") OrElse _
          RuleIsEnabled("FBL-DECL-026", "decl"))) OrElse _
        ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
         (RuleIsEnabled("FBL-NAME-001", "naming") OrElse _
          RuleIsEnabled("FBL-NAME-002", "naming") OrElse _
          RuleIsEnabled("FBL-NAME-003", "naming") OrElse _
          RuleIsEnabled("FBL-NAME-004", "naming") OrElse _
          RuleIsEnabled("FBL-NAME-005", "naming"))) OrElse _
        FblintSemanticBindingReferenceCaptureEnabled OrElse _
        FblintSemanticDiscardedFunctionResultCaptureEnabled
    FileNumber = FreeFile

    If Open(ModelPath For Input As #FileNumber) <> 0 Then
        TraceLog "semantic model could not be opened: " + ModelPath
        Return 0
    End If

    IsFirstLine = -1

    Do While Eof(FileNumber) = 0 OrElse CoreCount > 0
        If CoreCount > 0 Then
            If CoreCursor >= CoreCount Then Exit Do
            CoreLineIndex = CoreCursor
            CoreCursor += 1
            If ReplaySemanticCoreCache <> 0 AndAlso _
               Schema27CoreReplayIncludes(CoreLineIndex, _
                   SemanticCoreSourceSlot) = 0 Then Continue Do
            LineText = Schema27LineText(CoreRows(CoreLineIndex))
        Else
            If IsFirstLine <> 0 Then
                If FblintReadModelHeader(FileNumber, LineText) = 0 Then
                    Close #FileNumber
                    Return 0
                End If
            Else
                Line Input #FileNumber, LineText
            End If
        End If

        If IsFirstLine <> 0 Then
            IsFirstLine = 0
            If FblintTsvFieldCount(LineText) <> 3 OrElse _
               FblintTsvField(LineText, 0) <> "FBCSEM" Then
                TraceLog "invalid semantic model header: " + LineText
                Close #FileNumber
                Return 0
            End If
            SchemaVersion = FblintTsvField(LineText, 1)
            FblintSemanticSchemaVersion = SchemaVersion
            FblintSemanticCompilerVersion = FblintTsvField(LineText, 2)
            If SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V2 AndAlso _
               SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V3 AndAlso _
               SchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V4 AndAlso _
               FblintSemanticSchemaSupportsV12Facts(SchemaVersion) = 0 AndAlso _
               FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) = 0 Then
                TraceLog "unsupported semantic model schema: " + SchemaVersion
                Close #FileNumber
                Return 0
            End If
            If SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V20 Then
                If FblintValidateSchema20Metadata(ModelPath, _
                   LatestTypes(), CanonicalIds()) = 0 Then
                    TraceLog "invalid schema 20 metadata or identity graph"
                    Close #FileNumber
                    Return 0
                End If
            ElseIf SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27 Then
                If ModelPath = ContextRetainedModelPath AndAlso Schema27FactsComplete <> 0 Then
                    If FblintSemanticRetainedGlobalReplay = 0 Then
                        ReDim LatestTypes(0 To UBound(ContextLatestTypes))
                        ReDim CanonicalIds(0 To UBound(ContextCanonicalIds))
                        For metadataIndex As Integer = 0 To UBound(ContextLatestTypes)
                            LatestTypes(metadataIndex) = ContextLatestTypes(metadataIndex)
                        Next metadataIndex
                        For metadataIndex As Integer = 0 To UBound(ContextCanonicalIds)
                            CanonicalIds(metadataIndex) = ContextCanonicalIds(metadataIndex)
                        Next metadataIndex
                    End If
                Else
                    If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
                        TraceLog "invalid schema 27 graph: " + Schema27Failure
                        Close #FileNumber
                        Return 0
                    End If
                    If Len(Options.SemanticRoot) Then
                        ContextRetainedModelPath = ModelPath
                        ReDim ContextLatestTypes(0 To UBound(LatestTypes))
                        ReDim ContextCanonicalIds(0 To UBound(CanonicalIds))
                        For metadataIndex As Integer = 0 To UBound(LatestTypes)
                            ContextLatestTypes(metadataIndex) = LatestTypes(metadataIndex)
                        Next metadataIndex
                        For metadataIndex As Integer = 0 To UBound(CanonicalIds)
                            ContextCanonicalIds(metadataIndex) = CanonicalIds(metadataIndex)
                        Next metadataIndex
                    End If
                End If
            End If
            If SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27 Then
                ' Keep import and retention visible separately from metadata
                ' validation when a dense model exceeds the loading ceiling.
                TraceLog "semantic core import/start"
                CoreCount = Schema27BuildCoreRows(CoreRows(), DetailCount)
                If CoreCount = 0 Then Close #FileNumber: Return 0
                ReplaySemanticCoreCache = _
                    (FblintSemanticRetainedGlobalReplay <> 0 AndAlso _
                     Schema27CoreReplayCacheReady(CoreCount) <> 0)
                If ReplaySemanticCoreCache <> 0 Then
                    SemanticCoreSourceSlot = _
                        Schema27CoreReplaySourceSlot(ExpectedSourcePath)
                    If SemanticCoreSourceSlot = 0 Then
                        TraceLog "semantic core replay source is absent: " + _
                            SourcePath
                        Close #FileNumber
                        Return 0
                    End If
                    Schema27ProjectedCoreHitCount += 1
                    TraceLog "schema 27 source-scoped core replay: " + _
                        SourcePath
                Else
                    If FblintSemanticRetainedGlobalReplay <> 0 Then
                        TraceLog "semantic core replay index is unavailable"
                        Close #FileNumber
                        Return 0
                    End If
                    BuildSemanticCoreCache = _
                        Schema27BeginCoreReplayCache(CoreCount)
                End If
                CoreImportStartedAt = Timer
            End If
            HeaderSeen = -1
            Continue Do
        End If

        If FooterSeen <> 0 Then
            TraceLog "records found after semantic model footer: " + LineText
            Close #FileNumber
            Return 0
        End If

        RecordType = FblintTsvField(LineText, 0)
        If FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0 Then
            If ReplaySemanticCoreCache <> 0 Then
                LineText = Schema20ProjectRecord(LineText, _
                    ContextLatestTypes(), ContextCanonicalIds())
            Else
                LineText = Schema20ProjectRecord(LineText, _
                    LatestTypes(), CanonicalIds())
            End If
            If BuildSemanticCoreCache <> 0 Then
                If Schema27RememberCoreReplayLine( _
                   CoreLineIndex, RecordType, LineText) = 0 Then
                    BuildSemanticCoreCache = 0
                    Schema27CoreReplayBuilding = 0
                    Schema27CoreReplayDisabled = -1
                End If
            End If
        End If

        Select Case RecordType
            Case "M"
                If FblintTsvFieldCount(LineText) <> 2 Then
                    TraceLog "invalid semantic module record: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                ModuleCount += 1

            Case "D"
                If FblintSemanticSchemaUsesExtendedRecords( _
                   SchemaVersion) = 0 OrElse _
                   FblintTsvFieldCount(LineText) <> 2 OrElse _
                   FblintSemanticDecodeField(FblintTsvField(LineText, 1), _
                       DecodedDependencyPath) = 0 OrElse _
                   Len(DecodedDependencyPath) = 0 Then
                    TraceLog "invalid semantic dependency record: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                DependencyCount += 1

            Case "B"
                If FblintValidateSemanticBindingRecord( _
                   LineText, SchemaVersion, ExpectedSourcePath, _
                   BindingCaptureEnabled) = 0 Then
                    TraceLog "invalid semantic binding record: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                BindingCount += 1

            Case "I"
                If FblintSemanticSchemaSupportsV12Facts( _
                       SchemaVersion) = 0 OrElse _
                   FblintValidateSemanticImplicitCallRecord( _
                       LineText, SchemaVersion) = 0 Then
                    TraceLog "invalid semantic implicit-call record: " + _
                        LineText
                    Close #FileNumber
                    Return 0
                End If

                ImplicitCallCount += 1
                If RuleIsEnabled("FBL-PTR-024", "ptr") Then
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 3), DataTypeId) = 0 OrElse _
                       FblintRememberSemanticLifetimeType(DataTypeId) = 0 Then
                        FblintSemanticLifetimeTypeFactsInvalid = -1
                    End If
                End If
                If RuleIsEnabled("FBL-PTR-032", "ptr") AndAlso _
                   FblintTsvField(LineText, 4) = "destructor-call" Then
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 3), DataTypeId) = 0 OrElse _
                       FblintRememberSemanticDestructorType(DataTypeId) = 0 Then
                        FblintSemanticDestructorTypeFactsInvalid = -1
                    End If
                End If

            Case "S"
                If FblintTsvFieldCount(LineText) <> 12 OrElse _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 1), SymbolId) = 0 OrElse _
                   SymbolId = 0 OrElse _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 4), DataTypeId) = 0 OrElse _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 5), SubTypeId) = 0 Then
                    TraceLog "invalid semantic symbol record: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                If RuleIsEnabled("FBL-STR-007", "str") AndAlso _
                   FblintSemanticSchemaSupportsV12Facts(SchemaVersion) <> 0 AndAlso _
                   FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 AndAlso _
                   FblintTsvField(LineText, 2) = "FB_CHR" AndAlso _
                   FblintTsvField(LineText, 3) = "3" Then
                    If FblintSemanticBuiltinChrSymbolId = 0 Then
                        FblintSemanticBuiltinChrSymbolId = SymbolId
                    ElseIf FblintSemanticBuiltinChrSymbolId <> SymbolId Then
                        FblintSemanticBuiltinChrSymbolIdInvalid = -1
                    End If
                End If
                If RuleIsEnabled("FBL-STR-016", "str") AndAlso _
                   FblintSemanticSchemaSupportsV12Facts(SchemaVersion) <> 0 AndAlso _
                   FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 AndAlso _
                   FblintTsvField(LineText, 3) = "3" Then
                    BuiltinTrimAnyIndex = -1
                    Select Case FblintTsvField(LineText, 2)
                    Case "FB_TRIMANY"
                        BuiltinTrimAnyIndex = 0
                    Case "FB_LTRIMANY"
                        BuiltinTrimAnyIndex = 1
                    Case "FB_RTRIMANY"
                        BuiltinTrimAnyIndex = 2
                    Case "FB_WSTRTRIMANY"
                        BuiltinTrimAnyIndex = 3
                    Case "FB_WSTRLTRIMANY"
                        BuiltinTrimAnyIndex = 4
                    Case "FB_WSTRRTRIMANY"
                        BuiltinTrimAnyIndex = 5
                    End Select
                    If BuiltinTrimAnyIndex >= 0 Then
                        If FblintSemanticBuiltinTrimAnySymbolIds( _
                           BuiltinTrimAnyIndex) = 0 Then
                            FblintSemanticBuiltinTrimAnySymbolIds( _
                                BuiltinTrimAnyIndex) = SymbolId
                        ElseIf FblintSemanticBuiltinTrimAnySymbolIds( _
                           BuiltinTrimAnyIndex) <> SymbolId Then
                            FblintSemanticBuiltinTrimAnySymbolIdsInvalid = -1
                        End If
                    End If
                End If
                If FblintSemanticCompilerSymbolFactCaptureEnabled <> 0 AndAlso _
                   FblintSemanticSchemaSupportsV12Facts(SchemaVersion) <> 0 AndAlso _
                   FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 Then
                    If FblintParseSemanticInteger( _
                           FblintTsvField(LineText, 3), SymbolClassId) = 0 OrElse _
                       FblintParseSemanticInteger( _
                           FblintTsvField(LineText, 6), SymbolScopeId) = 0 OrElse _
                       FblintParseSemanticInteger( _
                           FblintTsvField(LineText, 7), SymbolAttributes) = 0 OrElse _
                       FblintParseSemanticInteger( _
                           FblintTsvField(LineText, 8), ProcedureAttributes) = 0 OrElse _
                       FblintParseSemanticSignedInteger( _
                           FblintTsvField(LineText, 9), SymbolLengthBytes) = 0 OrElse _
                       FblintParseSemanticSignedInteger( _
                           FblintTsvField(LineText, 10), SymbolOffsetBytes) = 0 Then
                        FblintSemanticCompilerSymbolFactsInvalid = -1
                    ElseIf FblintParseSemanticInteger( _
                           FblintTsvField(LineText, 11), SymbolParentId) = 0 OrElse _
                       FblintRememberSemanticSymbolCompilerAttributes( _
                           SymbolId, SymbolClassId, SymbolScopeId, _
                           SymbolAttributes, ProcedureAttributes, _
                           SymbolLengthBytes, SymbolOffsetBytes, _
                           SymbolParentId) = 0 Then
                        FblintSemanticCompilerSymbolFactsInvalid = -1
                    End If
                End If
                If (RuleIsEnabled("FBL524", "arrays") OrElse _
                    RuleIsEnabled("FBL525", "arrays")) AndAlso _
                   FblintSemanticSchemaSupportsV12Facts(SchemaVersion) <> 0 AndAlso _
                   FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 Then
                    ' In FBC 1.20.4, S field 9 is sym->lgt, the element stride
                    ' used when the compiler lays out fixed-array variables.
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 9), SymbolSizeBytes) <> 0 AndAlso _
                       SymbolSizeBytes > 0 Then
                        FblintRememberSemanticSymbolElementSize _
                            SymbolId, SymbolSizeBytes
                    End If
                End If
                FblintRememberSemanticSymbolType SymbolId, DataTypeId, _
                    SubTypeId
                SymbolCount += 1

            Case "E"
                If FblintValidateSemanticExpressionRecord(LineText, _
                   SchemaVersion, ExpectedSourcePath, ExpressionCount) = 0 Then
                    TraceLog "invalid semantic expression record: " + LineText
                    Close #FileNumber
                    Return 0
                End If

            Case "P"
                If FblintRememberSemanticProcedureRecord(LineText, _
                   ExpectedSourcePath, CurrentNodeProcedureName, _
                   CurrentNodeProcedureValid, _
                   CurrentNodeProcedureSymbolId) = 0 Then
                    TraceLog "invalid semantic procedure record: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                ProcedureCount += 1

            Case "V"
                If FblintTsvFieldCount(LineText) <> 5 OrElse _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 1), SymbolId) = 0 OrElse _
                   SymbolId = 0 Then
                    TraceLog "invalid semantic variable record: " + LineText
                    Close #FileNumber
                    Return 0
                End If

                HasTypeIdentity = FblintSemanticSymbolTypeForId(SymbolId, _
                    DataTypeId, SubTypeId)
                ProcedureName = FblintTsvField(LineText, 2)
                VariableName = FblintTsvField(LineText, 3)
                TypeKind = FblintTsvField(LineText, 4)
                If Len(VariableName) = 0 OrElse _
                   (TypeKind <> "pointer" AndAlso _
                    TypeKind <> "numeric" AndAlso _
                    TypeKind <> "dynamic-string" AndAlso _
                    TypeKind <> "fixed-string" AndAlso _
                    TypeKind <> "aggregate" AndAlso _
                    TypeKind <> "procedure" AndAlso _
                    TypeKind <> "other") OrElse _
                   FblintRememberSemanticVariable(ProcedureName, _
                       VariableName, TypeKind, SymbolId, DataTypeId, _
                       SubTypeId, HasTypeIdentity) = 0 Then
                    TraceLog "invalid semantic variable type: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                TypeFactCount += 1

            Case "N"
                If (FblintSemanticSchemaUsesExtendedRecords( _
                        SchemaVersion) <> 0 AndAlso _
                    FblintTsvFieldCount(LineText) <> 13) OrElse _
                   (FblintSemanticSchemaUsesExtendedRecords( _
                        SchemaVersion) = 0 AndAlso _
                    FblintTsvFieldCount(LineText) <> 11) Then
                    TraceLog "invalid semantic node record: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                NodeCount += 1

                If FblintSemanticSchemaUsesExtendedRecords( _
                   SchemaVersion) <> 0 Then
                    NodeDataTypeField = 8
                    NodeSymbolField = 9
                    NodeSubTypeField = 10
                    NodeSourceLineField = 11
                    NodeSourcePathField = 12
                Else
                    NodeDataTypeField = 6
                    NodeSymbolField = 7
                    NodeSubTypeField = 8
                    NodeSourceLineField = 9
                    NodeSourcePathField = 10
                End If

                If (FblintSemanticByRefAstCaptureEnabled <> 0 OrElse _
                    FblintSemanticLetAstCaptureEnabled <> 0) AndAlso _
                   FblintSemanticSchemaSupportsV12Facts(SchemaVersion) <> 0 AndAlso _
                   FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 Then
                    NodeEdgeName = FblintTsvField(LineText, 3)
                    NodeOperatorText = FblintTsvField(LineText, 6)
                    NodeOperatorKindText = FblintTsvField(LineText, 7)
                    NodeSourcePath = FblintTsvField( _
                        LineText, NodeSourcePathField)
                    ByRefAstParseFailure = ""
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 1), NodeId) = 0 Then
                        ByRefAstParseFailure = "node-id=" + _
                            FblintTsvField(LineText, 1)
                    ElseIf FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 2), NodeParentId) = 0 Then
                        ByRefAstParseFailure = "parent-id=" + _
                            FblintTsvField(LineText, 2)
                    ElseIf FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 4), NodeClassId) = 0 Then
                        ByRefAstParseFailure = "class-id=" + _
                            FblintTsvField(LineText, 4)
                    ElseIf FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 5), NodeOperatorCode) = 0 Then
                        ByRefAstParseFailure = "operator-code=" + _
                            FblintTsvField(LineText, 5)
                    ElseIf FblintParseSemanticInteger( _
                       FblintTsvField(LineText, NodeDataTypeField), _
                       NodeDataTypeId) = 0 Then
                        ByRefAstParseFailure = "datatype=" + _
                            FblintTsvField(LineText, NodeDataTypeField)
                    ElseIf FblintParseSemanticInteger( _
                       FblintTsvField(LineText, NodeSymbolField), _
                       NodeSymbolId) = 0 Then
                        ByRefAstParseFailure = "symbol-id=" + _
                            FblintTsvField(LineText, NodeSymbolField)
                    ElseIf FblintParseSemanticInteger( _
                       FblintTsvField(LineText, NodeSourceLineField), _
                       NodeSourceLine) = 0 Then
                        ByRefAstParseFailure = "source-line=" + _
                            FblintTsvField(LineText, NodeSourceLineField)
                    End If

                    If Len(ByRefAstParseFailure) > 0 Then
                        If FblintSemanticByRefAstFactsInvalid = 0 Then
                            TraceLog "ByRef AST TSV parse failed: " + _
                                ByRefAstParseFailure + ", edge=" + _
                                NodeEdgeName + ", operator=" + _
                                NodeOperatorText + ", kind=" + _
                                NodeOperatorKindText
                        End If
                        FblintSemanticByRefAstFactsInvalid = -1
                    ElseIf FblintObserveSemanticByRefAstNode( _
                           NodeId, NodeParentId, NodeEdgeName, _
                           NodeClassId, NodeOperatorText, _
                           NodeOperatorKindText, NodeDataTypeId, _
                           NodeSymbolId, NodeSourceLine, NodeSourcePath, _
                           ExpectedSourcePath, _
                           CurrentNodeProcedureSymbolId, _
                           CurrentNodeProcedureValid, NodeOperatorCode) = 0 Then
                        FblintSemanticByRefAstFactsInvalid = -1
                    End If
                End If

                FblintRememberSemanticIntegerDivisionNode( _
                    LineText, ExpectedSourcePath, SchemaVersion)

                If FblintSemanticDiscardedFunctionResultCaptureEnabled <> 0 AndAlso _
                   FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 AndAlso _
                   FblintSemanticSchemaUsesExtendedRecords( _
                       SchemaVersion) <> 0 Then
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 4), NodeClassId) = 0 Then
                        FblintSemanticDiscardedFunctionResultFactsInvalid = -1
                    ElseIf NodeClassId = _
                           FBLINT_SEMANTIC_NODE_CLASS_CALL Then
                        If FblintParseSemanticInteger( _
                               FblintTsvField(LineText, 2), NodeParentId) = 0 OrElse _
                           FblintParseSemanticInteger( _
                               FblintTsvField(LineText, NodeSymbolField), _
                               NodeSymbolId) = 0 Then
                            FblintSemanticDiscardedFunctionResultFactsInvalid = -1
                        ElseIf NodeSymbolId < 0 Then
                            FblintSemanticDiscardedFunctionResultFactsInvalid = -1
                        ElseIf NodeSymbolId > 0 Then
                            NodeEdgeName = FblintTsvField(LineText, 3)
                            If FblintRememberSemanticDiscardedCallNode( _
                               NodeSymbolId, NodeParentId, _
                               CurrentNodeProcedureSymbolId, _
                               NodeEdgeName) = 0 Then
                                FblintSemanticDiscardedFunctionResultFactsInvalid = -1
                            End If
                        Else
                            ' An indirect call has no compiler-resolved target symbol.
                        End If
                    End If
                End If

                If (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V4 OrElse _
                    FblintSemanticSchemaUsesExtendedRecords( _
                        SchemaVersion) <> 0) AndAlso _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 4), NodeClassId) <> 0 AndAlso _
                   NodeClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, NodeDataTypeField), _
                       NodeDataTypeId) <> 0 AndAlso _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, NodeSymbolField), _
                       NodeSymbolId) <> 0 AndAlso _
                   NodeSymbolId > 0 AndAlso _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, NodeSubTypeField), _
                       NodeSubTypeId) <> 0 AndAlso _
                   FblintParseSemanticInteger( _
                       FblintTsvField(LineText, NodeSourceLineField), _
                       NodeSourceLine) <> 0 AndAlso _
                    NodeSourceLine > 0 Then
                    NodeSourcePath = FblintTsvField( _
                        LineText, NodeSourcePathField)
                    If FblintSemanticDecodeField(NodeSourcePath, _
                       DecodedNodeSourcePath) <> 0 AndAlso _
                       ComparablePath(DecodedNodeSourcePath) = _
                           ExpectedSourcePath AndAlso _
                       CurrentNodeProcedureValid <> 0 Then
                        FblintRememberSemanticNodeType(NodeSymbolId, _
                            CurrentNodeProcedureName, NodeDataTypeId, _
                            NodeSubTypeId)
                    End If
                End If

            Case "END"
                If ReplaySemanticCoreCache <> 0 Then
                    ' The immutable index already passed the complete footer
                    ' and graph checks. This replay deliberately visits only
                    ' source-relevant rows, so local counters cannot be
                    ' compared with the whole-model footer.
                    FooterSeen = -1
                    Continue Do
                End If
                If FblintTsvField(LineText, 1) <> SchemaVersion OrElse _
                   (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V2 AndAlso _
                    FblintTsvFieldCount(LineText) <> 7) OrElse _
                   ((SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V3 OrElse _
                     SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V4) AndAlso _
                     FblintTsvFieldCount(LineText) <> 8) OrElse _
                   (FblintSemanticSchemaUsesExtendedRecords( _
                        SchemaVersion) <> 0 AndAlso _
                    FblintSemanticSchemaSupportsV12Facts( _
                        SchemaVersion) = 0 AndAlso _
                    FblintTsvFieldCount(LineText) <> 11) OrElse _
                   (FblintSemanticSchemaSupportsV12Facts( _
                        SchemaVersion) <> 0 AndAlso _
                    FblintTsvFieldCount(LineText) <> _
                        IIf(FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0, 13, 12)) Then
                    TraceLog "invalid semantic model footer: " + LineText
                    Close #FileNumber
                    Return 0
                End If

                If FblintParseSemanticInteger( _
                   FblintTsvField(LineText, 2), FooterValue) = 0 OrElse _
                   FooterValue <> ModuleCount Then
                    TraceLog "semantic module count mismatch: " + LineText
                    Close #FileNumber
                    Return 0
                End If

                If FblintParseSemanticInteger( _
                   FblintTsvField(LineText, 3), FooterValue) = 0 OrElse _
                   FooterValue <> ProcedureCount Then
                    TraceLog "semantic procedure count mismatch: " + LineText
                    Close #FileNumber
                    Return 0
                End If

                If FblintParseSemanticInteger( _
                   FblintTsvField(LineText, 4), FooterValue) = 0 OrElse _
                   FooterValue <> SymbolCount Then
                    TraceLog "semantic symbol count mismatch: " + LineText
                    Close #FileNumber
                    Return 0
                End If

                If FblintParseSemanticInteger( _
                   FblintTsvField(LineText, 5), FooterValue) = 0 OrElse _
                   FooterValue <> TypeFactCount Then
                    TraceLog "semantic type-fact count mismatch: " + LineText
                    Close #FileNumber
                    Return 0
                End If

                If FblintParseSemanticInteger( _
                   FblintTsvField(LineText, 6), FooterValue) = 0 OrElse _
                   FooterValue <> NodeCount Then
                    TraceLog "semantic node count mismatch: " + LineText
                    Close #FileNumber
                    Return 0
                End If

                If SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V3 OrElse _
                   SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V4 OrElse _
                   FblintSemanticSchemaUsesExtendedRecords( _
                       SchemaVersion) <> 0 Then
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 7), FooterValue) = 0 OrElse _
                       FooterValue <> ExpressionCount Then
                        TraceLog "semantic expression count mismatch: " + _
                            LineText
                        Close #FileNumber
                        Return 0
                    End If
                End If

                If FblintSemanticSchemaUsesExtendedRecords( _
                   SchemaVersion) <> 0 Then
                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, 8), FooterValue) = 0 OrElse _
                       FooterValue <> BindingCount Then
                        TraceLog "semantic binding count mismatch: " + _
                            LineText
                        Close #FileNumber
                        Return 0
                    End If

                    If FblintSemanticSchemaSupportsV12Facts( _
                       SchemaVersion) <> 0 Then
                        If FblintParseSemanticInteger( _
                           FblintTsvField(LineText, 9), FooterValue) = 0 OrElse _
                           FooterValue <> ImplicitCallCount Then
                            TraceLog "semantic implicit-call count mismatch: " + _
                                LineText
                            Close #FileNumber
                            Return 0
                        End If
                        DependencyCountField = 10
                        DependenciesCompleteField = 11
                    Else
                        DependencyCountField = 9
                        DependenciesCompleteField = 10
                    End If

                    If FblintParseSemanticInteger( _
                       FblintTsvField(LineText, DependencyCountField), _
                       FooterValue) = 0 OrElse _
                       FooterValue <> DependencyCount OrElse _
                       FblintParseSemanticInteger( _
                           FblintTsvField(LineText, _
                               DependenciesCompleteField), _
                           DependenciesComplete) = 0 OrElse _
                       (DependenciesComplete <> 0 AndAlso _
                        DependenciesComplete <> 1) Then
                        TraceLog "semantic dependency count mismatch: " + _
                            LineText
                        Close #FileNumber
                        Return 0
                    End If
                End If

                If FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0 Then
                    If FblintParseSemanticInteger(FblintTsvField(LineText, 12), _
                       FooterValue) = 0 OrElse FooterValue <> DetailCount Then
                        TraceLog "semantic detail count mismatch: " + LineText
                        Close #FileNumber
                        Return 0
                    End If
                End If
                FooterSeen = -1

            Case "T", "A", "F", "G", "U", "C", "H", "K", "J", "O", "Q", "Y", "Z", _
                 "ASM", "DCL", "CTX", "OPT", "USE", "FILE", "SRC", "SRE", "INC", "MAP", "ORIG", "LOC", _
                 "PPB", "PPD", "PPE", "PPT", "PPS", "MD", "MT", "MI", "MA", "MS", "MC", "ME", "ML", "MR", _
                 "ST", "STE", "BLK", "BEND", "OWN", "CAP", "ACC", "SOP", "EX", "NT", _
                 "PH", "NP", "EV", "CB", "CN", "CE", "CL", "DI"
                ' The complete schema-20 prepass has already checked these
                ' records, their snapshots, cross-references and graph closure.
                If FblintSemanticSchemaHasMetadata(SchemaVersion) = 0 Then
                    TraceLog "unexpected semantic detail record: " + LineText
                    Close #FileNumber
                    Return 0
                End If
                DetailCount += 1

            Case Else
                TraceLog "unknown semantic model record: " + LineText
                Close #FileNumber
                Return 0
        End Select
    Loop

    Close #FileNumber
    If CoreImportStartedAt <> 0.0 Then
        TimingSemanticCoreImportSeconds += _
            ElapsedTimerSeconds(CoreImportStartedAt)
        TraceLog "semantic core import/complete seconds=" + _
            Str(ElapsedTimerSeconds(CoreImportStartedAt))
    End If
    PostIndexStartedAt = Timer
    TraceLog "semantic post-index/start"

    If HeaderSeen = 0 OrElse FooterSeen = 0 OrElse _
       (ReplaySemanticCoreCache = 0 AndAlso ModuleCount = 0) Then
        TraceLog "semantic model lacks a valid header, footer, or module record"
        Return 0
    End If

    If BuildSemanticCoreCache <> 0 Then _
        Schema27FinishCoreReplayCache

    If FblintSemanticStringLiteralCaptureEnabled <> 0 AndAlso _
       FblintBuildSemanticStringLiteralLineIndex() <> 0 Then
        FblintSemanticStringLiteralSpansComplete = -1
    End If

    If (SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V3 OrElse _
        SchemaVersion = FBLINT_SEMANTIC_SCHEMA_V4 OrElse _
        FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) <> 0) AndAlso _
       FblintSemanticExpressionSpanOverflow = 0 AndAlso _
       FblintSemanticExpressionSpanInvalid = 0 Then
        If FblintBuildSemanticExpressionLineIndex() <> 0 Then
            FblintSemanticExpressionSpansComplete = -1
        End If
    End If

    If BindingCaptureEnabled <> 0 AndAlso _
       FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) <> 0 AndAlso _
       FblintSemanticBindingFactsInvalid = 0 AndAlso _
       FblintSemanticBindingDeclarationOverflow = 0 Then
        If FblintBuildSemanticBindingDeclarationLineIndex() <> 0 Then
            FblintSemanticBindingFactsComplete = -1
        Else
            FblintSemanticBindingFactsInvalid = -1
        End If
    End If


    If FblintSemanticBindingReferenceCaptureEnabled <> 0 AndAlso _
       FblintSemanticBindingFactsComplete <> 0 AndAlso _
       FblintSemanticBindingReferenceOverflow = 0 AndAlso _
       FblintSemanticBindingReferenceInvalid = 0 AndAlso _
       FblintSemanticProcedureSpanOverflow = 0 AndAlso _
       FblintSemanticProcedureSpanInvalid = 0 Then
        If FblintBuildSemanticBindingReferenceLineIndex() <> 0 Then
            FblintSemanticBindingReferenceFactsComplete = -1
        Else
            FblintSemanticBindingReferenceInvalid = -1
        End If
    End If

    If FblintSemanticDiscardedFunctionResultCaptureEnabled <> 0 Then
        If FblintSemanticBindingReferenceFactsComplete <> 0 AndAlso _
           FblintSemanticDiscardedFunctionResultFactsInvalid = 0 AndAlso _
           FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 AndAlso _
           FblintSemanticSchemaUsesExtendedRecords(SchemaVersion) <> 0 Then
            FblintSemanticDiscardedFunctionResultFactsComplete = -1
        Else
            FblintSemanticDiscardedFunctionResultFactsInvalid = -1
        End If
    End If

    If ReplaySemanticCoreCache <> 0 Then
        SymbolCountOut = Schema27Count("S")
        ProcedureCountOut = Schema27Count("P")
        TypeFactCountOut = Schema27Count("V")
        NodeCountOut = Schema27Count("N")
        ImplicitCallCountOut = Schema27Count("I")
    Else
        SymbolCountOut = SymbolCount
        ProcedureCountOut = ProcedureCount
        TypeFactCountOut = TypeFactCount
        NodeCountOut = NodeCount
        ImplicitCallCountOut = ImplicitCallCount
    End If
    FblintSemanticSchemaVersion = SchemaVersion
    If ReplaySemanticCoreCache = 0 AndAlso _
       FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0 AndAlso SemanticConstantRulesEnabled() <> 0 Then
        TraceLog "semantic constants/start"
        If CaptureSemanticConstants(ModelPath) = 0 Then
            TraceLog "semantic constant retention unavailable: " + SourcePath
        End If
        TraceLog "semantic constants/complete"
    End If
    If ReplaySemanticCoreCache = 0 AndAlso _
       FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0 AndAlso SemanticCFormatRulesEnabled() <> 0 Then
        If CaptureSemanticCFormats(ModelPath) = 0 Then
            TraceLog "semantic C format retention unavailable: " + SourcePath
        End If
    End If
    If ReplaySemanticCoreCache = 0 AndAlso _
       FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0 AndAlso (SemanticIncludeRulesEnabled() OrElse SemanticCaseRulesEnabled() OrElse _
       RuleIsEnabled("FBL-SEC-015", "sec")) Then
        If CaptureSemanticIncludes(ModelPath) = 0 Then
            TraceLog "semantic include dependencies unavailable: " + SourcePath
        End If
    End If
    If ReplaySemanticCoreCache = 0 AndAlso _
       FblintSemanticSchemaHasMetadata(SchemaVersion) <> 0 AndAlso SemanticContractRulesEnabled() <> 0 Then
        TraceLog "semantic contracts/start"
        If CaptureSemanticContracts(ModelPath, LatestTypes(), CanonicalIds(), SchemaVersion) = 0 Then
            TraceLog "semantic contract retention unavailable: " + SourcePath
        End If
        TraceLog "semantic contracts/complete"
    End If
    TraceLog "semantic fact indexes: symbols-invalid=" + Str(FblintSemanticCompilerSymbolFactsInvalid) + _
        ", bindings-invalid=" + Str(FblintSemanticBindingFactsInvalid) + _
        ", bindings-complete=" + Str(FblintSemanticBindingFactsComplete) + _
        ", expressions-invalid=" + Str(FblintSemanticExpressionSpanInvalid) + _
        ", expressions-complete=" + Str(FblintSemanticExpressionSpansComplete)
    TraceLog "semantic local fact health: binding-reference-overflow=" + _
        Str(FblintSemanticBindingReferenceOverflow) + _
        ", binding-reference-invalid=" + _
        Str(FblintSemanticBindingReferenceInvalid) + _
        ", procedure-span-overflow=" + _
        Str(FblintSemanticProcedureSpanOverflow) + _
        ", procedure-span-invalid=" + _
        Str(FblintSemanticProcedureSpanInvalid) + _
        ", string-literal-overflow=" + _
        Str(FblintSemanticStringLiteralSpanOverflow) + _
        ", integer-division-invalid=" + _
        Str(FblintSemanticIntegerDivisionNodeIndexInvalid)
    If ReplaySemanticCoreCache = 0 AndAlso _
       Schema27CoreReplayCacheReady(CoreCount) <> 0 Then
        ContextRetainedSemanticFactsNonce = Schema27IndexNonce
    End If
    TimingSemanticPostIndexSeconds += _
        ElapsedTimerSeconds(PostIndexStartedAt)
    TraceLog "semantic post-index/complete seconds=" + _
        Str(ElapsedTimerSeconds(PostIndexStartedAt))
    If ReplaySemanticCoreCache <> 0 Then
        TimingSemanticSourceReplaySeconds += _
            ElapsedTimerSeconds(ValidationStartedAt)
    Else
        TimingSemanticFullModelSeconds += _
            ElapsedTimerSeconds(ValidationStartedAt)
    End If
    FblintSemanticRetainedGlobalReplay = 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Compiler discovery and process execution
' -------------------------------------------------------------------------

Function FblintQuoteWindowsArgument(ByRef ArgumentText As String) As String
    Dim As Integer I
    Dim As Integer BackslashCount
    Dim As String Ch
    Dim As String Result
    Dim As String Backslash
    Dim As String Quote

    Backslash = Chr(92)
    Quote = Chr(34)
    Result = Quote
    BackslashCount = 0

    For I = 1 To Len(ArgumentText)
        Ch = Mid(ArgumentText, I, 1)

        If Ch = Backslash Then
            BackslashCount += 1
        ElseIf Ch = Quote Then
            Result += String((BackslashCount * 2) + 1, Backslash) + Quote
            BackslashCount = 0
        Else
            If BackslashCount > 0 Then
                Result += String(BackslashCount, Backslash)
                BackslashCount = 0
            End If
            Result += Ch
        End If
    Next I

    If BackslashCount > 0 Then
        Result += String(BackslashCount * 2, Backslash)
    End If

    Return Result + Quote
End Function

Function FblintQuoteCompilerArgument(ByRef ArgumentText As String) As String
#Ifdef __FB_WIN32__
    Return FblintQuoteWindowsArgument(ArgumentText)
#ElseIf Defined(__FB_DOS__)
    ' FBC response files remove one pair of quotes; they do not apply the
    ' Windows CRT's backslash escaping. Reject unrepresentable arguments.
    Dim As String QuoteText = Chr(34)
    If InStr(ArgumentText, Chr(0)) OrElse InStr(ArgumentText, Chr(10)) OrElse _
       InStr(ArgumentText, Chr(13)) Then Return Chr(0)
    If InStr(ArgumentText, QuoteText) Then
        QuoteText = Chr(39)
        If InStr(ArgumentText, QuoteText) Then Return Chr(0)
    End If
    Return QuoteText + ArgumentText + QuoteText
#Else
    ' A POSIX shell must not expand paths, defines or include arguments.
    Dim As String Apostrophe = Chr(39)
    Return Apostrophe + ReplaceAll(ArgumentText, Apostrophe, Apostrophe + Chr(34) + _
        Apostrophe + Chr(34) + Apostrophe) + Apostrophe
#EndIf
End Function

Function FblintSemanticTargetArgument() As String
    ' Let a native compiler retain its architecture. The generic lint target
    ' names describe an OS; forcing "linux" or "haiku" would select 32 bits
    ' even when the host compiler and its runtime are 64 bit.
#Ifdef __FB_LINUX__
    If Options.Target = "linux" Then Return ""
#ElseIf Defined(__FB_HAIKU__)
    If Options.Target = "haiku" Then Return ""
#ElseIf Defined(__FB_FREEBSD__) Or Defined(__FB_OPENBSD__) Or Defined(__FB_NETBSD__) Or Defined(__FB_DRAGONFLY__)
    If Options.Target = "bsd" Then Return ""
#ElseIf Defined(__FB_DOS__)
    If Options.Target = "dos" Then Return ""
#EndIf
    Select Case LCase(Options.Target)
        Case "windows"
            Return "-target win32"
        Case "linux"
            Return "-target linux"
        Case "haiku"
            Return "-target haiku"
        Case "bsd"
            Return "-target freebsd"
        Case "cygwin"
            Return "-target cygwin"
        Case "nuttx"
            Return "-target nuttx"
        Case "js"
            Return "-target js"
        Case "android"
            Return "-target android"
        Case "dos"
            Return "-target dos"
        Case "wii"
            Return "-target wii"
        Case "xbox"
            Return "-target xbox"
    End Select

    Return ""
End Function

Function FblintFindCompilerIncludePath(ByRef CompilerPath As String) As String
    Dim As String DirectoryPath
    Dim As String IncludePath
    Dim As String ParentPath
    Dim As Integer Depth

    DirectoryPath = ParentDirectory(CompilerPath)

    For Depth = 0 To FBLINT_MAX_SEMANTIC_PATH_DEPTH
        IncludePath = JoinPath(DirectoryPath, "inc")
        If PathIsDirectory(IncludePath) <> 0 Then Return IncludePath

        ParentPath = ParentDirectory(DirectoryPath)
        If Len(ParentPath) = 0 OrElse ParentPath = DirectoryPath Then Exit For
        DirectoryPath = ParentPath
    Next Depth

    Return ""
End Function

Function FblintFindAdjacentSemanticCompiler(ByRef PointerPresent As Integer) As String
    Dim As String PointerPath = JoinPath(ExePath, FBLINT_SEMANTIC_COMPILER_POINTER)
    PointerPresent = 0
    If PathExists(PointerPath) = 0 OrElse PathIsDirectory(PointerPath) Then Return ""
    PointerPresent = -1
    Dim As LongInt Bytes = FileLen(PointerPath)
    If Bytes < 1 OrElse Bytes > 32768 Then Return ""
    Dim As Integer FileNumber = FreeFile
    If Open(PointerPath For Input As #FileNumber) <> 0 Then Return ""
    Dim As String Candidate, ExtraLine
    Line Input #FileNumber, Candidate
    If Eof(FileNumber) = 0 Then
        Line Input #FileNumber, ExtraLine
        If Len(ExtraLine) OrElse Eof(FileNumber) = 0 Then Candidate = ""
    End If
    Close #FileNumber
    Candidate = Trim(Candidate)
    If Len(Candidate) = 0 Then Return ""
    If Left(Candidate, 1) <> "/" AndAlso Left(Candidate, 1) <> "\" AndAlso _
       (Len(Candidate) < 2 OrElse Mid(Candidate, 2, 1) <> ":") Then Candidate = JoinPath(ExePath, Candidate)
    If PathExists(Candidate) AndAlso PathIsDirectory(Candidate) = 0 Then Return Candidate
    Return ""
End Function

Function FblintFindSemanticCompiler(ByRef FilePath As String) As String
#Ifdef __FB_WIN32__
    Dim As ZString * 32768 EnvironmentPath
    Dim As ZString * 32768 SearchResult
    Dim As String Candidate
    Dim As String DirectoryPath
    Dim As String ParentPath
    Dim As Integer PointerPresent
    Dim As Integer Depth
    Dim As Integer ResultLength

    If Len(Options.CompilerPath) <> 0 Then
        If PathExists(Options.CompilerPath) AndAlso _
           PathIsDirectory(Options.CompilerPath) = 0 Then
            Return Options.CompilerPath
        End If
        Return ""
    End If

    ResultLength = GetEnvironmentVariableA("FBC_FBLINT_COMPILER", _
        @EnvironmentPath, Sizeof(EnvironmentPath))
    If ResultLength > 0 AndAlso ResultLength < Sizeof(EnvironmentPath) Then
        Candidate = *Cast(ZString Ptr, @EnvironmentPath)
        If PathExists(Candidate) AndAlso PathIsDirectory(Candidate) = 0 Then
            Return Candidate
        End If
    End If

    DirectoryPath = ConfigDiscoveryDirectory(FilePath)

    For Depth = 0 To FBLINT_MAX_SEMANTIC_PATH_DEPTH
        Candidate = JoinPath(JoinPath(DirectoryPath, "bin"), "fbc.exe")
        If PathExists(Candidate) AndAlso PathIsDirectory(Candidate) = 0 Then
            Return Candidate
        End If

        Candidate = JoinPath(JoinPath(DirectoryPath, "bin"), "fbc")
        If PathExists(Candidate) AndAlso PathIsDirectory(Candidate) = 0 Then
            Return Candidate
        End If

        ParentPath = ParentDirectory(DirectoryPath)
        If Len(ParentPath) = 0 OrElse ParentPath = DirectoryPath Then Exit For
        DirectoryPath = ParentPath
    Next Depth

    Candidate = FblintFindAdjacentSemanticCompiler(PointerPresent)
    If PointerPresent <> 0 Then Return Candidate

    ' A development compiler can publish newer semantic contracts before it is
    ' suitable as the machine's standalone build compiler. A distinct name
    ' lets both installations share PATH without changing ordinary builds.
    ResultLength = SearchPathA(Null, "fbc-semantic.exe", Null, _
        Sizeof(SearchResult), @SearchResult, Null)
    If ResultLength > 0 AndAlso ResultLength < Sizeof(SearchResult) Then
        Return *Cast(ZString Ptr, @SearchResult)
    End If

    ResultLength = SearchPathA(Null, "fbc.exe", Null, _
        Sizeof(SearchResult), @SearchResult, Null)
    If ResultLength > 0 AndAlso ResultLength < Sizeof(SearchResult) Then
        Return *Cast(ZString Ptr, @SearchResult)
    End If
#Else
    If Len(Options.CompilerPath) Then
        If PathExists(Options.CompilerPath) AndAlso PathIsDirectory(Options.CompilerPath) = 0 Then Return Options.CompilerPath
        Return ""
    End If
    Dim As String Candidate = Environ("FBC_FBLINT_COMPILER")
    If Len(Candidate) AndAlso PathExists(Candidate) AndAlso PathIsDirectory(Candidate) = 0 Then Return Candidate
#Ifdef __FB_DOS__
    Dim As String CompilerName = "fbc.exe", SemanticName = "fbcsem.exe", Separator = ";"
#Else
    Dim As String CompilerName = "fbc", SemanticName = "fbc-semantic", Separator = ":"
#EndIf
    Dim As String DirectoryPath = ConfigDiscoveryDirectory(FilePath)
    For Depth As Integer = 0 To FBLINT_MAX_SEMANTIC_PATH_DEPTH
        Candidate = JoinPath(JoinPath(DirectoryPath, "bin"), CompilerName)
        If PathExists(Candidate) AndAlso PathIsDirectory(Candidate) = 0 Then Return Candidate
        Dim As String ParentPath = ParentDirectory(DirectoryPath)
        If Len(ParentPath) = 0 OrElse ParentPath = DirectoryPath Then Exit For
        DirectoryPath = ParentPath
    Next
    Dim As Integer PointerPresent
    Candidate = FblintFindAdjacentSemanticCompiler(PointerPresent)
    If PointerPresent Then Return Candidate
    Dim As String SearchPaths = Environ("PATH") + Separator
    For Pass As Integer = 0 To 1
        Dim As Integer Cursor = 1
        Do While Cursor <= Len(SearchPaths)
            Dim As Integer Ending = InStr(Cursor, SearchPaths, Separator)
            If Ending = 0 Then Exit Do
            DirectoryPath = Mid(SearchPaths, Cursor, Ending - Cursor)
            If Len(DirectoryPath) = 0 Then DirectoryPath = CurDir
            If Pass = 0 Then
                Candidate = JoinPath(DirectoryPath, SemanticName)
            Else
                Candidate = JoinPath(DirectoryPath, CompilerName)
            End If
            If PathExists(Candidate) AndAlso PathIsDirectory(Candidate) = 0 Then Return Candidate
            Cursor = Ending + 1
        Loop
    Next
#Endif

    Return ""
End Function

#Include "fb_linter_semantic_temp.bi"
#Include "fb_linter_compiler_diagnostics.bi"
#Include "fb_linter_link_diagnostics.bi"
#Include "fb_linter_semantic_context.bi"
#Include "fb_linter_semantic_disk_cache.bi"

Function FblintRequestedSourceFacts(ByRef CapabilityHelp As String) As String
    ' These observations can be large. Match the owning providers' gates;
    ' unrelated checks keep the ordinary model and its existing cache entry.
    Dim As String Requested
    If Options.SemanticAnalysis = 0 Then Return Requested
    If SelectedRuleCount > 0 AndAlso ((Len(Options.PreferredIncludes) AndAlso RuleIsEnabled("FBL-INC-025", "include-policy")) OrElse _
       RuleIsEnabled("FBL-INC-026", "include-policy") OrElse _
       (Len(Options.RestrictedIncludeRoots) AndAlso RuleIsEnabled("FBL-INC-027", "include-policy"))) Then _
        Requested += "includes,"
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-DECL-023", "decl") OrElse _
       RuleIsEnabled("FBL-NAME-019", "naming") OrElse RuleIsEnabled("FBL-PERF-002", "performance")) Then Requested += "declarators,"
    If RuleIsEnabled("FBL-DECL-002", "decl") OrElse _
       RuleIsEnabled("FBL-DOC-025", "doc") OrElse _
       RuleIsEnabled("FBL-DOC-028", "doc") OrElse _
       RuleIsEnabled("FBL-DOC-029", "doc") OrElse _
       RuleIsEnabled("FBL-DOC-030", "doc") Then Requested += "hints,"
    If ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-DECL-016", "decl")) OrElse _
       (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DECL-021", "decl")) Then _
        Requested += "declarators,"
    If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-FMT-040", "format") OrElse _
        RuleIsEnabled("FBL-FMT-041", "format") OrElse RuleIsEnabled("FBL-FMT-042", "format") OrElse _
        RuleIsEnabled("FBL-FMT-043", "format")) Then Requested += "keywords,"
    If (Len(Options.DummyVariableRegex) AndAlso RuleIsEnabled("FBL-NAME-018", "naming")) OrElse _
       (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-PERF-001", "performance") OrElse _
        RuleIsEnabled("FBL-PERF-002", "performance") OrElse RuleIsEnabled("FBL-PERF-003", "performance") OrElse _
        RuleIsEnabled("FBL-PERF-004", "performance"))) Then _
        Requested += "macro-access,"
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-051", "api") Then Requested += "keywords,"
    If Len(Options.BadBuiltins) AndAlso RuleIsEnabled("FBL-BUILTIN-001", "builtin-policy") Then Requested += "builtins,"
    If (Len(Options.RequiredIncludes) AndAlso RuleIsEnabled("FBL-INC-021", "required-includes")) OrElse _
       (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-INC-020", "header-guard-policy") OrElse _
        RuleIsEnabled("FBL-INC-022", "include-placement") OrElse RuleIsEnabled("FBL-FILE-NAME-002", "filename-policy"))) Then _
        Requested += "includes,"
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INC-020", "header-guard-policy") Then Requested += "preprocessor,"
    If RuleIsEnabled("FBL-STR-018", "str") Then Requested += "initializers,"
    If RuleIsEnabled("FBL-STR-018", "str") OrElse _
       ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        (RuleIsEnabled("FBL-STYLE-007", "style") OrElse RuleIsEnabled("FBL-STYLE-008", "style") OrElse _
         RuleIsEnabled("FBL-STYLE-009", "style"))) OrElse _
       (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-STR-033", "string") OrElse (RuleIsEnabled("FBL-STR-034", "string") OrElse (RuleIsEnabled("FBL-STR-035", "string") OrElse RuleIsEnabled("FBL-STR-036", "string"))) OrElse _
        RuleIsEnabled("FBL-ARR-018", "arrays") OrElse RuleIsEnabled("FBL-ARR-019", "arrays") OrElse _
        RuleIsEnabled("FBL-ARR-020", "arrays") OrElse RuleIsEnabled("FBL-STR-037", "string") OrElse _
        RuleIsEnabled("FBL-ARR-022", "array") OrElse RuleIsEnabled("FBL-NUM-060", "num") OrElse _
        RuleIsEnabled("FBL-NUM-061", "num") OrElse _
        RuleIsEnabled("FBL-NUM-062", "num") OrElse _
        RuleIsEnabled("FBL-STR-038", "string") OrElse _
        RuleIsEnabled("FBL-STR-039", "string") OrElse _
        RuleIsEnabled("FBL-ARR-021", "array") OrElse _
        RuleIsEnabled("FBL-SEC-035", "sec") OrElse RuleIsEnabled("FBL-SEC-036", "sec"))) Then _
        Requested += "literal-groups,"
    If RuleIsEnabled("FBL-NUM-009", "num") Then Requested += "literal-groups,"
    ' Older producers export these families in every full model. Request
    ' them only when the producer advertises the new names; this preserves
    ' that fallback without passing unsupported options to the older driver.
    If SelectedRuleCount > 0 Then
        If RuleIsEnabled("FBL-DESIGN-024", "design") AndAlso InStr(CapabilityHelp, "type-shapes") > 0 Then _
            Requested += "type-shapes,"
        If RuleIsEnabled("FBL-IO-025", "io") AndAlso InStr(CapabilityHelp, "native-bytes") > 0 Then _
            Requested += "native-bytes,"
    End If
    If InStr(CapabilityHelp, "numeric-conversions") > 0 AndAlso _
       (RuleIsEnabled("FBL-NUM-002", "num") OrElse RuleIsEnabled("FBL-NUM-003", "num") OrElse _
        RuleIsEnabled("FBL-NUM-018", "num") OrElse RuleIsEnabled("FBL420", "type-safety") OrElse _
        (RuleIsEnabled("FBL-NUM-030", "num") AndAlso Options.CheckImplicitWideningCasts)) Then _
        Requested += "numeric-conversions,"
    If Len(Requested) Then Requested = Left(Requested, Len(Requested) - 1)
    Return Requested
End Function

Const FBLINT_CAPTURE_USE_CURRENT As Integer = -2

Function FblintLaunchCompiler(ByRef CompilerPath As String, _
    ByRef SourcePath As String, ByRef ModelPath As String, _
    ByRef OutputPath As String, ByRef CompilerOutput As String, _
    ByRef ExitCode As Long, ByVal EmitExpressionsOnly As Integer, _
    ByRef TargetOverride As String = "", ByVal EmitPreprocessed As Integer = 0, _
    ByRef DiagnosticPath As String = "", ByRef LinkPath As String = "", _
    ByVal IntegerDivisionCapture As Integer = FBLINT_CAPTURE_USE_CURRENT, _
    ByVal ByRefAstCapture As Integer = FBLINT_CAPTURE_USE_CURRENT, _
    ByVal ConstWarningCapture As Integer = FBLINT_CAPTURE_USE_CURRENT, _
    ByVal EnableAssertionQuery As Integer = 0, ByRef BackendOverride As String = "", _
    ByRef MainOverride As String = "", ByVal ProbeOptions As Integer = 0) _
    As Integer
    Dim As String CommandText
    Dim As String TargetOption
    Dim As String IncludePath
    Dim As Integer NeedIntegerDivisionCapture
    Dim As Integer NeedByRefAstCapture
    Dim As Integer NeedConstWarningCapture
    CompilerOutput = ""
    ExitCode = -1
    Dim As String DiskCacheDirectory, DiskCacheKey, DiskCacheIncludes
    Static As String CapabilityCompilerDigest, CapabilityHelp
    ' Compiler requests are owned by the serial scanning thread. Option probes
    ' use this same bounded, hidden-process launcher and never compile source.
    ' Key discovery by executable bytes so replacing a compiler at one path
    ' cannot retain its predecessor's supported options.
    If ProbeOptions = 0 Then
        Dim As String CompilerDigest = FblintContextDigest(CompilerPath)
        If Len(CompilerDigest) = 64 AndAlso CapabilityCompilerDigest <> CompilerDigest Then
            Dim As String HelpOutput, ProbeOutputPath = OutputPath + ".options"
            Dim As String EmptyArgument
            Dim As Long ProbeExit
            If FblintLaunchCompiler(CompilerPath, SourcePath, ModelPath, ProbeOutputPath, _
                HelpOutput, ProbeExit, 0, EmptyArgument, 0, EmptyArgument, EmptyArgument, _
                FBLINT_CAPTURE_USE_CURRENT, FBLINT_CAPTURE_USE_CURRENT, FBLINT_CAPTURE_USE_CURRENT, _
                0, EmptyArgument, EmptyArgument, -1) Then
                ' FBC exits with status 1 after ordinary -help output. Accept
                ' that driver path only with its exact usage header
                ' and semantic option listing, rather than treating arbitrary
                ' failed compiler output as a capability declaration.
                If (ProbeExit = 0 OrElse ProbeExit = 1) AndAlso _
                   InStr(HelpOutput, "usage: fbc [options] <input files>") = 1 AndAlso _
                   InStr(HelpOutput, "-semantic-model ") > 0 Then
                    CapabilityHelp = HelpOutput
                Else
                    CapabilityHelp = ""
                End If
            Else
                CapabilityHelp = ""
            End If
            CapabilityCompilerDigest = CompilerDigest
        End If
    End If
#Ifdef __FB_WIN32__
    Dim As SECURITY_ATTRIBUTES Security
    Dim As STARTUPINFOA Startup
    Dim As PROCESS_INFORMATION ProcessInfo
    Dim As HANDLE ReadPipe
    Dim As HANDLE WritePipe
    Dim As HANDLE NullInput
    Dim As DWORD BytesRead
    Dim As DWORD ChildExitCode
    Dim As ZString * FBLINT_PROCESS_BUFFER_SIZE ReadBuffer
    Dim As ZString * 32767 CommandBuffer

    ReadPipe = Null
    WritePipe = Null
    NullInput = Null

    Security.nLength = Sizeof(Security)
    Security.lpSecurityDescriptor = Null
    Security.bInheritHandle = TRUE

    If CreatePipe(@ReadPipe, @WritePipe, @Security, 0) = 0 Then
        Return 0
    End If

    If SetHandleInformation(ReadPipe, HANDLE_FLAG_INHERIT, 0) = 0 Then
        CloseHandle(ReadPipe)
        CloseHandle(WritePipe)
        Return 0
    End If

    NullInput = CreateFileA("NUL", GENERIC_READ, _
        FILE_SHARE_READ Or FILE_SHARE_WRITE, @Security, OPEN_EXISTING, _
        FILE_ATTRIBUTE_NORMAL, Null)
    If NullInput = INVALID_HANDLE_VALUE Then
        CloseHandle(ReadPipe)
        CloseHandle(WritePipe)
        Return 0
    End If

#Endif

    If ProbeOptions Then
        CommandText = FblintQuoteCompilerArgument(CompilerPath) + " -help"
    Else
    TargetOption = FblintSemanticTargetArgument()
    If Len(Options.CompilerTarget) Then TargetOption = "-target " + FblintQuoteCompilerArgument(Options.CompilerTarget)
    If Len(TargetOverride) Then TargetOption = "-target " + TargetOverride
    CommandText = FblintQuoteCompilerArgument(CompilerPath)
    If Len(Options.CompilerPrefix) Then CommandText += " -prefix " + FblintQuoteCompilerArgument(Options.CompilerPrefix)
    Dim As String BackendOption = Options.CompilerBackend
    If Len(BackendOverride) Then BackendOption = BackendOverride
    If Len(BackendOption) Then CommandText += " -gen " + FblintQuoteCompilerArgument(BackendOption)
    ' A module linted in isolation must keep the application's main-module
    ' and runtime error policy. Every secondary query uses this launcher too,
    ' so assertion and preprocessing comparisons see the same program.
    Dim As String MainOption = Options.CompilerMain
    If Len(MainOverride) Then MainOption = MainOverride
    If Len(MainOption) Then CommandText += " -m " + FblintQuoteCompilerArgument(MainOption)
    If Options.CompilerErrorCheck <> 0 Then CommandText += " -e"
    If Options.CompilerMultithreaded <> 0 Then CommandText += " -mt"
    If Len(LinkPath) > 0 Then
        ' Link observations are independent of AST acceptance. A linker failure
        ' must still leave a complete artifact without invalidating the normal
        ' frontend model used by the other rules.
        CommandText += " -semantic-link-diagnostics " + FblintQuoteCompilerArgument(LinkPath)
        CommandText += " -x " + FblintQuoteCompilerArgument(OutputPath + ".exe")
    ElseIf EmitPreprocessed <> 0 Then
        ' Preprocessing must be exclusive of -r. Combining those options
        ' makes the driver append backend code to the preprocessed output.
        If EmitPreprocessed = 2 Then
            CommandText += " -pp-lines"
        Else
            CommandText += " -pp"
        End If
    ElseIf EmitExpressionsOnly <> 0 Then
        CommandText += " -semantic-model-expressions " + _
            FblintQuoteCompilerArgument(ModelPath)
    Else
        CommandText += " -semantic-model " + _
            FblintQuoteCompilerArgument(ModelPath)
    End If
    If InStr(CapabilityHelp, "-semantic-type-abi ") > 0 Then
        CommandText += " -semantic-type-abi stable-v1"
    End If
    ' The full command belongs to the semantic artifact cache key. Captures
    ' requested by one policy must never satisfy a different request silently.
    If EmitPreprocessed = 0 AndAlso Len(LinkPath) = 0 AndAlso _
       InStr(CapabilityHelp, "-semantic-extra-facts ") > 0 Then
        Dim As String RequestedFacts = FblintRequestedSourceFacts(CapabilityHelp)
        If Len(RequestedFacts) Then CommandText += " -semantic-extra-facts " + RequestedFacts
    End If
    NeedIntegerDivisionCapture = FblintSemanticIntegerDivisionCaptureEnabled
    NeedByRefAstCapture = FblintSemanticByRefAstCaptureEnabled
    NeedConstWarningCapture = FblintSemanticConstWarningCaptureEnabled
    If IntegerDivisionCapture <> FBLINT_CAPTURE_USE_CURRENT Then _
        NeedIntegerDivisionCapture = IntegerDivisionCapture
    If ByRefAstCapture <> FBLINT_CAPTURE_USE_CURRENT Then _
        NeedByRefAstCapture = ByRefAstCapture
    If ConstWarningCapture <> FBLINT_CAPTURE_USE_CURRENT Then _
        NeedConstWarningCapture = ConstWarningCapture

    If NeedIntegerDivisionCapture <> 0 OrElse _
       NeedByRefAstCapture <> 0 Then
        ' The opt-in AST checks need compiler debug line records on N nodes.
        CommandText += " -g"
    End If
    If NeedConstWarningCapture <> 0 Then
        ' Warning 40 is compiler type evidence, not a source-token guess.
        CommandText += " -w constness"
    End If
    If EnableAssertionQuery <> 0 Then CommandText += " -eassert"
    If Len(DiagnosticPath) > 0 AndAlso EmitPreprocessed = 0 Then CommandText += " -semantic-diagnostics " + FblintQuoteCompilerArgument(DiagnosticPath)
    If EmitPreprocessed = 0 AndAlso Len(LinkPath) = 0 Then CommandText += " -r"
    CommandText += " -o " + FblintQuoteCompilerArgument(OutputPath)
    IncludePath = FblintFindCompilerIncludePath(CompilerPath)
    If Len(IncludePath) <> 0 Then
        CommandText += " -i " + FblintQuoteCompilerArgument(IncludePath)
    End If
    CommandText += FblintContextArguments(Options.CompilerIncludes, " -i ")
    CommandText += FblintContextArguments(Options.CompilerDefines, " -d ")
    If Len(TargetOption) <> 0 Then CommandText += " " + TargetOption
    CommandText += " " + FblintQuoteCompilerArgument(SourcePath)
    If Len(LinkPath) > 0 Then
        CommandText += FblintContextArguments(Options.CompilerObjects, " ")
        CommandText += FblintContextArguments(Options.CompilerLibraries, " -l ")
        CommandText += FblintContextArguments(Options.CompilerLibraryPaths, " -p ")
    End If
#Ifdef __FB_DOS__
    If InStr(CommandText, Chr(0)) Then Return 0
#EndIf

    ' Preprocessing and linking observe other artifacts. Their existing paths
    ' keep running normally; this cache owns complete semantic compilation only.
    If EmitPreprocessed = 0 AndAlso EmitExpressionsOnly = 0 AndAlso Len(LinkPath) = 0 AndAlso _
       Options.SemanticDiskCache <> 0 Then
        DiskCacheDirectory = FblintCacheDirectory(CompilerPath)
        If Len(DiskCacheDirectory) Then
            DiskCacheKey = FblintCacheRequestKey(CompilerPath, CommandText, ModelPath, OutputPath, DiagnosticPath)
            If Len(IncludePath) Then DiskCacheIncludes = IncludePath + Chr(10)
            DiskCacheIncludes += Options.CompilerIncludes
            If FblintSemanticDiskLookup(DiskCacheDirectory, DiskCacheKey, DiskCacheIncludes, _
                ModelPath, OutputPath, DiagnosticPath, CompilerOutput) Then
#Ifdef __FB_WIN32__
                CloseHandle(NullInput)
                CloseHandle(ReadPipe)
                CloseHandle(WritePipe)
#Endif
                ExitCode = 0
                Return -1
            End If
        End If
    End If
    End If

#Ifdef __FB_WIN32__
    If Len(CommandText) >= Sizeof(CommandBuffer) Then
        CloseHandle(NullInput)
        CloseHandle(ReadPipe)
        CloseHandle(WritePipe)
        Return 0
    End If

    CommandBuffer = CommandText
    Startup.cb = Sizeof(Startup)
    Startup.dwFlags = STARTF_USESTDHANDLES
    Startup.hStdInput = NullInput
    Startup.hStdOutput = WritePipe
    Startup.hStdError = WritePipe

    If CreateProcessA(StrPtr(CompilerPath), @CommandBuffer, Null, Null, _
        TRUE, CREATE_NO_WINDOW, Null, Null, @Startup, @ProcessInfo) = 0 Then
        CloseHandle(NullInput)
        CloseHandle(ReadPipe)
        CloseHandle(WritePipe)
        Return 0
    End If

    CloseHandle(NullInput)
    CloseHandle(WritePipe)
    WritePipe = Null

    Do
        BytesRead = 0
        If ReadFile(ReadPipe, @ReadBuffer, _
            FBLINT_PROCESS_BUFFER_SIZE - 1, @BytesRead, Null) = 0 Then
            Exit Do
        End If

        If BytesRead > 0 AndAlso _
           Len(CompilerOutput) < FBLINT_MAX_COMPILER_OUTPUT Then
            CompilerOutput += Left(*Cast(ZString Ptr, @ReadBuffer), BytesRead)
        End If
    Loop

    CloseHandle(ReadPipe)
    WaitForSingleObject(ProcessInfo.hProcess, INFINITE)
    If GetExitCodeProcess(ProcessInfo.hProcess, @ChildExitCode) <> 0 Then
        ExitCode = ChildExitCode
    End If

    CloseHandle(ProcessInfo.hThread)
    CloseHandle(ProcessInfo.hProcess)
#Else
    ' Emission-only compiler requests need no inherited console input. Capture
    ' the bounded compiler transcript in this invocation's private namespace.
    Dim As String TranscriptPath = Left(OutputPath, Len(OutputPath) - Len(FileExtensionLower(OutputPath))) + ".log"
    Dim As String LaunchText = CommandText
#Ifdef __FB_DOS__
    ' DOS command tails are short. FBC's response parser receives the same
    ' quoted arguments, while the shell only sees the executable and file.
    Dim As String ResponsePath = Left(OutputPath, Len(OutputPath) - Len(FileExtensionLower(OutputPath))) + ".rsp"
    Dim As String ExecutableText = FblintQuoteCompilerArgument(CompilerPath)
    Dim As String ArgumentsText = Mid(CommandText, Len(ExecutableText) + 2) + Chr(10)
    If FblintCacheWriteBytes(ResponsePath, ArgumentsText) = 0 Then Return 0
    LaunchText = ExecutableText + " @" + FblintQuoteCompilerArgument(ResponsePath)
    ' COMMAND.COM lacks POSIX descriptor redirection. Structured diagnostics
    ' still carry compiler errors independently of its stdout transcript.
    LaunchText += " > " + FblintQuoteCompilerArgument(TranscriptPath)
#Else
    LaunchText += " > " + FblintQuoteCompilerArgument(TranscriptPath) + " 2>&1"
#EndIf
    ExitCode = Shell(LaunchText)
    Dim As Integer TranscriptValid = FblintCacheReadBytes(TranscriptPath, CompilerOutput, FBLINT_MAX_COMPILER_OUTPUT)
    Kill TranscriptPath
#Ifdef __FB_DOS__
    Kill ResponsePath
#EndIf
    If ExitCode < 0 OrElse TranscriptValid = 0 Then Return 0
#Endif
    If ProbeOptions = 0 Then FblintIncrementCacheCounter SemanticCompilerRuns
    If ExitCode = 0 AndAlso Len(DiskCacheKey) = 64 Then
        FblintSemanticDiskStore DiskCacheDirectory, DiskCacheKey, SourcePath, DiskCacheIncludes, _
            ModelPath, OutputPath, DiagnosticPath, CompilerOutput
    End If
    Return -1
End Function

Function FblintLaunchPreprocessingCompiler(ByRef CompilerPath As String, _
    ByRef CompilationRoot As String, ByRef ModelPath As String, _
    ByRef ExpandedPath As String, ByRef CompilerOutput As String, _
    ByRef ExitCode As Long) As Integer

    ' Mapped output keeps -e diagnostic literals stable through replay. Older
    ' producers may reject the new switch; only that explicit rejection permits
    ' plain preprocessing, whose result still needs the full equivalence proof.
    Dim As String TargetOverride
    Dim As Integer Launched = FblintLaunchCompiler(CompilerPath, CompilationRoot, _
        ModelPath, ExpandedPath, CompilerOutput, ExitCode, 0, TargetOverride, 2)
    If Launched <> 0 AndAlso ExitCode <> 0 AndAlso _
       InStr(CompilerOutput, "Invalid command-line option") > 0 AndAlso _
       InStr(CompilerOutput, "-pp-lines") > 0 Then
        Launched = FblintLaunchCompiler(CompilerPath, CompilationRoot, _
            ModelPath, ExpandedPath, CompilerOutput, ExitCode, 0, TargetOverride, -1)
    End If
    Return Launched
End Function

Function FblintLaunchReplayCompiler(ByRef CompilerPath As String, _
    ByRef OriginalRoot As String, ByRef ExpandedPath As String, _
    ByRef ModelPath As String, ByRef OutputPath As String, _
    ByRef CompilerOutput As String, ByRef ExitCode As Long) As Integer

    ' FBC compares -m with the input basename after removing its extension.
    ' A #line directive does not change that physical module selection. When
    ' preprocessing moves the main module, keep its argc/argv bindings and
    ' startup nodes by selecting the temporary basename for this query only.
    ' Library modules keep the original -m value and therefore stay non-main.
    ' Both query lanes pass owned paths; Options remains immutable during scans.
    Dim As String MainOverride, TargetOverride, BackendOverride
    If Len(Options.CompilerMain) Then
        Dim As String OriginalName = FileNameOnly(OriginalRoot)
        Dim As Integer DotPosition = InStrRev(OriginalName, ".")
        If DotPosition > 0 Then OriginalName = Left(OriginalName, DotPosition - 1)
        If OriginalName = FileNameOnly(Options.CompilerMain) Then
            MainOverride = FileNameOnly(ExpandedPath)
            DotPosition = InStrRev(MainOverride, ".")
            If DotPosition > 0 Then MainOverride = Left(MainOverride, DotPosition - 1)
        End If
    End If
    Return FblintLaunchCompiler(CompilerPath, ExpandedPath, ModelPath, OutputPath, _
        CompilerOutput, ExitCode, 0, TargetOverride, 0, "", "", _
        FBLINT_CAPTURE_USE_CURRENT, FBLINT_CAPTURE_USE_CURRENT, FBLINT_CAPTURE_USE_CURRENT, _
        0, BackendOverride, MainOverride)
End Function

' -------------------------------------------------------------------------
' Compiler diagnostic integration
' -------------------------------------------------------------------------


Sub FblintResetSemanticCompilerWarnings()
    FblintSemanticCompilerWarnings.BitsetCapacity = 0
    FblintSemanticCompilerWarnings.WarningCount = 0
    FblintSemanticCompilerWarnings.IndexComplete = 0
    FblintSemanticCompilerWarnings.IndexInvalid = 0
    Erase FblintSemanticCompilerWarningLines
    FblintSemanticConstDiscardWarnings.BitsetCapacity = 0
    FblintSemanticConstDiscardWarnings.WarningCount = 0
    FblintSemanticConstDiscardWarnings.IndexComplete = 0
    FblintSemanticConstDiscardWarnings.IndexInvalid = 0
    Erase FblintSemanticConstDiscardWarningLines
    FblintSemanticShiftCountWarnings.BitsetCapacity = 0
    FblintSemanticShiftCountWarnings.WarningCount = 0
    FblintSemanticShiftCountWarnings.IndexComplete = 0
    FblintSemanticShiftCountWarnings.IndexInvalid = 0
    Erase FblintSemanticShiftCountWarningLines
End Sub

Function FblintRememberSemanticCompilerWarning( _
    ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt BitIndex
    Dim As LongInt RequiredCapacity
    Dim As LongInt NewCapacity
    Dim As LongInt OldCapacity
    Dim As LongInt I

    If FblintSemanticCompilerWarnings.IndexInvalid <> 0 Then Return 0
    If LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        FblintSemanticCompilerWarnings.IndexInvalid = -1
        Return 0
    End If

    If FblintSemanticCompilerWarnings.WarningCount >= _
       FBLINT_MAX_SEMANTIC_COMPILER_WARNINGS Then
        FblintSemanticCompilerWarnings.IndexInvalid = -1
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    BitIndex = LineNumber And 7
    RequiredCapacity = ByteIndex + 1

    If RequiredCapacity > _
       FblintSemanticCompilerWarnings.BitsetCapacity Then
        OldCapacity = FblintSemanticCompilerWarnings.BitsetCapacity
        If OldCapacity = 0 Then
            NewCapacity = 16
        Else
            NewCapacity = OldCapacity
        End If

        Do While NewCapacity < RequiredCapacity
            If NewCapacity > _
               FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES \ 2 Then
                NewCapacity = FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES
            Else
                NewCapacity *= 2
            End If
        Loop

        If NewCapacity < RequiredCapacity OrElse _
           NewCapacity > FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES Then
            FblintSemanticCompilerWarnings.IndexInvalid = -1
            Return 0
        End If

        If OldCapacity = 0 Then
            ReDim FblintSemanticCompilerWarningLines( _
                0 To NewCapacity - 1) As UByte
        Else
            ReDim Preserve FblintSemanticCompilerWarningLines( _
                0 To NewCapacity - 1) As UByte
        End If

        For I = OldCapacity To NewCapacity - 1
            FblintSemanticCompilerWarningLines(I) = 0
        Next I
        FblintSemanticCompilerWarnings.BitsetCapacity = NewCapacity
    End If

    FblintSemanticCompilerWarningLines(ByteIndex) = CByte( _
        CInt(FblintSemanticCompilerWarningLines(ByteIndex)) Or _
        (1 Shl BitIndex))
    FblintSemanticCompilerWarnings.WarningCount += 1

    Return -1
End Function

Function FblintRememberSemanticConstDiscardWarning( _
    ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt BitIndex
    Dim As LongInt RequiredCapacity
    Dim As LongInt NewCapacity
    Dim As LongInt OldCapacity
    Dim As LongInt I

    If FblintSemanticConstDiscardWarnings.IndexInvalid <> 0 Then Return 0
    If LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        FblintSemanticConstDiscardWarnings.IndexInvalid = -1
        Return 0
    End If

    If FblintSemanticConstDiscardWarnings.WarningCount >= _
       FBLINT_MAX_SEMANTIC_COMPILER_WARNINGS Then
        FblintSemanticConstDiscardWarnings.IndexInvalid = -1
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    BitIndex = LineNumber And 7
    RequiredCapacity = ByteIndex + 1

    If RequiredCapacity > _
       FblintSemanticConstDiscardWarnings.BitsetCapacity Then
        OldCapacity = FblintSemanticConstDiscardWarnings.BitsetCapacity
        If OldCapacity = 0 Then
            NewCapacity = 16
        Else
            NewCapacity = OldCapacity
        End If

        Do While NewCapacity < RequiredCapacity
            If NewCapacity > _
               FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES \ 2 Then
                NewCapacity = FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES
            Else
                NewCapacity *= 2
            End If
        Loop

        If NewCapacity < RequiredCapacity OrElse _
           NewCapacity > FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES Then
            FblintSemanticConstDiscardWarnings.IndexInvalid = -1
            Return 0
        End If

        If OldCapacity = 0 Then
            ReDim FblintSemanticConstDiscardWarningLines( _
                0 To NewCapacity - 1) As UByte
        Else
            ReDim Preserve FblintSemanticConstDiscardWarningLines( _
                0 To NewCapacity - 1) As UByte
        End If

        For I = OldCapacity To NewCapacity - 1
            FblintSemanticConstDiscardWarningLines(I) = 0
        Next I
        FblintSemanticConstDiscardWarnings.BitsetCapacity = NewCapacity
    End If

    FblintSemanticConstDiscardWarningLines(ByteIndex) = CByte( _
        CInt(FblintSemanticConstDiscardWarningLines(ByteIndex)) Or _
        (1 Shl BitIndex))
    FblintSemanticConstDiscardWarnings.WarningCount += 1

    Return -1
End Function

Function FblintRememberSemanticShiftCountWarning( _
    ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt BitIndex
    Dim As LongInt RequiredCapacity
    Dim As LongInt NewCapacity
    Dim As LongInt OldCapacity
    Dim As LongInt I

    If FblintSemanticShiftCountWarnings.IndexInvalid <> 0 Then Return 0
    If LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        FblintSemanticShiftCountWarnings.IndexInvalid = -1
        Return 0
    End If

    If FblintSemanticShiftCountWarnings.WarningCount >= _
       FBLINT_MAX_SEMANTIC_COMPILER_WARNINGS Then
        FblintSemanticShiftCountWarnings.IndexInvalid = -1
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    BitIndex = LineNumber And 7
    RequiredCapacity = ByteIndex + 1

    If RequiredCapacity > _
       FblintSemanticShiftCountWarnings.BitsetCapacity Then
        OldCapacity = FblintSemanticShiftCountWarnings.BitsetCapacity
        If OldCapacity = 0 Then
            NewCapacity = 16
        Else
            NewCapacity = OldCapacity
        End If

        Do While NewCapacity < RequiredCapacity
            If NewCapacity > _
               FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES \ 2 Then
                NewCapacity = FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES
            Else
                NewCapacity *= 2
            End If
        Loop

        If NewCapacity < RequiredCapacity OrElse _
           NewCapacity > FBLINT_MAX_SEMANTIC_WARNING_BITSET_BYTES Then
            FblintSemanticShiftCountWarnings.IndexInvalid = -1
            Return 0
        End If

        If OldCapacity = 0 Then
            ReDim FblintSemanticShiftCountWarningLines( _
                0 To NewCapacity - 1) As UByte
        Else
            ReDim Preserve FblintSemanticShiftCountWarningLines( _
                0 To NewCapacity - 1) As UByte
        End If

        For I = OldCapacity To NewCapacity - 1
            FblintSemanticShiftCountWarningLines(I) = 0
        Next I
        FblintSemanticShiftCountWarnings.BitsetCapacity = NewCapacity
    End If

    FblintSemanticShiftCountWarningLines(ByteIndex) = CByte( _
        CInt(FblintSemanticShiftCountWarningLines(ByteIndex)) Or _
        (1 Shl BitIndex))
    FblintSemanticShiftCountWarnings.WarningCount += 1

    Return -1
End Function


Function FblintParseSemanticCompilerWarningLine(ByRef LineText As String, _
    ByRef ExpectedSourcePath As String, _
    ByRef LineNumberOut As LongInt, _
    ByRef WarningCodeOut As LongInt) As Integer

    Dim As Integer WarningMarker
    Dim As Integer PathOpen
    Dim As String UpperLine
    Dim As String DiagnosticPath
    Dim As LongInt ParsedLine

    LineNumberOut = 0
    WarningCodeOut = 0
    UpperLine = UCase(LineText)
    WarningMarker = InStr(UpperLine, ") WARNING " + _
        LTrim(Str(FBLINT_SEMANTIC_WARNING_CONVOVERFLOW)) + "(")
    If WarningMarker <> 0 Then
        WarningCodeOut = FBLINT_SEMANTIC_WARNING_CONVOVERFLOW
    Else
        WarningMarker = InStr(UpperLine, ") WARNING " + _
            LTrim(Str(FBLINT_SEMANTIC_WARNING_CONSTDISCARD)) + "(")
        If WarningMarker <> 0 Then
            WarningCodeOut = FBLINT_SEMANTIC_WARNING_CONSTDISCARD
        Else
            WarningMarker = InStr(UpperLine, ") WARNING " + _
                LTrim(Str(FBLINT_SEMANTIC_WARNING_SHIFTCOUNT)) + "(")
            If WarningMarker = 0 Then Return 0
            WarningCodeOut = FBLINT_SEMANTIC_WARNING_SHIFTCOUNT
        End If
    End If

    PathOpen = InStrRev(Left(LineText, WarningMarker), "(")
    If PathOpen = 0 OrElse _
       FblintParseSemanticInteger( _
           Mid(LineText, PathOpen + 1, WarningMarker - PathOpen - 1), _
           ParsedLine) = 0 Then
        Return -1
    End If

    DiagnosticPath = Trim(Left(LineText, PathOpen - 1))
    If Len(DiagnosticPath) >= 2 AndAlso _
       Left(DiagnosticPath, 1) = Chr(34) AndAlso _
       Right(DiagnosticPath, 1) = Chr(34) Then
        DiagnosticPath = Mid(DiagnosticPath, 2, Len(DiagnosticPath) - 2)
    End If

    If ComparablePath(DiagnosticPath) <> ExpectedSourcePath Then Return 0
    If ParsedLine < 1 OrElse _
       ParsedLine > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        Return -1
    End If

    LineNumberOut = ParsedLine
    Return -1
End Function

Sub FblintFinishSemanticCompilerWarningIndex()
    If FblintSemanticCompilerWarnings.IndexInvalid <> 0 Then
        Erase FblintSemanticCompilerWarningLines
        FblintSemanticCompilerWarnings.BitsetCapacity = 0
        FblintSemanticCompilerWarnings.WarningCount = 0
    Else
        FblintSemanticCompilerWarnings.IndexComplete = -1
    End If

    If FblintSemanticConstDiscardWarnings.IndexInvalid <> 0 Then
        Erase FblintSemanticConstDiscardWarningLines
        FblintSemanticConstDiscardWarnings.BitsetCapacity = 0
        FblintSemanticConstDiscardWarnings.WarningCount = 0
    Else
        FblintSemanticConstDiscardWarnings.IndexComplete = -1
    End If

    If FblintSemanticShiftCountWarnings.IndexInvalid <> 0 Then
        Erase FblintSemanticShiftCountWarningLines
        FblintSemanticShiftCountWarnings.BitsetCapacity = 0
        FblintSemanticShiftCountWarnings.WarningCount = 0
    Else
        FblintSemanticShiftCountWarnings.IndexComplete = -1
    End If
End Sub

Function FblintIndexSemanticCompilerWarnings(ByRef CompilerOutput As String, _
    ByRef SourcePath As String) As Integer

    Dim As Integer Cursor
    Dim As Integer LineEnd
    Dim As Integer ParsedWarning
    Dim As LongInt WarningCode
    Dim As LongInt WarningLine
    Dim As String LineText
    Dim As String ExpectedSourcePath

    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then Return 0

    ' The launcher stops retaining output at this bound. A truncated diagnostic
    ' stream cannot safely establish that every matching warning was seen.
    If Len(CompilerOutput) >= FBLINT_MAX_COMPILER_OUTPUT Then Return 0

    ExpectedSourcePath = ComparablePath(SourcePath)
    If Len(ExpectedSourcePath) = 0 Then Return 0

    Cursor = 1
    Do While Cursor <= Len(CompilerOutput)
        LineEnd = InStr(Cursor, CompilerOutput, Chr(10))
        If LineEnd = 0 Then
            LineText = Mid(CompilerOutput, Cursor)
            Cursor = Len(CompilerOutput) + 1
        Else
            LineText = Mid(CompilerOutput, Cursor, LineEnd - Cursor)
            Cursor = LineEnd + 1
        End If

        If Right(LineText, 1) = Chr(13) Then
            LineText = Left(LineText, Len(LineText) - 1)
        End If

        ParsedWarning = FblintParseSemanticCompilerWarningLine( _
            LineText, ExpectedSourcePath, WarningLine, WarningCode)
        If ParsedWarning < 0 Then
            If WarningLine > 0 Then
                Select Case WarningCode
                Case FBLINT_SEMANTIC_WARNING_CONVOVERFLOW
                    If FblintRememberSemanticCompilerWarning( _
                        WarningLine) = 0 Then Exit Do
                Case FBLINT_SEMANTIC_WARNING_CONSTDISCARD
                    If FblintRememberSemanticConstDiscardWarning( _
                        WarningLine) = 0 Then Exit Do
                Case FBLINT_SEMANTIC_WARNING_SHIFTCOUNT
                    If FblintRememberSemanticShiftCountWarning( _
                        WarningLine) = 0 Then Exit Do
                End Select
            Else
                Select Case WarningCode
                Case FBLINT_SEMANTIC_WARNING_CONVOVERFLOW
                    FblintSemanticCompilerWarnings.IndexInvalid = -1
                Case FBLINT_SEMANTIC_WARNING_CONSTDISCARD
                    FblintSemanticConstDiscardWarnings.IndexInvalid = -1
                Case FBLINT_SEMANTIC_WARNING_SHIFTCOUNT
                    FblintSemanticShiftCountWarnings.IndexInvalid = -1
                End Select
            End If
        End If
    Loop

    FblintFinishSemanticCompilerWarningIndex

    Return FblintSemanticCompilerWarnings.IndexComplete
End Function

' Structured diagnostics are part of a semantic bundle and are not truncated
' by the launcher's console buffer. Prefer these validated records whenever
' they are available, including during ordinary compiler-backed analysis.
Function FblintIndexStructuredCompilerWarnings(ByRef SourcePath As String) As Integer
    If FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       CompilerDiagnosticsComplete = 0 Then Return 0

    Dim As String ExpectedSourcePath = ComparablePath(SourcePath)
    If Len(ExpectedSourcePath) = 0 Then Return 0

    For Slot As LongInt = 0 To CompilerDiagnosticCount - 1
        With CompilerDiagnostics(Slot)
            If .SeverityText <> "warning" OrElse _
               ComparablePath(.SourcePath) <> ExpectedSourcePath Then Continue For

            Dim As Integer Stored
            Select Case .Code
            Case FBLINT_SEMANTIC_WARNING_CONVOVERFLOW
                Stored = FblintRememberSemanticCompilerWarning(.SourceLine)
            Case FBLINT_SEMANTIC_WARNING_CONSTDISCARD
                Stored = FblintRememberSemanticConstDiscardWarning(.SourceLine)
            Case FBLINT_SEMANTIC_WARNING_SHIFTCOUNT
                Stored = FblintRememberSemanticShiftCountWarning(.SourceLine)
            Case Else
                Continue For
            End Select
            If Stored = 0 Then Exit For
        End With
    Next Slot

    FblintFinishSemanticCompilerWarningIndex
    Return FblintSemanticCompilerWarnings.IndexComplete
End Function

Function FblintSemanticCompilerWarningAtLine(ByRef FilePath As String, _
    ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt BitIndex

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticCompilerWarnings.IndexComplete = 0 OrElse _
       FblintSemanticCompilerWarnings.IndexInvalid <> 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       ComparablePath(FilePath) <> _
           ComparablePath(FblintSemanticAnalyzedFile) OrElse _
       LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    If ByteIndex >= _
       FblintSemanticCompilerWarnings.BitsetCapacity Then Return 0

    BitIndex = LineNumber And 7
    If (CInt(FblintSemanticCompilerWarningLines(ByteIndex)) And _
        (1 Shl BitIndex)) <> 0 Then
        Return -1
    End If

    Return 0
End Function

Function FblintSemanticShiftCountWarningAtLine(ByRef FilePath As String, _
    ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt BitIndex

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticShiftCountWarnings.IndexComplete = 0 OrElse _
       FblintSemanticShiftCountWarnings.IndexInvalid <> 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       ComparablePath(FilePath) <> _
           ComparablePath(FblintSemanticAnalyzedFile) OrElse _
       LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    If ByteIndex >= _
       FblintSemanticShiftCountWarnings.BitsetCapacity Then Return 0

    BitIndex = LineNumber And 7
    If (CInt(FblintSemanticShiftCountWarningLines(ByteIndex)) And _
        (1 Shl BitIndex)) <> 0 Then
        Return -1
    End If

    Return 0
End Function


Function FblintSemanticConstQualifierDiscardedAtLine( _
    ByRef FilePath As String, ByVal LineNumber As LongInt) As Integer

    Dim As LongInt ByteIndex
    Dim As LongInt BitIndex

    If FblintSemanticConstWarningCaptureEnabled = 0 Then Return 0

    If FblintSemanticAuthoritative = 0 OrElse _
       FblintSemanticConstDiscardWarnings.IndexComplete = 0 OrElse _
       FblintSemanticConstDiscardWarnings.IndexInvalid <> 0 OrElse _
       FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
       ComparablePath(FilePath) <> _
           ComparablePath(FblintSemanticAnalyzedFile) OrElse _
       LineNumber < 1 OrElse _
       LineNumber > FBLINT_MAX_SEMANTIC_WARNING_LINE Then
        Return 0
    End If

    ByteIndex = LineNumber \ 8
    If ByteIndex >= _
       FblintSemanticConstDiscardWarnings.BitsetCapacity Then Return 0

    BitIndex = LineNumber And 7
    If (CInt(FblintSemanticConstDiscardWarningLines(ByteIndex)) And _
        (1 Shl BitIndex)) <> 0 Then
        Return -1
    End If

    Return 0
End Function

' -------------------------------------------------------------------------
' Per-file semantic analysis lifecycle
' -------------------------------------------------------------------------

Function FblintCompilerOptionUnsupported(ByRef CompilerOutput As String) _
    As Integer

    Dim As String UpperOutput

    UpperOutput = UCase(CompilerOutput)
    If InStr(UpperOutput, "SEMANTIC-MODEL") = 0 Then Return 0

    If InStr(UpperOutput, "INVALID OPTION") <> 0 OrElse _
       InStr(UpperOutput, "INVALID COMMAND-LINE OPTION") <> 0 OrElse _
       InStr(UpperOutput, "INVALID COMMAND LINE OPTION") <> 0 OrElse _
       InStr(UpperOutput, "ILLEGAL OPTION") <> 0 OrElse _
       InStr(UpperOutput, "ILLEGAL COMMAND-LINE OPTION") <> 0 OrElse _
       InStr(UpperOutput, "ILLEGAL COMMAND LINE OPTION") <> 0 OrElse _
       InStr(UpperOutput, "UNSUPPORTED OPTION") <> 0 OrElse _
       InStr(UpperOutput, "UNRECOGNIZED") <> 0 OrElse _
       InStr(UpperOutput, "UNKNOWN OPTION") <> 0 Then
        Return -1
    End If

    Return 0
End Function

#Include Once "fb_linter_semantic_worker.bi"

Function FblintSemanticModelFileBytes(ByRef ModelPath As String) As LongInt
    Dim As Integer FileNumber = FreeFile
    Dim As LongInt FileBytes

    If Len(ModelPath) = 0 OrElse _
       Open(ModelPath For Binary Access Read As #FileNumber) <> 0 Then Return 0
    FileBytes = Lof(FileNumber)
    Close #FileNumber
    If FileBytes < 0 Then Return 0
    Return FileBytes
End Function

Function FblintAnalyzeSemantics(ByRef FilePath As String, _
    ByVal DeferNameFindings As Integer) As Integer
    Dim As String CompilerPath
    Dim As String SourcePath
    Dim As String BasePath
    Dim As String ModelPath
    Dim As String ExpressionModelPath
    Dim As String DiagnosticPath
    Dim As String OutputPath
    Dim As String CompilerOutput
    Dim As String ExpressionCompilerOutput
    Dim As Long CompilerExitCode
    Dim As Long ExpressionCompilerExitCode
    Dim As Integer Symbols
    Dim As Integer Procedures
    Dim As Integer TypeFacts
    Dim As Integer ImplicitCallCount
    Dim As LongInt Nodes
    Dim As Integer ModelValid
    Dim As Integer LaunchSucceeded
    Dim As Integer ExternalBundle
    Dim As Integer RetainContextFacts
    Dim As Integer PrefetchClaimed
    Dim As Integer PrefetchDiagnosticsUnsupported

    If DeferNameFindings = 0 AndAlso _
       FblintSemanticAttempted <> 0 AndAlso _
       FblintSemanticAnalyzedFile = FilePath Then
        Return FblintSemanticAuthoritative
    End If

    ' This value describes only the current primary model. The scheduler uses
    ' it after this function returns and never consults worker-owned artifacts.
    FblintSemanticLastModelBytes = 0
    FblintSemanticAnalyzedFile = FilePath
    ResetCompilerDiagnostics
    If Len(ContextRetainedModelPath) = 0 OrElse Schema27FactsComplete = 0 Then ResetSchema27Facts
    RetainContextFacts = _
        (Options.SemanticCoreCache <> 0 AndAlso _
         Len(ContextRetainedModelPath) > 0 AndAlso _
         Schema27FactsComplete <> 0 AndAlso Schema27IndexNonce > 0 AndAlso _
         ContextRetainedSemanticFactsNonce = Schema27IndexNonce AndAlso _
         Schema27CoreReplayComplete <> 0 AndAlso _
         Schema27CoreReplayOwner = Schema27IndexNonce)
    If RetainContextFacts = 0 Then
        ResetSemanticContracts
        ResetSemanticIncludes
        ResetSemanticCFormats
        ResetSemanticConstants
    End If
    FblintSemanticAttempted = -1
    FblintSemanticPendingOutput = ""
    FblintSemanticNameFindingsReported = 0
    FblintSemanticAuthoritative = 0
    FblintSemanticCompilerVersion = ""
    FblintSemanticSchemaVersion = ""
    FblintResetSemanticPrecedenceExpressionSpans
    If RetainContextFacts = 0 Then FblintResetSemanticBuiltinTrimAnySymbols
    FblintSemanticBindingReferenceCaptureEnabled = 0
    FblintSemanticCompilerSymbolFactCaptureEnabled = 0
    If RetainContextFacts = 0 Then _
        FblintSemanticCompilerSymbolFactsInvalid = 0
    FblintSemanticExternalProcedureCaptureEnabled = 0
    FblintSemanticExternalProcedureFactsInvalid = 0
    FblintSemanticByRefAstCaptureEnabled = 0
    FblintResetSemanticByRefAstFacts
    FblintResetSemanticDiscardedFunctionResultFacts
    FblintResetSemanticBindingReferences
    FblintResetSemanticCompilerWarnings
    FblintSemanticIntegerDivisionCaptureEnabled = 0
    FblintSemanticConstWarningCaptureEnabled = 0
    If RuleIsEnabled("FBL-ASSIGN-002", "assignment") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       RuleIsEnabled("FBL-STYLE-004", "style") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-NUM-027", "num") Then
        FblintSemanticIntegerDivisionCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-NUM-034", "num") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-NUM-004", "num") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-NUM-007", "num") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL426", "type-safety") Then
        FblintSemanticConstWarningCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL428", "type-safety") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If


    If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
       (RuleIsEnabled("FBL-NAME-001", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-002", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-003", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-004", "naming") OrElse _
        RuleIsEnabled("FBL-NAME-005", "naming")) Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DATA-007", "data-flow") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-SEC-011", "sec") OrElse _
       RuleIsEnabled("FBL-SEC-012", "sec") OrElse _
       RuleIsEnabled("FBL-SEC-013", "sec") Then
        FblintSemanticExternalProcedureCaptureEnabled = -1
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DECL-025", "decl") Then
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-DESIGN-001", "design") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       (RuleIsEnabled("FBL-BOOL-009", "bool") OrElse RuleIsEnabled("FBL-BOOL-020", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-022", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-023", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-024", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-033", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-034", "bool") OrElse _
        RuleIsEnabled("FBL-BOOL-035", "bool")) Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SemanticDeniedApiRulesEnabled() Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SemanticDeniedMacroRulesEnabled() OrElse SemanticVariadicRulesEnabled() OrElse _
       SemanticNameRepetitionRulesEnabled() OrElse SemanticEnumNameRulesEnabled() OrElse _
       SemanticFieldNameRulesEnabled() OrElse SemanticAcronymNameRulesEnabled() OrElse _
       SemanticTypedPointerRulesEnabled() Then FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    If SemanticHardcodedCredentialRulesEnabled() Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-LOOP-017", "loop") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-LOOP-004", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-008", "loop") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-LOOP-002", "loop") OrElse _
       RuleIsEnabled("FBL-LOOP-003", "loop") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-PTR-031", "ptr") OrElse RuleIsEnabled("FBL-PTR-039", "ptr") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    If RuleIsEnabled("FBL-PTR-032", "ptr") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
    End If
    If SelectedRuleCount > 0 AndAlso _
       RuleIsEnabled("FBL-RET-010", "ret") Then
        FblintSemanticBindingReferenceCaptureEnabled = -1
        FblintSemanticCompilerSymbolFactCaptureEnabled = -1
    End If
    FblintResetSemanticIntegerDivisionNodeIndex
    FblintSemanticNameCount = 0
    FblintSemanticVariableCount = 0
    FblintSemanticVariableCapacity = 0
    FblintResetSemanticVariableSymbolIndexes
    FblintResetSemanticExpressionSpans
    FblintResetSemanticProcedureSpans
    Erase FblintSemanticNames
    Erase FblintSemanticVariables
    If RetainContextFacts = 0 Then
        FblintSemanticSymbolTypeCapacity = 0
        FblintResetSemanticBooleanType
        Erase FblintSemanticSymbolTypes
    End If

    If FileExtensionLower(FilePath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Function

    If Options.SemanticAnalysis = 0 Then
        FblintSetSemanticStatus FilePath, "disabled", "semantic-analysis-disabled"
        Exit Function
    End If

    If Options.StdinMode <> 0 Then
        FblintSetSemanticStatus FilePath, "stdin", "stdin-not-compiled"
        Exit Function
    End If

    ' Every input in this invocation uses the same compilation context.
    ' A failed export cannot become valid merely by selecting another include.
    If Len(Options.SemanticRoot) AndAlso ContextAnalysisFailed <> 0 Then
        FblintSetSemanticStatus FilePath, "unavailable", ContextFailureReason
        Exit Function
    End If

    SourcePath = SourceReadPath(FilePath)
    Dim As String CompileRootPath = SourcePath
    Dim As Integer ReusedContext
    ExternalBundle = (Len(Options.SemanticBundle) > 0)
    If Len(Options.SemanticRoot) Then CompileRootPath = SourceReadPath(Options.SemanticRoot)

    If ExternalBundle = 0 Then
        CompilerPath = FblintFindSemanticCompiler(FilePath)
        If Len(CompilerPath) = 0 Then
            FblintSetSemanticStatus FilePath, "unavailable", "compiler-not-found"
            TraceLog "semantic compiler unavailable; using local parser for " + _
                FilePath
            Exit Function
        End If

        If CompilerPath <> FblintSemanticCachedCompiler Then
            FblintSemanticCachedCompiler = CompilerPath
            FblintSemanticCompilerUnsupported = 0
            CompilerDiagnosticsUnsupported = 0
        End If

        If FblintSemanticCompilerUnsupported <> 0 Then
            FblintSetSemanticStatus FilePath, "unavailable", "compiler-unsupported"
            Exit Function
        End If
    End If

    If Len(Options.SemanticRoot) AndAlso Len(ContextModelPath) Then
        If FblintContextSourcesCurrent(SourcePath) = 0 Then
            FblintSetSemanticStatus FilePath, "unavailable", "context-source-changed"
            Exit Function
        End If
        BasePath = ContextBasePath
        ModelPath = ContextModelPath
        OutputPath = ContextOutputPath
        DiagnosticPath = ContextDiagnosticPath
        CompilerOutput = ContextCompilerOutput
        CompilerExitCode = 0
        ReusedContext = -1
    End If
    If ReusedContext = 0 Then
        If ExternalBundle <> 0 Then
            ModelPath = Options.SemanticBundle + ".fbcsem"
            DiagnosticPath = Options.SemanticBundle + ".fbcdia"
            CompilerExitCode = 0
            LaunchSucceeded = -1
            If PathExists(ModelPath) = 0 OrElse PathIsDirectory(ModelPath) <> 0 OrElse _
               PathExists(DiagnosticPath) = 0 OrElse PathIsDirectory(DiagnosticPath) <> 0 Then
                FblintSetSemanticStatus FilePath, "unavailable", "semantic-bundle-missing"
                ContextAnalysisFailed = -1
                ContextFailureReason = "semantic-bundle-missing"
                Exit Function
            End If
        Else
            If Len(Options.SemanticRoot) = 0 Then
                PrefetchClaimed = FblintClaimSemanticPrefetch( _
                    CompileRootPath, CompilerPath, BasePath, ModelPath, _
                    OutputPath, DiagnosticPath, CompilerOutput, _
                    CompilerExitCode, LaunchSucceeded, _
                    PrefetchDiagnosticsUnsupported)
                If PrefetchDiagnosticsUnsupported <> 0 Then _
                    CompilerDiagnosticsUnsupported = -1
            End If

            If PrefetchClaimed = 0 Then
                If FblintCreateSemanticPaths(BasePath, ModelPath, OutputPath) = 0 Then
                    FblintSetSemanticStatus FilePath, "unavailable", _
                        "temporary-path-failed"
                    TraceLog "could not allocate semantic temporary paths for " + _
                        FilePath
                    Exit Function
                End If
                ExpressionModelPath = BasePath + SEMANTIC_EXPRESSION_EXT
                If CompilerDiagnosticsUnsupported = 0 Then _
                    DiagnosticPath = BasePath + SEMANTIC_DIAGNOSTIC_EXT

                LaunchSucceeded = FblintLaunchCompiler(CompilerPath, _
                    CompileRootPath, ModelPath, OutputPath, CompilerOutput, _
                    CompilerExitCode, 0, "", 0, DiagnosticPath)
                If LaunchSucceeded AndAlso Len(DiagnosticPath) > 0 AndAlso _
                   InStr(UCase(CompilerOutput), _
                       "SEMANTIC-DIAGNOSTICS") > 0 Then
                    Dim As String DiagnosticProbeText = ReplaceAll( _
                        UCase(CompilerOutput), "SEMANTIC-DIAGNOSTICS", _
                        "SEMANTIC-MODEL")
                    If FblintCompilerOptionUnsupported( _
                       DiagnosticProbeText) Then
                        CompilerDiagnosticsUnsupported = -1
                        DiagnosticPath = ""
                        LaunchSucceeded = FblintLaunchCompiler(CompilerPath, _
                            CompileRootPath, ModelPath, OutputPath, _
                            CompilerOutput, CompilerExitCode, 0)
                    End If
                End If
            Else
                ExpressionModelPath = BasePath + SEMANTIC_EXPRESSION_EXT
            End If
        End If
        If LaunchSucceeded = 0 Then
            FblintSetSemanticStatus FilePath, "unavailable", "compiler-launch-failed"
            FblintDeleteSemanticTemps BasePath, ModelPath, _
                ExpressionModelPath, OutputPath
            TraceLog "could not launch semantic compiler for " + FilePath
            Exit Function
        End If
    End If
    If CompilerExitCode <> 0 Then TraceLog "semantic compiler failed: " + CompilerOutput
    FblintSemanticPendingOutput = CompilerOutput
    If Len(DiagnosticPath) > 0 Then
        If LoadCompilerDiagnostics(DiagnosticPath, CompileRootPath, CompilerExitCode) = 0 Then
            TraceLog "structured compiler diagnostics unavailable for " + FilePath
            If ExternalBundle <> 0 Then
                FblintSetSemanticStatus FilePath, "unavailable", "semantic-bundle-diagnostics-invalid"
                ContextAnalysisFailed = -1
                ContextFailureReason = "semantic-bundle-diagnostics-invalid"
                Exit Function
            End If
        Else
            TraceLog "structured compiler diagnostics available for " + FilePath + _
                " (count=" + LTrim(Str(CompilerDiagnosticCount)) + ")"
        End If
    End If

    If ExternalBundle = 0 AndAlso FblintCompilerOptionUnsupported(CompilerOutput) <> 0 Then
        FblintSetSemanticStatus FilePath, "unavailable", "compiler-unsupported"
        FblintSemanticCompilerUnsupported = -1
        TraceLog "compiler lacks -semantic-model; using local parser"
        FblintDeleteSemanticTemps BasePath, ModelPath, _
            ExpressionModelPath, OutputPath
        Exit Function
    End If

    EmitProgress "semantic-model", "start", 0, 0, SourcePath
    ModelValid = FblintValidateSemanticModel(ModelPath, SourcePath, _
        Symbols, Procedures, TypeFacts, Nodes, ImplicitCallCount)
    EmitProgress "semantic-model", "complete", 0, 0, SourcePath
    If ModelValid <> 0 AndAlso CompilerExitCode = 0 AndAlso Len(Options.SemanticRoot) Then
        If FblintSemanticSchemaVersion <> FBLINT_SEMANTIC_SCHEMA_V27 OrElse _
           FblintCaptureContextSources(ModelPath, SourcePath) = 0 Then
            FblintSetSemanticStatus FilePath, "unavailable", "source-not-in-context"
            If ReusedContext = 0 AndAlso ExternalBundle = 0 Then _
                FblintDeleteSemanticTemps BasePath, ModelPath, ExpressionModelPath, OutputPath
            Return 0
        End If
        If ReusedContext = 0 Then
            ContextBasePath = BasePath
            ContextModelPath = ModelPath
            ContextModelDigest = FblintContextDigest(ModelPath)
            If Len(ContextModelDigest) <> 64 Then
                FblintSetSemanticStatus FilePath, "unavailable", "context-digest-failed"
                If ExternalBundle = 0 Then _
                    FblintDeleteSemanticTemps BasePath, ModelPath, ExpressionModelPath, OutputPath
                ContextBasePath = ""
                ContextModelPath = ""
                ContextAnalysisFailed = -1
                ContextFailureReason = "context-digest-failed"
                Return 0
            End If
            ContextOutputPath = OutputPath
            ContextDiagnosticPath = DiagnosticPath
            ContextCompilerOutput = CompilerOutput
        End If
    End If
    If ModelValid <> 0 AndAlso CompilerExitCode = 0 Then
        FblintSemanticLastModelBytes = FblintSemanticModelFileBytes(ModelPath)
        FblintSemanticModelBytes += FblintSemanticLastModelBytes
        If FblintSemanticLastModelBytes > FblintSemanticMaximumModelBytes Then _
            FblintSemanticMaximumModelBytes = FblintSemanticLastModelBytes
        FblintSemanticAuthoritative = -1
        If FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) = 0 Then
            FblintSetSemanticStatus FilePath, "limited", "legacy-schema"
        ElseIf FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 Then
            FblintSetSemanticStatus FilePath, "limited", "unsupported-producer"
        Else
            FblintSetSemanticStatus FilePath, "accepted", "model-validated"
        End If
        Dim As Integer WarningIndexAvailable
        If CompilerDiagnosticsComplete <> 0 Then
            WarningIndexAvailable = FblintIndexStructuredCompilerWarnings(SourcePath)
        Else
            WarningIndexAvailable = FblintIndexSemanticCompilerWarnings( _
                CompilerOutput, SourcePath)
        End If
        If WarningIndexAvailable = 0 Then
            TraceLog "compiler warning index unavailable for " + _
                FilePath
        End If
        TraceLog "compiler semantic model accepted: " + FilePath + _
            " (symbols=" + LTrim(Str(Symbols)) + _
            ", procedures=" + LTrim(Str(Procedures)) + _
            ", type-facts=" + LTrim(Str(TypeFacts)) + _
            ", nodes=" + LTrim(Str(Nodes)) + _
            ", implicit-calls=" + LTrim(Str(ImplicitCallCount)) + ")"

        If RuleIsEnabled("FBL-STYLE-006", "style") <> 0 AndAlso _
           (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
           (FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V17 OrElse _
            FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0) AndAlso _
           FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0 Then
            If FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27 Then
                ' The schema-27 policy consumes original EX operands directly.
                ' Rebuilding the old single-line integer range index would
                ' discard grouping, overload and continuation observations.
                TraceLog "original compiler precedence operators accepted: " + FilePath
            Else
                ExpressionCompilerExitCode = -1
                LaunchSucceeded = FblintLaunchCompiler(CompilerPath, _
                    CompileRootPath, ExpressionModelPath, OutputPath, _
                    ExpressionCompilerOutput, ExpressionCompilerExitCode, -1)
                If LaunchSucceeded <> 0 AndAlso ExpressionCompilerExitCode = 0 Then
                    If FblintAppendSemanticPrecedenceExpressions( _
                       ExpressionModelPath, SourcePath) <> 0 Then
                        TraceLog "compiler precedence expression ranges accepted: " + _
                            FilePath + " (operators=" + _
                            LTrim(Str( _
                                FblintSemanticPrecedenceExpressionSpanCount)) + ")"
                    Else
                        FblintSetSemanticStatus FilePath, "incomplete", "precedence-model-invalid"
                        TraceLog "compiler precedence expression ranges unavailable: " + FilePath
                    End If
                Else
                    FblintSetSemanticStatus FilePath, "incomplete", "precedence-model-unavailable"
                    TraceLog "compiler did not emit precedence expression ranges: " + FilePath
                End If
            End If
        End If
    Else
        If CompilerExitCode <> 0 Then
            FblintSetSemanticStatus FilePath, "unavailable", "compiler-failed"
        ElseIf PathExists(ModelPath) = 0 Then
            FblintSetSemanticStatus FilePath, "unavailable", "model-not-created"
        Else
            Dim As String FailureReason = "model-invalid"
            If Left(Schema27Failure, Len("unsupported-capability:")) = "unsupported-capability:" Then
                FailureReason = Schema27Failure
            ElseIf Left(Schema27Failure, Len("missing-capability:")) = "missing-capability:" Then
                FailureReason = "missing-capability"
            End If
            FblintSetSemanticStatus FilePath, "unavailable", FailureReason
        End If
        FblintSemanticVariableCount = 0
        ResetSemanticContracts
        ResetSchema27Facts
        ResetSemanticIncludes
        FblintSemanticVariableCapacity = 0
        FblintResetSemanticVariableSymbolIndexes
        FblintSemanticSymbolTypeCapacity = 0
        FblintResetSemanticExpressionSpans
        FblintSemanticByRefAstCaptureEnabled = 0
        FblintResetSemanticByRefAstFacts
        FblintResetSemanticBindingReferences
        FblintResetSemanticProcedureSpans
        FblintResetSemanticBooleanType
        Erase FblintSemanticVariables
        Erase FblintSemanticSymbolTypes
    End If

    If ExternalBundle = 0 AndAlso ModelPath <> ContextModelPath Then
        FblintDeleteSemanticTemps BasePath, ModelPath, ExpressionModelPath, OutputPath
    End If
    If Len(Options.SemanticRoot) AndAlso FblintSemanticAuthoritative = 0 Then
        ContextAnalysisFailed = -1
        ContextFailureReason = "context-analysis-failed"
    End If

    Return FblintSemanticAuthoritative
End Function

#Endif

' end of fb_linter_semantic.bi
