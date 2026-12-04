' Project: fb-linter
' File: fb_linter_pointer_identity_rules.bi
' Purpose: Review cancelling built-in address and dereference operations.
' Responsibilities: Original inputs, exact types, grouping and bounded publication.
' This file intentionally does NOT rewrite source or prove pointer validity.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_IDENTITY_RULES_BI
#Define FB_LINTER_POINTER_IDENTITY_RULES_BI

' -------------------------------------------------------------------------
' Original operation and type identities
' -------------------------------------------------------------------------

Private Function PointerIdentitySameType(ByVal LeftRow As LongInt, ByVal RightRow As LongInt) As Integer
    If LeftRow = 0 OrElse RightRow = 0 Then Return 0
    Return (Schema27Value(LeftRow, 12) = Schema27Value(RightRow, 12) AndAlso _
        Schema27Value(LeftRow, 14) = Schema27Value(RightRow, 14) AndAlso _
        Schema27Rows(LeftRow).ModuleOrdinal = Schema27Rows(RightRow).ModuleOrdinal)
End Function

Private Function PointerIdentityOriginal(ByVal ExpressionRow As LongInt, ByRef PropertyText As String, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
        If Schema27Find("K", "expression", IdentityText, PropertyText) > 0 Then Return ExpressionRow
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        Dim As LongInt InputRow
        If OperandRow > 0 Then
            ' Only parentheses can be removed between the two operations.
            ' An explicit cast remains meaningful even when its types match.
            If Schema27Value(OperandRow, 2) <> "group" Then Return 0
            InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Else
            If Schema27Find("K", "expression", IdentityText, "pointer-address-kind") > 0 OrElse _
               Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand") > 0 OrElse _
               Schema27Find("K", "expression", IdentityText, "pointer-index-operand") > 0 Then Return 0
            Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
            If ExpressionId < 1 OrElse ExpressionId > UBound(OriginHeads) Then Return 0
            Dim As LongInt OriginRow = OriginHeads(ExpressionId)
            ' A parser snapshot may retain several earlier observations. Use
            ' its latest predecessor, never an arbitrary lowered AST origin.
            Dim As LongInt PreviousId
            Do While OriginRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
                OriginRow = NextOrigins(OriginRow)
            Loop
            InputRow = Schema27Find("E", LTrim(Str(PreviousId)))
        End If
        If PointerIdentitySameType(ExpressionRow, InputRow) = 0 Then Return 0
        ExpressionRow = InputRow
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function PointerIdentityRemainingType(ByVal InputType As LongInt, ByVal Count As LongInt, _
    ByRef ResultType As LongInt) As Integer
    ' Schema 27 retains FBC's full dtype encoding. These masks mirror
    ' typeMultDeref in compiler/symbols/symb.bi: five primitive bits,
    ' four pointer-depth bits, then one CONST bit per indirection level.
    ' Keep the compiler's mangling bits and shift qualifiers with the depth.
    If Count < 0 OrElse Count > 8 OrElse Count > ((InputType And &H1E0) Shr 5) Then Return 0
    ResultType = (InputType And &H1F) Or ((InputType And &H1E0) - Count * 32) Or _
        (((InputType And &H3FE00) Shr Count) And &H3FE00) Or (InputType And &H1F00000)
    Return -1
End Function

Private Function PointerIdentityAddress(ByVal ExpressionRow As LongInt) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As String KindText = Schema27Value(Schema27Find("K", "expression", IdentityText, "pointer-address-kind"), 4)
    If KindText <> "address-of" AndAlso KindText <> "varptr" Then Return 0
    If Schema27Value(Schema27Find("K", "expression", IdentityText, "pointer-address-temporary"), 4) <> "0" Then Return 0
    Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", _
        IdentityText, "pointer-address-operand"), 4))
    If InputRow = 0 OrElse Schema27Value(InputRow, 12) <> Schema27Value(Schema27Find("K", "expression", _
        IdentityText, "pointer-address-dtype"), 4) OrElse Schema27Value(InputRow, 14) <> _
        Schema27Value(Schema27Find("K", "expression", IdentityText, "pointer-address-subtype"), 4) Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete both directions before reporting a finding
' -------------------------------------------------------------------------

Sub RunPointerIdentityChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-PTR-031", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-039", "ptr") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As String Capabilities(0 To 4) = {"typed-source-expressions", "parsed-expression-origins", _
        "parsed-pointer-addresses", "parsed-pointer-dereferences", "pointer-access-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To UBound(Capabilities)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(CapabilityIndex)), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: original pointer identity inputs are unavailable for " + RootPath
                Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT, MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           (PropertyText = "pointer-dereference-operand" OrElse PropertyText = "pointer-address-operand") Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            Dim As LongInt ResultRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If Unevaluated(ExpressionId) = 0 Then
                Dim As LongInt InputRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                Dim As LongInt OperationRow, OriginalRow, Count, ExpectedType
                If PropertyText = "pointer-dereference-operand" AndAlso RuleIsEnabled("FBL-PTR-031", "ptr") Then
                    OperationRow = PointerIdentityOriginal(InputRow, "pointer-address-kind", OriginHeads(), NextOrigins(), WorkLeft)
                    If OperationRow > 0 AndAlso PointerIdentityAddress(OperationRow) Then
                        OriginalRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", _
                            Schema27Value(OperationRow, 1), "pointer-address-operand"), 4))
                        Count = Schema27Number(Schema27Find("K", "expression", Schema27Value(ResultRow, 1), "pointer-dereference-count"), 4)
                        If PointerIdentityRemainingType(Schema27Number(OriginalRow, 12), Count - 1, ExpectedType) Then
                            If Schema27Number(ResultRow, 12) = ExpectedType AndAlso _
                               Schema27Value(ResultRow, 14) = Schema27Value(OriginalRow, 14) Then Pending(ExpressionId) Or= 1
                        End If
                    End If
                ElseIf PropertyText = "pointer-address-operand" AndAlso RuleIsEnabled("FBL-PTR-039", "ptr") Then
                    If PointerIdentityAddress(ResultRow) Then
                        OperationRow = PointerIdentityOriginal(InputRow, "pointer-dereference-operand", OriginHeads(), NextOrigins(), WorkLeft)
                        If OperationRow > 0 Then
                            OriginalRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", _
                                Schema27Value(OperationRow, 1), "pointer-dereference-operand"), 4))
                            Count = Schema27Number(Schema27Find("K", "expression", Schema27Value(OperationRow, 1), "pointer-dereference-count"), 4)
                            If PointerIdentityRemainingType(Schema27Number(OriginalRow, 12), Count - 1, ExpectedType) Then
                                If Schema27Number(ResultRow, 12) = ExpectedType AndAlso _
                                   Schema27Value(ResultRow, 14) = Schema27Value(OriginalRow, 14) Then Pending(ExpressionId) Or= 2
                            End If
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: pointer identity work budget exceeded for " + RootPath
        Exit Sub
    End If
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Pending(ExpressionId) = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If Pending(ExpressionId) And 1 Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-PTR-031", _
            "built-in dereference cancels an address of the same typed storage; remove the pair and retain any remaining dereferences.", "ptr"
        If Pending(ExpressionId) And 2 Then NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-PTR-039", _
            "built-in address-of cancels a typed pointer dereference; remove the pair and retain any remaining dereferences.", "ptr"
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_pointer_identity_rules.bi
