' Project: fb-linter
' File: fb_linter_boolean_model.bi
' Purpose: Derive Boolean expression facts from the compiler's operand graph.
' Responsibilities: Clause counts, normalized truth values and safe evaluation.
' This file intentionally does NOT parse source, infer function purity or fix code.
'
' Source records and alias identities remain intact. A bounded owned copy
' restores this pass's scratch for repeated queries of the same row index.
' Consumers publish only after the complete original pass succeeds.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BOOLEAN_MODEL_BI
#Define FB_LINTER_BOOLEAN_MODEL_BI

#Include Once "fb_linter_semantic_producer.bi"

' Keep consumer capacity aligned with FBC's per-domain identity limit.
Const BOOLEAN_MODEL_EXPRESSION_LIMIT As LongInt = 1000000
Const BOOLEAN_MODEL_STATEMENT_LIMIT As LongInt = 1000000
Const BOOLEAN_MODEL_CLAUSE_LIMIT As LongInt = 1000000
' Receipt keys are temporary strings, bounded separately from model rows.
Const BOOLEAN_MODEL_RECEIPT_TEXT_LIMIT As LongInt = 16 * 1024 * 1024

' E scratch: WorkCount is the clause count (-1 means incomplete), WorkValue
' is normalized Boolean identity, and WorkOrdinal is safe evaluation evidence.
' ST scratch identifies its last completed parser expression. The parser
' completes an IF test before parsing any independently owned body statement.

Function BooleanModelRelation(ByRef OperatorText As String) As Integer
    Return Schema20Choice(OperatorText, _
        "|equal|not-equal|greater-than|less-than|greater-or-equal|less-or-equal|identity-test|")
End Function

Function BooleanModelSafeBinary(ByRef OperatorText As String) As Integer
    If BooleanModelRelation(OperatorText) <> 0 Then Return -1
    Return Schema20Choice(OperatorText, _
        "|and|or|xor|equivalence|implication|logical-and|logical-or|")
End Function

Function BooleanModelReceiptOperator(ByRef OperatorText As String) As Integer
    If BooleanModelRelation(OperatorText) <> 0 AndAlso OperatorText <> "identity-test" Then Return -1
    Return Schema20Choice(OperatorText, _
        "|not|and|or|xor|equivalence|implication|logical-and|logical-or|")
End Function

Type BooleanComparisonReceipt
    SiteKey As String
    NextIndex As LongInt
End Type

Function BooleanComparisonSiteKey(ByVal RowIndex As LongInt, ByVal PathField As Integer, _
    ByRef OperatorText As String) As String
    Return Schema27Key("boolean-operator", Schema27Value(RowIndex, PathField), _
        Schema27Value(RowIndex, PathField + 1) + ":" + Schema27Value(RowIndex, PathField + 2), _
        OperatorText + ":" + Schema27Value(RowIndex, PathField + 3) + ":" + Schema27Value(RowIndex, PathField + 4))
End Function

Function BooleanComparisonReceiptsComplete(ByRef FailureText As String) As Integer
    Dim As LongInt Heads(0 To SCHEMA27_HASH_SIZE - 1)
    Dim As BooleanComparisonReceipt Receipts()
    Dim As LongInt RowIndex = Schema27First("EX")
    Dim As LongInt Count, EntryIndex, TextBytes, ProbeCount
    Dim As Integer Bucket
    Dim As String OperatorText, SiteKey
    If Schema27Count("O") > BOOLEAN_MODEL_EXPRESSION_LIMIT Then
        FailureText = "compiler Boolean operator budget exceeded"
        Return 0
    End If
    ReDim Receipts(0 To Schema27Count("EX"))
    Do While RowIndex > 0
        OperatorText = Schema27Value(RowIndex, 3)
        If (Schema27Value(RowIndex, 2) = "binary" OrElse Schema27Value(RowIndex, 2) = "unary") AndAlso _
           Schema27Number(RowIndex, 7) = 1 AndAlso BooleanModelReceiptOperator(OperatorText) <> 0 Then
            Count += 1
            SiteKey = BooleanComparisonSiteKey(RowIndex, 8, OperatorText)
            If Len(SiteKey) > BOOLEAN_MODEL_RECEIPT_TEXT_LIMIT - TextBytes Then
                FailureText = "compiler comparison receipt text budget exceeded"
                Return 0
            End If
            TextBytes += Len(SiteKey)
            Bucket = Schema27Bucket(SiteKey)
            Receipts(Count).SiteKey = SiteKey
            Receipts(Count).NextIndex = Heads(Bucket)
            Heads(Bucket) = Count
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Some valid call arguments have an extra enclosing E observation with
    ' the same lowered AST operator but no parser EX. O is emitted for the
    ' actual source operator, so require its exact operand receipt instead.
    ' This also catches folded comparisons whose result E has lost the opcode.
    RowIndex = Schema27First("O")
    Do While RowIndex > 0
        OperatorText = Schema27Value(RowIndex, 1)
        If Schema27Value(RowIndex, 2) = "builtin" AndAlso Schema27Number(RowIndex, 4) = 1 AndAlso _
           BooleanModelReceiptOperator(OperatorText) <> 0 Then
            SiteKey = BooleanComparisonSiteKey(RowIndex, 5, OperatorText)
            EntryIndex = Heads(Schema27Bucket(SiteKey))
            Do While EntryIndex > 0
                ProbeCount += 1
                If ProbeCount > BOOLEAN_MODEL_CLAUSE_LIMIT Then
                    FailureText = "compiler comparison receipt search budget exceeded"
                    Return 0
                End If
                If Receipts(EntryIndex).SiteKey = SiteKey Then Exit Do
                EntryIndex = Receipts(EntryIndex).NextIndex
            Loop
            If EntryIndex = 0 Then
                FailureText = "compiler comparison operand receipt is missing"
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function BuildCompilerBooleanExpressions(ByRef FailureText As String) As Integer
    FailureText = "compiler Boolean expression evidence is incomplete"
    If Schema27Count("E") > BOOLEAN_MODEL_EXPRESSION_LIMIT OrElse _
       Schema27Count("EX") > BOOLEAN_MODEL_EXPRESSION_LIMIT OrElse _
       Schema27Count("ST") > BOOLEAN_MODEL_STATEMENT_LIMIT Then
        FailureText = "compiler Boolean expression budget exceeded"
        Return 0
    End If
    If BooleanComparisonReceiptsComplete(FailureText) = 0 Then Return 0
    ' An expression observed while the parser owns a statement must keep
    ' that exact OWN receipt. Source order proves this independently of
    ' the operand graph, so removing a leaf owner cannot silently pass.
    Dim As String ActiveStatement = "0"
    Dim As String TagText
    For SourceRow As LongInt = 1 To Schema27RowCount
        TagText = Schema27Value(SourceRow, 0)
        Select Case TagText
        Case "ST": ActiveStatement = Schema27Value(SourceRow, 1)
        Case "STE": ActiveStatement = Schema27Value(Schema27Find("ST", Schema27Value(SourceRow, 1)), 2)
        Case "E"
            If ActiveStatement <> "0" AndAlso Schema27Value(Schema27Find("OWN", "expression", _
                Schema27Value(SourceRow, 1)), 3) <> ActiveStatement Then Return 0
        End Select
    Next SourceRow
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkValue = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Dim As LongInt TypeRow, OperandRow, LeftRow, RightRow, OwnerRow, StatementRow
    Dim As LongInt LeftCount, RightCount
    Dim As String IdentityText, FamilyText, OperatorText, KindText
    Dim As Integer IsBuiltin
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        TypeRow = Schema27Find("NT", "expression", IdentityText, "value")
        If TypeRow = 0 Then Return 0
        Schema27Rows(RowIndex).WorkCount = 1
        If Schema27Value(TypeRow, 4) = "boolean" AndAlso Schema27Number(TypeRow, 6) = 0 Then _
            Schema27Rows(RowIndex).WorkValue = -1
        Select Case Schema27Number(RowIndex, 8)
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            Schema27Rows(RowIndex).WorkOrdinal = -1
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            ' A scalar load or compiler-folded constant has no call, index,
            ' dereference or arithmetic trap. BYREF loads lowered to another
            ' AST class are not silently promoted to safe scalar loads.
            If Schema27Number(TypeRow, 6) > 0 OrElse Schema20Choice(Schema27Value(TypeRow, 4), _
                "|boolean|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|enum|") <> 0 Then _
                Schema27Rows(RowIndex).WorkOrdinal = -1
        End Select
        OperandRow = Schema27Find("EX", IdentityText)
        KindText = Schema27Value(RowIndex, 11)
        ' A folded built-in operator is exported as CONST with kind "none".
        ' Its EX record still supplies the parser-owned operator and operands.
        IsBuiltin = (KindText = "builtin" OrElse _
            (KindText = "none" AndAlso Schema27Number(RowIndex, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST))
        OperatorText = Schema27Value(RowIndex, 10)
        LeftRow = 0: RightRow = 0
        If OperandRow > 0 Then
            FamilyText = Schema27Value(OperandRow, 2)
            LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
            RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
            If (LeftRow > 0 AndAlso Schema27Rows(LeftRow).WorkCount = 0) OrElse _
               (RightRow > 0 AndAlso Schema27Rows(RightRow).WorkCount = 0) Then Return 0
            Select Case FamilyText
            Case "group"
                If LeftRow = 0 Then Return 0
                Schema27Rows(RowIndex).WorkCount = Schema27Rows(LeftRow).WorkCount
                Schema27Rows(RowIndex).WorkValue = Schema27Rows(LeftRow).WorkValue
                Schema27Rows(RowIndex).WorkOrdinal = Schema27Rows(LeftRow).WorkOrdinal
            Case "binary"
                If IsBuiltin <> 0 Then
                    OperatorText = Schema27Value(OperandRow, 3)
                    If BooleanModelRelation(OperatorText) <> 0 Then Schema27Rows(RowIndex).WorkValue = -1
                    If LeftRow > 0 AndAlso RightRow > 0 Then
                        If BooleanModelSafeBinary(OperatorText) <> 0 AndAlso _
                           Schema27Rows(LeftRow).WorkOrdinal <> 0 AndAlso _
                           Schema27Rows(RightRow).WorkOrdinal <> 0 Then _
                            Schema27Rows(RowIndex).WorkOrdinal = -1
                    End If
                    If OperatorText = "logical-and" OrElse OperatorText = "logical-or" OrElse _
                       ((OperatorText = "and" OrElse OperatorText = "or") AndAlso _
                        LeftRow > 0 AndAlso RightRow > 0 AndAlso _
                        Schema27Rows(LeftRow).WorkValue <> 0 AndAlso Schema27Rows(RightRow).WorkValue <> 0) Then
                        Schema27Rows(RowIndex).WorkValue = -1
                        Schema27Rows(RowIndex).WorkCount = -1
                        If LeftRow > 0 AndAlso RightRow > 0 Then
                            LeftCount = Schema27Rows(LeftRow).WorkCount
                            RightCount = Schema27Rows(RightRow).WorkCount
                            If LeftCount > 0 AndAlso RightCount > 0 Then
                                If LeftCount > BOOLEAN_MODEL_CLAUSE_LIMIT - RightCount Then
                                    FailureText = "compiler Boolean clause budget exceeded"
                                    Return 0
                                End If
                                Schema27Rows(RowIndex).WorkCount = LeftCount + RightCount
                            End If
                        End If
                    ElseIf (OperatorText = "and" OrElse OperatorText = "or") AndAlso _
                           (LeftRow = 0 OrElse RightRow = 0) Then
                        Schema27Rows(RowIndex).WorkCount = -1
                    End If
                End If
            Case "unary"
                If IsBuiltin <> 0 AndAlso Schema27Value(OperandRow, 3) = "not" AndAlso LeftRow > 0 Then
                    Schema27Rows(RowIndex).WorkValue = Schema27Rows(LeftRow).WorkValue
                    Schema27Rows(RowIndex).WorkOrdinal = Schema27Rows(LeftRow).WorkOrdinal
                End If
            End Select
        ElseIf IsBuiltin <> 0 AndAlso _
               Schema20Choice(OperatorText, "|and|or|logical-and|logical-or|") <> 0 Then
            Schema27Rows(RowIndex).WorkCount = -1
        End If
        OwnerRow = Schema27Find("OWN", "expression", IdentityText)
        If OwnerRow > 0 Then
            StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If StatementRow = 0 Then Return 0
            Schema27Rows(StatementRow).WorkValue = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    FailureText = ""
    Return -1
End Function


' -------------------------------------------------------------------------
' One bounded copy of completed Boolean scratch
' -------------------------------------------------------------------------

' Other families reuse row scratch. Retain only this pass's E fields and ST
' value, then restore exactly those fields for the same immutable row index.
' A snapshot restores its row nonce; a replacement model has another nonce.
' Failed passes are never cached. The scan is single-threaded.
Const BOOLEAN_INDEX_CACHE_BYTES As LongInt = 24 * 1024 * 1024
Type BooleanExpressionWork
    RowIndex As Long
    WorkCount As Long
    WorkValue As Long
    WorkOrdinal As Long
End Type
Type BooleanStatementWork
    RowIndex As Long
    WorkValue As Long
End Type
Dim Shared BooleanIndexExpressions() As BooleanExpressionWork
Dim Shared BooleanIndexStatements() As BooleanStatementWork
Dim Shared As LongInt BooleanIndexOwner, BooleanIndexRows
Dim Shared As Long BooleanIndexExpressionCount, BooleanIndexStatementCount

Function IndexCompilerBooleanExpressions(ByRef FailureText As String) As Integer
    Dim As Integer CanCache = Schema27FactsComplete <> 0 AndAlso Schema27IndexNonce > 0 AndAlso _
        FblintSemanticAuthoritative <> 0 AndAlso FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0
    If CanCache AndAlso BooleanIndexOwner = Schema27IndexNonce AndAlso BooleanIndexRows = Schema27RowCount AndAlso _
       BooleanIndexExpressionCount = Schema27Count("E") AndAlso BooleanIndexStatementCount = Schema27Count("ST") Then
        For Slot As Long = 1 To BooleanIndexExpressionCount
            With BooleanIndexExpressions(Slot)
                Schema27Rows(.RowIndex).WorkCount = .WorkCount
                Schema27Rows(.RowIndex).WorkValue = .WorkValue
                Schema27Rows(.RowIndex).WorkOrdinal = .WorkOrdinal
            End With
        Next Slot
        For Slot As Long = 1 To BooleanIndexStatementCount
            With BooleanIndexStatements(Slot)
                Schema27Rows(.RowIndex).WorkValue = .WorkValue
            End With
        Next Slot
        FailureText = ""
        Return -1
    End If
    If BuildCompilerBooleanExpressions(FailureText) = 0 Then Return 0
    If CanCache = 0 Then Return -1
    Dim As LongInt ExpressionCount = Schema27Count("E"), StatementCount = Schema27Count("ST")
    Dim As LongInt ByteCount = (ExpressionCount + 1) * Sizeof(BooleanExpressionWork) + _
        (StatementCount + 1) * Sizeof(BooleanStatementWork)
    If ExpressionCount < 0 OrElse ExpressionCount > BOOLEAN_MODEL_EXPRESSION_LIMIT OrElse _
       StatementCount < 0 OrElse StatementCount > BOOLEAN_MODEL_STATEMENT_LIMIT OrElse ByteCount > BOOLEAN_INDEX_CACHE_BYTES Then Return -1
    BooleanIndexOwner = 0
    ReDim BooleanIndexExpressions(0 To ExpressionCount)
    ReDim BooleanIndexStatements(0 To StatementCount)
    Dim As LongInt RowIndex = Schema27First("E")
    Dim As Long Slot
    Do While RowIndex > 0
        Slot += 1
        With BooleanIndexExpressions(Slot)
            .RowIndex = RowIndex
            .WorkCount = Schema27Rows(RowIndex).WorkCount
            .WorkValue = Schema27Rows(RowIndex).WorkValue
            .WorkOrdinal = Schema27Rows(RowIndex).WorkOrdinal
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Slot = 0
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Slot += 1
        With BooleanIndexStatements(Slot)
            .RowIndex = RowIndex
            .WorkValue = Schema27Rows(RowIndex).WorkValue
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    BooleanIndexExpressionCount = ExpressionCount
    BooleanIndexStatementCount = StatementCount
    BooleanIndexRows = Schema27RowCount
    ' Publish only after both owned arrays contain the completed original pass.
    BooleanIndexOwner = Schema27IndexNonce
    Return -1
End Function

#EndIf
' end of fb_linter_boolean_model.bi
