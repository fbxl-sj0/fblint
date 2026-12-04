' Project: fb-linter semantic infrastructure tests
' File: test_expression_facts.bas
' Purpose: Exercise production expression queries without building the whole linter.
' Responsibilities: Typed projections, availability, graph walks and stale handles.
' This file intentionally does NOT implement a second semantic wire reader.
#Lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const DECIMAL_RADIX As Integer = 10
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"

Sub FailTest(ByVal MessageText As String)
    Print "FAILED "; MessageText
    End 1
End Sub

Dim As String ModelPath = Command(1), Expected = Command(2)
Dim As String LatestTypes()
Dim As LongInt CanonicalIds()
If Expected <> "valid" AndAlso Expected <> "invalid" Then End 2
Dim As Integer Accepted = FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds())
If (Accepted <> 0) <> (Expected = "valid") Then FailTest("acceptance: " + Schema27Failure)
If Accepted = 0 Then
    If Schema27FactsComplete OrElse Schema27RowCount Then FailTest("rejection retained facts")
    Print "invalid"
    End 0
End If

Dim As LongInt RowIndex = Schema27First("E"), WorkLeft = 1000000
Dim As SemanticExpressionFact LastFact
Do While RowIndex > 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) Then
        If SemanticExpressionSameType(Fact, Fact) = 0 Then FailTest("self type")
        Print "type"; Chr(9); Fact.Identity; Chr(9); Fact.Dtype; Chr(9); Fact.SymbolId; Chr(9); Fact.SubtypeId; Chr(9); Fact.Primitive; Chr(9); Fact.StorageBytes
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Fact, Operation) Then
            Print "operation"; Chr(9); Fact.Identity; Chr(9); Operation.Family; Chr(9); Operation.OperatorText; Chr(9); Operation.OriginalLeft.Identity; Chr(9); Operation.OriginalRight.Identity; Chr(9); Operation.SelectedLeft.Identity; Chr(9); Operation.SelectedRight.Identity
            If Operation.HasSelectedOperands AndAlso (SemanticExpressionIsNumeric(Operation.SelectedLeft) = 0 OrElse SemanticExpressionIsNumeric(Operation.SelectedRight) = 0) Then FailTest("selected numeric type")
        End If
        Dim As SemanticNumericLiteral Literal
        If SemanticExpressionGetLiteral(Fact, Literal) Then
            Print "literal"; Chr(9); Fact.Identity; Chr(9); Literal.Kind; Chr(9); Literal.Radix; Chr(9); Literal.CanonicalText; Chr(9); Abs(Literal.TextComplete)
        End If
        If SemanticExpressionFindLiteral(Fact, Literal, WorkLeft) Then
            Print "literal-origin"; Chr(9); Fact.Identity; Chr(9); Literal.Expression.Identity
        End If
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Fact, Previous) Then
            Print "predecessor"; Chr(9); Fact.Identity; Chr(9); Previous.Identity
        End If
        Dim As LongInt TargetDtype
        Dim As String AssignmentKind
        If SemanticExpressionAssignment(Fact, TargetDtype, AssignmentKind) Then
            Print "assignment"; Chr(9); Fact.Identity; Chr(9); TargetDtype; Chr(9); AssignmentKind
        End If
        Dim As SemanticSizeQuery Query
        If SemanticExpressionGetSizeQuery(Fact, Query) Then
            Print "size"; Chr(9); Fact.Identity; Chr(9); Query.Kind; Chr(9); Query.InputKind; Chr(9); Query.InputDtype; Chr(9); Query.InputSubtype; Chr(9); Query.Operand.Identity
        End If
        Dim As SemanticStringIntrinsic Intrinsic
        If SemanticExpressionGetStringIntrinsic(Fact, Intrinsic) Then
            Print "string"; Chr(9); Fact.Identity; Chr(9); Intrinsic.Kind; Chr(9); Intrinsic.ArgumentCount; Chr(9); Abs(Intrinsic.IsAny)
            For Ordinal As Integer = 1 To Intrinsic.ArgumentCount
                Dim As SemanticExpressionFact ArgumentFact
                If SemanticStringIntrinsicArgument(Intrinsic, Ordinal, ArgumentFact) = 0 Then FailTest("string argument")
                Print "string-argument"; Chr(9); Fact.Identity; Chr(9); Ordinal; Chr(9); ArgumentFact.Identity
            Next Ordinal
            Dim As SemanticExpressionFact Absent
            If SemanticStringIntrinsicArgument(Intrinsic, 0, Absent) OrElse SemanticStringIntrinsicArgument(Intrinsic, Intrinsic.ArgumentCount + 1, Absent) Then FailTest("argument bounds")
        End If
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) Then
            If Origin.Generated AndAlso (Origin.HasPhysicalRange OrElse Origin.StartByte <> -1 OrElse Origin.EndByte <> -1) Then FailTest("editable expansion")
            Print "origin"; Chr(9); Fact.Identity; Chr(9); Abs(Origin.Generated); Chr(9); Origin.LineNumber; Chr(9); Origin.ColumnNumber; Chr(9); Origin.Path
        End If
        LastFact = Fact
    End If
    RowIndex = Schema27Rows(RowIndex).NextTag
Loop
RowIndex = Schema27First("N")
Do While RowIndex > 0
    Dim As SemanticExpressionFact ArgumentFact
    If SemanticCallArgumentInput(Schema27Number(RowIndex, 1), ArgumentFact) Then
        Print "call-argument"; Chr(9); Schema27Number(RowIndex, 1); Chr(9); ArgumentFact.Identity
    End If
    RowIndex = Schema27Rows(RowIndex).NextTag
Loop
Dim As SemanticExpressionFact MissingFact
If SemanticExpressionRead(-1, MissingFact) OrElse MissingFact.Epoch <> 0 Then FailTest("absent handle")
If LastFact.Epoch Then
    ' A scoped replay and restoration preserve the model but invalidate old
    ' handles. The caller must reacquire them from the restored accepted index.
    Dim As Schema27IndexSnapshot Saved
    If Schema27SuspendIndex(Saved) = 0 Then FailTest("suspend")
    If SemanticExpressionLive(LastFact) Then FailTest("suspended handle")
    Schema27ResumeIndex Saved
    If SemanticExpressionLive(LastFact) Then FailTest("restored stale handle")
    Dim As SemanticExpressionFact FreshFact
    If SemanticExpressionRead(LastFact.Identity, FreshFact) = 0 Then FailTest("restored query")
    ResetSchema27Facts
    If SemanticExpressionLive(FreshFact) OrElse SemanticExpressionRead(LastFact.Identity, MissingFact) Then FailTest("reset handle")
End If
Print "valid"
End 0
' end of test_expression_facts.bas
