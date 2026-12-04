' Project: fb-linter compiler-owned string literal policies
' File: fb_linter_embedded_nul.bi
' Purpose: Review suspicious decoded escapes and actual terminated literal use.
' Responsibilities: Literal units, selected string ABI inputs and atomic sites.
' This file intentionally does NOT parse escape text or trace mutable strings.
#Ifndef FB_LINTER_EMBEDDED_NUL_BI
#Define FB_LINTER_EMBEDDED_NUL_BI
#Include Once "fb_linter_semantic_literal_inputs.bi"

Const EMBEDDED_NUL_WORK_LIMIT As LongInt = 64000000
Const EMBEDDED_NUL_SITE_LIMIT As LongInt = 100000
Const EMBEDDED_NUL_LITERAL_ATTRIBUTE As LongInt = &H400
Const EMBEDDED_NUL_SUSPICIOUS As UByte = 1
Const EMBEDDED_NUL_TRUNCATED As UByte = 2

Type EmbeddedNulBoundary
    ArgumentCount As Integer
    Count As Integer
    SourceOrdinal(0 To 1) As Integer
    LengthOrdinal(0 To 1) As Integer
    WideInput(0 To 1) As Integer
End Type

' -------------------------------------------------------------------------
' Compiler-decoded literal values, with aligned byte/wide units
' -------------------------------------------------------------------------

Private Function EmbeddedNulHexDigit(ByRef UnitText As String) As Integer
    If Len(UnitText) > 2 AndAlso Left(UnitText, Len(UnitText) - 2) <> String(Len(UnitText) - 2, "0") Then Return 0
    Dim As String ByteText = UCase(Right(UnitText, 2))
    Return (ByteText >= "30" AndAlso ByteText <= "39") OrElse _
        (ByteText >= "41" AndAlso ByteText <= "46") OrElse (ByteText >= "61" AndAlso ByteText <= "66")
End Function

Private Function EmbeddedNulValue(ByVal ConstantRow As LongInt, ByRef Suspicious As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Suspicious = 0
    Dim As String KindText = Schema27Value(ConstantRow, 3), ValueText = Schema27Value(ConstantRow, 4)
    If ConstantRow = 0 OrElse Schema20Choice(KindText, "|bytes|wide-units|") = 0 Then
        FailureText = "embedded NUL literal value is unavailable": Return 0
    End If
    Dim As Integer UnitWidth = IIf(KindText = "wide-units", 8, 2), ContainsNull
    If Len(ValueText) Mod UnitWidth <> 0 Then FailureText = "embedded NUL literal units are incomplete": Return 0
    Dim As String ZeroText = String(UnitWidth, "0")
    For Position As LongInt = 1 To Len(ValueText) Step UnitWidth
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "embedded NUL unit budget exceeded": Return 0
        If Mid(ValueText, Position, UnitWidth) <> ZeroText Then Continue For
        ContainsNull = -1
        If Position + 4 * UnitWidth - 1 <= Len(ValueText) Then
            Dim As String Prefix = UCase(Mid(ValueText, Position + UnitWidth, UnitWidth))
            If (Prefix = String(UnitWidth - 2, "0") + "78" OrElse Prefix = String(UnitWidth - 2, "0") + "58") AndAlso _
               EmbeddedNulHexDigit(Mid(ValueText, Position + 2 * UnitWidth, UnitWidth)) AndAlso _
               EmbeddedNulHexDigit(Mid(ValueText, Position + 3 * UnitWidth, UnitWidth)) Then Suspicious = -1
        End If
    Next Position
    Return ContainsNull
End Function

Private Function EmbeddedNulLiteral(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            If (.DataTypeId And &H1E0) = 0 Then Return 0
            Return EmbeddedNulLiteral(.LeftId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            Dim As LongInt ChildId = .LeftId
            If ChildId > 0 AndAlso ContractNodes(ChildId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
               ContractNodes(ChildId).ByteOffset = 0 Then ChildId = ContractNodes(ChildId).LeftId
            Return EmbeddedNulLiteral(ChildId, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR, 23 ' Native OFFSET retains literal storage.
            If .ByteOffset <> 0 OrElse .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
            If (ContractSymbols(.SymbolId).Attributes And EMBEDDED_NUL_LITERAL_ATTRIBUTE) Then Return .SymbolId
        End Select
    End With
    ' Pointer arithmetic, calls and mutable storage are not direct literals.
    Return 0
End Function

' -------------------------------------------------------------------------
' Selected runtime construction/operator contracts
' -------------------------------------------------------------------------

Private Function EmbeddedNulContract(ByVal CallId As LongInt, ByRef Boundary As EmbeddedNulBoundary, _
    ByRef FailureText As String) As Integer
    With ContractNodes(CallId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" OrElse .SymbolId < 1 Then Return 0
        If .SymbolId > UBound(ContractSymbols) Then FailureText = "embedded NUL runtime identity is invalid": Return 0
        If ContractSymbols(.SymbolId).OriginText <> "runtime" Then Return 0
        Dim As String AliasText = ContractSymbols(.SymbolId).AliasText
        Boundary.Count = 1: Boundary.LengthOrdinal(0) = -1: Boundary.LengthOrdinal(1) = -1
        Select Case AliasText
        Case "fb_StrInit", "fb_StrAssign", "fb_StrConcatAssign", "fb_StrConcatByref", _
             "fb_UStrInit", "fb_UStrAssign", "fb_UStrConcatAssign"
            Boundary.ArgumentCount = 5: Boundary.SourceOrdinal(0) = 2: Boundary.LengthOrdinal(0) = 3
        Case "fb_StrConcat", "fb_UStrConcat"
            Boundary.ArgumentCount = 5: Boundary.Count = 2
            Boundary.SourceOrdinal(0) = 1: Boundary.LengthOrdinal(0) = 2
            Boundary.SourceOrdinal(1) = 3: Boundary.LengthOrdinal(1) = 4
        Case "fb_StrCompare"
            Boundary.ArgumentCount = 4: Boundary.Count = 2
            Boundary.SourceOrdinal(0) = 0: Boundary.LengthOrdinal(0) = 1
            Boundary.SourceOrdinal(1) = 2: Boundary.LengthOrdinal(1) = 3
        Case "fb_StrLen", "fb_UStrLen", "fb_UStrFromBytes"
            Boundary.ArgumentCount = 2: Boundary.SourceOrdinal(0) = 0: Boundary.LengthOrdinal(0) = 1
        Case "fb_WstrAssign"
            Boundary.ArgumentCount = 3: Boundary.SourceOrdinal(0) = 2: Boundary.WideInput(0) = -1
        Case "fb_WstrAssignToA", "fb_WstrAssignToA_Init"
            Boundary.ArgumentCount = 4: Boundary.SourceOrdinal(0) = 2: Boundary.WideInput(0) = -1
        Case "fb_WstrAssignFromA"
            Boundary.ArgumentCount = 4: Boundary.SourceOrdinal(0) = 2: Boundary.LengthOrdinal(0) = 3
        Case "fb_WstrConcat", "fb_WstrCompare"
            Boundary.ArgumentCount = 2: Boundary.Count = 2
            Boundary.SourceOrdinal(0) = 0: Boundary.WideInput(0) = -1
            Boundary.SourceOrdinal(1) = 1: Boundary.WideInput(1) = -1
        Case "fb_WstrConcatAssign"
            Boundary.ArgumentCount = 3: Boundary.SourceOrdinal(0) = 2: Boundary.WideInput(0) = -1
        Case "fb_WstrConcatWA"
            Boundary.ArgumentCount = 3: Boundary.Count = 2
            Boundary.SourceOrdinal(0) = 0: Boundary.WideInput(0) = -1
            Boundary.SourceOrdinal(1) = 1: Boundary.LengthOrdinal(1) = 2
        Case "fb_WstrConcatAW"
            Boundary.ArgumentCount = 3: Boundary.Count = 2
            Boundary.SourceOrdinal(0) = 0: Boundary.LengthOrdinal(0) = 1
            Boundary.SourceOrdinal(1) = 2: Boundary.WideInput(1) = -1
        Case "fb_WstrLen", "fb_WstrToStr", "fb_UStrFromWstr"
            Boundary.ArgumentCount = 1: Boundary.SourceOrdinal(0) = 0: Boundary.WideInput(0) = -1
        Case "fb_StrToWstr", "fb_StrAllocTempDescZ"
            Boundary.ArgumentCount = 1: Boundary.SourceOrdinal(0) = 0
        Case Else: Return 0
        End Select
        Dim As LongInt CountRow = Schema27Find("K", "node", LTrim(Str(CallId)), "argument-count")
        If ContractSymbols(.SymbolId).ExplicitCount <> Boundary.ArgumentCount OrElse CountRow = 0 OrElse _
           Schema27Number(CountRow, 4) <> Boundary.ArgumentCount Then
            FailureText = "embedded NUL selected runtime prototype is inconsistent": Return 0
        End If
        For Slot As Integer = 0 To Boundary.Count - 1
            If Boundary.LengthOrdinal(Slot) < 0 Then Continue For
            Dim As LongInt ParameterIndex = ContractParameterAt(.SymbolId, Boundary.LengthOrdinal(Slot))
            If ParameterIndex < 0 OrElse ContractParameters(ParameterIndex).ModeText <> "byval" Then
                FailureText = "embedded NUL length formal is unavailable": Return 0
            End If
            Dim As LongInt ParameterId = ContractParameters(ParameterIndex).SymbolId
            If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
               (ContractSymbols(ParameterId).DataTypeId And &H1FF) <> 8 Then
                FailureText = "embedded NUL length formal is not native signed INTEGER": Return 0
            End If
        Next Slot
    End With
    Return -1
End Function

Private Function EmbeddedNulMessage(ByVal Reasons As UByte) As String
    Dim As String Text
    If Reasons And EMBEDDED_NUL_SUSPICIOUS Then _
        Text = "Decoded literal contains NUL followed by x/X and hexadecimal digits; verify the numeric escape spelling. "
    If Reasons And EMBEDDED_NUL_TRUNCATED Then _
        Text += "A selected null-terminated string operation consumes an embedded-NUL literal and uses only its prefix. Use length-aware values or explicit buffer construction when the remaining units are required. "
    Return Text + "No automatic rewrite."
End Function

' -------------------------------------------------------------------------
' Statement-owned aggregation and atomic publication
' -------------------------------------------------------------------------

Sub RunEmbeddedNulChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-029"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "str") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: embedded NUL checks require complete native facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "string-literal-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            RecordAnalysisFailure "fb-linter: embedded NUL literal/native coverage is unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount, WorkLeft = EMBEDDED_NUL_WORK_LIMIT
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: embedded NUL parsed literal coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As UByte Reasons()
    ReDim Reasons(0 To Schema27RowCount)
    Dim As String FailureText
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Inputs(Slot).KindText <> "string-literal" Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(Inputs(Slot).ExpressionId)))
        Dim As LongInt ConstantRow = Schema27Find("C", "symbol", Schema27Value(ExpressionRow, 13))
        Dim As Integer Suspicious
        EmbeddedNulValue ConstantRow, Suspicious, WorkLeft, FailureText
        If Len(FailureText) Then Exit For
        If Suspicious Then Reasons(Inputs(Slot).StatementRow) Or= EMBEDDED_NUL_SUSPICIOUS
    Next Slot
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As EmbeddedNulBoundary Boundary
        If EmbeddedNulContract(CallId, Boundary, FailureText) = 0 Then Continue For
        For Slot As Integer = 0 To Boundary.Count - 1
            Dim As LongInt SourceId = MemorySizeArgument(CallId, Boundary.SourceOrdinal(Slot), WorkLeft)
            Dim As LongInt LiteralId = EmbeddedNulLiteral(SourceId, WorkLeft)
            If LiteralId = 0 Then Continue For
            Dim As LongInt ConstantRow = Schema27Find("C", "symbol", LTrim(Str(LiteralId)))
            Dim As Integer Suspicious
            If EmbeddedNulValue(ConstantRow, Suspicious, WorkLeft, FailureText) = 0 Then Continue For
            If (Schema27Value(ConstantRow, 3) = "wide-units") <> (Boundary.WideInput(Slot) <> 0) Then Continue For
            If Boundary.LengthOrdinal(Slot) >= 0 Then
                Dim As LongInt LengthId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Boundary.LengthOrdinal(Slot), WorkLeft), WorkLeft)
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If MemorySizeInteger(LengthId, Magnitude, NegativeValue) = 0 Then
                    FailureText = "embedded NUL source length mode is unavailable": Exit For
                End If
                ' FB_STRSETUP_FIX uses strlen for every nonnegative source
                ' size, including known-capacity ZSTRING literals. -1 selects
                ' a descriptor; other negative sizes encode fixed STRING*N.
                If NegativeValue Then Continue For
            End If
            Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(CallId))), 3))
            If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 OrElse StatementRow = 0 Then
                FailureText = "embedded NUL consumption has no accepted source/native owner": Exit For
            End If
            Reasons(StatementRow) Or= EMBEDDED_NUL_TRUNCATED
        Next Slot
    Next CallId
    If WorkLeft < 0 Then FailureText = "embedded NUL traversal budget exceeded"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As UByte PendingReasons()
    ReDim Pending(0 To 31): ReDim PendingReasons(0 To 31)
    Dim As LongInt PendingCount, RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "embedded NUL site budget exceeded": Exit Do
        If Reasons(RowIndex) Then
            If PendingCount >= EMBEDDED_NUL_SITE_LIMIT Then FailureText = "embedded NUL finding limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingReasons(0 To UBound(Pending))
            End If
            Dim As AssignmentStorage Origin
            Dim As String StatementText = Schema27Value(RowIndex, 1)
            Origin.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
            Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementText, "start")
            If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
            PendingReasons(PendingCount) = Reasons(RowIndex): PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = EmbeddedNulMessage(PendingReasons(Slot))
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: embedded NUL publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = EmbeddedNulMessage(PendingReasons(Slot))
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "str"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_embedded_nul.bi
