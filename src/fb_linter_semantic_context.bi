' Project: fb-linter
' File: fb_linter_semantic_context.bi
' Purpose: Analyze included sources in their actual compilation context.
' Responsibilities: Quote build inputs and own one source-verified model cache.
' This file intentionally does NOT validate semantic records or report lint rules.
'
' The scan is single-threaded. This process owns the reserved compiler paths
' until the scan finishes. FILE records in a validated schema-27 model supply
' physical source hashes. Every reuse checks those hashes against disk, so a
' changed include cannot silently inherit facts from an earlier compilation.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_CONTEXT_BI
#Define FB_LINTER_SEMANTIC_CONTEXT_BI

#Include Once "fb_linter_semantic_io.bi"

Type FblintContextSource
    Path As String
    Digest As String
End Type

Dim Shared ContextSources() As FblintContextSource
Dim Shared As Integer ContextSourceCount
Dim Shared As Integer ContextVerificationCursor
Dim Shared As String ContextBasePath, ContextModelPath, ContextOutputPath
Dim Shared As String ContextDiagnosticPath, ContextCompilerOutput, ContextModelDigest
Dim Shared As Integer ContextAnalysisFailed
Dim Shared As String ContextFailureReason

Function FblintContextArguments(ByRef Values As String, ByRef FlagText As String) As String
    Dim As String ResultText
    Dim As Integer Cursor = 1, LineEnd
    Do While Cursor <= Len(Values)
        LineEnd = InStr(Cursor, Values, Chr(10))
        If LineEnd = 0 Then Exit Do
        ResultText += FlagText + FblintQuoteCompilerArgument(Mid(Values, Cursor, LineEnd - Cursor))
        Cursor = LineEnd + 1
    Loop
    Return ResultText
End Function

Function FblintContextDigest(ByRef FilePath As String) As String
    Return FblintStreamDigest(FilePath)
End Function

Function FblintContextSourceSlot(ByRef SourcePath As String) As Integer
    Dim As String PathKey = ComparablePath(SourcePath)
    For Slot As Integer = 0 To ContextSourceCount - 1
        If ComparablePath(ContextSources(Slot).Path) = PathKey Then Return Slot
    Next Slot
    Return -1
End Function

Function FblintContextSourceCurrent(ByVal Slot As Integer) As Integer
    If Slot < 0 OrElse Slot >= ContextSourceCount Then Return 0
    Return (FblintContextDigest(ContextSources(Slot).Path) = _
        ContextSources(Slot).Digest)
End Function

' Hash the source being scanned and one bounded share of the remaining source
' set. The initial capture and final audit still verify every byte. Spreading
' the middle audit across inputs changes an N-by-N hash storm into linear work
' without allowing a changed context to produce a successful lint result.
Function FblintContextSourcesCurrent(ByRef SourcePath As String) As Integer
    If ContextSourceCount = 0 OrElse Len(ContextModelDigest) <> 64 OrElse _
       PathExists(ContextModelPath) = 0 Then Return 0

    Dim As Integer CurrentSlot = FblintContextSourceSlot(SourcePath)
    If CurrentSlot < 0 OrElse FblintContextSourceCurrent(CurrentSlot) = 0 Then _
        Return 0

    Dim As Integer InputCount = SourcePathCount
    If InputCount < 1 Then InputCount = 1
    Dim As Integer BatchCount = _
        (ContextSourceCount + InputCount - 1) \ InputCount
    If BatchCount < 1 Then BatchCount = 1

    For CheckIndex As Integer = 1 To BatchCount
        Dim As Integer Slot = ContextVerificationCursor
        ContextVerificationCursor += 1
        If ContextVerificationCursor >= ContextSourceCount Then _
            ContextVerificationCursor = 0
        If Slot <> CurrentSlot AndAlso FblintContextSourceCurrent(Slot) = 0 Then _
            Return 0
    Next CheckIndex
    Return -1
End Function

Function FblintCaptureContextSources(ByRef ModelPath As String, ByRef SourcePath As String) As Integer
    Dim As Integer Present, Valid = -1
    Dim As String PhysicalPath, SourceKind, DigestText
    If ContextSourceCount = 0 Then
        ' The schema-27 validator already retained and validated FILE records.
        ' Re-reading a model that may be hundreds of megabytes would duplicate
        ' I/O immediately after the graph pass, so capture the same records from
        ' the immutable index and hash each distinct regular source once.
        If Schema27FactsComplete = 0 Then Return 0
        TraceLog "semantic context source audit: " + ModelPath + _
            " (file-records=" + LTrim(Str(Schema27Count("FILE"))) + ")"
        ReDim ContextSources(0 To 4095)
        Dim As LongInt RowIndex = Schema27First("FILE")
        Do While RowIndex > 0
            SourceKind = Schema27Value(RowIndex, 6)
            If SourceKind <> "regular" Then
                RowIndex = Schema27Rows(RowIndex).NextTag
                Continue Do
            End If
            PhysicalPath = Schema27Value(RowIndex, 2)
            DigestText = LCase(Schema27Value(RowIndex, 4))
            ' The wire validator checks uppercase byte pairs. Keep the stored
            ' compiler digest lowercase for comparison with the native hash.
            If Len(PhysicalPath) = 0 OrElse Len(DigestText) <> 64 OrElse _
               Schema20Hex(UCase(DigestText), 2) = 0 Then
                TraceLog "invalid semantic context FILE record"
                Valid = 0
                Exit Do
            End If

            Dim As Integer ExistingSlot = FblintContextSourceSlot(PhysicalPath)
            If ExistingSlot >= 0 Then
                If ContextSources(ExistingSlot).Digest <> DigestText Then
                    TraceLog "conflicting semantic context digest: " + PhysicalPath
                    Valid = 0
                    Exit Do
                End If
                RowIndex = Schema27Rows(RowIndex).NextTag
                Continue Do
            End If
            If ContextSourceCount >= 4096 Then
                TraceLog "semantic context source limit exceeded"
                Valid = 0
                Exit Do
            End If
            With ContextSources(ContextSourceCount)
                .Path = PhysicalPath
                .Digest = DigestText
                If FblintContextDigest(.Path) <> .Digest Then
                    TraceLog "semantic context source changed: " + .Path
                    Valid = 0
                    Exit Do
                End If
            End With
            ContextSourceCount += 1
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If Valid = 0 Then ContextSourceCount = 0: Erase ContextSources: Return 0
        TraceLog "semantic context source audit accepted " + _
            LTrim(Str(ContextSourceCount)) + " regular files"
    End If
    Present = (FblintContextSourceSlot(SourcePath) >= 0)
    Return Present
End Function

Function FblintContextSourcesFinal() As Integer
    If ContextSourceCount = 0 AndAlso Len(ContextModelPath) = 0 Then Return -1
    If ContextSourceCount = 0 OrElse Len(ContextModelDigest) <> 64 Then Return 0
    If FblintContextDigest(ContextModelPath) <> ContextModelDigest Then Return 0
    For Slot As Integer = 0 To ContextSourceCount - 1
        If FblintContextSourceCurrent(Slot) = 0 Then Return 0
    Next Slot
    Return -1
End Function

Sub FblintClearContextModel()
    If Len(ContextBasePath) Then
        Dim As String ExpressionPath = ContextBasePath + SEMANTIC_EXPRESSION_EXT
        FblintDeleteSemanticTemps ContextBasePath, ContextModelPath, ExpressionPath, ContextOutputPath
    End If
    ContextRetainedModelPath = ""
    Erase ContextLatestTypes
    Erase ContextCanonicalIds
    ContextBasePath = ""
    ContextModelPath = ""
    ContextModelDigest = ""
    ContextOutputPath = ""
    ContextDiagnosticPath = ""
    ContextCompilerOutput = ""
    ContextSourceCount = 0
    ContextVerificationCursor = 0
    ContextAnalysisFailed = 0
    ContextFailureReason = ""
    Erase ContextSources
End Sub

#Endif

' end of fb_linter_semantic_context.bi
