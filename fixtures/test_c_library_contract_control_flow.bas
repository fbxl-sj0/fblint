''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_library_contract_control_flow.bas
''
'' Purpose:
''
''     Exercise reachability, macro origins and first-constraint ordering.
''
'' Responsibilities:
''
''     * distinguish reachable calls from compiler-retained dead blocks
''     * report macro expansions at their invocation sites
''     * publish only the first proven precondition failure for each call
''
'' This file intentionally does NOT contain:
''
''     * buffer-capacity cases
''     * host runtime execution
''     * source rewrites
''
#Lang "fb"

Extern "C"
    Declare Function ContractGetenv Alias "getenv" ( _
        ByVal NameText As ZString Ptr) As ZString Ptr
    Declare Function ContractIsalnum Alias "isalnum" ( _
        ByVal CharacterCode As Long) As Long
    Declare Function ContractFnmatch Alias "fnmatch" ( _
        ByVal PatternText As ZString Ptr, ByVal InputText As ZString Ptr, _
        ByVal Flags As Long) As Long
End Extern

#Define INVALID_ENVIRONMENT() ContractGetenv(CPtr(ZString Ptr, 0))

#Include Once "test_c_library_contract_include.bi"

Private Sub DeadAfterExit()
    Dim As Long IgnoredValue
    Exit Sub
    IgnoredValue = ContractIsalnum(300)
End Sub

Private Sub ExerciseControlFlow(ByVal RuntimeChoice As Long)
    Dim As Long IntegerResult
    Dim As ZString Ptr TextResult

    If 0 Then IntegerResult = ContractIsalnum(301)
    If RuntimeChoice Then _
        IntegerResult = ContractIsalnum(302) '' EXPECT[reachable-range]: 302

    TextResult = INVALID_ENVIRONMENT() '' EXPECT[macro-null]: INVALID_ENVIRONMENT
    IntegerResult = ContractFnmatch(CPtr(ZString Ptr, 0), CPtr(ZString Ptr, 0), 0) '' EXPECT[first-constraint]: CPtr(ZString Ptr, 0)

    If TextResult <> 0 AndAlso IntegerResult = &H7FFFFFFF Then Print *TextResult
End Sub

DeadAfterExit()
ExerciseControlFlow Len(Command(1))
IncludedContractCase()

'' end of test_c_library_contract_control_flow.bas
