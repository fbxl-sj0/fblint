' Project: fb-linter native integral bit queries
' File: fb_linter_semantic_known_bits.bi
' Purpose: Prove selected integer bits without evaluating source spelling.
' Responsibilities: Native constants, bitwise operations and width conversions.
' This file intentionally does NOT assume values for variables, calls or aliases.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_KNOWN_BITS_BI
#Define FB_LINTER_SEMANTIC_KNOWN_BITS_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_integral_domains.bi"

Type SemanticKnownBits
    OneBits As ULongInt
    ZeroBits As ULongInt
    Bits As Integer
    SignedValue As Integer
End Type

Function SemanticKnownBitsMask(ByVal Bits As Integer) As ULongInt
    If Bits = 64 Then Return &hffffffffffffffffull
    If Bits < 1 OrElse Bits > 63 Then Return 0
    Return (1ull Shl Bits) - 1ull
End Function

Function SemanticKnownBitsConvert(ByRef InputValue As SemanticKnownBits, ByRef OutputValue As SemanticKnownBits) As Integer
    If InputValue.Bits = 0 OrElse OutputValue.Bits = 0 Then Return -1
    Dim As ULongInt Mask = SemanticKnownBitsMask(OutputValue.Bits)
    OutputValue.OneBits = InputValue.OneBits And Mask: OutputValue.ZeroBits = InputValue.ZeroBits And Mask
    If OutputValue.Bits > InputValue.Bits Then
        Dim As ULongInt HighMask = Mask Xor SemanticKnownBitsMask(InputValue.Bits), SignMask = 1ull Shl (InputValue.Bits - 1)
        If InputValue.SignedValue = 0 OrElse (InputValue.ZeroBits And SignMask) <> 0 Then
            OutputValue.ZeroBits Or= HighMask
        ElseIf (InputValue.OneBits And SignMask) <> 0 Then
            OutputValue.OneBits Or= HighMask
        End If
    End If
    Return -1
End Function

Function SemanticNativeKnownBits(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef Result As SemanticKnownBits, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    Dim As SemanticKnownBits EmptyValue
    Result = EmptyValue
    If SemanticCallIndexLive(Snapshot) = 0 OrElse Slot < 1 OrElse Slot > Snapshot.NodeCount Then
        FailureText = "native bit query snapshot is stale": Return 0
    End If
    If Depth > 64 Then FailureText = "native bit query depth exceeded": Return 0
    If SemanticValueSpendWork(WorkLeft, "native bit query budget exceeded", FailureText) = 0 Then Return 0
    Dim As LongInt RowIndex = Snapshot.Nodes(Slot).RowIndex
    Dim As String IdentityText = Schema27Value(RowIndex, 1)
    Dim As LongInt Dtype = Schema27Number(RowIndex, 8), TypeRow = Schema27Find("NT", "node", IdentityText, "value")
    Dim As String PrimitiveText = Schema27Value(TypeRow, 4)
    If (Dtype And &h1e0) <> 0 OrElse Schema27Number(TypeRow, 5) <> 0 OrElse _
       Schema20Choice(PrimitiveText, "|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|") = 0 Then Return -1
    Dim As LongInt SizeBytes = Schema27Number(TypeRow, 9)
    Dim As LongInt NativeTypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), LTrim(Str(Dtype And 31)))
    If NativeTypeRow = 0 OrElse Schema27Number(NativeTypeRow, 4) <> SizeBytes OrElse _
       (SizeBytes <> 1 AndAlso SizeBytes <> 2 AndAlso SizeBytes <> 4 AndAlso SizeBytes <> 8) Then
        FailureText = "native bit query integer width is unavailable": Return 0
    End If
    Result.Bits = CInt(SizeBytes * 8): Result.SignedValue = (Schema27Number(NativeTypeRow, 6) = 1)
    Dim As ULongInt Mask = SemanticKnownBitsMask(Result.Bits)
    Dim As LongInt ClassId = Schema27Number(RowIndex, 4)
    If ClassId = 16 Then
        Dim As LongInt ValueRow = Schema27Find("C", "node", IdentityText)
        Dim As IntegralBound Value
        Dim As IntegralDomain Limits
        If ValueRow = 0 OrElse Schema27Value(ValueRow, 3) <> IIf(Result.SignedValue, "signed", "unsigned") OrElse _
           IntegralBoundParse(Schema27Value(ValueRow, 4), Value) = 0 OrElse _
           IntegralTypeDomain(Result.Bits, Result.SignedValue, Limits) = 0 OrElse _
           IntegralBoundCompare(Value, Limits.Intervals(0).Lower) < 0 OrElse _
           IntegralBoundCompare(Value, Limits.Intervals(0).Upper) > 0 Then
            FailureText = "native bit query constant is outside its selected type": Return 0
        End If
        Result.OneBits = Value.Magnitude
        If Value.Negative Then Result.OneBits = Not (Value.Magnitude - 1ull)
        Result.OneBits And= Mask: Result.ZeroBits = Mask Xor Result.OneBits
        Return -1
    End If
    Dim As String OperatorText = Schema27Value(RowIndex, 6)
    If ClassId <> 5 AndAlso Not (ClassId = 4 AndAlso OperatorText = "not") AndAlso _
       Not (ClassId = 3 AndAlso Schema20Choice(OperatorText, "|or|and|xor|equivalence|implication|")) Then Return -1
    If (ClassId = 3 OrElse ClassId = 4) AndAlso Schema27Value(RowIndex, 7) <> "builtin" Then Return -1
    Dim As LongInt LeftSlot = Snapshot.Nodes(Slot).LeftSlot, RightSlot = Snapshot.Nodes(Slot).RightSlot
    If LeftSlot = 0 OrElse (ClassId = 3 AndAlso RightSlot = 0) Then FailureText = "native bit query operand is unavailable": Return 0
    Dim As SemanticKnownBits LeftValue, RightValue, SelectedLeft = Result, SelectedRight = Result
    If SemanticNativeKnownBits(Snapshot, LeftSlot, LeftValue, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    SemanticKnownBitsConvert LeftValue, SelectedLeft
    If ClassId = 5 Then
        Result.OneBits = SelectedLeft.OneBits: Result.ZeroBits = SelectedLeft.ZeroBits: Return -1
    End If
    If ClassId = 4 Then
        Result.OneBits = SelectedLeft.ZeroBits: Result.ZeroBits = SelectedLeft.OneBits: Return -1
    End If
    If SemanticNativeKnownBits(Snapshot, RightSlot, RightValue, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    SemanticKnownBitsConvert RightValue, SelectedRight
    Select Case OperatorText
    Case "or": Result.OneBits = SelectedLeft.OneBits Or SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.ZeroBits And SelectedRight.ZeroBits
    Case "and": Result.OneBits = SelectedLeft.OneBits And SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.ZeroBits Or SelectedRight.ZeroBits
    Case "xor", "equivalence"
        Result.OneBits = (SelectedLeft.OneBits And SelectedRight.ZeroBits) Or (SelectedLeft.ZeroBits And SelectedRight.OneBits)
        Result.ZeroBits = (SelectedLeft.OneBits And SelectedRight.OneBits) Or (SelectedLeft.ZeroBits And SelectedRight.ZeroBits)
        If OperatorText = "equivalence" Then Swap Result.OneBits, Result.ZeroBits
    Case "implication": Result.OneBits = SelectedLeft.ZeroBits Or SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.OneBits And SelectedRight.ZeroBits
    End Select
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_known_bits.bi
