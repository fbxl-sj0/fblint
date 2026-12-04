' Project: fb-linter no-effect string replacement
' File: fb_linter_no_effect_replace.bi
' Purpose: Review bound Replace calls whose selected controls preserve input bytes.
' Responsibilities: Exact rtlib ABI, controls, constants/storage and atomic sites.
' Targets: Native FreeBASIC host build; ABI checks use selected-target runtime declarations.
' Module API: RunNoEffectReplaceChecks(ByRef RootPath As String).
' This file intentionally does NOT contain:
' - evaluation removal, temporary elision or suppression of Err effects.
#Ifndef FB_LINTER_NO_EFFECT_REPLACE_BI
#Define FB_LINTER_NO_EFFECT_REPLACE_BI
#Include Once "fb_linter_semantic_string_values.bi"
#Include Once "fb_linter_semantic_known_bits.bi"

Const NO_EFFECT_REPLACE_WORK_LIMIT As LongInt = 32000000
Const NO_EFFECT_REPLACE_PATH_LIMIT As Integer = 4096

' -------------------------------------------------------------------------
' Runtime interface and independent selected control proofs
' -------------------------------------------------------------------------

Private Function NoEffectReplaceApi(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef IndexBytes As Integer, ByRef Domains As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex
    If Schema27Number(RowIndex, 4) <> 9 OrElse Calls.Nodes(Slot).LeftSlot <> 0 OrElse _
       Schema27Property(Schema27Value(RowIndex, 1), "call-kind") <> "direct" Then Return 0
    Dim As String ProcedureText = Schema27Value(RowIndex, 9)
    Dim As LongInt TypeRow = Schema27Find("T", ProcedureText), ProcedureRow = Schema27Find("F", ProcedureText)
    Select Case Schema27Value(TypeRow, 15)
    Case "fb_StrReplace": Domains = "sss"
    Case "fb_TextReplace_ssw", "fb_TextReplace_ssu", "fb_TextReplace_sws", "fb_TextReplace_sww", _
         "fb_TextReplace_swu", "fb_TextReplace_sus", "fb_TextReplace_suw", "fb_TextReplace_suu"
        Domains = Right(Schema27Value(TypeRow, 15), 3)
    Case Else: Return 0
    End Select
    Dim As LongInt ModuleRow = Schema27Find("Q", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)))
    Dim As String TargetText = Schema27Value(ModuleRow, 2), CallingMode = "cdecl"
    ' EXTERN rtlib uses the target's BASIC ABI, not the surrounding C block.
    ' Windows-family targets retain stdcall even on unified 64-bit backends.
    If Schema20Choice(TargetText, "|win32|win64|wince|cygwin|cygwin-x86_64|xbox|win32-aarch64|") Then CallingMode = "stdcall"
    If Schema27Value(TypeRow, 3) <> "procedure" OrElse _
       Schema27Value(Schema27Find("K", "symbol", ProcedureText, "procedure-linkage"), 4) <> "rtlib" OrElse _
       Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Value(ProcedureRow, 3) <> CallingMode OrElse _
       Schema27Number(ProcedureRow, 4) <> 6 OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27Find("G", ProcedureText, "-1") > 0 Then Return 0
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, "replacement body inventory budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(BodyRow, 1) = ProcedureText Then Return 0
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    ' rtlib declares a source String result through its FBSTRING-pointer ABI:
    ' base dtype 17 plus one pointer's 0x20 flag is dtype 49, not a C struct
    ' returned by value. Ordinary C aliases are deliberately not admitted.
    Dim As LongInt ReturnType = Schema27Find("NT", "symbol", ProcedureText, "value")
    If Schema27Number(ProcedureRow, 7) <> 49 OrElse Schema27Value(ReturnType, 4) <> "string" OrElse _
       Schema27Number(ReturnType, 5) <> 0 OrElse Schema27Number(ReturnType, 6) <> 0 Then Return 0
    IndexBytes = CInt(Schema27Number(ModuleRow, 6))
    If IndexBytes <> 4 AndAlso IndexBytes <> 8 Then Return 0
    For Ordinal As Integer = 0 To 5
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, LTrim(Str(Ordinal)))
        Dim As LongInt FormalType = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
        If FormalRow = 0 OrElse Schema27Number(FormalType, 5) <> 0 OrElse Schema27Number(FormalType, 6) <> 0 Then Return 0
        If Ordinal < 3 Then
            Dim As String PrimitiveText
            Select Case Mid(Domains, Ordinal + 1, 1)
            Case "s": PrimitiveText = "string"
            Case "w": PrimitiveText = "wstring"
            Case "u": PrimitiveText = "ustring"
            End Select
            If Schema27Value(FormalRow, 4) <> "byref" OrElse Schema27Value(FormalType, 4) <> PrimitiveText Then Return 0
        Else
            If Schema27Value(FormalRow, 4) <> "byval" Then Return 0
            If Ordinal = 5 Then
                If SemanticCallFormal(ValLng(ProcedureText), Ordinal, "int") = 0 Then Return 0
            ElseIf Schema20Choice(Schema27Value(FormalType, 4), "|integer|long|longint|") = 0 OrElse _
                   Schema27Number(FormalType, 9) <> IndexBytes Then
                Return 0
            End If
        End If
    Next Ordinal
    Return -1
End Function

Private Function NoEffectReplaceExact(ByRef Bits As SemanticKnownBits, ByVal Value As ULongInt) As Integer
    Dim As ULongInt Mask = SemanticKnownBitsMask(Bits.Bits)
    Return (Mask <> 0 AndAlso Bits.OneBits = Value AndAlso Bits.ZeroBits = (Mask Xor Value))
End Function

' Compare actual selected address trees, not repeated source spelling. Reads
' and builtin address arithmetic can identify the same descriptor; calls,
' allocations, conditionals and effectful/unknown nodes have no such proof.
Private Function NoEffectReplaceAddress(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As String
    If Slot = 0 Then Return ""
    If Depth > 64 OrElse SemanticValueSpendWork(WorkLeft, "replacement address budget exceeded", FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "replacement address depth exceeded"
        Return ""
    End If
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex, ClassId = Schema27Number(RowIndex, 4)
    If Schema20Choice(LTrim(Str(ClassId)), "|3|4|5|6|16|17|18|19|20|") = 0 Then Return ""
    If (ClassId = 3 OrElse ClassId = 4) AndAlso Schema27Value(RowIndex, 7) <> "builtin" Then Return ""
    Dim As String KeyText = LTrim(Str(ClassId))
    For FieldNumber As Integer = 5 To 10
        KeyText += ":" + Schema27Value(RowIndex, FieldNumber)
    Next FieldNumber
    Dim As String IdentityText = Schema27Value(RowIndex, 1)
    If ClassId = 16 Then
        Dim As LongInt ValueRow = Schema27Find("C", "node", IdentityText)
        If ValueRow = 0 Then Return ""
        KeyText += ":" + Schema27Value(ValueRow, 3) + ":" + Schema27Value(ValueRow, 4)
    ElseIf ClassId = 17 OrElse ClassId = 18 OrElse ClassId = 19 OrElse ClassId = 20 Then
        If ClassId <> 20 AndAlso Schema27Number(RowIndex, 9) < 1 Then Return ""
        If ClassId <> 19 Then
            Dim As String OffsetText = Schema27Property(IdentityText, "byte-offset")
            If Len(OffsetText) = 0 Then Return ""
            KeyText += ":offset=" + OffsetText
        End If
        If ClassId = 18 Then
            Dim As String ScaleText = Schema27Property(IdentityText, "index-scale")
            If Len(ScaleText) = 0 Then Return ""
            KeyText += ":scale=" + ScaleText
        End If
    ElseIf ClassId = 5 Then
        Dim As String Properties(0 To 2) = {"conversion", "float-narrowing", "const-conversion"}
        For Position As Integer = 0 To 2
            Dim As String ValueText = Schema27Property(IdentityText, Properties(Position))
            If Len(ValueText) = 0 Then Return ""
            KeyText += ":" + ValueText
        Next Position
    ElseIf ClassId = 3 OrElse ClassId = 4 Then
        Dim As String Properties(0 To 2) = {"operator-options", "left-pointer-arithmetic", "right-pointer-arithmetic"}
        For Position As Integer = 0 To 2
            Dim As String ValueText = Schema27Property(IdentityText, Properties(Position))
            If Len(ValueText) = 0 Then Return ""
            KeyText += ":" + ValueText
        Next Position
    End If
    If Len(KeyText) > NO_EFFECT_REPLACE_PATH_LIMIT - 24 Then
        FailureText = "replacement address key exceeds its bound": Return ""
    End If
    For Side As Integer = 0 To 1
        Dim As LongInt ChildSlot = IIf(Side = 0, Calls.Nodes(Slot).LeftSlot, Calls.Nodes(Slot).RightSlot)
        Dim As String ChildKey
        If ChildSlot > 0 Then
            ChildKey = NoEffectReplaceAddress(Calls, ChildSlot, WorkLeft, FailureText, Depth + 1)
            If Len(ChildKey) = 0 Then Return ""
        End If
        If Len(ChildKey) > NO_EFFECT_REPLACE_PATH_LIMIT - Len(KeyText) - 24 Then
            FailureText = "replacement address key exceeds its bound": Return ""
        End If
        KeyText += ":" + LTrim(Str(Len(ChildKey))) + ":" + ChildKey
    Next Side
    Return KeyText
End Function

' Original literal payloads retain embedded NULs, but a ZString literal is
' assigned to an FBSTRING temporary through strlen before this ByRef call.
' Dynamic CHR strings remain length-delimited. Do not equate their raw C facts.
Private Function NoEffectReplaceUnits(ByRef Fact As SemanticExpressionFact, ByRef DomainText As String, Units() As ULong, _
    ByRef UnitCount As Integer, ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticStringConstantUnits(Fact, 0, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known Then
        Dim As SemanticExpressionFact Current
        If SemanticExpressionUngroup(Fact, Current, WorkLeft) = 0 Then
            FailureText = "replacement string conversion is unavailable": Return 0
        End If
        If Current.Primitive = "zstring" Then
            For Position As Integer = 0 To UnitCount - 1
                If SemanticValueSpendWork(WorkLeft, "replacement conversion budget exceeded", FailureText) = 0 Then Return 0
                If Units(Position) = 0 Then UnitCount = Position: Exit For
            Next Position
        End If
        If DomainText <> "s" Then
            ' Mixed wrappers encode wide patterns and normalize UTF-8 ones.
            ' ASCII (including a dynamic NUL) is invariant under that path.
            ' Do not equate raw high bytes with converted Unicode scalars.
            For Position As Integer = 0 To UnitCount - 1
                If SemanticValueSpendWork(WorkLeft, "replacement Unicode budget exceeded", FailureText) = 0 Then Return 0
                If Units(Position) > 127 Then Known = 0: UnitCount = 0: Erase Units: Exit For
            Next Position
        End If
    End If
    Return -1
End Function

Private Function NoEffectReplaceReason(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByVal IndexBytes As Integer, ByRef Domains As String, ByRef ReasonText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReasonText = ""
    Dim As LongInt Arguments(0 To 5)
    For Ordinal As Integer = 0 To 5
        If SemanticCallSelectedArgument(Calls, Slot, Ordinal, Arguments(Ordinal), WorkLeft, FailureText) = 0 Then Return 0
    Next Ordinal
    Dim As SemanticKnownBits StartBits, CountBits, CompareBits
    If SemanticNativeKnownBits(Calls, Calls.Nodes(Arguments(3)).LeftSlot, StartBits, WorkLeft, FailureText) = 0 OrElse _
       SemanticNativeKnownBits(Calls, Calls.Nodes(Arguments(4)).LeftSlot, CountBits, WorkLeft, FailureText) = 0 OrElse _
       SemanticNativeKnownBits(Calls, Calls.Nodes(Arguments(5)).LeftSlot, CompareBits, WorkLeft, FailureText) = 0 Then Return 0
    If StartBits.Bits <> IndexBytes * 8 OrElse CountBits.Bits <> IndexBytes * 8 OrElse CompareBits.Bits <> 32 Then
        FailureText = "replacement selected control types disagree with the interface": Return 0
    End If
    ' VB-style Replace returns a suffix when start > 1, even with no matches.
    ' Invalid count/mode also changes the result. API recognition proves none
    ' of these independent propositions; require their actual selected values.
    If NoEffectReplaceExact(StartBits, 1) = 0 Then Return -1
    Dim As ULongInt SignBit = 1ull Shl (CountBits.Bits - 1)
    If (CountBits.ZeroBits And SignBit) = 0 AndAlso _
       NoEffectReplaceExact(CountBits, SemanticKnownBitsMask(CountBits.Bits)) = 0 Then Return -1
    Dim As Integer BinaryMode = NoEffectReplaceExact(CompareBits, 0)
    If BinaryMode = 0 AndAlso NoEffectReplaceExact(CompareBits, 1) = 0 Then Return -1
    If NoEffectReplaceExact(CountBits, 0) Then ReasonText = "the selected replacement count is zero": Return -1
    Dim As SemanticExpressionFact FindFact, ReplacementFact
    If SemanticCallArgumentInput(Schema27Number(Calls.Nodes(Arguments(1)).RowIndex, 1), FindFact) = 0 OrElse _
       SemanticCallArgumentInput(Schema27Number(Calls.Nodes(Arguments(2)).RowIndex, 1), ReplacementFact) = 0 Then
        FailureText = "replacement original text inputs are unavailable": Return 0
    End If
    Dim As ULong FindUnits(), ReplacementUnits()
    Dim As Integer FindCount, ReplacementCount, FindKnown, ReplacementKnown, EqualText, HasLetters
    Dim As String FindDomain = Mid(Domains, 2, 1), ReplacementDomain = Mid(Domains, 3, 1)
    If NoEffectReplaceUnits(FindFact, FindDomain, FindUnits(), FindCount, FindKnown, WorkLeft, FailureText) = 0 Then Return 0
    If FindKnown Then
        If FindCount = 0 Then ReasonText = "the selected search text is empty": Return -1
        For Position As Integer = 0 To FindCount - 1
            If SemanticValueSpendWork(WorkLeft, "replacement payload budget exceeded", FailureText) = 0 Then Return 0
            Dim As ULong UnitValue = FindUnits(Position)
            If (UnitValue >= 65 AndAlso UnitValue <= 90) OrElse (UnitValue >= 97 AndAlso UnitValue <= 122) Then HasLetters = -1
        Next Position
    End If
    If BinaryMode = 0 AndAlso (FindKnown = 0 OrElse HasLetters) Then Return -1
    If NoEffectReplaceUnits(ReplacementFact, ReplacementDomain, ReplacementUnits(), ReplacementCount, ReplacementKnown, WorkLeft, FailureText) = 0 Then Return 0
    If FindKnown AndAlso ReplacementKnown Then
        EqualText = (FindCount = ReplacementCount)
        If EqualText Then
            For Position As Integer = 0 To FindCount - 1
                If SemanticValueSpendWork(WorkLeft, "replacement equality budget exceeded", FailureText) = 0 Then Return 0
                If FindUnits(Position) <> ReplacementUnits(Position) Then EqualText = 0: Exit For
            Next Position
        End If
    End If
    If EqualText = 0 AndAlso FindDomain = ReplacementDomain Then
        Dim As String FindKey = NoEffectReplaceAddress(Calls, Calls.Nodes(Arguments(1)).LeftSlot, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Len(FindKey) Then
            Dim As String ReplacementKey = NoEffectReplaceAddress(Calls, Calls.Nodes(Arguments(2)).LeftSlot, WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
            EqualText = (FindKey = ReplacementKey)
        End If
    End If
    If EqualText Then ReasonText = "the search and replacement have identical byte content"
    Return -1
End Function

' -------------------------------------------------------------------------
' Root-local staging and checked publication
' -------------------------------------------------------------------------

Sub RunNoEffectReplaceChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-STR-025", "string") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: no-effect replacement requires native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 2) = {"procedure-linkage", "selected-call-argument-inputs", "argument-default-origin"}
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: no-effect replacement requires " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NO_EFFECT_REPLACE_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As DefaultCallFinding Pending()
    ReDim Pending(0 To 31)
    Dim As Integer PendingCount
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "replacement call budget exceeded", FailureText) = 0 Then Exit For
        Dim As Integer IndexBytes
        Dim As String Domains
        If NoEffectReplaceApi(Calls, Slot, IndexBytes, Domains, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Exit For Else Continue For
        End If
        Dim As String ReasonText
        If NoEffectReplaceReason(Calls, Slot, IndexBytes, Domains, ReasonText, WorkLeft, FailureText) = 0 Then Exit For
        If Len(ReasonText) = 0 Then Continue For
        If PendingCount >= DEFAULT_CALL_FINDING_LIMIT Then FailureText = "replacement site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            If DefaultCallLocation(Calls, Slot, .LocationRow, .Generated, WorkLeft, FailureText) = 0 Then Exit For
            .MessageText = "Successful Replace preserves the input's byte content because " + ReasonText + _
                ". The call can still allocate, evaluate arguments, consume temporaries and set Err. Review without discarding those effects; no automatic removal."
        End With
        PendingCount += 1
    Next Slot
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso PendingCount > 0 Then DeniedVerifySources Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As Integer = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, Bytes(), Files(), _
           FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-STR-025", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: replacement publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-STR-025", .MessageText, "string", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_no_effect_replace.bi
