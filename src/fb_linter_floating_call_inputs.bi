' Project: fb-linter floating C math inputs
' File: fb_linter_floating_call_inputs.bi
' Purpose: Adapt selected C math calls to the floating expression policies.
' Responsibilities: Native signatures, argument identities and exact converted values.
' This file intentionally does NOT identify APIs by BASIC spelling or invent effects.
#Ifndef FB_LINTER_FLOATING_CALL_INPUTS_BI
#Define FB_LINTER_FLOATING_CALL_INPUTS_BI

Enum FloatingCallKind
    FLOAT_CALL_NONE
    FLOAT_CALL_EXP
    FLOAT_CALL_LOG
    FLOAT_CALL_LOG2
    FLOAT_CALL_LOG10
    FLOAT_CALL_SQRT
    FLOAT_CALL_POW
    FLOAT_CALL_FMA
End Enum

Type FloatingAccuracyContext
    Values As RepeatedValueContext
    Calls As SemanticCallIndex
    ExpressionCalls(Any) As LongInt
    CallKinds(Any) As UByte
    CallWidths(Any) As UByte
    SourceBodies(0 To FLOAT_CALL_FMA) As UByte
End Type

Type FloatingAccuracyCall
    Result As SemanticExpressionFact
    Inputs(0 To 2) As SemanticExpressionFact
    SelectedRows(0 To 2) As LongInt
    Kind As Integer
    FloatWidth As Integer
End Type

Private Function FloatingCallSpec(ByRef AliasText As String, ByRef FloatWidth As Integer, ByRef Arity As Integer) As Integer
    FloatWidth = 64: Arity = 1
    Dim As String BaseName = AliasText
    If Right(BaseName, 1) = "f" Then FloatWidth = 32: BaseName = Left(BaseName, Len(BaseName) - 1)
    Select Case BaseName
    Case "exp": Return FLOAT_CALL_EXP
    Case "log": Return FLOAT_CALL_LOG
    Case "log2": Return FLOAT_CALL_LOG2
    Case "log10": Return FLOAT_CALL_LOG10
    Case "sqrt": Return FLOAT_CALL_SQRT
    Case "pow": Arity = 2: Return FLOAT_CALL_POW
    Case "fma": Arity = 3: Return FLOAT_CALL_FMA
    End Select
    Return FLOAT_CALL_NONE
End Function

Private Function FloatingCallType(ByVal RowIndex As LongInt, ByVal FloatWidth As Integer) As Integer
    Return (RowIndex > 0 AndAlso Schema27Number(RowIndex, 5) = 0 AndAlso _
        Schema27Number(RowIndex, 6) = 0 AndAlso Schema27Number(RowIndex, 9) * 8 = FloatWidth AndAlso _
        Schema27Value(RowIndex, 4) = IIf(FloatWidth = 32, "single", "double"))
End Function

Private Function FloatingCallSignature(ByVal ProcedureId As LongInt, ByVal FloatWidth As Integer, ByVal Arity As Integer, _
    ByRef FailureText As String) As Integer
    Dim As String SymbolText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", SymbolText)
    If ProcedureRow = 0 Then FailureText = "floating C math signature is unavailable": Return 0
    If Schema27Value(ProcedureRow, 2) <> "function" OrElse Schema27Number(ProcedureRow, 4) <> Arity OrElse _
       Schema27Number(ProcedureRow, 6) <> 0 OrElse Schema27Find("G", SymbolText, "-1") > 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "symbol", SymbolText, "value")
    If TypeRow = 0 Then FailureText = "floating C math result type is unavailable": Return 0
    If FloatingCallType(TypeRow, FloatWidth) = 0 Then Return 0
    For Ordinal As Integer = 0 To Arity - 1
        Dim As LongInt FormalRow = Schema27Find("G", SymbolText, LTrim(Str(Ordinal)))
        If FormalRow = 0 Then FailureText = "floating C math formal is unavailable": Return 0
        If Schema27Value(FormalRow, 4) <> "byval" Then Return 0
        TypeRow = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
        If TypeRow = 0 Then FailureText = "floating C math formal type is unavailable": Return 0
        If FloatingCallType(TypeRow, FloatWidth) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function FloatingCallIndexBuild(ByRef Context As FloatingAccuracyContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If SemanticCallIndexBuild(Context.Calls, WorkLeft, FailureText) = 0 Then Return 0
    ReDim Context.ExpressionCalls(0 To Schema27RowCount)
    ReDim Context.CallKinds(0 To Context.Calls.NodeCount)
    ReDim Context.CallWidths(0 To Context.Calls.NodeCount)
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        If SemanticValueSpendWork(WorkLeft, "floating C math body budget exceeded", FailureText) = 0 Then Return 0
        Dim As String SymbolText = Schema27Value(BodyRow, 1)
        Dim As String AliasText = Schema27Value(Schema27Find("T", SymbolText), 15)
        Dim As Integer FloatWidth, Arity, Kind = FloatingCallSpec(AliasText, FloatWidth, Arity)
        If Kind Then
            Dim As LongInt SignatureRow = Schema27Find("F", SymbolText)
            Dim As String Convention = Schema27Value(SignatureRow, 3)
            Dim As String Linkage = Schema27Value(Schema27Find("K", "symbol", SymbolText, "procedure-linkage"), 4)
            Dim As String Target = Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(BodyRow).ModuleOrdinal))), 2)
            If Schema20Choice(Linkage, "|c|basic|") AndAlso _
               (Convention = "cdecl" OrElse (Convention = "stdcall" AndAlso Target = "win64")) Then Context.SourceBodies(Kind) = 1
        End If
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    For Slot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "floating C math index budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt NodeRow = Context.Calls.Nodes(Slot).RowIndex
        If Schema27Number(NodeRow, 4) <> 9 Then Continue For
        Dim As String SymbolText = Schema27Value(NodeRow, 9)
        Dim As String AliasText = Schema27Value(Schema27Find("T", SymbolText), 15)
        Dim As Integer FloatWidth, Arity, Kind = FloatingCallSpec(AliasText, FloatWidth, Arity)
        If Kind = 0 OrElse Context.SourceBodies(Kind) Then Continue For
        If Schema27Find("K", "symbol", SymbolText, "procedure-linkage") = 0 OrElse _
           Schema27Find("K", "node", Schema27Value(NodeRow, 1), "call-kind") = 0 Then
            FailureText = "floating C math linkage or call kind is unavailable": Return 0
        End If
        Dim As String ExternalAlias = SemanticCallExternalAlias(Context.Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If ExternalAlias <> AliasText Then Continue For
        If FloatingCallSignature(Schema27Number(NodeRow, 9), FloatWidth, Arity, FailureText) = 0 Then
            If Len(FailureText) Then Return 0
            Continue For
        End If
        If Context.Calls.Nodes(Slot).SourceAmbiguous Then FailureText = "floating C math call origin is ambiguous": Return 0
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(Context.Calls.Nodes(Slot).ExpressionId)))
        ' A lowered runtime helper for a BASIC intrinsic is not another source
        ' call. The native projection gives it no independent call expression.
        If ExpressionRow = 0 Then Continue For
        If Context.ExpressionCalls(ExpressionRow) Then FailureText = "floating C math call identity is duplicated": Return 0
        Context.ExpressionCalls(ExpressionRow) = Slot
        Context.CallKinds(Slot) = CUByte(Kind): Context.CallWidths(Slot) = CUByte(FloatWidth)
    Next Slot
    Return -1
End Function

Private Function FloatingCallRead(ByRef Fact As SemanticExpressionFact, ByRef Context As FloatingAccuracyContext, _
    ByRef Result As FloatingAccuracyCall, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticExpressionLive(Fact) = 0 OrElse Fact.RowIndex < 1 OrElse Fact.RowIndex > UBound(Context.ExpressionCalls) Then Return 0
    Dim As LongInt Slot = Context.ExpressionCalls(Fact.RowIndex)
    If Slot = 0 Then Return 0
    Result.Kind = Context.CallKinds(Slot): Result.FloatWidth = Context.CallWidths(Slot): Result.Result = Fact
    If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 OrElse _
       Fact.Primitive <> IIf(Result.FloatWidth = 32, "single", "double") Then
        FailureText = "floating C math result disagrees with its signature": Return 0
    End If
    Dim As Integer Arity = 1
    If Result.Kind = FLOAT_CALL_POW Then Arity = 2
    If Result.Kind = FLOAT_CALL_FMA Then Arity = 3
    For Ordinal As Integer = 0 To Arity - 1
        Dim As LongInt ArgumentSlot
        If SemanticCallSelectedArgument(Context.Calls, Slot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
        Dim As LongInt ArgumentRow = Context.Calls.Nodes(ArgumentSlot).RowIndex
        Dim As String DefaultMode = Schema27Property(Schema27Value(ArgumentRow, 1), "default-argument")
        If DefaultMode = "1" Then Return 0
        If DefaultMode <> "0" Then FailureText = "floating C math argument origin is unavailable": Return 0
        If SemanticCallArgumentInput(Schema27Number(ArgumentRow, 1), Result.Inputs(Ordinal)) = 0 Then
            FailureText = "floating C math source argument is unavailable": Return 0
        End If
        Dim As LongInt SelectedRow = Context.Calls.Nodes(Context.Calls.Nodes(ArgumentSlot).LeftSlot).RowIndex
        Dim As ConversionNumericType SelectedType
        If NumericSemanticType(Schema27Number(SelectedRow, 8), Schema27Number(SelectedRow, 10), _
           SelectedType, Schema27Rows(SelectedRow).ModuleOrdinal) = 0 OrElse SelectedType.IsFloating = 0 OrElse _
           SelectedType.BitWidth <> Result.FloatWidth Then
            FailureText = "floating C math selected input disagrees with its formal": Return 0
        End If
        Result.SelectedRows(Ordinal) = SelectedRow
    Next Ordinal
    Return -1
End Function

Private Sub FloatingCallSingleBits(ByRef Bits As ULongInt)
    ' The frontend keeps a binary64 accumulator for folded Single constants.
    ' The C backend emits those values with a float suffix. Apply its IEEE
    ' round-to-nearest, ties-to-even conversion without depending on the
    ' linter process's floating environment. Return the exact binary64
    ' expansion of the resulting binary32 value, including signed zero.
    Dim As ULongInt SignBit = Bits And &H8000000000000000ULL
    Dim As Integer Exponent = CInt((Bits Shr 52) And &H7FFULL)
    If Exponent = &H7FF Then Exit Sub
    If Exponent = 0 Then Bits = SignBit: Exit Sub
    Exponent -= 1023
    If Exponent > 127 Then Bits = SignBit Or &H7FF0000000000000ULL: Exit Sub
    If Exponent < -150 Then Bits = SignBit: Exit Sub
    Dim As ULongInt Mantissa = (Bits And &HFFFFFFFFFFFFFULL) Or &H10000000000000ULL
    ' A normal binary32 significand has 24 bits versus binary64's 53.
    ' Subnormals instead align directly to binary32's fixed 2^-149 unit.
    Dim As Integer ShiftCount = 29
    If Exponent < -126 Then ShiftCount = -Exponent - 97
    Dim As ULongInt Rounded = Mantissa Shr ShiftCount
    Dim As ULongInt RemainderBits = Mantissa And ((1ULL Shl ShiftCount) - 1ULL)
    Dim As ULongInt Halfway = 1ULL Shl (ShiftCount - 1)
    If RemainderBits > Halfway OrElse (RemainderBits = Halfway AndAlso (Rounded And 1ULL)) Then Rounded += 1ULL
    If Rounded = 0 Then Bits = SignBit: Exit Sub
    If Exponent >= -126 Then
        If Rounded = &H1000000ULL Then Rounded Shr= 1: Exponent += 1
        If Exponent > 127 Then Bits = SignBit Or &H7FF0000000000000ULL: Exit Sub
        Bits = SignBit Or (CULngInt(Exponent + 1023) Shl 52) Or ((Rounded And &H7FFFFFULL) Shl 29)
    Else
        Dim As Integer LeadingBit = 23
        Do While (Rounded And (1ULL Shl LeadingBit)) = 0
            LeadingBit -= 1
        Loop
        Bits = SignBit Or (CULngInt(LeadingBit - 149 + 1023) Shl 52) Or _
            ((Rounded - (1ULL Shl LeadingBit)) Shl (52 - LeadingBit))
    End If
End Sub

Private Function FloatingCallConstant(ByRef CallFact As FloatingAccuracyCall, ByVal Ordinal As Integer, _
    ByRef Bits As ULongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SelectedRow = CallFact.SelectedRows(Ordinal)
    If Schema27Number(SelectedRow, 4) <> 16 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "node", Schema27Value(SelectedRow, 1))
    If Schema27Value(ValueRow, 3) <> "float64-bits" OrElse _
       ConversionFloatBits(Schema27Value(ValueRow, 4), Bits) = 0 Then
        FailureText = "floating C math selected constant is unavailable": Return 0
    End If
    If CallFact.FloatWidth = 32 Then FloatingCallSingleBits Bits
    Return ((Bits And &H7FF0000000000000ULL) <> &H7FF0000000000000ULL)
End Function

#EndIf
' end of fb_linter_floating_call_inputs.bi
