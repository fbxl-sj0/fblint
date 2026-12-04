' Project: fb-linter regression fixtures
' File: test_signature_contracts.bi
' Purpose: Supply separately declared API and inherited method contracts.
' Responsibilities: Cover named, unnamed, overloaded and virtual formals.
' This file intentionally does NOT contain procedure implementations.

#Ifndef TEST_SIGNATURE_CONTRACTS_BI
#Define TEST_SIGNATURE_CONTRACTS_BI

Declare Sub RenamedContract(ByVal WidthValue As Long, ByVal HeightValue As Long)
Declare Sub MatchingContract(ByVal Amount As Long)
Declare Sub UnnamedContract(ByVal As Long, ByVal NamedValue As Long)
Declare Function SelectedContract Overload(ByVal InputNumber As Long) As Long
Declare Function SelectedContract Overload(ByRef InputText As String) As Long
Declare Sub PrefixContract(ByVal CountValue As Long)
Declare Sub KeywordContract(ByVal Name As Long)
Declare Sub ArrayContract(OriginalItems() As Long)
Declare Sub ContinuedContract( _
    ByVal FirstValue As Long, _
    ByVal SecondValue As Long)
#Define CONTRACT_FORMAL_LABEL MacroWidth
Declare Sub MacroContract(ByVal CONTRACT_FORMAL_LABEL As Long)

Type ContractBase Extends Object
    SharedValue As Long
    Declare Virtual Function ReadValue(ByVal Amount As Long = 10) As Long ' EXPECT: FBL-API-013@Amount
    Declare Virtual Function RequiredValue(ByVal Amount As Long = 10) As Long ' EXPECT: FBL-API-013@Amount
    Declare Virtual Sub TouchValue(ByVal Amount As Long)
End Type

Type ChangedContract Extends ContractBase
    SharedValue As Long ' EXPECT: FBL-DECL-027@SharedValue
    Declare Function ReadValue(ByVal RenamedAmount As Long = 20) As Long Override ' EXPECT: FBL-API-013@RenamedAmount FBL-API-014@RenamedAmount FBL-API-015@RenamedAmount
    Declare Function RequiredValue(ByVal Amount As Long) As Long Override ' EXPECT: FBL-API-014@Amount
    Declare Sub TouchValue(ByVal Amount As Long)
End Type

Type MatchingVirtualContract Extends ContractBase
    Declare Function ReadValue(ByVal Amount As Long = 10) As Long Override ' EXPECT: FBL-API-013@Amount
    Declare Function RequiredValue(ByVal Amount As Long = 5 + 5) As Long Override ' EXPECT: FBL-API-013@Amount
    Declare Sub TouchValue(ByVal Amount As Long) Override
End Type

Type AddedDefaultContract Extends ContractBase
    Declare Sub TouchValue(ByVal Amount As Long = 7) Override ' EXPECT: FBL-API-013@Amount FBL-API-014@Amount
End Type

Type SeparateOverloadContract Extends ContractBase
    Declare Sub TouchValue Overload(ByVal FirstValue As Long, ByVal SecondValue As Long)
End Type

Type IntermediateContract Extends ContractBase
    OtherValue As Long
End Type

Type GrandchildContract Extends IntermediateContract
    SharedValue As Long ' EXPECT: FBL-DECL-027@SharedValue
End Type

Type PrivateFieldContract Extends Object
    Private:
    PrivateValue As Long
End Type

Type PrivateFieldChild Extends PrivateFieldContract
    PrivateValue As Long
End Type

Type ProtectedFieldContract Extends Object
    Protected:
    ProtectedValue As Long
End Type

Type ProtectedFieldChild Extends ProtectedFieldContract
    ProtectedValue As Long ' EXPECT: FBL-DECL-027@ProtectedValue
End Type

Type UnrelatedContract
    SharedValue As Long
End Type

Type SuppressedFieldContract Extends ContractBase
    SharedValue As Long ' fblint: disable-line FBL-DECL-027 REASON: deliberate separate storage. SUPPRESSED: FBL-DECL-027@SharedValue
End Type

Type CommentExampleContract Extends ContractBase
    /' fblint: disable-next-line FBL-DECL-027 '/
    SharedValue As Long ' EXPECT: FBL-DECL-027@SharedValue
End Type

Type NumericContractBase Extends Object
    Declare Virtual Sub StoreUnsigned(ByVal Amount As ULong = &hFFFFFFFFu) ' EXPECT: FBL-API-013@Amount
    Declare Virtual Sub StoreFloat(ByVal Amount As Double = 1.25) ' EXPECT: FBL-API-013@Amount
    Declare Virtual Sub StoreFold(ByVal Amount As Long = 4) ' EXPECT: FBL-API-013@Amount
End Type

Type NumericContractChild Extends NumericContractBase
    Declare Sub StoreUnsigned(ByVal Amount As ULong = 4u) Override ' EXPECT: FBL-API-013@Amount FBL-API-014@Amount
    Declare Sub StoreFloat(ByVal Amount As Double = 2.5) Override ' EXPECT: FBL-API-013@Amount FBL-API-014@Amount
    Declare Sub StoreFold(ByVal Amount As Long = (10 - 6)) Override ' EXPECT: FBL-API-013@Amount
End Type

Declare Function DefaultSourceOne() As Long
Declare Function DefaultSourceTwo() As Long

Type DynamicDefaultContractBase Extends Object
    Declare Virtual Sub StoreValue(ByVal Amount As Long = DefaultSourceOne()) ' EXPECT: FBL-API-013@Amount
End Type

Type DynamicDefaultContractChild Extends DynamicDefaultContractBase
    Declare Sub StoreValue(ByVal Amount As Long = DefaultSourceTwo()) Override ' EXPECT: FBL-API-013@Amount
End Type

Type SuppressedDefaultContract Extends ContractBase
    ' fblint: disable-next-line FBL-API-013,FBL-API-014 REASON: intentional static defaults.
    Declare Function ReadValue(ByVal Amount As Long = 99) As Long Override ' SUPPRESSED: FBL-API-013@Amount FBL-API-014@Amount
End Type

Type UnnamedVirtualContract Extends Object
    Declare Abstract Sub ReadValue(ByVal As Long = 1) ' EXPECT: FBL-API-013@ReadValue
End Type

Type UnnamedVirtualChild Extends UnnamedVirtualContract
    Declare Abstract Sub ReadValue(ByVal As Long = 2) Override ' EXPECT: FBL-API-013@ReadValue FBL-API-014@ReadValue
End Type

#EndIf
' end of test_signature_contracts.bi
