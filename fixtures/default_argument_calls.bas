' Project: fb-linter regression fixtures
' File: default_argument_calls.bas
' Purpose: Distinguish actual default argument uses from explicit equal values.
' Responsibilities: Calls, omitted slots, callbacks, methods and construction.
' This file intentionally does NOT execute routines or change public signatures.
#Lang "fb"
#Define DefaultInvocation SelectedValue()

Function SelectedValue(ByVal amount As Integer = 7) As Integer
    Return amount
End Function

Sub ConsumeValues(ByVal first As Integer = 7, ByVal second As Integer = 9)
End Sub

Type Receiver
    countState As Integer
    Declare Constructor(ByVal count As Integer = 3)
    Declare Function Result(ByVal value As Integer = 5) As Integer
End Type
Constructor Receiver(ByVal count As Integer)
    countState = count
End Constructor
Function Receiver.Result(ByVal value As Integer) As Integer
    Return value
End Function

Dim resultValue As Integer
resultValue = SelectedValue() ' DEFAULT-CALL:SelectedValue:1
resultValue = SelectedValue(7)
ConsumeValues() ' DEFAULT-CALL:ConsumeValues:2
ConsumeValues(7, 9)
ConsumeValues(, 9) ' DEFAULT-CALL:ConsumeValues:1
ConsumeValues(7) ' DEFAULT-CALL:ConsumeValues:1
resultValue = SelectedValue(SelectedValue()) ' DEFAULT-CALL:SelectedValue:1:2
resultValue = DefaultInvocation ' DEFAULT-CALL:DefaultInvocation:1
Dim objectValue As Receiver ' DEFAULT-CALL:Dim:1
resultValue = objectValue.Result() ' DEFAULT-CALL:objectValue:1
resultValue = objectValue.Result(5)
Dim explicitObject As Receiver = Receiver(3)
Dim callback As Function(ByVal As Integer = 7) As Integer = @SelectedValue
resultValue = callback() ' DEFAULT-CALL:callback:1
resultValue = callback(7)
Dim callbackPair As Sub(ByVal As Integer = 3, ByVal As Integer = 5) = @ConsumeValues
callbackPair() ' DEFAULT-CALL:callbackPair:2
callbackPair(3, 5)
' end of default_argument_calls.bas
