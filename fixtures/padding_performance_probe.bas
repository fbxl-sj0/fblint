' Project: fb-linter upstream rule qualification
' File: padding_performance_probe.bas
' Purpose: Exercise avoidable UDT padding and fixed-array amplification.
' Responsibilities: Separate excessive, optimal, small and packed layouts.
' This file intentionally does NOT change or consume external binary layouts.

Type ExcessivePadding
    Small1 As UByte
    Wide1 As LongInt
    Small2 As UByte
    Wide2 As LongInt
    Small3 As UByte
    Wide3 As LongInt
    Small4 As UByte
    Wide4 As LongInt
    Small5 As UByte
End Type

Type OptimalPadding
    Wide1 As LongInt
    Wide2 As LongInt
    Wide3 As LongInt
    Wide4 As LongInt
    Small1 As UByte
    Small2 As UByte
    Small3 As UByte
    Small4 As UByte
    Small5 As UByte
End Type

Type BelowThreshold
    Prefix As UByte
    Value As LongInt
    Suffix As UByte
End Type

Type FixedFieldBelowThreshold
    Prefix(0 To 3) As UByte
    Value As LongInt
    Suffix As UByte
End Type

Type PackedExcessive Field = 1
    Small1 As UByte
    Wide1 As LongInt
    Small2 As UByte
    Wide2 As LongInt
    Small3 As UByte
    Wide3 As LongInt
    Small4 As UByte
    Wide4 As LongInt
    Small5 As UByte
End Type

Dim Shared As ExcessivePadding ExcessiveValue
Dim Shared As OptimalPadding OptimalValue
Dim Shared As BelowThreshold BelowThresholdValue
Dim Shared As BelowThreshold BelowThresholdArray(0 To 3)
Dim Shared As FixedFieldBelowThreshold FixedFieldValue
Dim Shared As PackedExcessive PackedValue

Print Len(ExcessiveValue), Len(OptimalValue), Len(BelowThresholdArray)

' end of padding_performance_probe.bas
