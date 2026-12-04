' Project: fb-linter direct standard-error output policy
' File: fb_linter_stderr_output.bi
' Purpose: Review explicitly selected writes to native CRT standard error.
' Responsibilities: Exact external ABI, original stream operands and fresh sites.
' This file intentionally does NOT infer debugging intent, follow stored stream
' aliases, classify numbered BASIC files, delete output or change default policy.
#Ifndef FB_LINTER_STDERR_OUTPUT_BI
#Define FB_LINTER_STDERR_OUTPUT_BI
#Include Once "fb_linter_c_stream_rules.bi"
#Include Once "fb_linter_default_call_rules.bi"

' This pass owns its scratch data for one synchronous accepted-model epoch.
' No cross-root cache or mutable process-wide stream state is retained.
Const STDERR_OUTPUT_WORK_LIMIT As LongInt = 64000000
Const STDERR_OUTPUT_SITE_LIMIT As Integer = 100000

' -------------------------------------------------------------------------
' Original atoms and reviewed C output interfaces
' -------------------------------------------------------------------------

Private Function StderrOutputOriginal(ByRef Fact As SemanticExpressionFact, _
    ByRef Original As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticExpressionUngroup(Fact, Original, WorkLeft) = 0 Then
        FailureText = "standard-error input grouping is unavailable": Return 0
    End If
    Do While Original.OperatorRow = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "standard-error input budget exceeded": Return 0
        Dim As String Identity = LTrim(Str(Original.Identity))
        If Schema27Find("K", "expression", Identity, "pointer-address-kind") > 0 OrElse _
           Schema27Find("K", "expression", Identity, "array-subscript-symbol") > 0 Then Exit Do
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Original, Previous) = 0 Then Exit Do
        Dim As SemanticExpressionFact Ungrouped
        If SemanticExpressionUngroup(Previous, Ungrouped, WorkLeft) = 0 Then
            FailureText = "standard-error predecessor grouping is unavailable": Return 0
        End If
        Previous = Ungrouped
        ' A predecessor is provenance, not equality. Only unchanged parser
        ' observations may lead to the original atom; casts and operations stop.
        If Previous.OperatorRow > 0 OrElse Previous.ClassId <> Original.ClassId OrElse _
           Previous.SymbolId <> Original.SymbolId OrElse SemanticExpressionSameType(Previous, Original) = 0 OrElse _
           Previous.ValueKind <> Original.ValueKind OrElse Previous.ValueText <> Original.ValueText Then Exit Do
        Original = Previous
    Loop
    Return -1
End Function

Private Function StderrOutputExternalVariable(ByVal SymbolRow As LongInt) As Integer
    If Schema27Value(SymbolRow, 3) <> "variable" OrElse Schema27Value(SymbolRow, 17) <> "external" Then Return 0
    Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", Schema27Value(SymbolRow, 1), "variable-linkage"), 4)
    Return Schema20Choice(Linkage, "|basic|c|windows|windows-ms|") <> 0
End Function

Private Function StderrOutputAlias(ByVal ProcedureId As LongInt, Bodies() As UByte) As String
    Dim As String Identity = LTrim(Str(ProcedureId))
    Dim As LongInt SymbolRow = Schema27Find("T", Identity), ProcedureRow = Schema27Find("F", Identity)
    If SymbolRow = 0 OrElse Bodies(SymbolRow) Then Return ""
    If Schema27Value(SymbolRow, 3) <> "procedure" OrElse Schema27Number(ProcedureRow, 6) <> 0 Then Return ""
    Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", Identity, "procedure-linkage"), 4)
    If Linkage <> "c" AndAlso Linkage <> "basic" Then Return ""
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(SymbolRow).ModuleOrdinal)))
    If Schema27Value(ProcedureRow, 3) <> "cdecl" Then
        If Schema27Value(ProcedureRow, 3) <> "stdcall" OrElse _
           Schema27Value(TargetRow, 2) <> "win64" OrElse Schema27Number(TargetRow, 6) <> 8 Then Return ""
    End If
    Return Schema27Value(SymbolRow, 15)
End Function

Private Function StderrOutputCharacter(ByVal ProcedureId As LongInt, ByVal Ordinal As Integer, _
    ByRef KindText As String) As Integer
    If KindText = "char" Then Return SemanticCallFormal(ProcedureId, Ordinal, KindText)
    Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(Ordinal)))
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    Dim As String PassingMode = Schema27Value(FormalRow, 4), Primitive = Schema27Value(TypeRow, 4)
    Dim As LongInt Depth = Schema27Number(TypeRow, 6)
    If PassingMode = "byref" Then
        Depth += 1
    ElseIf PassingMode <> "byval" Then
        Return 0
    End If
    If Depth <> 1 OrElse Schema27Number(TypeRow, 5) <> 0 Then Return 0
    If Primitive = "wstring" Then Return -1
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(TypeRow).ModuleOrdinal)))
    ' crt/stddef.bi expresses wchar_t as UByte, UShort or Long according to
    ' the compiler target. NT retains that primitive, not the typedef name.
    ' Compare the actual target wchar width, never the Windows host width.
    Select Case Schema27Number(TargetRow, 8)
    Case 1: Return Primitive = "ubyte"
    Case 2: Return Primitive = "ushort"
    Case 4: Return Primitive = "long"
    End Select
    Return 0
End Function

Private Function StderrOutputSignature(ByVal ProcedureId As LongInt, ByRef AliasText As String, _
    ByRef StreamOrdinal As Integer, ByRef StreamSubtype As LongInt) As Integer
    Dim As LongInt Count = Schema27Number(Schema27Find("F", LTrim(Str(ProcedureId))), 4)
    Dim As String KindText = Schema27Value(Schema27Find("F", LTrim(Str(ProcedureId))), 2)
    StreamOrdinal = -1: StreamSubtype = 0
    Dim As String CharacterKind = "char"
    Select Case AliasText
    Case "perror", "_wperror"
        If AliasText = "_wperror" Then CharacterKind = "wide"
        Return (KindText = "sub" AndAlso Count = 1 AndAlso _
            StderrOutputCharacter(ProcedureId, 0, CharacterKind) <> 0)
    Case "fprintf", "fwprintf", "vfprintf", "vfwprintf"
        If AliasText = "fwprintf" OrElse AliasText = "vfwprintf" Then CharacterKind = "wide"
        If KindText <> "function" OrElse Count <> 3 OrElse CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           StderrOutputCharacter(ProcedureId, 1, CharacterKind) = 0 Then Return 0
        If AliasText = "fprintf" OrElse AliasText = "fwprintf" Then
            If CStreamFormalIsVararg(ProcedureId, 2) = 0 Then Return 0
        Else
            ' va_list is a target-owned builtin representation. It is not
            ' assumed to be a char pointer or a portable aggregate layout.
            Dim As LongInt FormalRow = Schema27Find("G", LTrim(Str(ProcedureId)), "2")
            If Schema27Value(FormalRow, 4) <> "byval" OrElse _
               Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value") = 0 Then Return 0
        End If
        StreamOrdinal = 0
    Case "fputs", "fputws"
        If AliasText = "fputws" Then CharacterKind = "wide"
        If KindText <> "function" OrElse Count <> 2 OrElse CStreamResultIsInteger(ProcedureId) = 0 OrElse _
           StderrOutputCharacter(ProcedureId, 0, CharacterKind) = 0 Then Return 0
        StreamOrdinal = 1
    Case "fputc", "putc", "fputwc", "putwc"
        If KindText <> "function" OrElse Count <> 2 Then Return 0
        If AliasText = "fputc" OrElse AliasText = "putc" Then
            If CStreamResultIsInteger(ProcedureId) = 0 OrElse SemanticCallFormal(ProcedureId, 0, "int") = 0 Then Return 0
        Else
            Dim As LongInt FormalId = CStreamFormalSymbol(ProcedureId, 0)
            Dim As LongInt TypeRow = Schema27Find("NT", "symbol", LTrim(Str(FormalId)), "value")
            If Schema27Number(TypeRow, 6) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
               Schema20Choice(Schema27Value(TypeRow, 4), "|ushort|long|ulong|integer|uinteger|") = 0 Then Return 0
            Dim As LongInt ResultRow = Schema27Find("NT", "symbol", LTrim(Str(ProcedureId)), "value")
            If Schema27Value(ResultRow, 4) <> Schema27Value(TypeRow, 4) OrElse _
               Schema27Number(ResultRow, 5) <> 0 OrElse Schema27Number(ResultRow, 6) <> 0 OrElse _
               Schema27Number(ResultRow, 9) <> Schema27Number(TypeRow, 9) Then Return 0
        End If
        StreamOrdinal = 1
    Case "fwrite"
        If KindText <> "function" OrElse Count <> 4 OrElse CStreamResultIsSize(ProcedureId) = 0 OrElse _
           SemanticCallFormal(ProcedureId, 0, "ptr") = 0 OrElse SemanticCallFormal(ProcedureId, 1, "size") = 0 OrElse _
           SemanticCallFormal(ProcedureId, 2, "size") = 0 Then Return 0
        StreamOrdinal = 3
    Case Else: Return 0
    End Select
    Return CStreamFormalPointer(ProcedureId, StreamOrdinal, StreamSubtype)
End Function

Private Function StderrOutputIsTwo(ByRef Fact As SemanticExpressionFact) As Integer
    Return (Fact.PointerDepth = 0 AndAlso Fact.SubtypeId = 0 AndAlso _
        Schema20Choice(Fact.Primitive, "|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|") <> 0 AndAlso _
        (Fact.ValueKind = "signed" OrElse Fact.ValueKind = "unsigned") AndAlso Fact.ValueText = "2")
End Function

Private Function StderrOutputStream(ByRef Fact As SemanticExpressionFact, ByVal Subtype As LongInt, _
    ByRef Calls As SemanticCallIndex, Bodies() As UByte, ExpressionCalls() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Original
    If StderrOutputOriginal(Fact, Original, WorkLeft, FailureText) = 0 Then Return 0
    If Original.PointerDepth <> 1 OrElse Original.SubtypeId <> Subtype Then Return 0
    Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(Original.ModuleOrdinal))), 2)
    Dim As Integer TargetSeparator = InStr(TargetText, "-")
    If TargetSeparator > 0 Then TargetText = Left(TargetText, TargetSeparator - 1)
    Dim As String Identity = LTrim(Str(Original.Identity))
    If Original.ClassId = 17 AndAlso Original.OperatorRow = 0 Then
        Dim As String SymbolText = LTrim(Str(Original.SymbolId))
        Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
        If StderrOutputExternalVariable(SymbolRow) = 0 Then Return 0
        Dim As String AliasText = Schema27Value(SymbolRow, 15)
        Select Case TargetText
        Case "linux", "haiku", "xbox", "nuttx": Return AliasText = "stderr"
        Case "freebsd", "darwin", "dragonfly": Return AliasText = "__stderrp"
        End Select
    End If
    If TargetText = "win64" AndAlso Original.ClassId = 9 AndAlso Original.OperatorRow = 0 Then
        Dim As String AliasText = StderrOutputAlias(Original.SymbolId, Bodies())
        Dim As String ProcedureText = LTrim(Str(Original.SymbolId))
        Dim As LongInt ReturnSubtype
        If AliasText <> "__acrt_iob_func" OrElse CStreamReturnPointer(Original.SymbolId, ReturnSubtype) = 0 OrElse _
           ReturnSubtype <> Subtype OrElse Schema27Number(Schema27Find("F", ProcedureText), 4) <> 1 OrElse _
           SemanticCallFormal(Original.SymbolId, 0, "size") = 0 Then Return 0
        ' The original call's source-expression backlink is held by the shared
        ' native-call index. Find that exact observation, not another call to
        ' the same accessor in the containing statement.
        Dim As LongInt Slot = ExpressionCalls(Original.RowIndex)
        If Slot = 0 Then Return 0
        Dim As LongInt ArgumentSlot
        Dim As SemanticExpressionFact IndexFact
        If SemanticCallArgument(Calls, Slot, 0, ArgumentSlot, IndexFact, WorkLeft, FailureText) = 0 Then Return 0
        Return StderrOutputIsTwo(IndexFact)
    End If
    If Schema27Value(Schema27Find("K", "expression", Identity, "pointer-address-kind"), 4) <> "address-of" Then Return 0
    Dim As SemanticExpressionFact Operand, Element
    If SemanticExpressionRead(Schema27Number(Schema27Find("K", "expression", Identity, "pointer-address-operand"), 4), Operand) = 0 OrElse _
       StderrOutputOriginal(Operand, Element, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String ElementText = LTrim(Str(Element.Identity))
    Dim As String SymbolText = Schema27Value(Schema27Find("K", "expression", ElementText, "array-subscript-symbol"), 4)
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
    If StderrOutputExternalVariable(SymbolRow) = 0 Then Return 0
    Dim As String AliasText = Schema27Value(SymbolRow, 15)
    If ((TargetText = "win32" OrElse TargetText = "solaris") AndAlso AliasText = "_iob") OrElse _
       ((TargetText = "netbsd" OrElse TargetText = "android") AndAlso AliasText = "__sF") Then
        If Schema27Number(Schema27Find("K", "expression", ElementText, "array-subscript-rank"), 4) <> 1 Then Return 0
        Dim As SemanticExpressionFact IndexFact
        If SemanticExpressionRead(Schema27Number(Schema27Find("K", "expression", ElementText, "array-subscript-index:0"), 4), IndexFact) = 0 Then
            FailureText = "standard-error original stream index is unavailable": Return 0
        End If
        Return StderrOutputIsTwo(IndexFact)
    End If
    Return 0
End Function

' -------------------------------------------------------------------------
' Complete evidence and staged publication
' -------------------------------------------------------------------------

Sub RunStderrOutputChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-IO-027", "io") = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: standard-error policy requires native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 7) = {"procedure-linkage", "selected-call-argument-inputs", "parsed-expression-origins", _
        "parsed-pointer-addresses", "array-subscript-inputs", "source-call-bindings", "source-call-macro-references", "external-variable-linkage"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(FeatureIndex)) = 0 Then
                RecordAnalysisFailure "fb-linter: standard-error policy requires " + Features(FeatureIndex) + " for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = STDERR_OUTPUT_WORK_LIMIT, ByteCount
    Dim As CStreamContext Context
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Bodies()
    Dim As LongInt ExpressionCalls()
    ReDim Bodies(0 To Schema27RowCount)
    ReDim ExpressionCalls(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("P")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "standard-error body index budget exceeded": Exit Do
        Bodies(Schema27Find("T", Schema27Value(RowIndex, 1))) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Every originally external variable needs a latest snapshot before the
    ' pass can rule it in or out. Checking the complete inventory also makes
    ' stripping a nonmatching late receipt an atomic failure, not partial lint.
    RowIndex = Schema27First("S")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "external variable linkage budget exceeded": Exit Do
        ' FB_SYMBATTRIB_EXTERN is bit 4 in the compiler's symbol attributes.
        If Schema27Number(RowIndex, 3) = 1 AndAlso (Schema27Number(RowIndex, 7) And 16) <> 0 Then
            Dim As String SymbolText = Schema27Value(RowIndex, 1)
            Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
            Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", SymbolText, "variable-linkage"), 4)
            If SymbolRow = 0 OrElse (Schema27Value(SymbolRow, 17) = "external" AndAlso _
               Schema20Choice(Linkage, "|basic|c|windows|windows-ms|c++|pascal|rtlib|") = 0) Then
                FailureText = "external variable linkage receipt is unavailable or invalid": Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "standard-error call observation budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt CallSlot = Context.Calls.RowToNode(NodeRow)
            If Schema27Number(ExpressionRow, 8) = 9 AndAlso Schema27Number(NodeRow, 4) = 9 Then
                If ExpressionCalls(ExpressionRow) > 0 AndAlso ExpressionCalls(ExpressionRow) <> CallSlot Then
                    FailureText = "standard-error accessor has ambiguous native calls": Exit Do
                End If
                ExpressionCalls(ExpressionRow) = CallSlot
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As DefaultCallFinding Pending()
    ReDim Pending(0 To 31)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 1 To Context.Calls.NodeCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "standard-error call budget exceeded": Exit For
        Dim As LongInt CallRow = Context.Calls.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 OrElse Context.Calls.Nodes(Slot).LeftSlot <> 0 OrElse _
           Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "direct" Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(CallRow, 9), StreamSubtype
        Dim As String AliasText = StderrOutputAlias(ProcedureId, Bodies())
        Dim As Integer StreamOrdinal
        If StderrOutputSignature(ProcedureId, AliasText, StreamOrdinal, StreamSubtype) = 0 Then Continue For
        ' A direct external output interface is source-written, either through
        ' its exact physical binding or an independently counted macro link.
        ' Missing links are not permission to guess which same-name call owns
        ' an operand expansion or to accept a stripped model as complete.
        If Context.Calls.Nodes(Slot).TargetLocationRow = 0 AndAlso _
           Schema27Find("K", "node", Schema27Value(CallRow, 1), "source-call-macro-reference") = 0 Then
            FailureText = "selected standard-error interface lacks its original call reference": Exit For
        End If
        Dim As Integer Matched = (StreamOrdinal < 0)
        If StreamOrdinal >= 0 Then
            Dim As LongInt ArgumentSlot
            Dim As SemanticExpressionFact Fact
            If SemanticCallArgument(Context.Calls, Slot, StreamOrdinal, ArgumentSlot, Fact, WorkLeft, FailureText) = 0 Then Exit For
            Matched = StderrOutputStream(Fact, StreamSubtype, Context.Calls, Bodies(), ExpressionCalls(), WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
        End If
        If Matched = 0 Then Continue For
        If PendingCount >= STDERR_OUTPUT_SITE_LIMIT Then FailureText = "standard-error site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            If DefaultCallLocation(Context.Calls, Slot, .LocationRow, .Generated, WorkLeft, FailureText) = 0 Then Exit For
            Dim As String Anchor
            If UnusedRoundingLocation(.LocationRow, .Site, Anchor, SourceBytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            .MessageText = "Selected direct standard-error output through " + AliasText + "; review against the project's output policy. This does not prove debugging intent and no output is removed."
        End With
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-IO-027"
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: standard-error publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "io"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_stderr_output.bi
