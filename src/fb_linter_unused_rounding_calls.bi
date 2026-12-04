' Project: fb-linter numeric intrinsic checks
' File: fb_linter_unused_rounding_calls.bi
' Purpose: Review selected C rounding calls on whole floating-point literals.
' Responsibilities: Exact C aliases, scalar prototypes, original operands and sites.
' This file intentionally does NOT infer indirect targets or offer expression rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNUSED_ROUNDING_CALLS_BI
#Define FB_LINTER_UNUSED_ROUNDING_CALLS_BI

#Include Once "fb_linter_semantic_native_calls.bi"

' These spellings are C link identities, not case-insensitive BASIC names.
' Long-double variants are excluded: a Double declaration is not their ABI.
Function UnusedRoundingCPrimitive(ByRef AliasText As String) As String
    Select Case AliasText
    Case "floor", "ceil", "round", "trunc": Return "double"
    Case "floorf", "ceilf", "roundf", "truncf": Return "single"
    End Select
    Return ""
End Function

' A recognized link name alone does not establish a C math prototype.
' Missing evidence is a refusal; a complete but different declaration is quiet.
Function UnusedRoundingCSignature(ByVal ProcedureId As LongInt, ByRef PrimitiveText As String, _
    ByRef Eligible As Integer, ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    If ProcedureRow = 0 Then FailureText = "unused rounding C signature is unavailable": Return 0
    If Schema27Number(ProcedureRow, 4) <> 1 OrElse Schema27Number(ProcedureRow, 6) <> 0 Then Return -1
    ' G uses zero-based explicit formal ordinals. The argument node carries
    ' that formal's symbol identity; CDECL load order is not source order.
    Dim As LongInt ParameterRow = Schema27Find("G", ProcedureText, "0")
    If ParameterRow = 0 Then FailureText = "unused rounding C formal is unavailable": Return 0
    If Schema27Value(ParameterRow, 4) <> "byval" Then Return -1
    Dim As LongInt ResultType = Schema27Find("NT", "symbol", ProcedureText, "value")
    Dim As LongInt ParameterType = Schema27Find("NT", "symbol", Schema27Value(ParameterRow, 2), "value")
    If ResultType = 0 OrElse ParameterType = 0 Then
        FailureText = "unused rounding C scalar types are unavailable": Return 0
    End If
    Dim As LongInt ExpectedBytes = IIf(PrimitiveText = "single", 4, 8)
    For Slot As Integer = 0 To 1
        Dim As LongInt TypeRow = IIf(Slot = 0, ResultType, ParameterType)
        If Schema27Value(TypeRow, 4) <> PrimitiveText OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
           Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 9) <> ExpectedBytes Then Return -1
    Next Slot
    Eligible = -1
    Return -1
End Function

' The root pass owns this scratch and its work allowance synchronously.
' Append to its pending findings, never publish before all native/CRT sites
' have passed source freshness, argument provenance and reporting checks.
Function UnusedRoundingStageCalls(Pending() As FormalSpanFinding, ByRef PendingCount As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("N")
    Dim As Integer HasCandidate
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unused rounding call scan budget exceeded": Return 0
        If Schema27Number(RowIndex, 4) = 9 Then
            Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(RowIndex, 9))
            Dim As String AliasText = Schema27Value(SymbolRow, 15)
            If Len(UnusedRoundingCPrimitive(AliasText)) Then HasCandidate = -1: Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Do not build the native-node projection for an intrinsic-only source.
    If HasCandidate = 0 Then Return -1
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unused rounding call budget exceeded": Return 0
        RowIndex = Snapshot.Nodes(Slot).RowIndex
        If Schema27Number(RowIndex, 4) <> 9 Then Continue For
        ' Older accepted producers keep the intrinsic-only behavior. Absence
        ' of an optional capability is not evidence about an original operand.
        If ExpressionReceiptCapability(Schema27Rows(RowIndex).ModuleOrdinal, "selected-call-argument-inputs") = 0 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Snapshot, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        Dim As String PrimitiveText = UnusedRoundingCPrimitive(AliasText)
        If Len(PrimitiveText) = 0 Then Continue For
        Dim As Integer Eligible
        If UnusedRoundingCSignature(Schema27Number(RowIndex, 9), PrimitiveText, Eligible, FailureText) = 0 Then Return 0
        If Eligible = 0 Then Continue For
        Dim As LongInt ArgumentSlot
        If SemanticCallSelectedArgument(Snapshot, Slot, 0, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
        Dim As String ArgumentText = Schema27Value(Snapshot.Nodes(ArgumentSlot).RowIndex, 1)
        Dim As String DefaultText = Schema27Property(ArgumentText, "default-argument")
        If DefaultText = "1" Then Continue For
        If DefaultText <> "0" Then FailureText = "unused rounding C argument origin is unavailable": Return 0
        Dim As SemanticExpressionFact ArgumentFact, CallFact
        If SemanticCallArgumentInput(ValLng(ArgumentText), ArgumentFact) = 0 Then
            FailureText = "unused rounding C original argument is unavailable": Return 0
        End If
        If Snapshot.Nodes(Slot).SourceAmbiguous OrElse _
           SemanticExpressionRead(Snapshot.Nodes(Slot).ExpressionId, CallFact) = 0 Then
            FailureText = "unused rounding C call origin is unavailable": Return 0
        End If
        ' Test the written operand before selected ABI conversions. Otherwise
        ' floor(Single) and floorf(Double) could become type-changing advice.
        If ArgumentFact.Primitive <> PrimitiveText OrElse ArgumentFact.PointerDepth <> 0 OrElse _
           ArgumentFact.SubtypeId <> 0 OrElse SemanticExpressionSameType(CallFact, ArgumentFact) = 0 Then Continue For
        Dim As SemanticNumericLiteral Literal
        If SemanticExpressionFindLiteral(ArgumentFact, Literal, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "unused rounding C literal budget exceeded": Return 0
            Continue For
        End If
        If Literal.Kind <> "float" OrElse ArgumentFact.ValueKind <> "float64-bits" Then Continue For
        Dim As ULongInt OperandBits
        If ConversionFloatBits(ArgumentFact.ValueText, OperandBits) = 0 Then
            FailureText = "unused rounding C operand value is unavailable": Return 0
        End If
        If UnusedRoundingWholeBits(OperandBits) = 0 Then Continue For
        Dim As String WrittenText
        If UnusedRoundingLiteralText(Literal, WrittenText, WorkLeft, FailureText) = 0 Then Return 0
        WorkLeft -= Len(WrittenText)
        If WorkLeft < 0 Then FailureText = "unused rounding C spelling budget exceeded": Return 0
        If UnusedRoundingWrittenWhole(WrittenText) = 0 Then Continue For
        Dim As LongInt LocationRow
        If SemanticCallMappedTargetLocation(Snapshot, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Return 0
        If LocationRow = 0 Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(CallFact, Origin, WorkLeft) = 0 Then
                FailureText = "unused rounding C reporting origin is unavailable": Return 0
            End If
            LocationRow = Origin.LocationRow
        End If
        If Schema27Number(LocationRow, 10) - Schema27Number(LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
            FailureText = "unused rounding C reporting range exceeds its limit": Return 0
        End If
        Dim As FormalSpanFinding Site
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
        If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "unused rounding site limit exceeded": Return 0
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
        Site.NameText = AliasText
        Pending(PendingCount) = Site: PendingCount += 1
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_unused_rounding_calls.bi
