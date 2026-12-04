' Project: fb-linter semantic infrastructure
' File: fb_linter_semantic_constant_context.bi
' Purpose: Prove that discarding a native scalar constant loses no evaluation.
' Responsibilities: Original operand ownership, bounded traversal and epoch scratch.
' This file intentionally does NOT evaluate BASIC, infer call purity or publish findings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_CONSTANT_CONTEXT_BI
#Define FB_LINTER_SEMANTIC_CONSTANT_CONTEXT_BI
#Include Once "fb_linter_semantic_value_context.bi"

' Scratch is caller-owned for one synchronous accepted model. Cache bytes
' distinguish unvisited (0), unproved (1) and proved constant-only (2) rows.
' A final C value alone does not prove anything about original evaluation.
' In particular, a variable, call, dereference or IIF is not a constant leaf.

Function SemanticConstantContextInit(States() As UByte, ByRef Epoch As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Epoch = 0
    If SemanticValueSpendWork(WorkLeft, "constant context initialization budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse Schema27RowCount < 1 OrElse Schema27Epoch = 0 Then
        FailureText = "constant context requires an accepted compiler model": Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("M")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "constant context module budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 Then
            FailureText = "constant context requires native original expression ownership": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim States(0 To Schema27RowCount)
    Epoch = Schema27Epoch
    Return -1
End Function

Function SemanticConstantScalar(ByRef Fact As SemanticExpressionFact) As Integer
    If SemanticExpressionIsNumeric(Fact) = 0 OrElse Fact.ClassId <> 16 OrElse Fact.ValueRow = 0 Then Return 0
    If Fact.Primitive = "single" OrElse Fact.Primitive = "double" Then Return (Fact.ValueKind = "float64-bits")
    Return (Fact.ValueKind = "signed" OrElse Fact.ValueKind = "unsigned")
End Function

' -------------------------------------------------------------------------
' Constant-only original expression graphs
' -------------------------------------------------------------------------

Function SemanticConstantPure(ByRef Fact As SemanticExpressionFact, States() As UByte, _
    ByRef Epoch As ULongInt, ByRef Pure As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Pure = 0
    If SemanticValueSpendWork(WorkLeft, "constant context query budget exceeded", FailureText) = 0 Then Epoch = 0: Return 0
    If Epoch = 0 OrElse Epoch <> Schema27Epoch OrElse SemanticExpressionLive(Fact) = 0 OrElse _
       LBound(States) <> 0 OrElse UBound(States) <> Schema27RowCount Then
        Epoch = 0: FailureText = "constant context epoch or scratch is invalid": Return 0
    End If
    ' Iterative postorder avoids native stack growth for deeply nested input.
    ' Strictly earlier compiler identities bound depth and reject cycles.
    Dim As LongInt StackRows()
    ReDim StackRows(0 To 31)
    Dim As LongInt Depth
    StackRows(0) = Fact.RowIndex
    Do While Depth >= 0
        If SemanticValueSpendWork(WorkLeft, "constant context traversal budget exceeded", FailureText) = 0 Then Epoch = 0: Return 0
        Dim As LongInt RowIndex = StackRows(Depth)
        If States(RowIndex) <> 0 Then Depth -= 1: Continue Do
        Dim As SemanticExpressionFact Current
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Current) = 0 Then
            Epoch = 0: FailureText = "constant context typed expression is unavailable": Return 0
        End If
        If SemanticConstantScalar(Current) = 0 Then States(RowIndex) = 1: Depth -= 1: Continue Do
        If Current.OperatorRow = 0 Then
            ' Native AST CONST with no original operation is a parser constant
            ' leaf, including named and enum constants. It has no evaluation.
            If Schema27Value(RowIndex, 11) = "none" Then States(RowIndex) = 2 Else States(RowIndex) = 1
            Depth -= 1: Continue Do
        End If
        Dim As String FamilyText = Schema27Value(Current.OperatorRow, 2)
        Dim As String BindingText = Schema27Value(RowIndex, 11)
        If BindingText <> "none" AndAlso BindingText <> "builtin" Then States(RowIndex) = 1: Depth -= 1: Continue Do
        Dim As Integer ChildCount
        Select Case FamilyText
        Case "binary": ChildCount = 2
        Case "unary", "cast", "group", "intrinsic-unary": ChildCount = 1
        Case Else
            ' Unknown families are not absence of effects. Calls, storage and
            ' conditional evaluation need their own native proof, not a guess.
            States(RowIndex) = 1: Depth -= 1: Continue Do
        End Select
        Dim As LongInt Children(0 To 1)
        Dim As Integer Unproved, Pushed
        For Side As Integer = 0 To ChildCount - 1
            Dim As SemanticExpressionFact Child
            If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4 + Side), Child) = 0 OrElse _
               Child.Identity >= Current.Identity OrElse Child.ModuleOrdinal <> Current.ModuleOrdinal Then
                Epoch = 0: FailureText = "constant context original operand ownership is invalid": Return 0
            End If
            Children(Side) = Child.RowIndex
            If States(Child.RowIndex) = 1 Then Unproved = -1
        Next Side
        If Unproved Then States(RowIndex) = 1: Depth -= 1: Continue Do
        For Side As Integer = 0 To ChildCount - 1
            If States(Children(Side)) = 0 Then
                If Depth >= Schema27RowCount - 1 Then
                    Epoch = 0: FailureText = "constant context traversal depth exceeded": Return 0
                End If
                Depth += 1
                If Depth > UBound(StackRows) Then
                    Dim As LongInt NewUpper = (UBound(StackRows) + 1) * 2 - 1
                    If NewUpper >= Schema27RowCount Then NewUpper = Schema27RowCount - 1
                    ReDim Preserve StackRows(0 To NewUpper)
                End If
                StackRows(Depth) = Children(Side)
                Pushed = -1: Exit For
            End If
        Next Side
        If Pushed = 0 Then States(RowIndex) = 2: Depth -= 1
    Loop
    Pure = (States(Fact.RowIndex) = 2)
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_constant_context.bi
