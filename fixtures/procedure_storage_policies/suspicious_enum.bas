' Project: fb-linter enum bitmask policies
' File: suspicious_enum.bas
' Purpose: Exercise real enum identities, values and original literal forms.
' Responsibilities: Overlap and strict bitmask positives with typed boundaries.
' This file intentionally does NOT execute or renumber enum operations.
Enum FirstKind
    FirstZero = 0
    FirstOne = 1
    FirstFour = 4
End Enum
Enum SecondKind
    SecondZero = 0
    SecondTwo = 2
End Enum
Enum FarKind
    FarLow = 16
    FarHigh = 32
End Enum
Enum AlmostFlags ' STRICT: AlmostFlags
    FlagZero = 0
    FlagOne = 1
    FlagTwo = 2
    FlagFour = 4
    FlagWrong = 5 ' STRICT: FlagWrong
    FlagEight = 8
End Enum
Enum ConsecutiveKind
    ConsecutiveZero = 0
    ConsecutiveOne
    ConsecutiveTwo
    ConsecutiveThree
    ConsecutiveFour
    ConsecutiveFive
End Enum
Enum CompositeFlags
    CompositeZero = 0
    CompositeOne = 1
    CompositeTwo = 2
    CompositeFour = 4
    CompositeCombined = CompositeOne Or CompositeFour
    CompositeEight = 8
End Enum
Enum AllBitsFlags
    AllZero = 0
    AllOne = 1
    AllTwo = 2
    AllFour = 4
    AllEight = 8
    AllMask = 15
End Enum
Enum AutoFlags ' STRICT: AutoFlags
    AutoZero = 0
    AutoOne = 1
    AutoTwo = 2
    AutoFour = 4
    AutoWrong
    AutoEight = 8
End Enum
Sub Review(ByVal FirstValue As FirstKind, ByVal SecondValue As SecondKind, _
    ByVal FarValue As FarKind, ByVal FlagValue As AlmostFlags, ByVal AutoValue As AutoFlags)
    Print FirstValue Or SecondValue ' DEFAULT: Or
    Print FirstOne Or SecondTwo ' DEFAULT: Or
    Print FirstValue Or FarValue
    Print FirstValue Or FirstOne
    Print CInt(FirstValue) Or SecondValue
    Print FirstValue + SecondValue
    Print FlagWrong Or FlagOne
    Print FlagValue + FlagOne
    Print AutoValue Or AutoOne
    Print FlagOne + FlagTwo
    Print CompositeCombined Or CompositeOne
    Print AllMask Or AllOne
    Print ConsecutiveThree Or ConsecutiveOne
    FlagValue Or= FlagWrong
    FlagValue += FlagOne
End Sub
' end of suspicious_enum.bas
