' Project: fb-linter conditional expression policies
' File: fb_linter_identical_iif.bi
' Purpose: Review IIf arms with identical compiler-observed structures.
' Responsibilities: Exact original operands, occurrence closure and native proof status.
' This file intentionally does NOT compare source text or remove condition effects.
#Ifndef FB_LINTER_IDENTICAL_IIF_BI
#Define FB_LINTER_IDENTICAL_IIF_BI

Const IIF_SOURCE_SHAPE_WORK_LIMIT As LongInt = 1000000
Dim Shared IifSourceShapeWorkLeft As LongInt

Private Function CompilerIdenticalIifEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-045", "bool")
End Function

' Every original IIf occurrence gets one comparison, including folded arms.
' Validate the independent ordered operands before trusting the proof status.
' Unavailable means a bounded native comparison could not establish structure;
' it is different from an omitted observation and supplies no finding.
Private Function IdenticalIifInputFailure() As String
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Features(0 To 3) = {"original-iif-inputs", "parsed-iif-input-counts", _
            "original-iif-arm-structures", "parser-expression-observations"}
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then Return Features(Slot)
        Next Slot
    Next ModuleOrdinal
    Dim As IifExpressionInput Inputs()
    Dim As LongInt InputCount
    If IndexIifExpressionInputs(Inputs(), InputCount) = 0 Then Return "original IIf occurrence closure"
    IifSourceShapeWorkLeft = IIF_SOURCE_SHAPE_WORK_LIMIT
    Dim As UByte Marked()
    ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = BOOLEAN_MODEL_WORK_LIMIT, SeenCount, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return "IIf comparison traversal budget"
        If Schema27Value(RowIndex, 3) = "original-iif-arm-structure" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2), Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt InputRow = Schema27Find("K", "expression", IdentityText, "original-iif-inputs")
            Dim As String Original = Schema27Value(InputRow, 4)
            Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
            If Schema27Value(RowIndex, 1) <> "expression" OrElse InputRow = 0 OrElse ExpressionRow = 0 Then Return "orphan IIf comparison"
            If Marked(ExpressionRow) OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(InputRow).ModuleOrdinal OrElse _
               FblintTsvFieldCount(Payload) <> 3 Then Return "duplicate or malformed IIf comparison"
            If FblintTsvField(Payload, 0) <> FblintTsvField(Original, 1) OrElse _
               FblintTsvField(Payload, 1) <> FblintTsvField(Original, 2) OrElse _
               Schema20Choice(FblintTsvField(Payload, 2), "|same|different|unavailable|") = 0 Then Return "IIf comparison operands disagree"
            Marked(ExpressionRow) = 1: SeenCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If SeenCount <> InputCount Then Return "IIf comparison occurrence count"
    For Slot As LongInt = 1 To InputCount
        If Marked(Inputs(Slot).ExpressionRow) = 0 Then Return "missing original IIf comparison"
    Next Slot
    Return ""
End Function

Private Function IdenticalIifLeafValue(ByVal LeftIdentity As LongInt, _
    ByVal RightIdentity As LongInt, ByRef WorkLeft As LongInt) As Integer

    If LeftIdentity = RightIdentity Then Return 1
    Dim As String LeftIdentityText = LTrim(Str(LeftIdentity))
    Dim As String RightIdentityText = LTrim(Str(RightIdentity))
    Dim As String LeftDigest, RightDigest
    Dim As LongInt RowIndex = Schema27First("K")

    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return -1
        If Schema27Value(RowIndex, 1) = "expression" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            If IdentityText = LeftIdentityText OrElse IdentityText = RightIdentityText Then
                If LeftDigest = "" Then
                    Dim As String Payload = Schema27Value(RowIndex, 4)
                    If Left(Schema27Value(RowIndex, 3), Len("parser-observation:")) = "parser-observation:" AndAlso _
                       FblintTsvFieldCount(Payload) >= 12 AndAlso _
                       FblintTsvField(Payload, 10) = "sha256" Then
                        If IdentityText = LeftIdentityText Then
                            LeftDigest = FblintTsvField(Payload, 11)
                        Else
                            RightDigest = FblintTsvField(Payload, 11)
                        End If
                    End If
                ElseIf IdentityText = RightIdentityText AndAlso RightDigest = "" Then
                    Dim As String Payload = Schema27Value(RowIndex, 4)
                    If Left(Schema27Value(RowIndex, 3), Len("parser-observation:")) = "parser-observation:" AndAlso _
                       FblintTsvFieldCount(Payload) >= 12 AndAlso _
                       FblintTsvField(Payload, 10) = "sha256" Then
                        RightDigest = FblintTsvField(Payload, 11)
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    If LeftDigest = "" AndAlso RightDigest = "" Then Return 1
    If LeftDigest = "" OrElse RightDigest = "" Then Return 0
    If LeftDigest = RightDigest Then Return 1
    Return 0
End Function

' The parser exports EX rows before constant folding. Compare that syntax tree
' after the compiler proves the lowered arms equivalent, so distinct source
' expressions that fold to one value are not reported as identical.
Private Function IdenticalIifSourceShape(ByVal LeftIdentity As LongInt, _
    ByVal RightIdentity As LongInt, ByVal Depth As Integer, _
    ByRef WorkLeft As LongInt) As Integer

    If LeftIdentity = 0 OrElse RightIdentity = 0 Then
        If LeftIdentity = RightIdentity Then Return 1
        Return 0
    End If
    If LeftIdentity < 0 OrElse RightIdentity < 0 OrElse Depth > 64 Then Return -1
    WorkLeft -= 1
    If WorkLeft < 0 Then Return -1

    Dim As String LeftText = LTrim(Str(LeftIdentity))
    Dim As String RightText = LTrim(Str(RightIdentity))
    Dim As LongInt LeftOperator = Schema27Find("EX", LeftText)
    Dim As LongInt RightOperator = Schema27Find("EX", RightText)

    Do While LeftOperator > 0 AndAlso Schema27Value(LeftOperator, 2) = "group"
        LeftIdentity = ValInt(Schema27Value(LeftOperator, 4))
        If LeftIdentity = 0 Then LeftIdentity = ValInt(Schema27Value(LeftOperator, 5))
        If LeftIdentity <= 0 Then Return -1
        LeftText = LTrim(Str(LeftIdentity))
        LeftOperator = Schema27Find("EX", LeftText)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return -1
    Loop
    Do While RightOperator > 0 AndAlso Schema27Value(RightOperator, 2) = "group"
        RightIdentity = ValInt(Schema27Value(RightOperator, 4))
        If RightIdentity = 0 Then RightIdentity = ValInt(Schema27Value(RightOperator, 5))
        If RightIdentity <= 0 Then Return -1
        RightText = LTrim(Str(RightIdentity))
        RightOperator = Schema27Find("EX", RightText)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return -1
    Loop

    If (LeftOperator = 0) <> (RightOperator = 0) Then Return 0
    If LeftOperator = 0 Then Return IdenticalIifLeafValue(LeftIdentity, RightIdentity, WorkLeft)
    If Schema27Rows(LeftOperator).ModuleOrdinal <> Schema27Rows(RightOperator).ModuleOrdinal Then Return -1

    If Schema27Value(LeftOperator, 2) <> Schema27Value(RightOperator, 2) OrElse _
       Schema27Value(LeftOperator, 3) <> Schema27Value(RightOperator, 3) Then Return 0

    Dim As LongInt LeftChild = ValInt(Schema27Value(LeftOperator, 4))
    Dim As LongInt RightChild = ValInt(Schema27Value(RightOperator, 4))
    Dim As Integer ChildResult = IdenticalIifSourceShape(LeftChild, RightChild, Depth + 1, WorkLeft)
    If ChildResult <> 1 Then Return ChildResult

    LeftChild = ValInt(Schema27Value(LeftOperator, 5))
    RightChild = ValInt(Schema27Value(RightOperator, 5))
    Return IdenticalIifSourceShape(LeftChild, RightChild, Depth + 1, WorkLeft)
End Function

Private Function IdenticalIifArms(ByVal ExpressionRow As LongInt) As Integer
    Dim As LongInt ComparisonRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-arm-structure")
    If FblintTsvField(Schema27Value(ComparisonRow, 4), 2) <> "same" Then Return 0

    Dim As LongInt InputRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
    Dim As String InputPayload = Schema27Value(InputRow, 4)
    Dim As LongInt LeftIdentity = ValInt(FblintTsvField(InputPayload, 1))
    Dim As LongInt RightIdentity = ValInt(FblintTsvField(InputPayload, 2))
    Dim As LongInt WorkLeft = IifSourceShapeWorkLeft
    Dim As Integer Result = IdenticalIifSourceShape(LeftIdentity, RightIdentity, 0, WorkLeft)
    IifSourceShapeWorkLeft = WorkLeft
    Return Result = 1
End Function

#EndIf
' end of fb_linter_identical_iif.bi
