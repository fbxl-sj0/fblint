' Project: fb-linter loop predicate checks
' File: fb_linter_floating_conditions.bi
' Purpose: Recognize actual floating tests in accepted loop predicates.
' Responsibilities: Selected operand domains, evaluation boundaries and physical sites.
' This file intentionally does NOT infer increments, termination or callee purity.
#Ifndef FB_LINTER_FLOATING_CONDITIONS_BI
#Define FB_LINTER_FLOATING_CONDITIONS_BI

Private Function FloatingConditionType(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    If Dtype < 0 OrElse (Dtype And &H1E0) <> 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    Return (Schema27Value(TypeRow, 3) = "float" AndAlso _
        (Schema27Number(TypeRow, 4) = 4 OrElse Schema27Number(TypeRow, 4) = 8))
End Function

Private Function FloatingConditionVisit(ByVal ExpressionRow As LongInt, Unevaluated() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, _
    ByVal AllowFloatingTruth As Integer, ByVal Depth As Integer) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
    If ExpressionId < 1 OrElse ExpressionId > UBound(Unevaluated) OrElse Unevaluated(ExpressionId) Then Return 0
    If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    ' BASIC permits a floating value as the predicate itself. Each operand of
    ' AndAlso/OrElse is also a truth test. Eager integer operations instead
    ' convert floating inputs before operating and must not inherit this flag.
    If AllowFloatingTruth AndAlso FloatingConditionType(Schema27Number(ExpressionRow, 12), _
        Schema27Rows(ExpressionRow).ModuleOrdinal) Then Return -1
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    ExpressionId = Schema27Number(ExpressionRow, 1)
    If ExpressionId < 1 OrElse ExpressionId > UBound(Unevaluated) OrElse Unevaluated(ExpressionId) Then Return 0
    If Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "size-query-kind") > 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2), OperationText = Schema27Value(OperandRow, 3)
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Select Case KindText
    Case "group"
        Return FloatingConditionVisit(LeftRow, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, AllowFloatingTruth, Depth + 1)
    Case "cast", "unary"
        Return FloatingConditionVisit(LeftRow, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, 0, Depth + 1)
    Case "binary"
        If Schema20Choice(OperationText, "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") Then
            Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
            Dim As LongInt LeftTypeRow = Schema27Find("K", "expression", IdentityText, "numeric-selected-left-dtype")
            Dim As LongInt RightTypeRow = Schema27Find("K", "expression", IdentityText, "numeric-selected-right-dtype")
            If LeftTypeRow > 0 AndAlso RightTypeRow > 0 Then
                If FloatingConditionType(Schema27Number(LeftTypeRow, 4), Schema27Rows(ExpressionRow).ModuleOrdinal) AndAlso _
                   FloatingConditionType(Schema27Number(RightTypeRow, 4), Schema27Rows(ExpressionRow).ModuleOrdinal) Then Return -1
            ElseIf FloatingConditionType(Schema27Number(LeftRow, 12), Schema27Rows(ExpressionRow).ModuleOrdinal) OrElse _
                   FloatingConditionType(Schema27Number(RightRow, 12), Schema27Rows(ExpressionRow).ModuleOrdinal) Then
                ' This capable producer must preserve selected types for a
                ' candidate floating comparison. Missing records are damage,
                ' not permission to fall back to source operand types.
                WorkLeft = -1: Return 0
            End If
        End If
        Dim As Integer ShortCircuit = (OperationText = "logical-and" OrElse OperationText = "logical-or")
        If FloatingConditionVisit(LeftRow, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, ShortCircuit, Depth + 1) Then Return -1
        If ShortCircuit Then
            Dim As LongInt SelectedRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "numeric-selected-left-expression")
            Dim As LongInt ValueRow = Schema27Find("E", Schema27Value(SelectedRow, 4))
            If ValueRow = 0 Then ValueRow = LeftRow
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If NumericSemanticInteger(ValueRow, Magnitude, NegativeValue) Then
                If (OperationText = "logical-and" AndAlso Magnitude = 0) OrElse _
                   (OperationText = "logical-or" AndAlso Magnitude <> 0) Then Return 0
            End If
        End If
        Return FloatingConditionVisit(RightRow, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, ShortCircuit, Depth + 1)
    End Select
    ' A call's argument types, an index expression or a member receiver cannot
    ' establish its returned predicate. No callee or alias purity is inferred.
    Return 0
End Function

Function LoopConditionFloating(ByVal ExpressionRow As LongInt, Unevaluated() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    Return FloatingConditionVisit(ExpressionRow, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft, -1, Depth)
End Function

Private Function FloatingConditionLocation(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    WorkLeft -= 1: If WorkLeft < 0 Then Return 0
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "statement", StatementText, "start"), 3))
    Dim As Integer Depth
    Do While MacroRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Loop
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow < 1 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    Return LocationRow
End Function

Private Sub FloatingConditionReport(ByVal LocationRow As LongInt)
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As String SitePath = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
    Dim As Integer SiteLine = CInt(Schema27Number(LocationRow, 5)), SiteColumn = CInt(Schema27Number(LocationRow, 6) + 1)
    ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-LOOP-016", _
        "loop condition contains a compiler-selected floating test; rounding can affect repeated comparisons.", "loop"
End Sub

#EndIf
' end of fb_linter_floating_conditions.bi
