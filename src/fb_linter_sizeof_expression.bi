' Project: fb-linter native size expression policy
' File: fb_linter_sizeof_expression.bi
' Purpose: Review compiler-selected size queries in their original context.
' Responsibilities: Numeric/query intent, pointer units and atomic physical sites.
' This file intentionally does NOT parse source expressions or rewrite sizes.
#Ifndef FB_LINTER_SIZEOF_EXPRESSION_BI
#Define FB_LINTER_SIZEOF_EXPRESSION_BI

Type SizeofPolicyQuery
    OperandRow As LongInt
    Dtype As LongInt
    SubtypeId As LongInt
    InputKind As Integer
    ByteSize As ULongInt
    Available As Integer
End Type

' All indexes belong to one synchronous rule pass and one accepted model.
' No AST pointers or source buffers survive publication or a reader reset.
Type SizeofPolicyContext
    Origins(Any) As LongInt
    NextOrigins(Any) As LongInt
    Queries(Any) As SizeofPolicyQuery
    Messages(Any) As UByte
    OperatorSites(Any) As UByte
    CallRows(Any) As LongInt
    ArgumentRightRows(Any) As LongInt
    WorkLeft As LongInt
End Type

' -------------------------------------------------------------------------
' Original operands and target type identities
' -------------------------------------------------------------------------

Private Function SizeofPolicyOriginal(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt) As LongInt
    Return ExpressionParsedResult(ExpressionRow, Context.Origins(), Context.NextOrigins(), Context.WorkLeft)
End Function

Private Function SizeofPolicyUngroup(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt) As LongInt
    For Depth As Integer = 0 To 128
        ExpressionRow = SizeofPolicyOriginal(Context, ExpressionRow)
        If ExpressionRow = 0 Then Return 0
        Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperationRow, 2) <> "group" Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", Schema27Value(OperationRow, 4))
    Next Depth
    Context.WorkLeft = -1: Return 0
End Function

Private Function SizeofPolicyQueryRow(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt) As LongInt
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow > 0 AndAlso Context.Queries(Schema27Number(ExpressionRow, 1)).Available Then Return ExpressionRow
    Return 0
End Function

Private Function SizeofPolicyLiteral(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt, _
    ByRef Value As ULongInt, ByRef Negative As Integer) As Integer
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow = 0 Then Return 0
    Dim As SemanticExpressionFact Fact
    Dim As SemanticNumericLiteral Literal
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionGetLiteral(Fact, Literal) = 0 OrElse Literal.Kind <> "integer" Then Return 0
    ' The matcher needs only zero and the 0x80000 threshold. Read the
    ' compiler's complete, suffix-free literal token and saturate above that
    ' threshold, without requiring an exported constant to fit 64 bits.
    ' These are literal bits, before a separately represented unary minus.
    If Literal.TextComplete = 0 Then Context.WorkLeft = -1: Return 0
    Dim As Integer Radix = 10, Position = 1
    Select Case Literal.Radix
    Case "hex": Radix = 16: Position = 3
    Case "octal": Radix = 8: Position = 3
    Case "binary": Radix = 2: Position = 3
    Case "decimal"
    Case Else: Context.WorkLeft = -1: Return 0
    End Select
    Dim As String TokenText = UCase(Literal.CanonicalText)
    If Len(TokenText) < Position Then Context.WorkLeft = -1: Return 0
    Value = 0: Negative = 0
    For Index As Integer = Position To Len(TokenText)
        Dim As Integer Digit = InStr("0123456789ABCDEF", Mid(TokenText, Index, 1)) - 1
        If Digit < 0 OrElse Digit >= Radix Then Context.WorkLeft = -1: Return 0
        If Value <= &H80000 Then
            Value = Value * CULngInt(Radix) + CULngInt(Digit)
            If Value > &H80000 Then Value = &H80001
        End If
    Next Index
    Return -1
End Function

Private Function SizeofPolicyZero(ByRef Context As SizeofPolicyContext, ByVal QueryRow As LongInt) As Integer
    If QueryRow = 0 OrElse Context.Queries(Schema27Number(QueryRow, 1)).InputKind <> 2 Then Return 0
    Dim As ULongInt Value
    Dim As Integer Negative
    Return SizeofPolicyLiteral(Context, Context.Queries(Schema27Number(QueryRow, 1)).OperandRow, Value, Negative) AndAlso Value = 0
End Function

Private Function SizeofPolicyTypeBytes(ByVal Dtype As LongInt, ByVal SubtypeId As LongInt, ByVal ModuleOrdinal As LongInt) As LongInt
    If Dtype < 0 Then Return 0
    If Dtype And &H1E0 Then Return Schema27Number(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 6)
    If SubtypeId > 0 Then Return Schema27Number(Schema27Find("T", LTrim(Str(SubtypeId))), 13)
    Return Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(Dtype And 31))), 4)
End Function

Private Function SizeofPolicySameType(ByRef LeftQuery As SizeofPolicyQuery, ByRef RightQuery As SizeofPolicyQuery) As Integer
    Return ((LeftQuery.Dtype And &H1FF) = (RightQuery.Dtype And &H1FF) AndAlso _
        LeftQuery.SubtypeId = RightQuery.SubtypeId AndAlso (LeftQuery.InputKind = 3) = (RightQuery.InputKind = 3))
End Function

Private Sub SizeofPolicyMark(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt, _
    ByVal MessageKind As Integer, ByVal OperatorSite As Integer = 0)
    If ExpressionRow < 1 OrElse Schema27Number(ExpressionRow, 1) > UBound(Context.Messages) Then Exit Sub
    If Context.Messages(Schema27Number(ExpressionRow, 1)) Then Exit Sub
    Context.Messages(Schema27Number(ExpressionRow, 1)) = CUByte(MessageKind)
    Context.OperatorSites(Schema27Number(ExpressionRow, 1)) = IIf(OperatorSite, 1, 0)
End Sub

' -------------------------------------------------------------------------
' Individual size-query policies
' -------------------------------------------------------------------------

Private Function SizeofPolicyConstant(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt) As Integer
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow = 0 Then Return 0
    Dim As ULongInt Value
    Dim As Integer Negative
    If SizeofPolicyLiteral(Context, ExpressionRow, Value, Negative) Then Return Value <> 0
    Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperationRow = 0 Then Return 0
    Dim As String Family = Schema27Value(OperationRow, 2)
    If Family <> "binary" AndAlso Family <> "unary" Then Return 0
    If SizeofPolicyLiteral(Context, Schema27Find("E", Schema27Value(OperationRow, 4)), Value, Negative) = 0 Then Return 0
    If Family = "unary" Then Return -1
    Return SizeofPolicyLiteral(Context, Schema27Find("E", Schema27Value(OperationRow, 5)), Value, Negative)
End Function

' The original checker limits descent to eight casts/unary/binary operators.
' Calls and indexes own their own computations and are not traversed here.
Private Function SizeofPolicyNested(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt, ByVal Depth As Integer) As Integer
    If Depth < 0 Then Return 0
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow = 0 Then Return 0
    If Context.Queries(Schema27Number(ExpressionRow, 1)).Available Then Return SizeofPolicyZero(Context, ExpressionRow) = 0
    Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String Family = Schema27Value(OperationRow, 2)
    If Schema20Choice(Family, "|cast|unary|binary|") = 0 Then Return 0
    If SizeofPolicyNested(Context, Schema27Find("E", Schema27Value(OperationRow, 4)), Depth - 1) Then Return -1
    If Family = "binary" Then Return SizeofPolicyNested(Context, Schema27Find("E", Schema27Value(OperationRow, 5)), Depth - 1)
    Return 0
End Function

Private Sub SizeofPolicyQueryChecks(ByRef Context As SizeofPolicyContext, ByVal QueryRow As LongInt)
    With Context.Queries(Schema27Number(QueryRow, 1))
        If .InputKind <> 2 Then Exit Sub
        Dim As LongInt OperandRow = SizeofPolicyUngroup(Context, .OperandRow)
        If OperandRow = 0 Then Exit Sub
        If SizeofPolicyNested(Context, OperandRow, 8) Then
            SizeofPolicyMark Context, QueryRow, 3
        ElseIf SizeofPolicyConstant(Context, OperandRow) Then
            SizeofPolicyMark Context, QueryRow, 2
        ElseIf .Dtype And &H1E0 Then
            ' Preserve native FBL428 advice for bound scalar pointer variables.
            ' Struct pointers additionally cover original expressions. Explicit
            ' dereference and a literal zero subscript retain upstream intent.
            Dim As String OperandIdentity = Schema27Value(OperandRow, 1)
            Dim As LongInt IndexRow
            If Schema27Find("K", "expression", OperandIdentity, "pointer-index-index") Then
                IndexRow = Schema27Find("E", ExpressionReceiptProperty(OperandIdentity, "pointer-index-index"))
            ElseIf Schema27Find("K", "expression", OperandIdentity, "array-subscript-rank") Then
                Dim As LongInt Rank = ExpressionReceiptNumber(OperandIdentity, "array-subscript-rank")
                If Rank > 0 Then IndexRow = Schema27Find("E", ExpressionReceiptProperty(OperandIdentity, "array-subscript-index:" + LTrim(Str(Rank - 1))))
            End If
            If IndexRow > 0 Then
                Dim As ULongInt IndexValue
                Dim As Integer IndexNegative
                If SizeofPolicyLiteral(Context, IndexRow, IndexValue, IndexNegative) AndAlso IndexValue = 0 Then Exit Sub
            ElseIf Schema27Value(OperandRow, 10) = "dereference" Then
                Exit Sub
            End If
            Dim As LongInt SymbolId = Schema27Number(OperandRow, 13)
            Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
            Dim As LongInt AddressInput = Schema27Find("E", ExpressionReceiptProperty(OperandIdentity, "pointer-address-operand"))
            If AddressInput > 0 Then AddressInput = SizeofPolicyUngroup(Context, AddressInput)
            Dim As Integer WholeArrayAddress = AddressInput > 0 AndAlso Schema27Number(AddressInput, 8) = 25
            ' The compiler's primitive table identifies records; their numeric
            ' datatype changes between compiler type ABIs.
            If WholeArrayAddress OrElse ((.Dtype And &H1E0) = &H20 AndAlso _
               Schema27PrimitiveName(.Dtype, Schema27Rows(QueryRow).ModuleOrdinal) = "type" AndAlso _
               .SubtypeId > 0) OrElse _
               (Schema27Number(OperandRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                (Schema27Number(SymbolRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                 Schema27Number(SymbolRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM)) Then SizeofPolicyMark Context, QueryRow, 1
        End If
    End With
End Sub

' -------------------------------------------------------------------------
' Arithmetic units and pointer scaling
' -------------------------------------------------------------------------

Private Function SizeofPolicyPointerDifference(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt, _
    ByRef PointeeDtype As LongInt, ByRef PointeeSubtype As LongInt) As Integer
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperationRow, 2) <> "binary" OrElse Schema27Value(OperationRow, 3) <> "subtract" Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperationRow, 4)), RightRow = Schema27Find("E", Schema27Value(OperationRow, 5))
    Dim As LongInt LeftType = Schema27Number(LeftRow, 12), RightType = Schema27Number(RightRow, 12)
    If LeftRow = 0 OrElse RightRow = 0 OrElse LeftType < 0 OrElse (LeftType And &H1E0) = 0 OrElse _
       (LeftType And &H1FF) <> (RightType And &H1FF) OrElse Schema27Number(LeftRow, 14) <> Schema27Number(RightRow, 14) Then Return 0
    PointeeDtype = (LeftType And &H1FF) - 32: PointeeSubtype = Schema27Number(LeftRow, 14)
    Return -1
End Function

Private Function SizeofPolicyOffsetRow(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt) As LongInt
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt OperationRow = Schema27Find("EX", IdentityText)
    If Schema27Value(OperationRow, 2) <> "cast" Then Return 0
    Dim As LongInt OperatorOrigin = Schema27Find("MR", "expression", IdentityText, "operator")
    If OperatorOrigin = 0 Then Return 0
    Dim As LongInt Dtype = Schema27Number(ExpressionRow, 12)
    If Dtype < 0 OrElse (Dtype And &H1E0) > 0 Then Return 0
    Dim As LongInt PrimitiveRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    If Schema27Value(PrimitiveRow, 3) <> "integer" Then Return 0
    Dim As LongInt InvocationRow = Schema27Find("MI", Schema27Value(OperatorOrigin, 3))
    Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(InvocationRow, 3))
    Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(DefinitionRow, 2))
    Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(DefinitionRow, 2))
    ' OFFSETOF is an RTL macro registered by the compiler, not a function.
    ' Its generated outer cast has integer type; nested pointer casts do
    ' not. Compiler provenance and the selected definition identity
    ' distinguish this language contract from a same-named user definition.
    If Schema20Choice(Schema27Value(DefinitionRow, 5), "|OFFSETOF|__OFFSETOF|") = 0 OrElse Schema27Value(DefinitionRow, 6) <> "tokens" OrElse _
       Schema27Number(DefinitionRow, 7) <> 2 OrElse Schema27Number(SymbolRow, 3) <> 5 OrElse _
       Schema27Value(TypeRow, 18) <> "compiler" Then Return 0
    Return ExpressionRow
End Function

Private Function SizeofPolicyScaleAtom(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt, ByVal ByteOffsets As Integer) As LongInt
    Dim As LongInt QueryRow = SizeofPolicyQueryRow(Context, ExpressionRow)
    If QueryRow = 0 AndAlso ByteOffsets Then QueryRow = SizeofPolicyOffsetRow(Context, ExpressionRow)
    Return QueryRow
End Function

Private Function SizeofPolicyScaledQuery(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt, _
    ByVal AllowDivision As Integer, ByVal ByteOffsets As Integer = 0) As LongInt
    Dim As LongInt QueryRow = SizeofPolicyScaleAtom(Context, ExpressionRow, ByteOffsets)
    If QueryRow > 0 Then Return QueryRow
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow = 0 Then Return 0
    Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperationRow, 2) <> "binary" Then Return 0
    Dim As String OperatorText = Schema27Value(OperationRow, 3)
    If OperatorText <> "multiply" AndAlso (AllowDivision = 0 OrElse Schema20Choice(OperatorText, "|divide|integer-divide|") = 0) Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperationRow, 4)), RightRow = Schema27Find("E", Schema27Value(OperationRow, 5))
    Dim As LongInt LeftQuery = SizeofPolicyScaleAtom(Context, LeftRow, ByteOffsets), RightQuery = SizeofPolicyScaleAtom(Context, RightRow, ByteOffsets)
    If (LeftQuery > 0) = (RightQuery > 0) Then Return 0
    Dim As LongInt OtherRow = IIf(LeftQuery, RightRow, LeftRow)
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(Schema27Number(OtherRow, 1), Fact) = 0 OrElse SemanticExpressionIsInteger(Fact) = 0 Then Return 0
    Return IIf(LeftQuery, LeftQuery, RightQuery)
End Function

Private Sub SizeofPolicyOperation(ByRef Context As SizeofPolicyContext, ByVal OperationRow As LongInt)
    If Schema27Value(OperationRow, 2) <> "binary" Then Exit Sub
    Dim As String OperatorText = Schema27Value(OperationRow, 3)
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperationRow, 1))
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Exit Sub
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperationRow, 4)), RightRow = Schema27Find("E", Schema27Value(OperationRow, 5))
    Dim As LongInt LeftQuery = SizeofPolicyQueryRow(Context, LeftRow), RightQuery = SizeofPolicyQueryRow(Context, RightRow)
    If Schema20Choice(OperatorText, "|divide|integer-divide|") AndAlso LeftQuery > 0 AndAlso RightQuery > 0 Then
        With Context.Queries(Schema27Number(LeftQuery, 1))
            Dim As ULongInt Denominator = Context.Queries(Schema27Number(RightQuery, 1)).ByteSize
            If Denominator > 0 AndAlso .ByteSize Mod Denominator <> 0 Then
                SizeofPolicyMark Context, ExpressionRow, 4, -1
            ElseIf .InputKind = 3 Then
                ' Unlike C, native SIZEOF(array) reports one element's bytes.
                ' Dividing it by an element size cannot recover the extent.
                SizeofPolicyMark Context, ExpressionRow, 10, -1
            ElseIf SizeofPolicySameType(Context.Queries(Schema27Number(LeftQuery, 1)), Context.Queries(Schema27Number(RightQuery, 1))) Then
                SizeofPolicyMark Context, ExpressionRow, 5, -1
            ElseIf (.Dtype And &H1E0) > 0 AndAlso _
                (((.Dtype And &H1FF) - 32 = (Context.Queries(Schema27Number(RightQuery, 1)).Dtype And &H1FF) AndAlso _
                  .SubtypeId = Context.Queries(Schema27Number(RightQuery, 1)).SubtypeId) OrElse (Context.Queries(Schema27Number(RightQuery, 1)).Dtype And &H1E0) > 0) Then
                SizeofPolicyMark Context, ExpressionRow, 6, -1
            End If
        End With
    ElseIf OperatorText = "multiply" Then
        If (LeftQuery > 0 AndAlso (RightQuery > 0 OrElse SizeofPolicyScaledQuery(Context, RightRow, 0) > 0)) OrElse _
           (RightQuery > 0 AndAlso SizeofPolicyScaledQuery(Context, LeftRow, 0) > 0) Then SizeofPolicyMark Context, ExpressionRow, 7, -1
    ElseIf Schema20Choice(OperatorText, "|less-than|less-or-equal|greater-than|greater-or-equal|") AndAlso (LeftQuery > 0 OrElse RightQuery > 0) Then
        Dim As ULongInt Value
        Dim As Integer Negative
        If SizeofPolicyLiteral(Context, IIf(LeftQuery, RightRow, LeftRow), Value, Negative) Then
            If Negative = 0 AndAlso (Value = 0 OrElse Value > &H80000) Then SizeofPolicyMark Context, ExpressionRow, 8, -1
        End If
    End If
    If Schema20Choice(OperatorText, "|add|subtract|") Then
        For Side As Integer = 0 To 1
            If Side = 1 AndAlso OperatorText = "subtract" Then Exit For
            Dim As LongInt PointerRow = IIf(Side = 0, LeftRow, RightRow), OffsetRow = IIf(Side = 0, RightRow, LeftRow)
            Dim As LongInt Dtype = Schema27Number(PointerRow, 12), SubtypeId = Schema27Number(PointerRow, 14)
            If PointerRow > 0 AndAlso Dtype >= 0 AndAlso (Dtype And &H1E0) > 0 Then
                Dim As LongInt QueryRow = SizeofPolicyScaledQuery(Context, OffsetRow, -1, -1)
                If QueryRow > 0 AndAlso SizeofPolicyTypeBytes((Dtype And &H1FF) - 32, SubtypeId, Schema27Rows(ExpressionRow).ModuleOrdinal) > 1 Then _
                    SizeofPolicyMark Context, ExpressionRow, IIf(Context.Queries(Schema27Number(QueryRow, 1)).Available, 9, 13), -1
            End If
        Next Side
    End If
    If Schema20Choice(OperatorText, "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|add|subtract|divide|integer-divide|") Then
        For Side As Integer = 0 To 1
            If Side = 1 AndAlso Schema20Choice(OperatorText, "|divide|integer-divide|") Then Exit For
            Dim As LongInt DifferenceRow = IIf(Side = 0, LeftRow, RightRow), SizeRow = IIf(Side = 0, RightRow, LeftRow)
            Dim As LongInt Dtype, SubtypeId
            If SizeofPolicyPointerDifference(Context, DifferenceRow, Dtype, SubtypeId) Then
                Dim As LongInt QueryRow = IIf(Schema20Choice(OperatorText, "|divide|integer-divide|"), _
                    SizeofPolicyQueryRow(Context, SizeRow), SizeofPolicyScaledQuery(Context, SizeRow, 0))
                If QueryRow > 0 AndAlso (Context.Queries(Schema27Number(QueryRow, 1)).Dtype And &H1FF) = Dtype AndAlso _
                   Context.Queries(Schema27Number(QueryRow, 1)).SubtypeId = SubtypeId Then SizeofPolicyMark Context, QueryRow, 11
            End If
        Next Side
    End If
End Sub

' -------------------------------------------------------------------------
' Loop predicates and native FOR limits
' -------------------------------------------------------------------------

Private Sub SizeofPolicyLoopPredicate(ByRef Context As SizeofPolicyContext, ByVal ExpressionRow As LongInt, ByVal Depth As Integer)
    If Depth > 128 Then Context.WorkLeft = -1: Exit Sub
    ExpressionRow = SizeofPolicyUngroup(Context, ExpressionRow)
    If ExpressionRow = 0 Then Exit Sub
    Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String Family = Schema27Value(OperationRow, 2)
    If Family = "cast" OrElse Family = "unary" Then
        SizeofPolicyLoopPredicate Context, Schema27Find("E", Schema27Value(OperationRow, 4)), Depth + 1
        Exit Sub
    End If
    If OperationRow = 0 AndAlso Schema27Number(ExpressionRow, 8) = 9 Then
        Dim As LongInt CallRow = Context.CallRows(Schema27Number(ExpressionRow, 1))
        If CallRow <= 0 Then Context.WorkLeft = -1: Exit Sub
        Dim As LongInt ArgumentRow = Context.ArgumentRightRows(Schema27Number(CallRow, 1))
        Do While ArgumentRow > 0 AndAlso Context.WorkLeft >= 0
            Context.WorkLeft -= 1
            Dim As String ArgumentIdentity = Schema27Value(ArgumentRow, 1)
            If Schema27Value(Schema27Find("K", "node", ArgumentIdentity, "default-argument"), 4) <> "1" Then
                Dim As LongInt InputRow = Schema27Find("K", "node", ArgumentIdentity, "call-argument-expression")
                If InputRow = 0 Then Context.WorkLeft = -1: Exit Sub
                SizeofPolicyLoopPredicate Context, Schema27Find("E", Schema27Value(InputRow, 4)), Depth + 1
            End If
            ArgumentRow = Context.ArgumentRightRows(Schema27Number(ArgumentRow, 1))
        Loop
        Exit Sub
    End If
    If Family <> "binary" Then Exit Sub
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperationRow, 4)), RightRow = Schema27Find("E", Schema27Value(OperationRow, 5))
    If Schema20Choice(Schema27Value(OperationRow, 3), "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|") Then
        For Side As Integer = 0 To 1
            Dim As LongInt QueryRow = SizeofPolicyQueryRow(Context, IIf(Side = 0, LeftRow, RightRow))
            If QueryRow > 0 AndAlso Context.Queries(Schema27Number(QueryRow, 1)).InputKind = 3 AndAlso Context.Queries(Schema27Number(QueryRow, 1)).ByteSize > 1 Then _
                SizeofPolicyMark Context, QueryRow, 12
        Next Side
    End If
    SizeofPolicyLoopPredicate Context, LeftRow, Depth + 1
    SizeofPolicyLoopPredicate Context, RightRow, Depth + 1
End Sub

Private Function SizeofPolicyMessage(ByVal Kind As Integer) As String
    Select Case Kind
    Case 1: Return "compiler SizeOf input is a pointer value; verify that the pointed-to object size was intended."
    Case 2: Return "SizeOf measures the type of this integer constant expression, not its value; review whether the value was intended."
    Case 3: Return "nested SizeOf measures the type of a size result; review whether the inner size was intended."
    Case 4: Return "SizeOf numerator is not a multiple of the denominator; review the size ratio."
    Case 5: Return "both SizeOf operands have the same type; the ratio does not compute an element count."
    Case 6: Return "SizeOf pointer storage is divided by pointee or pointer storage; this does not compute an object count."
    Case 7: Return "multiplying SizeOf by SizeOf multiplies two byte sizes; review the intended units."
    Case 8: Return "SizeOf is compared with zero or a constant above 524288; review whether a size or a value was intended."
    Case 9: Return "pointer arithmetic scales this SizeOf offset again by the pointee size; review whether an element offset was intended."
    Case 10: Return "FreeBASIC SizeOf(array) returns one element's bytes; this ratio cannot compute the array's element count."
    Case 11: Return "pointer subtraction already returns an element distance; SizeOf introduces an additional byte scale."
    Case 12: Return "FreeBASIC SizeOf(array) measures one element's bytes, not its element count; review the loop bound."
    Case 13: Return "pointer arithmetic scales this builtin OffsetOf byte offset again by the pointee size; review whether an element offset was intended."
    End Select
    Return ""
End Function

Sub RunSizeofExpressionPolicy(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL428", "type-safety") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: SizeOf policy requires complete current compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As String Capabilities(0 To 12) = {"size-query-inputs", "parsed-expression-origins", "parsed-numeric-literals", _
        "parsed-expression-input-coverage", "loop-condition-inputs", "parsed-compound-operators", "scalar-for-bound-inputs", _
        "parsed-pointer-indexes", "array-subscript-inputs", "parsed-macro-expressions", "macro-reference-origins", _
        "selected-call-argument-inputs", "parsed-pointer-addresses"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: SizeOf policy inputs are unavailable: " + Capabilities(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    ' Expressions and nodes use separate dense identity domains. Indexing
    ' their side tables by global schema row wastes memory on unrelated facts.
    ' NextOrigins remains row-indexed because it links relation rows.
    Dim As LongInt MaxExpressionId, MeasureRow = Schema27First("E")
    Do While MeasureRow > 0
        If Schema27Number(MeasureRow, 1) > MaxExpressionId Then _
            MaxExpressionId = Schema27Number(MeasureRow, 1)
        MeasureRow = Schema27Rows(MeasureRow).NextTag
    Loop
    ' Reserve space for the provenance cache and transient unevaluated flags,
    ' as well as the compact expression tables themselves.
    Dim As LongInt ScratchBytes = (CLngInt(Schema27RowCount) + 1) * 16 + _
        (CLngInt(MaxExpressionId) + 1) * (SizeOf(SizeofPolicyQuery) + 32) + _
        (CLngInt(UBound(ContractNodes)) + 1) * SizeOf(LongInt)
    If ScratchBytes > 192 * 1024 * 1024 Then
        RecordAnalysisFailure "fb-linter: SizeOf scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As SizeofPolicyContext Context
    Context.WorkLeft = 64000000
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), Context.Origins(), Context.NextOrigins(), Context.WorkLeft
    Erase Unevaluated
    ReDim Context.Queries(0 To MaxExpressionId): ReDim Context.Messages(0 To MaxExpressionId): ReDim Context.OperatorSites(0 To MaxExpressionId)
    ReDim Context.CallRows(0 To MaxExpressionId): ReDim Context.ArgumentRightRows(0 To UBound(ContractNodes))
    Dim As String FailureText
    ' Preserve source-call ancestry without interpreting the callee's body.
    ' Only original argument expressions participate. Default and generated
    ' arguments do not become written loop predicates.
    Dim As LongInt NodeRow = Schema27First("N")
    Do While NodeRow > 0 AndAlso Context.WorkLeft >= 0
        Context.WorkLeft -= 1
        If Schema27Number(NodeRow, 4) = 22 AndAlso Schema27Value(NodeRow, 3) = "right" Then
            Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(NodeRow, 2))
            If ParentRow > 0 Then Context.ArgumentRightRows(Schema27Number(ParentRow, 1)) = NodeRow
        End If
        NodeRow = Schema27Rows(NodeRow).NextTag
    Loop
    Dim As LongInt RelationRow = Schema27First("H")
    Do While RelationRow > 0 AndAlso Context.WorkLeft >= 0
        Context.WorkLeft -= 1
        If Schema27Value(RelationRow, 1) = "node" AndAlso Schema27Value(RelationRow, 3) = "expression" AndAlso _
           Schema27Value(RelationRow, 5) = "source-expression" Then
            NodeRow = Schema27Find("N", Schema27Value(RelationRow, 2))
            If Schema27Number(NodeRow, 4) = 9 Then
                Dim As LongInt ExpressionRow = SizeofPolicyOriginal(Context, Schema27Find("E", Schema27Value(RelationRow, 4)))
                If ExpressionRow > 0 AndAlso Schema27Number(ExpressionRow, 8) = 9 AndAlso _
                   Schema27Number(ExpressionRow, 12) = Schema27Number(NodeRow, 8) Then
                    If Context.CallRows(Schema27Number(ExpressionRow, 1)) <> 0 AndAlso Context.CallRows(Schema27Number(ExpressionRow, 1)) <> NodeRow Then
                        Context.CallRows(Schema27Number(ExpressionRow, 1)) = -1
                    Else
                        Context.CallRows(Schema27Number(ExpressionRow, 1)) = NodeRow
                    End If
                End If
            End If
        End If
        RelationRow = Schema27Rows(RelationRow).NextTag
    Loop
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Context.WorkLeft >= 0
        Context.WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "size-query-kind" AndAlso Schema27Value(RowIndex, 4) = "sizeof" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", IdentityText), 3))
            If ExpressionRow = 0 OrElse StatementRow = 0 OrElse Schema27ParsedExpressionInputs(StatementRow) = 0 OrElse _
               ExpressionReceiptSizeQuery(IdentityText, ExpressionRow) = 0 Then FailureText = "SizeOf query coverage is incomplete": Exit Do
            Dim As Integer Negative
            With Context.Queries(Schema27Number(ExpressionRow, 1))
                .OperandRow = Schema27Find("E", ExpressionReceiptProperty(IdentityText, "size-query-operand"))
                .Dtype = ExpressionReceiptNumber(IdentityText, "size-query-dtype")
                .SubtypeId = ExpressionReceiptNumber(IdentityText, "size-query-subtype")
                Select Case ExpressionReceiptProperty(IdentityText, "size-query-input")
                Case "type": .InputKind = 1
                Case "expression": .InputKind = 2
                Case "array": .InputKind = 3
                End Select
                If .InputKind = 0 OrElse (.InputKind <> 1 AndAlso .OperandRow = 0) OrElse _
                   NumericSemanticInteger(ExpressionRow, .ByteSize, Negative) = 0 OrElse Negative Then FailureText = "SizeOf result is inconsistent": Exit Do
                .Available = -1
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Context.WorkLeft >= 0
        Context.WorkLeft -= 1
        If Context.Queries(Schema27Number(RowIndex, 1)).Available Then SizeofPolicyQueryChecks Context, RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Context.WorkLeft >= 0
        Context.WorkLeft -= 1: SizeofPolicyOperation Context, RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Context.WorkLeft >= 0
        Context.WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" Then
            If Left(KeyText, Len("loop-condition-expression:")) = "loop-condition-expression:" Then
                SizeofPolicyLoopPredicate Context, Schema27Find("E", Schema27Value(RowIndex, 4)), 0
            ElseIf Left(KeyText, Len("for-limit-expression:")) = "for-limit-expression:" Then
                Dim As LongInt LimitRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                SizeofPolicyLoopPredicate Context, LimitRow, 0
                Dim As LongInt QueryRow = SizeofPolicyQueryRow(Context, LimitRow)
                If QueryRow > 0 AndAlso Context.Queries(Schema27Number(QueryRow, 1)).InputKind = 3 AndAlso Context.Queries(Schema27Number(QueryRow, 1)).ByteSize > 1 Then _
                    SizeofPolicyMark Context, QueryRow, 12
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, Context.WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As UByte MessageKinds()
    ReDim Pending(0 To 31): ReDim MessageKinds(0 To 31)
    Dim As LongInt PendingCount
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        Dim As LongInt ExpressionRow = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
        Context.WorkLeft -= 1
        If Len(FailureText) OrElse Context.WorkLeft < 0 Then Exit Do
        If Context.Messages(Schema27Number(ExpressionRow, 1)) = 0 Then Continue Do
        If PendingCount >= 100000 Then FailureText = "SizeOf finding limit exceeded": Exit Do
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            ReDim Preserve MessageKinds(0 To UBound(Pending))
        End If
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, Context.WorkLeft, Context.OperatorSites(Schema27Number(ExpressionRow, 1))) = 0 Then
            FailureText = "SizeOf physical origin is unavailable": Exit Do
        End If
        Dim As String SourceText
        If UnusedRoundingLocation(Origin.LocationRow, Pending(PendingCount), SourceText, SourceBytes(), Files(), FileCount, _
            Context.WorkLeft, FailureText) = 0 Then Exit Do
        MessageKinds(PendingCount) = Context.Messages(Schema27Number(ExpressionRow, 1)): PendingCount += 1
    Loop
    If Context.WorkLeft < 0 Then FailureText = "SizeOf traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan Context.WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, "FBL428", SizeofPolicyMessage(MessageKinds(Slot))) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: SizeOf publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL428", SizeofPolicyMessage(MessageKinds(Slot)), "type-safety"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_sizeof_expression.bi
