' Project: fb-linter
' File: fb_linter_string_intrinsic_rules.bi
' Purpose: Review original parsed CHR arguments and selected ANY trim patterns.
' Responsibilities: Compiler values, literal origins and bounded character sets.
' This file intentionally does NOT recognize built-ins from procedure spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_INTRINSIC_RULES_BI
#Define FB_LINTER_STRING_INTRINSIC_RULES_BI

Function StringIntrinsicRepeatedAscii(ByVal InputRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(InputRow)
    Dim As String ValueKind = Schema27Value(ValueRow, 3), ValueText = Schema27Value(ValueRow, 4)
    Dim As Integer UnitDigits
    Select Case ValueKind
    Case "bytes": UnitDigits = 2
    Case "wide-units": UnitDigits = 8
    Case Else: Return 0
    End Select
    ' C stores decoded literal bytes or Unicode units in hexadecimal. Reading
    ' those values handles escape spellings without reparsing source strings.
    Dim As UByte Seen(0 To 126)
    Dim As Integer Repeated
    For Position As LongInt = 1 To Len(ValueText) Step UnitDigits
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As ULongInt CharacterValue = ValULng("&H" + Mid(ValueText, Position, UnitDigits))
        If CharacterValue < 32 OrElse CharacterValue > 126 Then Return 0
        If Seen(CharacterValue) Then Repeated = -1
        Seen(CharacterValue) = 1
    Next Position
    Return Repeated
End Function

Sub RunStringIntrinsicChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       RuleIsEnabled("FBL-STR-007", "str") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-string-intrinsics"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed string intrinsic inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt MaxExpressionId, WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As UByte Unevaluated(), Pending()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 3) = "string-intrinsic-kind" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2), KindText = Schema27Value(RowIndex, 4)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            If Unevaluated(ExpressionId) = 0 Then
                If KindText = "chr" AndAlso RuleIsEnabled("FBL-STR-007", "str") Then
                    Dim As LongInt ArgumentCount = Schema27Number(Schema27Find("K", "expression", IdentityText, "string-intrinsic-count"), 4)
                    For OrdinalValue As LongInt = 1 To ArgumentCount
                        WorkLeft -= 1
                        If WorkLeft < 0 Then Exit For
                        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", IdentityText, _
                            "string-intrinsic-argument-" + LTrim(Str(OrdinalValue))), 4))
                        Dim As LongInt LiteralRow = NumericLiteralOrigin(InputRow, OriginHeads(), WorkLeft)
                        Dim As ULongInt Magnitude
                        Dim As Integer NegativeValue
                        If LiteralRow > 0 AndAlso NumericLiteralProperty(LiteralRow, "numeric-literal-kind") = "integer" AndAlso _
                           NumericSemanticInteger(InputRow, Magnitude, NegativeValue) AndAlso NegativeValue = 0 AndAlso Magnitude > 255 Then Pending(ExpressionId) Or= 1
                    Next OrdinalValue
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: string intrinsic traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Pending(ExpressionId) And 1 Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), 0, _
            "FBL-STR-007", "original integer literal exceeds the byte range of the selected narrow CHR intrinsic.", "str"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_string_intrinsic_rules.bi
