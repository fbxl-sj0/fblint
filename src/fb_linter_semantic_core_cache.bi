' Project: fb-linter compiler integration
' File: fb_linter_semantic_core_cache.bi
' Purpose: Replay one validated project model for each scanned source file.
' Responsibilities: Source ownership, compact row tags and bounded cache state.
' This file intentionally does NOT validate schema records or parse source.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_CORE_CACHE_BI
#Define FB_LINTER_SEMANTIC_CORE_CACHE_BI

' The schema reader owns the arrays because their lifetime is tied to its
' immutable row index. This layer may use linter options, path normalization
' and tracing without making the standalone schema reader depend on them.
Sub Schema27DiscardCoreReplayCache()
    Erase Schema27CoreReplayTags
    Erase Schema27CoreReplaySources
    Erase Schema27CoreReplaySourcePaths
    Schema27CoreReplayOwner = 0
    Schema27CoreReplayCount = 0
    Schema27CoreReplaySourceCount = 0
    Schema27CoreReplaySourceTextBytes = 0
    Schema27CoreReplayLastPath = ""
    Schema27CoreReplayLastSlot = 0
    Schema27CoreReplayLastEncodedPath = ""
    Schema27CoreReplayLastEncodedSlot = 0
    Schema27CoreReplayProcedureSourceSlot = 0
    Schema27CoreReplayBuilding = 0
    Schema27CoreReplayComplete = 0
    Schema27CoreReplayDisabled = 0
    Schema27ProjectedCoreUsed = 0
End Sub

Function Schema27CoreReplayCacheReady(ByVal CoreCount As Long) As Integer
    If Options.SemanticCoreCache = 0 OrElse _
       Schema27CoreReplayComplete = 0 OrElse _
       Schema27CoreReplayOwner <> Schema27IndexNonce OrElse _
       Schema27CoreReplayCount <> CoreCount OrElse _
       CoreCount < 1 Then Return 0
    Return -1
End Function

Declare Function Schema27CoreReplaySourceSlot( _
    ByRef ComparableSourcePath As String, _
    ByVal CreateIfMissing As Integer = 0) As Integer

Function Schema27BeginCoreReplayCache(ByVal CoreCount As Long) As Integer
    If Options.SemanticCoreCache = 0 OrElse _
       Schema27IndexNonce <= 0 OrElse Schema27FactsComplete = 0 OrElse _
       CoreCount < 1 Then Return 0
    If Schema27CoreReplayCacheReady(CoreCount) <> 0 Then Return 0
    If Schema27CoreReplayOwner <> Schema27IndexNonce OrElse _
       Schema27CoreReplayCount <> CoreCount OrElse _
       Schema27CoreReplayBuilding <> 0 Then Schema27DiscardCoreReplayCache
    If Schema27CoreReplayDisabled <> 0 Then Return 0

    Schema27CoreReplayOwner = Schema27IndexNonce
    Schema27CoreReplayCount = CoreCount
    ReDim Schema27CoreReplayTags(0 To CoreCount - 1) As UByte
    ReDim Schema27CoreReplaySources(0 To CoreCount - 1) As UShort
    ReDim Schema27CoreReplaySourcePaths(0 To 63) As String
    Schema27CoreReplayBuilding = -1
    Schema27ProjectedCoreUsed = _
        CLngInt(CoreCount) * (Sizeof(UByte) + Sizeof(UShort))

    ' FILE rows include headers which have no procedure, AST or expression
    ' records of their own. Register every regular source up front so such a
    ' file can still receive an authoritative empty local replay.
    Dim As Long FileRow = Schema27First("FILE")
    Do While FileRow > 0
        If Schema27Value(FileRow, 6) = "regular" Then
            Dim As String FilePathKey = _
                ComparablePath(Schema27Value(FileRow, 2))
            If Schema27CoreReplaySourceSlot(FilePathKey, -1) = 0 Then
                Schema27CoreReplayBuilding = 0
                Schema27CoreReplayDisabled = -1
                Return 0
            End If
        End If
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    Return -1
End Function

Function Schema27CoreReplayTagCode(ByRef RecordType As String) As UByte
    Select Case RecordType
    Case "M": Return SCHEMA27_CORE_TAG_MODULE
    Case "D": Return SCHEMA27_CORE_TAG_DEPENDENCY
    Case "S": Return SCHEMA27_CORE_TAG_SYMBOL
    Case "B": Return SCHEMA27_CORE_TAG_BINDING
    Case "I": Return SCHEMA27_CORE_TAG_IMPLICIT
    Case "P": Return SCHEMA27_CORE_TAG_PROCEDURE
    Case "V": Return SCHEMA27_CORE_TAG_VARIABLE
    Case "N": Return SCHEMA27_CORE_TAG_NODE
    Case "E": Return SCHEMA27_CORE_TAG_EXPRESSION
    Case "END": Return SCHEMA27_CORE_TAG_END
    End Select
    Return 0
End Function

Function Schema27CoreReplaySourceSlot(ByRef ComparableSourcePath As String, _
    ByVal CreateIfMissing As Integer) As Integer

    If Len(ComparableSourcePath) = 0 Then Return 0
    If ComparableSourcePath = Schema27CoreReplayLastPath AndAlso _
       Schema27CoreReplayLastSlot > 0 AndAlso _
       Schema27CoreReplayLastSlot <= Schema27CoreReplaySourceCount Then _
        Return Schema27CoreReplayLastSlot

    For SourceIndex As Integer = 0 To Schema27CoreReplaySourceCount - 1
        If Schema27CoreReplaySourcePaths(SourceIndex) = ComparableSourcePath Then
            Schema27CoreReplayLastPath = ComparableSourcePath
            Schema27CoreReplayLastSlot = SourceIndex + 1
            Return Schema27CoreReplayLastSlot
        End If
    Next SourceIndex
    If CreateIfMissing = 0 OrElse _
       Schema27CoreReplaySourceCount >= SCHEMA27_CORE_SOURCE_LIMIT OrElse _
       Len(ComparableSourcePath) > SCHEMA27_CORE_SOURCE_TEXT_LIMIT - _
           Schema27CoreReplaySourceTextBytes Then Return 0

    If Schema27CoreReplaySourceCount > UBound(Schema27CoreReplaySourcePaths) Then
        Dim As Integer NewUpperBound = _
            (UBound(Schema27CoreReplaySourcePaths) + 1) * 2 - 1
        If NewUpperBound >= SCHEMA27_CORE_SOURCE_LIMIT Then _
            NewUpperBound = SCHEMA27_CORE_SOURCE_LIMIT - 1
        ReDim Preserve Schema27CoreReplaySourcePaths(0 To NewUpperBound) As String
    End If
    Schema27CoreReplaySourcePaths( _
        Schema27CoreReplaySourceCount) = ComparableSourcePath
    Schema27CoreReplaySourceCount += 1
    Schema27CoreReplaySourceTextBytes += Len(ComparableSourcePath)
    Schema27ProjectedCoreUsed += Len(ComparableSourcePath)
    Schema27CoreReplayLastPath = ComparableSourcePath
    Schema27CoreReplayLastSlot = Schema27CoreReplaySourceCount
    Return Schema27CoreReplayLastSlot
End Function

Function Schema27RememberCoreReplayLine(ByVal CoreIndex As Long, _
    ByRef RecordType As String, ByRef LineText As String) As Integer

    If Schema27CoreReplayBuilding = 0 OrElse _
       Schema27CoreReplayOwner <> Schema27IndexNonce OrElse _
       CoreIndex < 0 OrElse CoreIndex >= Schema27CoreReplayCount Then Return 0
    Dim As UByte TagCode = Schema27CoreReplayTagCode(RecordType)
    If TagCode = 0 Then Return 0
    Schema27CoreReplayTags(CoreIndex) = TagCode
    If TagCode = SCHEMA27_CORE_TAG_VARIABLE OrElse _
       TagCode = SCHEMA27_CORE_TAG_NODE Then
        ' Variable and namespace rows belong to the most recent procedure.
        ' Their owning P record is part of the same validated export stream.
        Schema27CoreReplaySources(CoreIndex) = _
            Schema27CoreReplayProcedureSourceSlot
        Return -1
    End If
    Dim As Integer PathField
    Select Case TagCode
    Case SCHEMA27_CORE_TAG_BINDING
        PathField = 4
    Case SCHEMA27_CORE_TAG_PROCEDURE
        PathField = 8
    Case SCHEMA27_CORE_TAG_EXPRESSION
        PathField = 3
    Case Else
        Return -1
    End Select

    Dim As String EncodedPath = FblintTsvField(LineText, PathField)
    If Len(EncodedPath) > 0 AndAlso _
       EncodedPath = Schema27CoreReplayLastEncodedPath AndAlso _
       Schema27CoreReplayLastEncodedSlot > 0 Then
        Schema27CoreReplaySources(CoreIndex) = _
            Schema27CoreReplayLastEncodedSlot
        If TagCode = SCHEMA27_CORE_TAG_PROCEDURE Then _
            Schema27CoreReplayProcedureSourceSlot = _
                Schema27CoreReplayLastEncodedSlot
        Return -1
    End If
    Dim As String DecodedPath
    If FblintSemanticDecodeField(EncodedPath, DecodedPath) = 0 Then Return 0
    Dim As String PathKey = ComparablePath(DecodedPath)
    If Len(PathKey) = 0 Then
        If TagCode = SCHEMA27_CORE_TAG_PROCEDURE Then _
            Schema27CoreReplayProcedureSourceSlot = 0
        Return -1
    End If
    Dim As Integer SourceSlot = Schema27CoreReplaySourceSlot(PathKey, -1)
    If SourceSlot < 1 OrElse SourceSlot > 65535 Then Return 0
    Schema27CoreReplaySources(CoreIndex) = SourceSlot
    If TagCode = SCHEMA27_CORE_TAG_PROCEDURE Then _
        Schema27CoreReplayProcedureSourceSlot = SourceSlot
    Schema27CoreReplayLastEncodedPath = EncodedPath
    Schema27CoreReplayLastEncodedSlot = SourceSlot
    Return -1
End Function

Sub Schema27FinishCoreReplayCache()
    If Schema27CoreReplayBuilding = 0 OrElse _
       Schema27CoreReplayOwner <> Schema27IndexNonce OrElse _
       Schema27CoreReplayCount < 1 OrElse _
       Schema27CoreReplaySourceCount < 1 Then
        Schema27DiscardCoreReplayCache
        Exit Sub
    End If
    Schema27CoreReplayBuilding = 0
    Schema27CoreReplayComplete = -1
    Schema27ProjectedCoreBuildCount += 1
    TraceLog "schema 27 core replay index built rows=" + _
        LTrim(Str(Schema27CoreReplayCount)) + ", sources=" + _
        LTrim(Str(Schema27CoreReplaySourceCount))
End Sub

Function Schema27CoreReplayIncludes(ByVal CoreIndex As Long, _
    ByVal SourceSlot As Integer) As Integer

    If Schema27CoreReplayCacheReady(Schema27CoreReplayCount) = 0 OrElse _
       CoreIndex < 0 OrElse CoreIndex >= Schema27CoreReplayCount OrElse _
       SourceSlot < 1 OrElse SourceSlot > Schema27CoreReplaySourceCount Then _
        Return 0
    Select Case Schema27CoreReplayTags(CoreIndex)
    Case SCHEMA27_CORE_TAG_END
        Return -1
    Case SCHEMA27_CORE_TAG_BINDING, SCHEMA27_CORE_TAG_PROCEDURE, _
         SCHEMA27_CORE_TAG_VARIABLE, SCHEMA27_CORE_TAG_NODE, _
         SCHEMA27_CORE_TAG_EXPRESSION
        Return (Schema27CoreReplaySources(CoreIndex) = SourceSlot)
    End Select
    Return 0
End Function

#EndIf
' end of fb_linter_semantic_core_cache.bi
