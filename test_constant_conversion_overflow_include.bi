' Project: FBLint regression tests
' --------------------------------
'
' File: test_constant_conversion_overflow_include.bi
'
' Purpose:
'
'     Emit a compiler warning from a source file included by a test module.
'
' Responsibilities:
'
'     - provide one out-of-range constant conversion from an include file
'
' This file intentionally does NOT contain:
'
'     - executable module-level statements

#Ifndef TEST_CONSTANT_CONVERSION_OVERFLOW_INCLUDE_BI
#Define TEST_CONSTANT_CONVERSION_OVERFLOW_INCLUDE_BI

Dim As Long includedNanValue = CInt(0.0 / 0.0)

#Endif

' end of test_constant_conversion_overflow_include.bi
