' Project: fb-linter
' File: fb_linter_conditional_iif_readability.bi
' Purpose: Prove arm exchange for the native FreeBASIC conditional expression.
' Responsibilities: Original operands, common types and selected-arm semantics.
' This file intentionally does NOT edit code, merge statement lifetimes or infer aliases.
#Ifndef FB_LINTER_CONDITIONAL_IIF_READABILITY_BI
#Define FB_LINTER_CONDITIONAL_IIF_READABILITY_BI

' The existing Rule24 module owns the scalar assignment predicate and remains
' unchanged. This additive module requires its helpers and the validated schema
' reader. Prepare once for EACH active model/query, including macro replay.
' Model processing is serial, as is the schema reader itself. Prepare releases
' the preceding query's tables; tables must never survive a model switch.
Const COMPLETE_IIF_MODULE_LIMIT As Integer = 4096
Const COMPLETE_IIF_PRIMITIVE_COUNT As Integer = 29
Const COMPLETE_IIF_PRIMITIVE_NAMES As String = "any|boolean|byte|ubyte|zstring|short|ushort|wstring|" + _
    "integer|uinteger|enum|long|ulong|longint|ulongint|single|double|string|fixed-string|" + _
    "va_list|type|namespace|function|fwdref|pointer|xmmword|ustring|integer128|uinteger128"

Type CompleteIifNativeType
    KindText As String
    NominalText As String
    PointerDepth As LongInt
    ReferenceFlag As LongInt
    Qualifiers As String
    StorageText As String
    MangleText As String
End Type

Type CompleteIifPrimitivePolicy
    HasLayout As Integer
    HasPolicy As Integer
    ClassText As String
    StorageText As String
    RemapText As String
    IntegerRank As LongInt
End Type

Private Dim Shared CompleteIifPolicies() As CompleteIifPrimitivePolicy
Private Dim Shared As LongInt CompleteIifModules
Private Dim Shared As Integer CompleteIifPrepared
Private Dim Shared As ULongInt CompleteIifEpoch
Private Dim Shared CompleteIifWrappers(0 To 4095) As String
Private Dim Shared As Integer CompleteIifWrapperCount

Private Function CompleteIifSpend(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If WorkLeft < 1 Then
        FailureText = "compiler IIf common-type work budget exceeded": Return 0
    End If
    WorkLeft -= 1
    Return -1
End Function

Private Function CompleteIifPrimitiveIndex(ByRef KindText As String) As Integer
    ' These are local name slots, never wire/native datatype numbers. Older
    ' SDK name helpers may predate wide integers; NT/Y wire IDs remain separate.
    Dim As Integer EntryStart = 1
    For Index As Integer = 0 To COMPLETE_IIF_PRIMITIVE_COUNT - 1
        Dim As Integer EntryEnd = InStr(EntryStart, COMPLETE_IIF_PRIMITIVE_NAMES, "|")
        If EntryEnd = 0 Then EntryEnd = Len(COMPLETE_IIF_PRIMITIVE_NAMES) + 1
        If KindText = Mid(COMPLETE_IIF_PRIMITIVE_NAMES, EntryStart, EntryEnd - EntryStart) Then Return Index
        EntryStart = EntryEnd + 1
    Next Index
    Return -1
End Function

' Y layouts and primitive-type-policy receipts come from the target compiler,
' not this process's pointer size or a guessed numeric promotion table. The
' policy records copy symbGetDatatypeInfo().intrank/remaptype. Their native
' integer entry is separate from QB's INTEGER keyword/default type policy.
Function CompleteIifPrepare(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    CompleteIifPrepared = 0
    For Index As Integer = 0 To CompleteIifWrapperCount - 1
        CompleteIifWrappers(Index) = ""
    Next Index
    CompleteIifWrapperCount = 0
    Erase CompleteIifPolicies
    CompleteIifModules = Schema27Count("M")
    If CompleteIifModules < 1 OrElse CompleteIifModules > COMPLETE_IIF_MODULE_LIMIT Then
        FailureText = "compiler IIf module budget exceeded": Return 0
    End If
    ReDim CompleteIifPolicies(0 To (CompleteIifModules + 1) * COMPLETE_IIF_PRIMITIVE_COUNT - 1)
    If LBound(CompleteIifPolicies) <> 0 OrElse _
       UBound(CompleteIifPolicies) <> (CompleteIifModules + 1) * COMPLETE_IIF_PRIMITIVE_COUNT - 1 OrElse _
       @CompleteIifPolicies(0) = 0 Then
        FailureText = "compiler IIf policy allocation failed": Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("Y")
    Do While RowIndex > 0
        If CompleteIifSpend(WorkLeft, FailureText) = 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        Dim As String NativeText = LCase(Schema27Value(RowIndex, 2))
        Dim As Integer NativeIndex = CompleteIifPrimitiveIndex(NativeText)
        If NativeIndex >= 0 Then
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > CompleteIifModules Then Return 0
            With CompleteIifPolicies(ModuleOrdinal * COMPLETE_IIF_PRIMITIVE_COUNT + NativeIndex)
                If .HasLayout Then FailureText = "duplicate compiler IIf primitive layout": Return 0
                .HasLayout = -1
                .ClassText = Schema27Value(RowIndex, 3): .StorageText = Schema27Value(RowIndex, 4)
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If CompleteIifSpend(WorkLeft, FailureText) = 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("primitive-type-policy:")) = "primitive-type-policy:" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > CompleteIifModules OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Number(OwnerRow, 11) <> 0 OrElse _
               FblintTsvFieldCount(Payload) <> 4 Then
                FailureText = "invalid compiler IIf primitive policy owner": Return 0
            End If
            Dim As String NativeText = LCase(FblintTsvField(Payload, 0))
            Dim As Integer NativeIndex = CompleteIifPrimitiveIndex(NativeText)
            If NativeIndex >= 0 Then
                Dim As LongInt RankValue
                Dim As LongInt LayoutRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), Mid(KeyText, Len("primitive-type-policy:") + 1))
                If LayoutRow = 0 OrElse LCase(Schema27Value(LayoutRow, 2)) <> NativeText OrElse _
                   FblintParseSemanticInteger(FblintTsvField(Payload, 1), RankValue) = 0 OrElse _
                   RankValue < -1 OrElse RankValue > 128 OrElse _
                   FblintTsvField(Payload, 1) <> LTrim(Str(RankValue)) Then
                    FailureText = "invalid compiler IIf primitive policy": Return 0
                End If
                With CompleteIifPolicies(ModuleOrdinal * COMPLETE_IIF_PRIMITIVE_COUNT + NativeIndex)
                    If .HasPolicy OrElse .HasLayout = 0 Then
                        FailureText = "duplicate or unowned compiler IIf primitive policy": Return 0
                    End If
                    .HasPolicy = -1: .IntegerRank = RankValue
                    .RemapText = LCase(FblintTsvField(Payload, 2))
                End With
            End If
        End If
        If Left(KeyText, Len("aggregate-flags:")) = "aggregate-flags:" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As String NamedBits = "," + FblintTsvField(Payload, 0) + ",", WrapperTag
            If InStr(NamedBits, ",zstring-wrapper,") Then WrapperTag += "z"
            If InStr(NamedBits, ",wstring-wrapper,") Then WrapperTag += "w"
            If Len(WrapperTag) Then
                Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
                ' Wire symbol class 10 is the compiler's STRUCT class.
                If Len(WrapperTag) <> 1 OrElse FblintTsvFieldCount(Payload) <> 2 OrElse _
                   FblintTsvField(Payload, 1) <> "0" OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
                   OwnerRow = 0 OrElse Schema27Number(OwnerRow, 3) <> 10 OrElse CompleteIifWrapperCount >= 4096 Then
                    FailureText = "invalid compiler IIf string-wrapper receipt": Return 0
                End If
                CompleteIifWrappers(CompleteIifWrapperCount) = LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)) + _
                    ":" + Schema27Value(RowIndex, 2) + ":" + WrapperTag
                CompleteIifWrapperCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    CompleteIifEpoch = Schema27Epoch
    CompleteIifPrepared = -1
    Return -1
End Function

Private Function CompleteIifReadType(ByVal ExpressionRow As LongInt, ByRef ValueType As CompleteIifNativeType, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If CompleteIifSpend(WorkLeft, FailureText) = 0 Then Return 0
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount Then
        FailureText = "compiler IIf operand is missing": Return 0
    End If
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    If TypeRow = 0 Then FailureText = "compiler IIf native type is missing": Return 0
    With ValueType
        .KindText = Schema27Value(TypeRow, 4): .NominalText = Schema27Value(TypeRow, 5)
        .PointerDepth = Schema27Number(TypeRow, 6): .ReferenceFlag = Schema27Number(TypeRow, 7)
        .Qualifiers = Schema27Value(TypeRow, 8): .StorageText = Schema27Value(TypeRow, 9)
        .MangleText = Schema27Value(TypeRow, 10)
    End With
    Return -1
End Function

Private Function CompleteIifEqual(ByRef FirstType As CompleteIifNativeType, ByRef SecondType As CompleteIifNativeType) As Integer
    Return FirstType.KindText = SecondType.KindText AndAlso FirstType.NominalText = SecondType.NominalText AndAlso _
        FirstType.PointerDepth = SecondType.PointerDepth AndAlso FirstType.ReferenceFlag = SecondType.ReferenceFlag AndAlso _
        FirstType.Qualifiers = SecondType.Qualifiers AndAlso FirstType.StorageText = SecondType.StorageText AndAlso _
        FirstType.MangleText = SecondType.MangleText
End Function

Private Function CompleteIifCanonical(ByVal ModuleOrdinal As LongInt, ByRef KindText As String, _
    ByRef ValueType As CompleteIifNativeType, ByRef FailureText As String) As Integer
    Dim As Integer NativeIndex = CompleteIifPrimitiveIndex(KindText)
    If CompleteIifPrepared = 0 OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > CompleteIifModules OrElse NativeIndex < 0 Then
        FailureText = "compiler IIf target layout is unavailable": Return 0
    End If
    With CompleteIifPolicies(ModuleOrdinal * COMPLETE_IIF_PRIMITIVE_COUNT + NativeIndex)
        If .HasLayout = 0 OrElse ((.ClassText = "integer" OrElse .ClassText = "float") AndAlso Len(.StorageText) = 0) Then
            FailureText = "compiler IIf target layout is missing": Return 0
        End If
        ValueType.KindText = KindText: ValueType.StorageText = .StorageText
    End With
    ValueType.NominalText = "0": ValueType.PointerDepth = 0: ValueType.ReferenceFlag = 0
    ValueType.Qualifiers = "0": ValueType.MangleText = ""
    Return -1
End Function

Private Function CompleteIifStringKind(ByRef KindText As String) As Integer
    Return Schema20Choice(KindText, "|string|ustring|fixed-string|zstring|") <> 0
End Function

Private Function CompleteIifNumericKind(ByRef KindText As String) As Integer
    Return Schema20Choice(KindText, "|boolean|byte|ubyte|short|ushort|long|ulong|integer|uinteger|longint|ulongint|integer128|uinteger128|single|double|") <> 0
End Function

' This follows ast-node-iif.bas:hCheckTypes and symb-data.bas:typeMax.
' In particular, typeMax's equal-base-type route retains the left mangling
' modifier. We must not mistake equal sizes for an order-independent type.
Private Function CompleteIifCommonType(ByVal ModuleOrdinal As LongInt, _
    ByRef FirstType As CompleteIifNativeType, ByRef SecondType As CompleteIifNativeType, _
    ByRef ResultType As CompleteIifNativeType, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If CompleteIifSpend(WorkLeft, FailureText) = 0 Then Return 0
    Dim As CompleteIifNativeType LeftType = FirstType, RightType = SecondType
    Dim As String CanonicalText
    If LeftType.PointerDepth > 0 OrElse RightType.PointerDepth > 0 Then
        If LeftType.PointerDepth > 0 AndAlso RightType.PointerDepth > 0 Then
            If LeftType.KindText <> RightType.KindText OrElse LeftType.NominalText <> RightType.NominalText OrElse _
               LeftType.PointerDepth <> RightType.PointerDepth Then Return 0
            ResultType = LeftType
        Else
            Dim As CompleteIifNativeType OtherType
            If LeftType.PointerDepth > 0 Then
                ResultType = LeftType: OtherType = RightType
            Else
                ResultType = RightType: OtherType = LeftType
            End If
            If CompleteIifNumericKind(OtherType.KindText) = 0 AndAlso OtherType.KindText <> "enum" Then Return 0
            If OtherType.KindText = "single" OrElse OtherType.KindText = "double" Then Return 0
        End If
    ElseIf CompleteIifStringKind(LeftType.KindText) AndAlso CompleteIifStringKind(RightType.KindText) Then
        CanonicalText = "string"
        If LeftType.KindText = "ustring" OrElse RightType.KindText = "ustring" Then CanonicalText = "ustring"
        If CompleteIifCanonical(ModuleOrdinal, CanonicalText, ResultType, FailureText) = 0 Then Return 0
    ElseIf LeftType.KindText = "wstring" AndAlso RightType.KindText = "wstring" Then
        CanonicalText = "wstring"
        If CompleteIifCanonical(ModuleOrdinal, CanonicalText, ResultType, FailureText) = 0 Then Return 0
    ElseIf LeftType.KindText = "type" AndAlso RightType.KindText = "type" Then
        If LeftType.NominalText = "0" OrElse LeftType.NominalText <> RightType.NominalText Then Return 0
        ResultType = LeftType: ResultType.ReferenceFlag = 0: ResultType.MangleText = ""
    ElseIf (LeftType.KindText = "type" AndAlso (RightType.KindText = "zstring" OrElse RightType.KindText = "wstring")) OrElse _
           (RightType.KindText = "type" AndAlso (LeftType.KindText = "zstring" OrElse LeftType.KindText = "wstring")) Then
        ' Require the named native wrapper flag, not a guessed conversion from
        ' a type name or merely the existence of an accepted pair. Both routes apply
        ' the same string conversion to the SAME UDT expression. No new cast,
        ' lookup or copied expression is proposed by the arm exchange.
        CanonicalText = "string"
        If LeftType.KindText = "wstring" OrElse RightType.KindText = "wstring" Then CanonicalText = "wstring"
        Dim As String NominalText = LeftType.NominalText, WrapperTag = "z"
        If RightType.KindText = "type" Then NominalText = RightType.NominalText
        If CanonicalText = "wstring" Then WrapperTag = "w"
        Dim As String WrapperKey = LTrim(Str(ModuleOrdinal)) + ":" + NominalText + ":" + WrapperTag
        Dim As Integer FoundWrapper
        For Index As Integer = 0 To CompleteIifWrapperCount - 1
            If CompleteIifWrappers(Index) = WrapperKey Then FoundWrapper = -1: Exit For
        Next Index
        If FoundWrapper = 0 Then FailureText = "compiler IIf native string-wrapper receipt is missing": Return 0
        If CompleteIifCanonical(ModuleOrdinal, CanonicalText, ResultType, FailureText) = 0 Then Return 0
    Else
        If LeftType.KindText = "enum" AndAlso RightType.KindText = "enum" Then
            If LeftType.NominalText = RightType.NominalText Then
                ResultType = LeftType: ResultType.ReferenceFlag = 0: ResultType.MangleText = ""
                GoTo MergeQualifiers
            End If
            CanonicalText = "integer"
            If CompleteIifCanonical(ModuleOrdinal, CanonicalText, ResultType, FailureText) = 0 Then Return 0
            GoTo MergeQualifiers
        End If
        If LeftType.KindText = "enum" Then
            CanonicalText = "integer"
            If CompleteIifCanonical(ModuleOrdinal, CanonicalText, LeftType, FailureText) = 0 Then Return 0
        End If
        If RightType.KindText = "enum" Then
            CanonicalText = "integer"
            If CompleteIifCanonical(ModuleOrdinal, CanonicalText, RightType, FailureText) = 0 Then Return 0
        End If
        If CompleteIifNumericKind(LeftType.KindText) = 0 OrElse CompleteIifNumericKind(RightType.KindText) = 0 Then Return 0
        If LeftType.KindText = RightType.KindText AndAlso LeftType.NominalText = RightType.NominalText Then
            ResultType = LeftType
        Else
            Dim As Integer LeftIndex = CompleteIifPrimitiveIndex(LeftType.KindText)
            Dim As Integer RightIndex = CompleteIifPrimitiveIndex(RightType.KindText)
            If CompleteIifPrepared = 0 OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > CompleteIifModules Then
                FailureText = "compiler IIf target policies are not prepared": Return 0
            End If
            Dim As CompleteIifPrimitivePolicy LeftPolicy = CompleteIifPolicies(ModuleOrdinal * COMPLETE_IIF_PRIMITIVE_COUNT + LeftIndex)
            Dim As CompleteIifPrimitivePolicy RightPolicy = CompleteIifPolicies(ModuleOrdinal * COMPLETE_IIF_PRIMITIVE_COUNT + RightIndex)
            If LeftPolicy.HasPolicy = 0 OrElse RightPolicy.HasPolicy = 0 Then
                FailureText = "compiler IIf primitive-type-policy receipts are missing": Return 0
            End If
            Dim As Integer LeftRemap = CompleteIifPrimitiveIndex(LeftPolicy.RemapText)
            Dim As Integer RightRemap = CompleteIifPrimitiveIndex(RightPolicy.RemapText)
            If LeftRemap < 0 OrElse RightRemap < 0 Then
                FailureText = "compiler IIf remapped primitive is unavailable": Return 0
            End If
            Dim As CompleteIifPrimitivePolicy LeftRemapPolicy = CompleteIifPolicies(ModuleOrdinal * COMPLETE_IIF_PRIMITIVE_COUNT + LeftRemap)
            Dim As CompleteIifPrimitivePolicy RightRemapPolicy = CompleteIifPolicies(ModuleOrdinal * COMPLETE_IIF_PRIMITIVE_COUNT + RightRemap)
            If LeftRemapPolicy.HasPolicy = 0 OrElse RightRemapPolicy.HasPolicy = 0 Then
                FailureText = "compiler IIf remapped rank receipt is missing": Return 0
            End If
            If LeftPolicy.RemapText = RightPolicy.RemapText Then
                CanonicalText = LeftPolicy.RemapText
                If CompleteIifCanonical(ModuleOrdinal, CanonicalText, ResultType, FailureText) = 0 Then Return 0
            ElseIf LeftRemapPolicy.ClassText = "integer" AndAlso RightRemapPolicy.ClassText = "integer" Then
                If LeftRemapPolicy.IntegerRank < 0 OrElse RightRemapPolicy.IntegerRank < 0 Then
                    FailureText = "compiler IIf integer rank is unavailable": Return 0
                End If
                If LeftRemapPolicy.IntegerRank > RightRemapPolicy.IntegerRank Then ResultType = LeftType Else ResultType = RightType
            ElseIf LeftPolicy.RemapText = "double" OrElse RightPolicy.RemapText = "double" Then
                If LeftPolicy.RemapText = "double" Then ResultType = LeftType Else ResultType = RightType
            ElseIf LeftPolicy.RemapText = "single" OrElse RightPolicy.RemapText = "single" Then
                If LeftPolicy.RemapText = "single" Then ResultType = LeftType Else ResultType = RightType
            Else
                FailureText = "compiler IIf numeric remap policy is unsupported": Return 0
            End If
        End If
    End If
MergeQualifiers:
    ResultType.Qualifiers = ""
    For Level As LongInt = 1 To ResultType.PointerDepth + 1
        Dim As String LeftBit = Mid(FirstType.Qualifiers, Level, 1), RightBit = Mid(SecondType.Qualifiers, Level, 1)
        If LeftBit = "1" OrElse RightBit = "1" Then ResultType.Qualifiers += "1" Else ResultType.Qualifiers += "0"
    Next Level
    Return -1
End Function

Function ConditionalReadabilityCompleteIIf(ByVal ExpressionRow As LongInt, ByVal ConditionRow As LongInt, _
    ByVal TrueRow As LongInt, ByVal FalseRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If CompleteIifPrepared = 0 OrElse CompleteIifEpoch <> Schema27Epoch Then
        FailureText = "compiler IIf policies belong to another model epoch": Return 0
    End If
    If CompleteIifSpend(WorkLeft, FailureText) = 0 Then Return 0
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount OrElse _
       ConditionRow < 1 OrElse ConditionRow > Schema27RowCount OrElse _
       TrueRow < 1 OrElse TrueRow > Schema27RowCount OrElse FalseRow < 1 OrElse FalseRow > Schema27RowCount Then
        FailureText = "compiler IIf original operand is missing": Return 0
    End If
    Dim As LongInt InputRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
    Dim As String OriginalInputs = Schema27Value(InputRow, 4)
    If InputRow = 0 OrElse FblintTsvFieldCount(OriginalInputs) <> 3 OrElse _
       FblintTsvField(OriginalInputs, 0) <> Schema27Value(ConditionRow, 1) OrElse _
       FblintTsvField(OriginalInputs, 1) <> Schema27Value(TrueRow, 1) OrElse _
       FblintTsvField(OriginalInputs, 2) <> Schema27Value(FalseRow, 1) Then
        FailureText = "compiler IIf operands differ from the original tuple": Return 0
    End If
    ' A single canonical negation changes branch choice, not operand evaluation.
    ' Integer bitwise Not and selected user-defined Not are not logical inverses.
    Dim As LongInt OriginalCondition = ConditionalReadabilityUngroup(ConditionRow, WorkLeft, FailureText)
    If OriginalCondition = 0 Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(OriginalCondition, 1))
    If Schema27Value(OperandRow, 2) <> "unary" OrElse Schema27Value(OperandRow, 3) <> "not" Then Return 0
    ' Constant folding retains the parser-owned unary receipt, but the
    ' resulting constant has no selected operator classification. The
    ' Boolean operand check below still excludes integer and overloaded Not.
    If Schema27Value(OriginalCondition, 11) <> "builtin" Then
        If Schema27Value(OriginalCondition, 11) <> "none" OrElse _
           Schema27Number(OriginalCondition, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
           BooleanExpressionIsConstant(OriginalCondition) = 0 Then Return 0
    End If
    Dim As LongInt PositiveRow = ConditionalReadabilityUngroup(Schema27Find("E", Schema27Value(OperandRow, 4)), WorkLeft, FailureText)
    If PositiveRow = 0 Then Return 0
    Dim As CompleteIifNativeType PositiveType, OriginalType, TrueType, FalseType, ForwardType, ReverseType
    If CompleteIifReadType(PositiveRow, PositiveType, WorkLeft, FailureText) = 0 Then Return 0
    If PositiveType.PointerDepth <> 0 Then Return 0
    If PositiveType.KindText <> "boolean" Then
        OperandRow = Schema27Find("EX", Schema27Value(PositiveRow, 1))
        Dim As String RelationText = Schema27Value(OperandRow, 3)
        If Schema27Value(PositiveRow, 11) <> "builtin" OrElse Schema27Value(OperandRow, 2) <> "binary" OrElse _
           BooleanModelRelation(RelationText) = 0 Then Return 0
    End If
    If CompleteIifReadType(ExpressionRow, OriginalType, WorkLeft, FailureText) = 0 OrElse _
       CompleteIifReadType(TrueRow, TrueType, WorkLeft, FailureText) = 0 OrElse _
       CompleteIifReadType(FalseRow, FalseType, WorkLeft, FailureText) = 0 Then Return 0
    ' Native constant folding bypasses hCheckTypes altogether. Never require
    ' a dead arm to have the selected arm's type, or merge its qualifiers.
    If BooleanExpressionIsConstant(OriginalCondition) Then
        Dim As LongInt ConstantRow = Schema27Find("C", "expression", Schema27Value(OriginalCondition, 1))
        If ConstantRow = 0 Then FailureText = "compiler IIf constant receipt is missing": Return 0
        If Schema20Choice(Schema27Value(ConstantRow, 3), "|signed|unsigned|") = 0 Then
            FailureText = "compiler IIf Boolean constant atom is invalid": Return 0
        End If
        Dim As String ConstantText = Schema27Value(ConstantRow, 4)
        If ConstantText = "0" OrElse ConstantText = "-0" Then
            Return CompleteIifEqual(OriginalType, FalseType)
        ElseIf ConstantText = "-1" OrElse ConstantText = "1" Then
            Return CompleteIifEqual(OriginalType, TrueType)
        End If
        FailureText = "compiler IIf canonical constant has another value": Return 0
    End If
    Dim As LongInt ModuleOrdinal = Schema27Rows(ExpressionRow).ModuleOrdinal
    If Schema27Rows(TrueRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(FalseRow).ModuleOrdinal <> ModuleOrdinal Then
        FailureText = "compiler IIf operand module differs": Return 0
    End If
    If CompleteIifCommonType(ModuleOrdinal, TrueType, FalseType, ForwardType, WorkLeft, FailureText) = 0 OrElse _
       CompleteIifCommonType(ModuleOrdinal, FalseType, TrueType, ReverseType, WorkLeft, FailureText) = 0 Then Return 0
    If CompleteIifEqual(ForwardType, ReverseType) = 0 OrElse CompleteIifEqual(OriginalType, ForwardType) = 0 Then Return 0
    ' astNewIIF constructs one result temporary of this common type. It keeps
    ' each arm's conversions/constructors and cleanup cookie on THAT arm, and
    ' flushes its destructors only after assigning the selected result. Swapping
    ' the condition and complete arms preserves that path, including UDT copy
    ' construction, string/fake-wstring storage and statement-end destruction.
    ' No statement is moved into/out of this IIf, unlike the SIM108 proposal.
    Return -1
End Function

#EndIf
' end of fb_linter_conditional_iif_readability.bi
