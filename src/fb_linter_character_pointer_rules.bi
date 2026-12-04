' Project: fb-linter
' File: fb_linter_character_pointer_rules.bi
' Purpose: Review implicit character-code arithmetic and buffer reinterpretation.
' Responsibilities: Original dereference inputs and selected wide STRPTR casts.
' This file intentionally does NOT infer types from pointer names or STRPTR text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CHARACTER_POINTER_RULES_BI
#Define FB_LINTER_CHARACTER_POINTER_RULES_BI

' Grouping preserves the original operation. An explicit conversion is an
' intentional boundary and is not followed as though it were an implicit use.
Private Function CharacterPointerOriginal(ByVal ExpressionRow As LongInt, _
    ByRef PropertyText As String, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
        If ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("K", "expression", IdentityText, PropertyText) > 0 Then Return ExpressionRow
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        If Schema27Value(OperandRow, 2) <> "group" Then Return 0
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function CharacterPointerNumericInput(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = CharacterPointerOriginal(ExpressionRow, "pointer-dereference-operand", OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 OrElse (Schema27Number(ExpressionRow, 12) And &H1FF) <> 4 Then Return 0
    Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", _
        Schema27Value(ExpressionRow, 1), "pointer-dereference-operand"), 4))
    Return ((Schema27Number(InputRow, 12) And &H1FF) = &H24)
End Function

Sub RunCharacterPointerChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       (RuleIsEnabled("FBL-STR-010", "str") = 0 AndAlso RuleIsEnabled("FBL-STR-012", "str") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-dereferences"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-pointer-addresses"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original character pointer inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To MaxExpressionId)
    Dim As LongInt OperandRow = Schema27First("EX")
    Do While OperandRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String IdentityText = Schema27Value(OperandRow, 1)
        Dim As LongInt ExpressionId = Schema27Number(OperandRow, 1)
        Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
        If Unevaluated(ExpressionId) = 0 AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then
            Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
            If Schema27Value(OperandRow, 2) = "binary" Then
                Dim As ConversionNumericType ResultType
                If NumericSemanticExpressionType(ExpressionRow, ResultType) AndAlso _
                   Schema20Choice(Schema27Value(OperandRow, 3), "|add|subtract|multiply|divide|integer-divide|modulo|power|shift-left|shift-right|") Then
                    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
                    If CharacterPointerNumericInput(LeftRow, OriginHeads(), NextOrigins(), WorkLeft) OrElse _
                       CharacterPointerNumericInput(RightRow, OriginHeads(), NextOrigins(), WorkLeft) Then Pending(ExpressionId) Or= 1
                End If
            ElseIf Schema27Value(OperandRow, 2) = "cast" AndAlso (Schema27Number(ExpressionRow, 12) And &H1FF) = &H24 Then
                LeftRow = CharacterPointerOriginal(LeftRow, "pointer-address-kind", OriginHeads(), NextOrigins(), WorkLeft)
                Dim As String InputText = Schema27Value(LeftRow, 1)
                If Schema27Value(Schema27Find("K", "expression", InputText, "pointer-address-kind"), 4) = "strptr" AndAlso _
                   (Schema27Number(Schema27Find("K", "expression", InputText, "pointer-address-dtype"), 4) And &H1FF) = 7 Then Pending(ExpressionId) Or= 2
            End If
        End If
        OperandRow = Schema27Rows(OperandRow).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: character pointer traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To UBound(Pending)
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If Pending(ExpressionId) And 1 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-STR-010", _
            "compiler uses the first byte of a dereferenced ZString in arithmetic; use an explicit character-code conversion when intended.", "str"
        If Pending(ExpressionId) And 2 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-STR-012", _
            "selected wide STRPTR buffer is reinterpreted as ZString Ptr; define the narrow encoding instead of reusing native wide storage.", "str"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_character_pointer_rules.bi
