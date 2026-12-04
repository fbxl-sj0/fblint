' Project: fb-linter tests
' File: test_conditional_results_native.bas
' Purpose: Prove evaluation and representation contracts for conditional advice.
' Responsibilities: Truth values, integer widths, destination order and UDT casts.
' This file intentionally does NOT automatically apply diagnostic suggestions.
#Lang "fb"
Dim Shared As Integer ConditionCalls, DestinationCalls, CastCalls, BoolCastCalls
Dim Shared As String Events
Dim Shared As Boolean Stored

Function ConditionValue(ByVal Value As Integer) As Integer
    ConditionCalls += 1
    Events += "C"
    Return Value
End Function

Function ResultAddress() As Boolean Ptr
    DestinationCalls += 1
    Events += "D"
    Return @Stored
End Function

Type TruthValue
    Value As Integer
    Declare Operator Cast() As Integer
    Declare Operator Cast() As Boolean
    Declare Destructor()
End Type

Operator TruthValue.Cast() As Integer
    CastCalls += 1
    Events += "I"
    Return Value
End Operator

Operator TruthValue.Cast() As Boolean
    BoolCastCalls += 1
    Events += "B"
    Return False
End Operator

Destructor TruthValue()
    Events += "X"
End Destructor

Function TemporaryTruth(ByVal Value As Integer) As TruthValue
    Return Type<TruthValue>(Value)
End Function

For Value As Integer = -2 To 2
    Dim As Boolean Original = IIf(ConditionValue(Value), True, False)
    Dim As Boolean Simplified = CBool(ConditionValue(Value))
    If Original <> Simplified Then End 1
    Dim As ULongInt OriginalInteger = IIf(ConditionValue(Value), 1ull, 0ull)
    Dim As ULongInt SimplifiedInteger = CULngInt(Abs(CInt(CBool(ConditionValue(Value)))))
    If OriginalInteger <> SimplifiedInteger Then End 2
    Dim As ULongInt OriginalInverse = IIf(ConditionValue(Value), 0ull, 1ull)
    Dim As ULongInt SimplifiedInverse = CULngInt(Abs(CInt(Not CBool(ConditionValue(Value)))))
    If OriginalInverse <> SimplifiedInverse Then End 3
Next Value
If ConditionCalls <> 30 Then End 4
If SizeOf(IIf(CBool(1), 1ull, 0ull)) <> SizeOf(CULngInt(Abs(CInt(CBool(1))))) Then End 5
Events = ""
If ConditionValue(2) Then *ResultAddress() = True Else *ResultAddress() = False
If Events <> "CD" Then End 6
If DestinationCalls <> 1 Then End 6
If Stored <> True Then End 6
Events = ""
If TemporaryTruth(2) Then *ResultAddress() = True Else *ResultAddress() = False
If CastCalls <> 1 OrElse BoolCastCalls <> 0 Then End 7
If Stored <> True Then End 7
If InStr(Events, "X") = 0 OrElse InStr(Events, "X") > InStr(Events, "D") Then End 8
Events = ""
Dim As Boolean TemporaryResult = IIf(TemporaryTruth(2), True, False)
If TemporaryResult <> True Then End 9
If CastCalls <> 2 OrElse BoolCastCalls <> 0 Then End 9
' Returning a UDT can destroy a callee-local temporary before the caller's
' cast. The condition's own cleanup must also occur after its selected cast.
If InStr(Events, "I") = 0 OrElse InStrRev(Events, "X") < InStr(Events, "I") Then End 10
Print "conditional-results-native-pass"
End 0
' end of test_conditional_results_native.bas
