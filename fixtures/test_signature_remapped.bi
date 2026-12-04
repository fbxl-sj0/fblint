' Project: fb-linter regression fixtures
' File: test_signature_remapped.bi
' Purpose: Verify that logical coordinates are not presented as physical names.
' Responsibilities: Supply a remapped declaration with a differently named body.
' This file intentionally does NOT contain procedure implementations.

#Pragma Once
#Line 1000 "logical_contract.bas"
Declare Sub RemappedContract(ByVal MappedWidth As Long)

' end of test_signature_remapped.bi
