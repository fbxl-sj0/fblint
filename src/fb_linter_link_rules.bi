' Project: fb-linter native binding checks
' File: fb_linter_link_rules.bi
' Purpose: Report declarations whose selected object symbols fail native linking.
' Responsibilities: Explicit link context, source revisions and exact callbacks.
' This file intentionally does NOT infer imports from modifiers or resolve names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LINK_RULES_BI
#Define FB_LINTER_LINK_RULES_BI

' The scan is single-threaded. These scalar facts belong to the last requested
' compilation root. Owned files are removed immediately after loading; retained
' observations are reused only while every opened source revision is current.
Dim Shared As String NativeLinkCheckedRoot
Dim Shared As Integer NativeLinkCheckedValid
Const NATIVE_LINK_MAX_SOURCE_BYTES As ULongInt = 67108864
Const NATIVE_LINK_MAX_MATCH_WORK As LongInt = 20000000
Const NATIVE_LINK_HASH_BUCKETS As Integer = 4096

' -------------------------------------------------------------------------
' Source closure and native invocation
' -------------------------------------------------------------------------

Private Function NativeLinkSourcesCurrent() As Integer
    Dim As ULongInt TotalBytes
    Dim As LongInt WorkCount
    For Index As LongInt = 1 To LinkDiagnosticSourceCount
        With LinkDiagnosticSources(Index)
            If .Bytes > NATIVE_LINK_MAX_SOURCE_BYTES - TotalBytes Then Return 0
            TotalBytes += .Bytes
            If FblintContextDigest(.SourcePath) <> .DigestText Then Return 0
            For CacheIndex As Integer = 0 To SourceCacheFileCount - 1
                WorkCount += 1
                If WorkCount > NATIVE_LINK_MAX_MATCH_WORK Then Return 0
                If SourceCacheFiles(CacheIndex).Valid AndAlso _
                   ComparablePath(SourceCacheFiles(CacheIndex).PathKey) = ComparablePath(.SourcePath) Then
                    If SourceCacheFiles(CacheIndex).RawDigest <> .DigestText Then Return 0
                End If
            Next CacheIndex
        End With
    Next Index
    Return LinkDiagnosticSourceCount > 0
End Function

Private Function NativeLinkLoad(ByRef FilePath As String) As Integer
    Dim As String RootPath = SourceReadPath(FilePath)
    If Len(Options.SemanticRoot) Then RootPath = SourceReadPath(Options.SemanticRoot)
    Dim As String RootKey = ComparablePath(RootPath)
    If RootKey = NativeLinkCheckedRoot Then
        If NativeLinkCheckedValid AndAlso NativeLinkSourcesCurrent() Then Return -1
        Return 0
    End If
    NativeLinkCheckedRoot = RootKey
    NativeLinkCheckedValid = 0
    ResetLinkDiagnostics
    Dim As String CompilerPath = FblintFindSemanticCompiler(FilePath)
    If Len(CompilerPath) = 0 Then Return 0
    Dim As String BasePath, ModelPath, OutputPath
    If FblintCreateSemanticPaths(BasePath, ModelPath, OutputPath) = 0 Then Return 0
    Dim As String LinkPath = BasePath + SEMANTIC_LINK_EXT, CompilerOutput, ExpressionPath
    Dim As Long CompilerExitCode
    Dim As Integer Launched = FblintLaunchCompiler(CompilerPath, RootPath, ModelPath, OutputPath, _
        CompilerOutput, CompilerExitCode, 0, "", 0, "", LinkPath)
    Dim As Integer Valid
    If Launched Then Valid = LoadLinkDiagnostics(LinkPath, RootPath, CompilerExitCode)
    FblintDeleteSemanticTemps BasePath, ModelPath, ExpressionPath, OutputPath
    If Valid = 0 Then Return 0
    If LinkDiagnosticsVersion < 2 OrElse LinkDiagnosticsAttempted = 0 OrElse _
       LinkDiagnosticsCompleted = 0 OrElse NativeLinkSourcesCurrent() = 0 Then Return 0
    If LinkDiagnosticsNativeExit <> 0 AndAlso LinkDiagnosticsCoverage <> "available" Then Return 0
    NativeLinkCheckedValid = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' Exact selected object bindings
' -------------------------------------------------------------------------

' Wire symbols are bounded to 4096 native bytes. Escape control bytes so a
' native alias cannot insert another line into a text diagnostic.
Private Function NativeLinkSymbolDisplay(ByRef SymbolText As String) As String
    Dim As String ResultText
    For Position As Integer = 1 To Len(SymbolText)
        Dim As Integer Code = Asc(SymbolText, Position)
        If Code < 32 OrElse Code >= 127 OrElse Code = Asc("%") Then
            ResultText += "%" + Hex(Code, 2)
        Else
            ResultText += Chr(Code)
        End If
    Next Position
    Return ResultText
End Function

Sub RunNativeLinkChecks(ByRef FilePath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-DECL-013", "decl") = 0 Then Exit Sub
    If FileExtensionLower(FilePath) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then Exit Sub
    If Options.CompilerLink = 0 Then
        If SelectedRuleCount > 0 Then RecordAnalysisFailure _
            "fb-linter: FBL-DECL-013 needs --compiler-link and the project's native link inputs for " + FilePath
        Exit Sub
    End If
    If Options.StdinMode OrElse NativeLinkLoad(FilePath) = 0 Then
        RecordAnalysisFailure "fb-linter: complete native link observations are unavailable for " + FilePath
        Exit Sub
    End If
    If LinkDiagnosticsNativeExit = 0 Then Exit Sub
    If LinkDiagnosticCallbackCount = 0 Then
        RecordAnalysisFailure "fb-linter: native link failed without structured symbol callbacks for " + FilePath
        Exit Sub
    End If

    ' Buckets retain callback identities, with exact case-sensitive equality.
    ' Bound collision work before publishing any finding from this invocation.
    Dim As LongInt Heads(0 To NATIVE_LINK_HASH_BUCKETS - 1)
    ReDim As LongInt NextCallback(1 To LinkDiagnosticCallbackCount)
    For Index As LongInt = 1 To LinkDiagnosticCallbackCount
        With LinkDiagnosticCallbacks(Index)
            If .KindText = "missing-lib" Then
                RecordAnalysisFailure "fb-linter: native link could not load a requested library for " + FilePath
                Exit Sub
            End If
            If .KindText <> "undefined-symbol" Then Continue For
            Dim As Integer Bucket = Schema27Hash(.SymbolText) Mod NATIVE_LINK_HASH_BUCKETS
            NextCallback(Index) = Heads(Bucket)
            Heads(Bucket) = Index
        End With
    Next Index
    If LinkDiagnosticProcedureCount = 0 Then Exit Sub
    ReDim As LongInt MatchedProcedures(1 To LinkDiagnosticProcedureCount)
    Dim As LongInt MatchedCount, WorkCount
    For Index As LongInt = 1 To LinkDiagnosticProcedureCount
        With LinkDiagnosticProcedures(Index)
            If .RoleText <> "prototype" OrElse .NativeAccessed = 0 OrElse _
               .ObjectState <> "observed" OrElse _
               .PhysicalLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
               .PhysicalColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then Continue For
            Dim As Integer Bucket = Schema27Hash(.ObjectSymbol) Mod NATIVE_LINK_HASH_BUCKETS
            Dim As LongInt CallbackId = Heads(Bucket)
            Do While CallbackId > 0
                WorkCount += 1
                If WorkCount > NATIVE_LINK_MAX_MATCH_WORK Then
                    RecordAnalysisFailure "fb-linter: native symbol matching exceeds the analysis limit for " + FilePath
                    Exit Sub
                End If
                If .ObjectSymbol = LinkDiagnosticCallbacks(CallbackId).SymbolText Then
                    MatchedCount += 1
                    MatchedProcedures(MatchedCount) = Index
                    Exit Do
                End If
                CallbackId = NextCallback(CallbackId)
            Loop
        End With
    Next Index
    ' Cache revisions were captured before the native invocation. Verify each
    ' reporting source against the same raw FILE digest, including BOM bytes.
    For Position As LongInt = 1 To MatchedCount
        With LinkDiagnosticProcedures(MatchedProcedures(Position))
            Dim As Integer CacheResult = SourceCacheLoad(.SourcePath)
            Dim As Integer SourceMatches
            If CacheResult > 0 Then
                For SourceIndex As LongInt = 1 To LinkDiagnosticSourceCount
                    WorkCount += 1
                    If WorkCount > NATIVE_LINK_MAX_MATCH_WORK Then
                        RecordAnalysisFailure "fb-linter: native source matching exceeds the analysis limit for " + FilePath
                        Exit Sub
                    End If
                    With LinkDiagnosticSources(SourceIndex)
                        If ComparablePath(.SourcePath) = ComparablePath(SourceCacheFiles(CacheResult - 1).PathKey) AndAlso _
                           .DigestText = SourceCacheFiles(CacheResult - 1).RawDigest AndAlso _
                           .Bytes = CULngInt(SourceCacheFiles(CacheResult - 1).RawByteLength) Then SourceMatches = -1: Exit For
                    End With
                Next SourceIndex
            End If
            If SourceMatches = 0 Then
                RecordAnalysisFailure "fb-linter: native declaration source revision changed for " + .SourcePath
                Exit Sub
            End If
        End With
    Next Position
    For Position As LongInt = 1 To MatchedCount
        With LinkDiagnosticProcedures(MatchedProcedures(Position))
            ' Expanded or remapped headers keep their observed source owner,
            ' but cannot claim a physical token position. Report them at 0,0.
            ConstantReportAt .SourcePath, .PhysicalLine, IIf(.PhysicalPoint, .PhysicalColumn + 1, 0), "FBL-DECL-013", _
                "native linker could not resolve this declaration's object symbol: " + NativeLinkSymbolDisplay(.ObjectSymbol), "decl"
        End With
    Next Position
End Sub

#EndIf
' end of fb_linter_link_rules.bi
