' Project: fb-linter collection emptiness proofs
' File: fb_linter_collection_empty_bits.bi
' Purpose: Prove integer size predicates across compiler-selected conversions.
' Responsibilities: Signed and unsigned widths through 128 bits, Boolean
' normalization, lost-bit checks and bounded comparison possibilities.
' This file intentionally does NOT recognize APIs or infer their contracts.
#Ifndef FB_LINTER_COLLECTION_EMPTY_BITS_BI
#Define FB_LINTER_COLLECTION_EMPTY_BITS_BI

Const COLLECTION_EMPTY_ZERO_BIT As Integer = -1
Const COLLECTION_EMPTY_ONE_BIT As Integer = -2
Const COLLECTION_EMPTY_LESS As Integer = 1
Const COLLECTION_EMPTY_EQUAL As Integer = 2
Const COLLECTION_EMPTY_GREATER As Integer = 4

' A configured count ranges over every nonnegative value of its declared
' integer type. Each bit after integer casts is either an original input bit,
' zero, or one. Sign extension copies the old sign bit. Boolean conversion
' normalizes the entire nonzero partition to -1. Keeping these dependencies
' avoids enumerating 128-bit values or doing signed host overflow arithmetic.
Type CollectionEmptyBits
    Width As Integer
    SignedValue As Integer
    InputBits As Integer
    Bits(0 To 127) As Integer
End Type

Private Function CollectionEmptyBitsInit(ByRef Domain As CollectionEmptyBits, _
    ByRef SourceType As ConversionNumericType) As Integer
    If ConversionTypeValid(SourceType, -1) = 0 OrElse SourceType.IsFloating OrElse SourceType.IsBoolean Then Return 0
    Domain.Width = SourceType.BitWidth: Domain.SignedValue = SourceType.IsSigned
    Domain.InputBits = Domain.Width - IIf(Domain.SignedValue, 1, 0)
    For Position As Integer = 0 To 127
        Domain.Bits(Position) = IIf(Position < Domain.InputBits, Position, COLLECTION_EMPTY_ZERO_BIT)
    Next Position
    Return -1
End Function

Private Function CollectionEmptyBitsKeepZero(ByRef Domain As CollectionEmptyBits) As Integer
    Dim As UByte Seen(0 To 127)
    For Position As Integer = 0 To Domain.Width - 1
        Dim As Integer Origin = Domain.Bits(Position)
        If Origin = COLLECTION_EMPTY_ONE_BIT Then Return -1
        If Origin >= 0 AndAlso Origin < Domain.InputBits Then Seen(Origin) = 1
    Next Position
    For Position As Integer = 0 To Domain.InputBits - 1
        If Seen(Position) = 0 Then Return 0
    Next Position
    Return -1
End Function

Private Function CollectionEmptyBitsConvert(ByRef Domain As CollectionEmptyBits, _
    ByRef TargetType As ConversionNumericType) As Integer
    If ConversionTypeValid(TargetType, -1) = 0 OrElse TargetType.IsFloating Then Return 0
    If TargetType.IsBoolean Then
        If CollectionEmptyBitsKeepZero(Domain) = 0 Then Return 0
        For Position As Integer = 0 To TargetType.BitWidth - 1
            Domain.Bits(Position) = COLLECTION_EMPTY_ONE_BIT
        Next Position
    ElseIf TargetType.BitWidth > Domain.Width Then
        Dim As Integer Extension = COLLECTION_EMPTY_ZERO_BIT
        If Domain.SignedValue Then Extension = Domain.Bits(Domain.Width - 1)
        For Position As Integer = Domain.Width To TargetType.BitWidth - 1
            Domain.Bits(Position) = Extension
        Next Position
    End If
    Domain.Width = TargetType.BitWidth
    Domain.SignedValue = (TargetType.IsSigned OrElse TargetType.IsBoolean)
    ' A nonempty value that becomes zero is indistinguishable from empty after
    ' every subsequent integer cast. Refuse advice at the first such loss.
    Return CollectionEmptyBitsKeepZero(Domain)
End Function

Private Function CollectionEmptyBitConstraint(ByVal Origin As Integer, ByVal Wanted As Integer, _
    Assignments() As Integer) As Integer
    If Origin = COLLECTION_EMPTY_ZERO_BIT Then Return (Wanted = 0)
    If Origin = COLLECTION_EMPTY_ONE_BIT Then Return (Wanted = 1)
    If Origin < 0 OrElse Origin > 127 Then Return 0
    If Assignments(Origin) >= 0 Then Return (Assignments(Origin) = Wanted)
    Assignments(Origin) = Wanted
    Return -1
End Function

Private Function CollectionEmptyBitNonzero(ByRef Domain As CollectionEmptyBits, _
    Assignments() As Integer) As Integer
    For Position As Integer = 0 To Domain.InputBits - 1
        ' An unassigned original bit can be one. Only the all-zero original
        ' input is excluded from the nonempty partition.
        If Assignments(Position) <> 0 Then Return -1
    Next Position
    Return 0
End Function

Private Function CollectionEmptyBitsRelations(ByRef Domain As CollectionEmptyBits, _
    ByVal Magnitude As ULongInt, ByVal NegativeValue As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer PrefixAssignments(0 To 127), TrialAssignments(0 To 127)
    For Position As Integer = 0 To 127
        PrefixAssignments(Position) = -1
    Next Position
    Dim As ULongInt LowBits = Magnitude
    If NegativeValue AndAlso Magnitude > 0 Then LowBits = (Not Magnitude) + 1ull
    Dim As Integer Relations
    For Position As Integer = Domain.Width - 1 To 0 Step -1
        Dim As Integer ConstantBit
        If Position < 64 Then
            ConstantBit = CInt((LowBits Shr Position) And 1ull)
        Else
            ConstantBit = IIf(NegativeValue AndAlso Magnitude > 0, 1, 0)
        End If
        Dim As Integer InvertOrder = IIf(Domain.SignedValue AndAlso Position = Domain.Width - 1, 1, 0)
        For InputBit As Integer = 0 To Domain.InputBits - 1
            TrialAssignments(InputBit) = PrefixAssignments(InputBit)
        Next InputBit
        WorkLeft -= Domain.InputBits + 1
        If WorkLeft < 0 Then Return 0
        If CollectionEmptyBitConstraint(Domain.Bits(Position), 1 - ConstantBit, TrialAssignments()) AndAlso _
           CollectionEmptyBitNonzero(Domain, TrialAssignments()) Then
            If (ConstantBit Xor InvertOrder) = 1 Then
                Relations Or= COLLECTION_EMPTY_LESS
            Else
                Relations Or= COLLECTION_EMPTY_GREATER
            End If
        End If
        If CollectionEmptyBitConstraint(Domain.Bits(Position), ConstantBit, PrefixAssignments()) = 0 OrElse _
           CollectionEmptyBitNonzero(Domain, PrefixAssignments()) = 0 Then Return Relations
    Next Position
    Return Relations Or COLLECTION_EMPTY_EQUAL
End Function

Private Function CollectionEmptyRelationsTruth(ByVal Relations As Integer, ByVal OperatorText As String, _
    ByVal ReverseOperands As Integer, ByRef TruthValue As Integer) As Integer
    If Relations = 0 Then Return 0
    Dim As Integer TrueRelations
    Select Case OperatorText
    Case "equal": TrueRelations = COLLECTION_EMPTY_EQUAL
    Case "not-equal": TrueRelations = COLLECTION_EMPTY_LESS Or COLLECTION_EMPTY_GREATER
    Case "less-than": TrueRelations = IIf(ReverseOperands, COLLECTION_EMPTY_GREATER, COLLECTION_EMPTY_LESS)
    Case "less-or-equal": TrueRelations = COLLECTION_EMPTY_EQUAL Or IIf(ReverseOperands, COLLECTION_EMPTY_GREATER, COLLECTION_EMPTY_LESS)
    Case "greater-than": TrueRelations = IIf(ReverseOperands, COLLECTION_EMPTY_LESS, COLLECTION_EMPTY_GREATER)
    Case "greater-or-equal": TrueRelations = COLLECTION_EMPTY_EQUAL Or IIf(ReverseOperands, COLLECTION_EMPTY_LESS, COLLECTION_EMPTY_GREATER)
    Case Else: Return 0
    End Select
    If (Relations And TrueRelations) = 0 Then TruthValue = 0: Return -1
    If (Relations And TrueRelations) = Relations Then TruthValue = -1: Return -1
    Return 0
End Function

#EndIf
' end of fb_linter_collection_empty_bits.bi
