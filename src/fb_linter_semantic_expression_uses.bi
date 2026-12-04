' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_expression_uses.bi
' Purpose: Retain positive native evidence that parsed expressions supply code.
' Responsibilities: Lowered node roots, original operands and bounded epoch scratch.
' This file intentionally does NOT infer reachability or treat missing links as proof.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_EXPRESSION_USES_BI
#Define FB_LINTER_SEMANTIC_EXPRESSION_USES_BI
#Include Once "fb_linter_semantic_value_context.bi"

' A bit is positive membership, not a claim that all other expressions are
' unevaluated. FBC advertises expression/node links as partial. Follow native
' original operands of surviving results, including folded operations, rather
' than relying on whether one cast's mutable AST node survived lowering.
' Size-query operands are not operand-graph edges: SizeOf and TypeOf may parse
' a cast without executing it. No source function name decides membership.
' Scratch belongs to one synchronous accepted model and is never shared.

Function SemanticExpressionUsesInit(Uses() As UByte, ByRef Epoch As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Epoch = 0
    If SemanticValueSpendWork(WorkLeft, "expression use initialization budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse Schema27Epoch = 0 OrElse Schema27RowCount < 1 Then
        FailureText = "expression uses require an accepted compiler model": Return 0
    End If
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "expression use module budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 Then
            FailureText = "expression uses require native node and original expression ownership": Return 0
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    ReDim Uses(0 To Schema27RowCount \ 8)
    Dim As LongInt StackRows(), StackCount
    ReDim StackRows(0 To 31)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "expression use root budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As SemanticExpressionFact Fact
            If NodeRow = 0 OrElse SemanticExpressionRead(Schema27Number(RowIndex, 4), Fact) = 0 OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> Fact.ModuleOrdinal OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Fact.ModuleOrdinal Then
                FailureText = "expression use native root ownership is invalid": Return 0
            End If
            If (Uses(Fact.RowIndex \ 8) And CUByte(1 Shl (Fact.RowIndex And 7))) = 0 Then
                Uses(Fact.RowIndex \ 8) Or= CUByte(1 Shl (Fact.RowIndex And 7))
                If StackCount > UBound(StackRows) Then ReDim Preserve StackRows(0 To (UBound(StackRows) + 1) * 2 - 1)
                StackRows(StackCount) = Fact.RowIndex: StackCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Do While StackCount > 0
        If SemanticValueSpendWork(WorkLeft, "expression use traversal budget exceeded", FailureText) = 0 Then Return 0
        StackCount -= 1
        Dim As SemanticExpressionFact Parent
        If SemanticExpressionRead(Schema27Number(StackRows(StackCount), 1), Parent) = 0 Then
            FailureText = "expression use queued handle is invalid": Return 0
        End If
        Dim As LongInt Children(0 To 1)
        If Parent.OperatorRow > 0 Then
            Children(0) = Schema27Number(Parent.OperatorRow, 4)
            Children(1) = Schema27Number(Parent.OperatorRow, 5)
        Else
            Dim As LongInt PreviousRow = Schema27Alias(Schema27Key("expression-predecessor", LTrim(Str(Parent.Identity))))
            If PreviousRow > 0 Then Children(0) = Schema27Number(PreviousRow, 4)
        End If
        For Side As Integer = 0 To 1
            If Children(Side) = 0 Then Continue For
            If SemanticValueSpendWork(WorkLeft, "expression use operand budget exceeded", FailureText) = 0 Then Return 0
            Dim As SemanticExpressionFact Child
            If SemanticExpressionRead(Children(Side), Child) = 0 OrElse Child.Identity >= Parent.Identity OrElse _
               Child.ModuleOrdinal <> Parent.ModuleOrdinal Then
                FailureText = "expression use original operand ownership is invalid": Return 0
            End If
            If (Uses(Child.RowIndex \ 8) And CUByte(1 Shl (Child.RowIndex And 7))) <> 0 Then Continue For
            Uses(Child.RowIndex \ 8) Or= CUByte(1 Shl (Child.RowIndex And 7))
            If StackCount >= Schema27RowCount Then FailureText = "expression use queue limit exceeded": Return 0
            If StackCount > UBound(StackRows) Then ReDim Preserve StackRows(0 To (UBound(StackRows) + 1) * 2 - 1)
            StackRows(StackCount) = Child.RowIndex: StackCount += 1
        Next Side
    Loop
    Epoch = Schema27Epoch
    Return -1
End Function

Function SemanticExpressionHasUse(ByRef Fact As SemanticExpressionFact, Uses() As UByte, ByVal Epoch As ULongInt, _
    ByRef HasUse As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    HasUse = 0
    If SemanticValueSpendWork(WorkLeft, "expression use query budget exceeded", FailureText) = 0 Then Return 0
    If Epoch = 0 OrElse Epoch <> Schema27Epoch OrElse SemanticExpressionLive(Fact) = 0 OrElse _
       LBound(Uses) <> 0 OrElse UBound(Uses) <> Schema27RowCount \ 8 Then
        FailureText = "expression use epoch or scratch is invalid": Return 0
    End If
    HasUse = ((Uses(Fact.RowIndex \ 8) And CUByte(1 Shl (Fact.RowIndex And 7))) <> 0)
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_expression_uses.bi
