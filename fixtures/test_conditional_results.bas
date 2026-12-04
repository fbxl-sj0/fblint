' Project: fb-linter tests
' File: test_conditional_results.bas
' Purpose: Exercise semantic Boolean and integer conditional policies.
' Responsibilities: Reviewed positive sites and nearby semantic counterexamples.
' This file intentionally does NOT infer expected sites from linter output.
#Lang "fb"
#Include Once "conditional_results.bi"

Type ConditionalRecord
    Flag As Boolean
    OtherFlag As Boolean
End Type

Declare Function ConditionOnce() As Integer
Declare Function Destination(ByVal Index As Integer) As Boolean Ptr

Sub ConditionalExpressions(ByVal Flag As Boolean, ByVal Number As Integer, _
    ByVal RealValue As Double, ByVal Address As Any Ptr)
    Dim As Boolean Result
    Dim As ULongInt IntegerResult
    Const As Boolean Enabled = True, Disabled = False
    Result = IIf(Flag, Enabled, Disabled) ' EXPECT: 024@IIf
    Result = IIf(Number, False, True) ' EXPECT: 024@IIf
    Result = IIf(RealValue, True, False) ' EXPECT: 024@IIf
    Result = IIf(Address, True, False) ' EXPECT: 024@IIf
    Result = IIf(ConditionOnce(), True, False) ' EXPECT: 024@IIf
    IntegerResult = IIf(Flag, CULngInt(1), CULngInt(0)) ' EXPECT: 017@IIf
    IntegerResult = IIf(Number, CUInt(0), CULngInt(1)) ' EXPECT: 017@IIf
    Result = IIf(True, False, True) ' EXPECT: 007@IIf,024@IIf
    Result = IIf(Flag, (True), CBool(0)) ' EXPECT: 024@IIf
    Result = IIf(Flag, IIf(Number, True, False), False) ' EXPECT: 024@IIf#2
    Result = IIf( _ ' EXPECT: 024@IIf
        Flag, _
        True, _
        False)
    Result = CONDITIONAL_BOOLEAN(Number) ' EXPECT: 024@statement
    IntegerResult = CONDITIONAL_INTEGER(Flag) ' EXPECT: 017@statement
    Result = IIf(Flag, CONDITIONAL_ARMS) ' EXPECT: 024@statement
    Dim As String TextResult = IIf(True, "yes", "no") ' EXPECT: 007@IIf
    Dim As Integer VariableResult = IIf(False, Number, IntegerResult) ' EXPECT: 007@IIf
    Result = IIf(Flag, True, True)
    Result = IIf(Flag, Flag, False)
    IntegerResult = IIf(Flag, 1.0, 0.0)
    IntegerResult = IIf(Flag, 2, 0)
End Sub

Function ConditionalReturns(ByVal Number As Integer) As Boolean
    If Number Then ' EXPECT: 015@statement
        Return True
    Else
        Return False
    End If
End Function

Function ConditionalFallthrough(ByVal Number As Double) As Boolean
    If Number Then ' EXPECT: 015@statement
        Return False
    End If
    Return True
End Function

Function ConditionalInline(ByVal Address As Any Ptr) As Integer
    If Address Then Return True Else Return False ' EXPECT: 015@statement
End Function

Function ConditionalInlineFallthrough(ByVal Ready As Integer) As Boolean
    If Ready Then Return True ' EXPECT: 015@statement
    Return False
End Function

#Define CONDITIONAL_TRUE True
#Define CONDITIONAL_FALSE False
Function ConditionalMacroArms(ByVal Ready As Integer) As Boolean
    If Ready Then ' EXPECT: 015@statement
        Return CONDITIONAL_TRUE
    Else
        Return CONDITIONAL_FALSE
    End If
End Function

Function ConditionalInteger(ByVal Number As Integer) As ULongInt
    If Number Then ' EXPECT: 017@statement
        Return 1ull
    Else
        Return 0ull
    End If
End Function

Sub ConditionalDestinations(ByVal Flag As Boolean, ByVal OtherFlag As Boolean)
    Dim As Boolean Result, Another
    Dim As Integer IntegerResult
    Dim As ConditionalRecord RecordValue
    Dim As Boolean Values(0 To 2)
    Dim As Integer Index = 1
    If Flag Then ' EXPECT: 015@statement
        Result = True
    Else
        Result = False
    End If
    If Flag Then IntegerResult = 0 Else IntegerResult = 1 ' EXPECT: 017@statement
    If Flag Then RecordValue.Flag = False Else RecordValue.Flag = True ' EXPECT: 015@statement
    If Flag Then Values(Index) = True Else Values(Index) = False ' EXPECT: 015@statement
    If Flag Then *Destination(1) = True Else *Destination(1) = False ' EXPECT: 015@statement
    If Flag Then *Destination(1) = True Else *Destination(2) = False
    If Flag Then RecordValue.Flag = True Else RecordValue.OtherFlag = False
    If Flag Then Result = True Else Another = False
    If Flag Then Values(1) = True Else Values(2) = False
    If Flag Then Result = 1 Else Result = 0
    If Flag Then
        Result = True
        Print "extra action"
    Else
        Result = False
    End If
    If Flag Then
        Const LocalSetting = 1
        Result = True
    Else
        Result = False
    End If
    If Flag Then
        Result = True
    ElseIf OtherFlag Then ' EXPECT: 015@statement
        Result = False
    Else
        Result = True
    End If
    If Flag Then
        If OtherFlag Then Result = True Else Result = False ' EXPECT: 015@statement
    Else
        If OtherFlag Then Result = True Else Result = False ' EXPECT: 015@statement
    End If
End Sub

Sub ConditionalLabels(ByVal Flag As Boolean)
    Dim As Boolean Result
    If Flag Then
ConditionalLabel:
        Result = True
    Else
        Result = False
    End If
End Sub

#Line 700 "reported-conditionals.bas"
Sub RemappedConditional(ByVal Ready As Boolean)
    Dim As Boolean Result = IIf(Ready, True, False) ' EXPECT: 024@IIf
    If Ready Then Result = True Else Result = False ' EXPECT: 015@statement
End Sub
' end of test_conditional_results.bas
