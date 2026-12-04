' Project: fb-linter
' File: fb_linter_stack_storage_rules.bi
' Purpose: Review explicit automatic storage selected by the compiler.
' Responsibilities: Fixed array sizes, local aggregate bytes and procedure totals.
' This file intentionally does NOT estimate backend frame padding or temporaries.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STACK_STORAGE_RULES_BI
#Define FB_LINTER_STACK_STORAGE_RULES_BI

' These advisory thresholds follow Clippy's defaults. They are not platform
' stack limits. The combined check counts explicit values, not frame layout,
' and conservatively excludes dynamic payloads, parameters and temporaries.
Const STACK_STORAGE_ARRAY_THRESHOLD As LongInt = 16384
Const STACK_STORAGE_FRAME_THRESHOLD As LongInt = 512000

' -------------------------------------------------------------------------
' Selected storage and bounded byte accounting
' -------------------------------------------------------------------------

Private Function StackStorageAutomatic(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse .ElementBytes <= 0 OrElse .ArrayIsRuntime OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Dim As LongInt ExcludedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And ExcludedAttributes) <> 0 OrElse .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        Return -1
    End With
End Function

' Compiler scope symbols retain their actual parent, so nested declarations
' contribute to their owning procedure without merging namespace name matches.
Private Function StackStorageOwner(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(OwnerId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
            If .ClassId <> 15 Then Return 0 ' FBC scope symbol.
            OwnerId = .OwnerId
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' The compiler exports the resolved fixed-array element count, including
' constant expressions, aliases, OPTION BASE and negative lower bounds.
' Saturation preserves threshold comparisons without overflowing a product.
Private Function StackStorageBytes(ByVal SymbolId As LongInt, ByRef SizeBytes As LongInt) As Integer
    Dim As LongInt ElementCount = 1
    With ContractSymbols(SymbolId)
        If .ArrayRank <> 0 Then
            If .ArrayRank < 1 Then Return 0
            Dim As LongInt CountRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "array-elements")
            If CountRow = 0 Then Return 0
            ElementCount = Schema27Number(CountRow, 4)
            If ElementCount < 1 Then Return 0
        End If
        If .ElementBytes > STACK_STORAGE_FRAME_THRESHOLD OrElse _
           ElementCount > STACK_STORAGE_FRAME_THRESHOLD \ .ElementBytes Then
            SizeBytes = STACK_STORAGE_FRAME_THRESHOLD + 1
        Else
            SizeBytes = ElementCount * .ElementBytes
        End If
    End With
    Return -1
End Function

Private Sub StackStorageReport(ByRef RootPath As String, ByVal SymbolId As LongInt, _
    ByRef RuleId As String, ByRef MessageText As String)
    Dim As LongInt DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
    If DeclarationIndex >= 0 Then
        ContractReport RootPath, DeclarationIndex, RuleId, "arrays", MessageText
        Exit Sub
    End If
    ' The symbol's declaration-statement is FBC's statement sequence number,
    ' not an ST identity. Macro declarations use the actual DECL root owner.
    Dim As LongInt RootId = ContractSymbols(SymbolId).DeclarationRootId
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(RootId))), 3))
    If StatementRow = 0 Then Exit Sub
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
    If SiteLine < 1 Then Exit Sub
    ContractReportAt RootPath, SitePath, SiteLine, SiteColumn - 1, RuleId, "arrays", MessageText
End Sub

' -------------------------------------------------------------------------
' Per-root indexing and reporting
' -------------------------------------------------------------------------

Sub RunStackStorageChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL524", "arrays") = 0 AndAlso RuleIsEnabled("FBL525", "arrays") = 0) Then Exit Sub
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt FrameBytes()
    Dim As UByte Pending(), ReportedFrames()
    ReDim FrameBytes(0 To UBound(ContractSymbols))
    ReDim Pending(0 To UBound(ContractSymbols))
    ReDim ReportedFrames(0 To UBound(ContractSymbols))
    ' Symbol identities preserve compiler declaration order. Ownership IDs
    ' distinguish same-named procedures and nested scopes without name lookup.
    ' Plain module DIM may be local to a generated constructor. Its actual
    ' storage is counted; explicitly shared and static storage stays excluded.
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If StackStorageAutomatic(SymbolId) = 0 Then Continue For
        Dim As LongInt OwnerId = StackStorageOwner(SymbolId, WorkLeft)
        If OwnerId < 1 Then Continue For
        Dim As LongInt SizeBytes
        If StackStorageBytes(SymbolId, SizeBytes) = 0 Then Continue For
        If ContractSymbols(SymbolId).ArrayRank > 0 AndAlso SizeBytes > STACK_STORAGE_ARRAY_THRESHOLD Then Pending(SymbolId) Or= 1
        If ReportedFrames(OwnerId) Then Continue For
        If SizeBytes > STACK_STORAGE_FRAME_THRESHOLD - FrameBytes(OwnerId) Then
            Pending(SymbolId) Or= 2
            ReportedFrames(OwnerId) = 1
            FrameBytes(OwnerId) = STACK_STORAGE_FRAME_THRESHOLD + 1
        Else
            FrameBytes(OwnerId) += SizeBytes
        End If
    Next SymbolId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: stack storage work budget exceeded for " + RootPath: Exit Sub
    For SymbolId As LongInt = 1 To UBound(Pending)
        If Pending(SymbolId) And 1 Then StackStorageReport RootPath, SymbolId, "FBL524", _
            "compiler-selected automatic fixed array exceeds the 16,384-byte stack-array threshold."
        If Pending(SymbolId) And 2 Then StackStorageReport RootPath, SymbolId, "FBL525", _
            "compiler-selected automatic values and fixed arrays exceed 512,000 combined bytes in this procedure; parameters, return storage, compiler-generated temporaries, and dynamic payloads are not included."
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_stack_storage_rules.bi
