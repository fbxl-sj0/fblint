' Project: fb-linter declaration regression
' File: test_declaration_types.bi
' Purpose: Exercise included declaration grammar and suppression boundaries.
' Responsibilities: An inferred constant and an explicitly typed pair.
' This file intentionally does NOT contain a stand-alone entry point.
#Ifndef FB_LINTER_TEST_DECLARATION_TYPES_BI
#Define FB_LINTER_TEST_DECLARATION_TYPES_BI
Const IncludedInferred = 5 ' EXPECT: FBL-DECL-018@IncludedInferred
Dim As Long includedLeft, includedRight ' EXPECT: FBL-DECL-016@Dim
#EndIf
' end of test_declaration_types.bi
