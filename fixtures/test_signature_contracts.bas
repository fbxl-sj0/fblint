' Project: fb-linter regression fixtures
' File: test_signature_contracts.bas
' Purpose: Exercise compiler-resolved declaration and virtual API contracts.
' Responsibilities: Demonstrate name drift and statically selected defaults.
' This file intentionally does NOT contain unsafe runtime examples or autofixes.

#Lang "fb"
#Include Once "test_signature_contracts.bi"
#Include Once "test_signature_remapped.bi"

Sub RenamedContract(ByVal ActualWidth As Long, ByVal ActualHeight As Long) ' EXPECT: FBL-API-012@ActualWidth FBL-API-012@ActualHeight
    Print ActualWidth, ActualHeight
End Sub

Sub MatchingContract(ByVal amount As Long)
    Print amount
End Sub

Sub UnnamedContract(ByVal ActualValue As Long, ByVal NamedValue As Long)
    Print ActualValue, NamedValue
End Sub

Function SelectedContract(ByVal BodyNumber As Long) As Long ' EXPECT: FBL-API-012@BodyNumber
    Return BodyNumber
End Function

Sub PrefixContract(ByVal CountValueInput As Long)
    Print CountValueInput
End Sub

Sub KeywordContract(ByVal ActualLabel As Long)
    Print ActualLabel
End Sub

Sub ArrayContract(CurrentItems() As Long) ' EXPECT: FBL-API-012@CurrentItems
    Print LBound(CurrentItems), UBound(CurrentItems)
End Sub

Sub ContinuedContract( _
    ByVal ActualFirst As Long, _ ' EXPECT: FBL-API-012@ActualFirst
    ByVal ActualSecond As Long) ' EXPECT: FBL-API-012@ActualSecond
    Print ActualFirst, ActualSecond
End Sub

Sub MacroContract(ByVal ActualMacroWidth As Long)
    Print ActualMacroWidth
End Sub

Sub RemappedContract(ByVal ActualMappedWidth As Long)
    Print ActualMappedWidth
End Sub

Function SelectedContract(ByRef InputText As String) As Long
    Return Len(InputText)
End Function

Function ContractBase.ReadValue(ByVal Amount As Long) As Long
    Return Amount + 1000
End Function

Function ContractBase.RequiredValue(ByVal Amount As Long) As Long
    Return Amount + 1000
End Function

Sub ContractBase.TouchValue(ByVal Amount As Long)
    This.SharedValue = Amount
End Sub

Function ChangedContract.ReadValue(ByVal RenamedAmount As Long) As Long
    Return RenamedAmount + 2000
End Function

Function ChangedContract.RequiredValue(ByVal Amount As Long) As Long
    Return Amount + 2000
End Function

Sub ChangedContract.TouchValue(ByVal Amount As Long)
    This.SharedValue = Amount
End Sub

Function MatchingVirtualContract.ReadValue(ByVal Amount As Long) As Long
    Return Amount + 3000
End Function

Function MatchingVirtualContract.RequiredValue(ByVal Amount As Long) As Long
    Return Amount + 3000
End Function

Sub MatchingVirtualContract.TouchValue(ByVal Amount As Long)
    This.SharedValue = Amount
End Sub

Sub AddedDefaultContract.TouchValue(ByVal Amount As Long)
    This.SharedValue = Amount
End Sub

Sub SeparateOverloadContract.TouchValue(ByVal FirstValue As Long, ByVal SecondValue As Long)
    This.SharedValue = FirstValue + SecondValue
End Sub

Sub NumericContractBase.StoreUnsigned(ByVal Amount As ULong)
    Print Amount
End Sub

Sub NumericContractBase.StoreFloat(ByVal Amount As Double)
    Print Amount
End Sub

Sub NumericContractBase.StoreFold(ByVal Amount As Long)
    Print Amount
End Sub

Sub NumericContractChild.StoreUnsigned(ByVal Amount As ULong)
    Print Amount
End Sub

Sub NumericContractChild.StoreFloat(ByVal Amount As Double)
    Print Amount
End Sub

Sub NumericContractChild.StoreFold(ByVal Amount As Long)
    Print Amount
End Sub

Function DefaultSourceOne() As Long
    Return 10
End Function

Function DefaultSourceTwo() As Long
    Return 20
End Function

Sub DynamicDefaultContractBase.StoreValue(ByVal Amount As Long)
    Print Amount
End Sub

Sub DynamicDefaultContractChild.StoreValue(ByVal Amount As Long)
    Print Amount
End Sub

Function SuppressedDefaultContract.ReadValue(ByVal Amount As Long) As Long
    Return Amount + 4000
End Function

Dim As ChangedContract Instance
Dim As ContractBase Ptr ThroughBase = @Instance
Print "base-default="; ThroughBase->ReadValue()
Print "derived-default="; Instance.ReadValue()

Dim As IntermediateContract Ptr ThroughGrandBase
Dim As GrandchildContract GrandInstance
ThroughGrandBase = @GrandInstance
GrandInstance.SharedValue = 42
ThroughGrandBase->SharedValue = 7
Print "base-field="; ThroughGrandBase->SharedValue
Print "derived-field="; GrandInstance.SharedValue

' end of test_signature_contracts.bas
