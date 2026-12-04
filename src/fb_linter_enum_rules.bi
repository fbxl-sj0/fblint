' Project: fb-linter
' File: fb_linter_enum_rules.bi
' Purpose: Index compiler-defined enum member values for native rule consumers.
' Responsibilities: Canonical membership, target values and complete member sets.
' This file intentionally does NOT infer closed runtime ranges or renumber APIs.
'
' FreeBASIC permits unnamed enum values. These are review diagnostics, not
' C++ undefined-behavior claims. Parser receipts define actual members; U/C
' supply their selected layout and values. E defines completed expressions;
' Native rule modules own initialization, conversion and condition policies.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_ENUM_RULES_BI
#Define FB_LINTER_ENUM_RULES_BI

' FBC 1.20.4: ANY sets DONTINIT; parameter body variables are not new storage.
Const ENUM_STATUS_DONTINIT As LongInt = &H800
Const ENUM_PARAMETER_VARIABLE_ATTRIBUTES As LongInt = &H1C000
Const ENUM_SCALAR_TYPE_MASK As LongInt = &H1FF
' Anonymous enums have compiler-generated names, which can vary across roots.
Const ENUM_SYMBOL_ANONYMOUS As LongInt = &H01000000

Type EnumValueFact
    EnumId As LongInt
    SymbolId As LongInt
    ValueText As String
    Ordinal As LongInt
    SymbolRow As LongInt
    StatementRow As LongInt
End Type

Type EnumValueSummary
    FirstValue As LongInt
    ValueCount As LongInt
    Complete As Integer
    HasZero As Integer
    IsFlagLike As Integer
End Type


' These indexes belong to one rule pass, not a persistent project cache.
' Model IDs are canonical and bounded by the already validated schema reader.
Dim Shared EnumValues() As EnumValueFact
Dim Shared EnumSummaries() As EnumValueSummary
Dim Shared EnumValueOrder() As LongInt
Dim Shared As LongInt EnumValueCount

' -------------------------------------------------------------------------
' Exact target values and canonical member identities
' -------------------------------------------------------------------------

Function EnumIsScalarType(ByVal DataTypeId As LongInt, ByVal BaseType As LongInt) As Integer
    Return ((DataTypeId And ENUM_SCALAR_TYPE_MASK) = BaseType)
End Function

Function EnumIntegerText(ByRef ValueKey As String) As String
    If Left(ValueKey, 7) = "signed:" Then Return Mid(ValueKey, 8)
    If Left(ValueKey, 9) = "unsigned:" Then Return Mid(ValueKey, 10)
    Return ""
End Function

Function EnumTargetValue(ByRef ValueKey As String) As String
    Dim As String ValueText = EnumIntegerText(ValueKey)
    Dim As ULongInt Bits
    If Len(ValueText) = 0 Then Return ""
    ' C integers have already passed exact signed/unsigned wire validation.
    ' Fixed-width FB casts apply the target ENUM storage width without using
    ' the host's pointer-sized Integer or a floating-point conversion.
    If Left(ValueKey, 9) = "unsigned:" Then
        Bits = ValULng(ValueText)
    Else
        Bits = CULngInt(ValLng(ValueText))
    End If
    Select Case ContractEnumBytes
    Case 1: Return LTrim(Str(CByte(Bits)))
    Case 2: Return LTrim(Str(CShort(Bits)))
    Case 4: Return LTrim(Str(CLng(Bits)))
    Case 8: Return LTrim(Str(CLngInt(Bits)))
    End Select
    Return ""
End Function

Function EnumValueIsSingleBit(ByRef ValueText As String) As Integer
    Dim As ULongInt Bits = CULngInt(ValLng(ValueText))
    Select Case ContractEnumBytes
    Case 1: Bits And= &HFFULL
    Case 2: Bits And= &HFFFFULL
    Case 4: Bits And= &HFFFFFFFFULL
    End Select
    If Bits = 0 Then Return -1
    Return ((Bits And (Bits - 1)) = 0)
End Function


Function EnumIndexBefore(ByVal FirstIndex As LongInt, ByVal SecondIndex As LongInt) As Integer

    With EnumValues(FirstIndex)
        If .EnumId <> EnumValues(SecondIndex).EnumId Then Return (.EnumId < EnumValues(SecondIndex).EnumId)
        If .ValueText <> EnumValues(SecondIndex).ValueText Then Return (.ValueText < EnumValues(SecondIndex).ValueText)
        Return (.Ordinal < EnumValues(SecondIndex).Ordinal)
    End With
End Function

Function EnumSortIndex(Order() As LongInt, ByVal Count As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Scratch()
    Dim As LongInt MergeWidth = 1
    Dim As LongInt StartIndex
    Dim As LongInt MiddleIndex
    Dim As LongInt EndIndex
    Dim As LongInt LeftIndex
    Dim As LongInt RightIndex
    Dim As LongInt OutputIndex
    If Count < 0 OrElse Count > UBound(Order) + 1 OrElse Count > SCHEMA27_ROW_LIMIT Then Return 0
    If Count < 2 Then Return -1
    ReDim Scratch(0 To Count - 1) As LongInt
    Do While MergeWidth < Count
        StartIndex = 0
        Do While StartIndex < Count
            MiddleIndex = StartIndex + MergeWidth
            If MiddleIndex > Count Then MiddleIndex = Count
            EndIndex = MiddleIndex + MergeWidth
            If EndIndex > Count Then EndIndex = Count
            LeftIndex = StartIndex
            RightIndex = MiddleIndex
            For OutputIndex = StartIndex To EndIndex - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If LeftIndex < MiddleIndex AndAlso (RightIndex >= EndIndex OrElse _
                   EnumIndexBefore(Order(LeftIndex), Order(RightIndex))) Then
                    Scratch(OutputIndex) = Order(LeftIndex)
                    LeftIndex += 1
                Else
                    Scratch(OutputIndex) = Order(RightIndex)
                    RightIndex += 1
                End If
            Next OutputIndex
            StartIndex = EndIndex
        Loop
        For OutputIndex = 0 To Count - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Order(OutputIndex) = Scratch(OutputIndex)
        Next OutputIndex
        MergeWidth *= 2
    Loop
    Return -1
End Function

Function EnumCanonicalSymbolId(ByVal RawId As LongInt) As LongInt
    If RawId < 1 OrElse RawId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt CanonicalId = ContractSymbols(RawId).CanonicalId
    If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) Then Return 0
    Return CanonicalId
End Function

' The parser receipts establish membership independently of namespace ownership.
' Canonical merging can repeat an included enum across modules; verify that
' repeated group by original ordinal instead of inserting its values twice.
Function EnumBuildValueIndex(Groups() As EnumDeclarationInput, ByVal GroupCount As LongInt, _
    Inputs() As EnumElementInput, ByVal InputCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    EnumValueCount = 0
    ReDim EnumSummaries(0 To UBound(ContractSymbols)) As EnumValueSummary
    ReDim EnumValues(0 To InputCount) As EnumValueFact
    Dim As Long NativeOffsets()
    ReDim NativeOffsets(0 To UBound(ContractSymbols))
    For GroupSlot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Groups(GroupSlot)
            Dim As LongInt EnumId = EnumCanonicalSymbolId(Schema27Number(.SymbolRow, 1))
            If EnumId = 0 OrElse ContractSymbols(EnumId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM OrElse _
               ContractSymbols(EnumId).EnumElementCount <> .Count Then Return 0
            Dim As Integer RepeatedGroup = (NativeOffsets(EnumId) <> 0)
            Dim As LongInt FirstValue = EnumValueCount
            If RepeatedGroup Then
                FirstValue = NativeOffsets(EnumId) - 1
            Else
                NativeOffsets(EnumId) = CLng(FirstValue + 1)
            End If
            For Ordinal As LongInt = 1 To .Count
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                With Inputs(Groups(GroupSlot).Offset + Ordinal)
                    Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(.SymbolRow, 1))
                    If SymbolId = 0 OrElse ContractSymbols(SymbolId).SubTypeId <> EnumId Then Return 0
                    Dim As String ValueText = EnumTargetValue(ContractSymbols(SymbolId).ConstantKey)
                    If Len(ValueText) = 0 Then Return 0
                    If RepeatedGroup Then
                        With EnumValues(FirstValue + Ordinal - 1)
                            If .EnumId <> EnumId OrElse .SymbolId <> SymbolId OrElse .ValueText <> ValueText Then Return 0
                        End With
                    Else
                        With EnumValues(EnumValueCount)
                            .EnumId = EnumId: .SymbolId = SymbolId: .ValueText = ValueText: .Ordinal = Ordinal
                            .SymbolRow = Inputs(Groups(GroupSlot).Offset + Ordinal).SymbolRow
                            .StatementRow = Inputs(Groups(GroupSlot).Offset + Ordinal).StatementRow
                        End With
                        EnumValueCount += 1
                    End If
                End With
            Next Ordinal
        End With
    Next GroupSlot
    ReDim EnumValueOrder(0 To EnumValueCount)
    For Index As LongInt = 0 To EnumValueCount - 1
        EnumValueOrder(Index) = Index
    Next Index
    If EnumSortIndex(EnumValueOrder(), EnumValueCount, WorkLeft) = 0 Then Return 0
    For Index As LongInt = 0 To EnumValueCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ValueIndex = EnumValueOrder(Index), EnumId = EnumValues(ValueIndex).EnumId
        With EnumSummaries(EnumId)
            If .ValueCount = 0 Then .FirstValue = Index: .IsFlagLike = -1
            .ValueCount += 1
            If EnumValues(ValueIndex).ValueText = "0" Then .HasZero = -1
            If EnumValueIsSingleBit(EnumValues(ValueIndex).ValueText) = 0 Then .IsFlagLike = 0
        End With
    Next Index
    For EnumId As LongInt = 1 To UBound(EnumSummaries)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With EnumSummaries(EnumId)
            .Complete = (.ValueCount > 0 AndAlso .ValueCount = ContractSymbols(EnumId).EnumElementCount)
        End With
    Next EnumId
    Return -1
End Function

Sub EnumBuildIndexes()
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As LongInt GroupCount, InputCount
    ' SELECT CASE shares this exact member set without retaining source-spelling
    ' indexes. Each pass owns fresh data from the current validated root.
    Dim As LongInt WorkLeft = 4 * SCHEMA27_ROW_LIMIT
    EnumValueCount = 0
    Erase EnumSummaries
    If IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount) = 0 Then Exit Sub
    If EnumBuildValueIndex(Groups(), GroupCount, Inputs(), InputCount, WorkLeft) = 0 Then
        EnumValueCount = 0: Erase EnumSummaries
    End If
End Sub

Function EnumContainsValue(ByVal EnumId As LongInt, ByRef ValueText As String) As Integer
    Dim As LongInt LowIndex = EnumSummaries(EnumId).FirstValue
    Dim As LongInt HighIndex = LowIndex + EnumSummaries(EnumId).ValueCount - 1
    Dim As LongInt MiddleIndex
    Dim As String CandidateText
    Do While LowIndex <= HighIndex
        MiddleIndex = LowIndex + (HighIndex - LowIndex) \ 2
        CandidateText = EnumValues(EnumValueOrder(MiddleIndex)).ValueText
        If CandidateText = ValueText Then Return -1
        If CandidateText < ValueText Then
            LowIndex = MiddleIndex + 1
        Else
            HighIndex = MiddleIndex - 1
        End If
    Loop
    Return 0
End Function

Function EnumQualifiedName(ByVal SymbolId As LongInt) As String
    Dim As String ResultText
    Dim As LongInt VisitedCount
    If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
        If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM AndAlso _
           (ContractSymbols(SymbolId).Attributes And ENUM_SYMBOL_ANONYMOUS) <> 0 Then Return "<anonymous>"
    End If
    Do While SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols)
        VisitedCount += 1
        If VisitedCount > UBound(ContractSymbols) Then Return ""
        If Len(ContractSymbols(SymbolId).NameText) > 0 Then
            If Len(ResultText) > 0 Then ResultText = "." + ResultText
            ResultText = ContractSymbols(SymbolId).NameText + ResultText
        End If
        SymbolId = ContractSymbols(SymbolId).OwnerId
    Loop
    Return ResultText
End Function

Function EnumWithoutZero(ByVal EnumId As LongInt) As Integer
    If EnumId < 1 OrElse EnumId > UBound(EnumSummaries) Then Return 0
    Return (EnumSummaries(EnumId).Complete AndAlso EnumSummaries(EnumId).HasZero = 0)
End Function

#EndIf
' end of fb_linter_enum_rules.bi
