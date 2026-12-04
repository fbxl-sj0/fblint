' Project: fb-linter compiler-backed source policies
' File: fb_linter_semantic_source_inputs.bi
' Purpose: Require the accepted model to describe the currently opened sources.
' Responsibilities: Reuse bounded byte/hash verification before semantic policy analysis.
' This file intentionally does NOT infer calls, retain source state or publish findings.
#Ifndef FB_LINTER_SEMANTIC_SOURCE_INPUTS_BI
#Define FB_LINTER_SEMANTIC_SOURCE_INPUTS_BI

Function SemanticVerifySourceInputs(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Model ownership and a mapped range do not prove that file bytes still
    ' match FILE's fingerprint. Keep that proof separate from call predicates.
    ' Scratch belongs to this synchronous pass and is released on return.
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, _
       ByteCount, WorkLeft, FailureText) = 0 Then Return 0
    If FileCount < 1 Then
        FailureText = "semantic policy source inventory is unavailable"
        Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_source_inputs.bi
