' Project: fb-linter enum bitmask boundary controls
' File: enum_boundaries.bas
' Purpose: Cover exact upstream thresholds and initializer exclusions.
' Responsibilities: Multiple outliers, scalar contexts and compound ownership.
' This file intentionally does NOT execute suspect bitmask combinations.
Enum TwoOddFlags ' STRICT: TwoOddFlags
    TwoZero = 0
    TwoOne = 1
    TwoTwo = 2
    TwoFour = 4
    TwoBadFive = 5 ' STRICT: TwoBadFive
    TwoBadSix = 6 ' STRICT: TwoBadSix
    TwoEight = 8
    TwoSixteen = 16
End Enum
Enum ThreeOddFlags
    ThreeZero = 0
    ThreeOne = 1
    ThreeTwo = 2
    ThreeFour = 4
    ThreeFive = 5
    ThreeSix = 6
    ThreeSeven = 7
    ThreeEight = 8
    ThreeSixteen = 16
End Enum
Enum SmallFlags
    SmallZero = 0
    SmallOne = 1
    SmallBad = 5
End Enum
Enum GroupedFlags
    GroupZero = 0
    GroupOne = 1
    GroupTwo = 2
    GroupFour = 4
    GroupBad = (5)
    GroupEight = 8
End Enum
Enum NegativeFlags
    NegZero = 0
    NegOne = 1
    NegTwo = 2
    NegFour = 4
    NegBad = -3
    NegEight = 8
End Enum
Enum CompoundFlags ' STRICT: CompoundFlags
    CompoundZero = 0
    CompoundOne = 1
    CompoundTwo = 2
    CompoundFour = 4
    CompoundBad = 5 ' STRICT: CompoundBad
    CompoundEight = 8
End Enum
Enum AutomaticFlags
    AutoZero = 0
    AutoOne = 1
    AutoTwo = 2
    AutoBad ' STRICT: AutoBad
    AutoEight = 8
    AutoSixteen = 16
End Enum
Enum SparseFirst
    SparseZero = 0
    SparseFour = 4
End Enum
Enum SparseSecond
    SparseTwo = 2
    SparseSix = 6
End Enum
Enum NegativeDomain
    DomainLow = -12
    DomainHigh = -8
End Enum
Type TwoAlias As TwoOddFlags
Function MakeTwoFlags() As TwoOddFlags
    Return TwoOne
End Function
Sub BoundaryUse(ByVal TwoValue As TwoAlias, ByVal ThreeValue As ThreeOddFlags, _
    ByVal SmallValue As SmallFlags, ByVal GroupValue As GroupedFlags, ByVal NegValue As NegativeFlags, _
    ByVal CompoundValue As CompoundFlags, ByVal NegativeValue As NegativeDomain)
    Print TwoBadFive Or TwoBadSix
    Print TwoValue Or 1
    Print MakeTwoFlags() + TwoOne
    Print ThreeValue Or ThreeFive
    Print SmallValue Or SmallBad
    Print GroupValue Or GroupBad
    Print NegValue Or NegBad
    CompoundValue Or= CompoundBad
    CompoundValue += CompoundOne
    Print AutoBad Or AutoOne
    Print SparseFour Or SparseTwo ' DEFAULT: Or
    Print NegativeValue Or TwoOne
    TwoValue Or= CompoundValue
    Print SizeOf(SparseFour Or SparseTwo) ' DEFAULT: Or
End Sub
' end of enum_boundaries.bas
