'
' Project: fb-linter regression suite
' -----------------------------------
'
' File: generated_const_binding.bi
'
' Purpose:
'
'     Model a translated declaration whose parameter name suggests immutable
'     text without asserting that its external ABI contract is incomplete.
'
' This file intentionally does NOT establish the external API's mutability.
'

#Lang "fb"

#ifndef FB_LINTER_GENERATED_CONST_BINDING_BI
#define FB_LINTER_GENERATED_CONST_BINDING_BI

' This deliberately long external declaration note models an imported macro spelling whose generated form should retain upstream labels such as café.
Declare Function external_text cdecl Alias "external_text" (ByVal text As ZString Ptr) As Long

#endif

' end of generated_const_binding.bi
