''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_library_contract_include.bi
''
'' Purpose:
''
''     Provide a physical include origin for a C library contract finding.
''
'' Responsibilities:
''
''     * retain one exact invalid call in an included source
''     * prove that the finding is attributed to this file
''
'' This file intentionally does NOT contain:
''
''     * external declarations
''     * an executable entry point
''
#Ifndef TEST_C_LIBRARY_CONTRACT_INCLUDE_BI
#Define TEST_C_LIBRARY_CONTRACT_INCLUDE_BI

Private Sub IncludedContractCase()
    Dim As ZString Ptr IncludedValue
    IncludedValue = ContractGetenv(CPtr(ZString Ptr, 0)) '' EXPECT[include-null]: CPtr(ZString Ptr, 0)
    If IncludedValue <> 0 Then Print *IncludedValue
End Sub

#EndIf

'' end of test_c_library_contract_include.bi
