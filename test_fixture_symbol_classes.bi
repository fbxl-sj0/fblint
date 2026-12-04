' Project: fb-linter regression tests
' File: test_fixture_symbol_classes.bi
' Purpose: Supply compiler class codes needed by standalone reader fixtures.
' Responsibilities: Keep shared reader dependencies consistent with production.
' This file intentionally does NOT duplicate the full compiler symbol table.
#Ifndef FBLINT_TEST_FIXTURE_SYMBOL_CLASSES_BI
#Define FBLINT_TEST_FIXTURE_SYMBOL_CLASSES_BI
' FBC symb.bi supplies these wire class codes. Graph validation now checks
' assignment destinations and default inputs as well as optional formal spans.
Const FBLINT_SEMANTIC_SYMBOL_CLASS_VAR As LongInt = 1
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CONST As LongInt = 2
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PROC As LongInt = 3
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = 4
Const FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM As LongInt = 9
Const FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT As LongInt = 10
Const FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD As LongInt = 12
' The enum input reader also validates the base dtype from FBC symb.bi.
Const FBLINT_SEMANTIC_FBC_DATATYPE_ENUM As LongInt = 10
#EndIf
' end of test_fixture_symbol_classes.bi
