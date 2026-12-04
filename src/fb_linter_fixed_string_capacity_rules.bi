' Project: fb-linter
' File: fb_linter_fixed_string_capacity_rules.bi
' Purpose: Review selected fixed-character initializer capacities.
' Responsibilities: Decoded contents, copy contracts and element storage widths.
' This file intentionally does NOT guess capacities from declaration spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FIXED_STRING_CAPACITY_RULES_BI
#Define FB_LINTER_FIXED_STRING_CAPACITY_RULES_BI

Private Function FixedStringNarrowLength(ByVal ExpressionRow As LongInt, _
    ByRef LengthOut As LongInt, ByRef WorkLeft As LongInt, _
    ByVal StopAtZero As Integer = -1, ByVal WideTarget As Integer = 0) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As String ValueKind = Schema27Value(ValueRow, 3)
    Dim As String ValueText = Schema27Value(ValueRow, 4)
    Dim As Integer UnitDigits
    Select Case ValueKind
    Case "bytes": UnitDigits = 2
    Case "wide-units": UnitDigits = 8
    Case Else: Return 0
    End Select
    LengthOut = 0
    For Position As LongInt = 1 To Len(ValueText) Step UnitDigits
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As ULongInt CharacterValue = ValULng("&H" + Mid(ValueText, Position, UnitDigits))
        If CharacterValue = 0 Then
            If StopAtZero Then Return -1
            ' Static wide-to-narrow conversion produces a terminated buffer.
            ' Its emitted payload after an embedded zero needs another proof.
            If ValueKind = "wide-units" AndAlso WideTarget = 0 Then Return 0
        End If
        If CharacterValue > 127 AndAlso ((ValueKind = "wide-units" AndAlso WideTarget = 0) OrElse _
            (ValueKind = "bytes" AndAlso WideTarget)) Then Return 0
        LengthOut += 1
    Next Position
    Return -1
End Function

Sub RunFixedStringCapacityChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       (RuleIsEnabled("FBL-STR-001", "str") = 0 AndAlso RuleIsEnabled("FBL500", "strings") = 0 AndAlso _
        RuleIsEnabled("FBL510", "strings") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "string-initializer-targets"), 3) <> "available" OrElse _
           (RuleIsEnabled("FBL510", "strings") AndAlso Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
            "string-initializer-copy-contracts"), 3) <> "available") Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: accepted fixed string initializer contracts are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As UByte Pending()
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 3) = "string-initializer-dtype" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt DataTypeId = Schema27Number(RowIndex, 4) And &H1FF
            Dim As LongInt Capacity = Schema27Number(Schema27Find("K", "expression", IdentityText, "string-initializer-bytes"), 4)
            Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
            Dim As LongInt LengthValue
            If DataTypeId = 4 AndAlso Capacity > 0 AndAlso FixedStringNarrowLength(ExpressionRow, LengthValue, WorkLeft) Then
                If LengthValue >= Capacity Then Pending(RowIndex) = 1
            End If
            If RuleIsEnabled("FBL510", "strings") AndAlso (DataTypeId = 7 OrElse DataTypeId = 18) Then
                Dim As String CopyKind = Schema27Value(Schema27Find("K", "expression", IdentityText, "string-initializer-copy"), 4)
                Dim As Integer KnownCopy, StopAtZero = -1
                Select Case CopyKind
                Case "runtime-terminated", "runtime-wide": KnownCopy = -1
                Case "runtime-counted", "static-bytes", "static-wide": KnownCopy = -1: StopAtZero = 0
                End Select
                If DataTypeId = 7 Then
                    Dim As LongInt UnitBytes = Schema27Number(Schema27Find("Y", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "7"), 4)
                    If UnitBytes < 1 OrElse Capacity Mod UnitBytes <> 0 Then
                        KnownCopy = 0
                    Else
                        Capacity = Capacity \ UnitBytes
                    End If
                    StopAtZero = -1
                End If
                If KnownCopy AndAlso Capacity > 0 AndAlso FixedStringNarrowLength(ExpressionRow, LengthValue, WorkLeft, StopAtZero, DataTypeId = 7) Then
                    If LengthValue > Capacity OrElse (DataTypeId = 7 AndAlso LengthValue = Capacity) Then Pending(RowIndex) Or= 2
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: fixed string capacity traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For RowIndex = 1 To UBound(Pending)
        If Pending(RowIndex) = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
        If Pending(RowIndex) And 1 Then
            NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-STR-001", _
                "compiler-valued initializer exceeds the character capacity of its selected fixed ZString buffer and will be truncated.", "str"
            NumericSemanticReport RootPath, ExpressionRow, 0, "FBL500", _
                "compiler-selected ZString storage has insufficient space for the initializer and its terminator.", "strings"
        End If
        If Pending(RowIndex) Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL510", _
            "compiler-valued initializer exceeds the capacity of its selected fixed-character copy.", "strings"
    Next RowIndex
End Sub

#EndIf
' end of fb_linter_fixed_string_capacity_rules.bi
