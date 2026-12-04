' Project: fb-linter native enum portability
' File: fb_linter_enum_portability.bi
' Purpose: Review native 64-bit enum members that cannot retain a 32-bit value.
' Responsibilities: Actual membership, target widths, exact bits and source sites.
' Targets: Native FreeBASIC host build; enum widths come from the selected lint target.
' Module API: RunEnumPortabilityChecks(ByRef RootPath As String).
' This file intentionally does NOT contain:
' - foreign ABI inference or enumerator renumbering.
#Ifndef FB_LINTER_ENUM_PORTABILITY_BI
#Define FB_LINTER_ENUM_PORTABILITY_BI
#Include Once "fb_linter_integral_domains.bi"

Const ENUM_PORTABILITY_WORK_LIMIT As LongInt = 32000000
Const ENUM_PORTABILITY_SITE_LIMIT As Integer = 250000

Type EnumPortabilityFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

' -------------------------------------------------------------------------
' Native-width values, not the host's Integer or source literal spellings
' -------------------------------------------------------------------------

Private Function EnumPortabilityValue(ByVal SymbolRow As LongInt, ByRef Value As IntegralBound, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ValueRow = Schema27Find("C", "symbol", Schema27Value(SymbolRow, 1))
    If Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|") = 0 OrElse _
       IntegralBoundParse(Schema27Value(ValueRow, 4), Value) = 0 Then
        FailureText = "enum portability member value is unavailable": Return 0
    End If
    ' Native enum storage is signed. Interpret the producer's exact bit pattern
    ' in that storage, including a full-width unsigned initializer such as -1's
    ' all-one representation. No floating-point conversion or signed negation.
    Value = IntegralResidueBound(IntegralBoundResidue(Value, &hffffffffffffffffull), 64, -1)
    Return -1
End Function

Private Function EnumPortabilitySite(ByVal SymbolRow As LongInt, ByVal StatementRow As LongInt, _
    Locations() As Long, ByRef LocationRow As LongInt, ByRef Generated As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    LocationRow = Locations(SymbolRow): Generated = 0
    If LocationRow > 0 Then Return -1
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    If Schema27Value(LocationRow, 11) = "mapped" Then Return -1
    Dim As LongInt MacroRow = Schema27Find("MR", "statement", StatementText, "start")
    If MacroRow = 0 Then MacroRow = Schema27Find("MR", "statement", StatementText, "end")
    If MacroRow = 0 Then FailureText = "enum portability declaration origin is unavailable": Return 0
    Dim As String MacroText
    If DeniedApiMacroSite(Schema27Number(MacroRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Return 0
    Generated = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' One checked, atomically published batch per compiler root
' -------------------------------------------------------------------------

Sub RunEnumPortabilityChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-ENUM-007", "enum") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: enum portability requires complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    Dim As LongInt WorkLeft = ENUM_PORTABILITY_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: enum portability requires native member declarations for " + RootPath: Exit Sub
        End If
        Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "10")
        Dim As LongInt EnumBytes = Schema27Number(TypeRow, 4)
        If Schema27Number(TypeRow, 6) <> 1 OrElse (EnumBytes <> 4 AndAlso EnumBytes <> 8) Then
            RecordAnalysisFailure "fb-linter: enum portability target width is unsupported for " + RootPath: Exit Sub
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: enum portability member closure is incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long Locations()
    ReDim Locations(0 To Schema27RowCount)
    Dim As LongInt BindingRow = Schema27First("B"), BindingOrdinal
    Do While BindingRow > 0
        If SemanticValueSpendWork(WorkLeft, "enum portability binding budget exceeded", FailureText) = 0 Then Exit Do
        BindingOrdinal += 1
        If Schema27Value(BindingRow, 2) = "declaration" Then
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(BindingRow, 1))
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            If SymbolRow > 0 AndAlso Locations(SymbolRow) = 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" Then _
                Locations(SymbolRow) = CLng(LocationRow)
        End If
        BindingRow = Schema27Rows(BindingRow).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As EnumPortabilityFinding Pending()
    ReDim Pending(0 To 31)
    If Len(FailureText) = 0 AndAlso DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To InputCount
        If Len(FailureText) OrElse SemanticValueSpendWork(WorkLeft, "enum portability member budget exceeded", FailureText) = 0 Then Exit For
        With Inputs(Slot)
            Dim As LongInt ModuleOrdinal = Schema27Rows(.SymbolRow).ModuleOrdinal
            If Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), "10"), 4) <> 8 Then Continue For
            Dim As IntegralBound Value
            If EnumPortabilityValue(.SymbolRow, Value, FailureText) = 0 Then Exit For
            ' These inclusive endpoints are the signed 32-bit enum domain.
            If (Value.Negative AndAlso Value.Magnitude <= 2147483648ull) OrElse _
               (Value.Negative = 0 AndAlso Value.Magnitude <= 2147483647ull) Then Continue For
            Dim As LongInt LocationRow
            Dim As Integer Generated
            If EnumPortabilitySite(.SymbolRow, .StatementRow, Locations(), LocationRow, Generated, WorkLeft, FailureText) = 0 Then Exit For
            If PendingCount >= ENUM_PORTABILITY_SITE_LIMIT Then FailureText = "enum portability site limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Dim As String AnchorText
            If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, AnchorText, SourceBytes(), VerifiedFiles(), _
               FileCount, WorkLeft, FailureText) = 0 Then Exit For
            Pending(PendingCount).MessageText = "Native 64-bit enum member " + Schema27Value(.SymbolRow, 2) + " has value " + _
                IIf(Value.Negative, "-", "") + LTrim(Str(Value.Magnitude)) + "; this value does not fit a signed 32-bit FreeBASIC enum. " + _
                "Review cross-target value stability; no foreign ABI equivalence or automatic renumbering is assumed."
            If Generated Then Pending(PendingCount).MessageText = "Macro expansion at this invocation: " + Pending(PendingCount).MessageText
            PendingCount += 1
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-ENUM-007", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: enum portability publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-ENUM-007", .MessageText, "enum"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_enum_portability.bi
