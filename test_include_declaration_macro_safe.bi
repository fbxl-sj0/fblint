/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_include_declaration_macro_safe.bi

    Purpose:

        Verify that a known macro expanding into a private routine definition
        is not treated as executable work at public include scope.

    Responsibilities:

        * Define a declaration-generating function-like macro.
        * Invoke it after its definition has established its expansion form.
        * Define a private constructor outside its UDT declaration.
        * Define an operator body outside its UDT declaration.

    This file intentionally does NOT contain:

        * Include-scope executable statements.
'/

#ifndef TEST_INCLUDE_DECLARATION_MACRO_SAFE_BI
#define TEST_INCLUDE_DECLARATION_MACRO_SAFE_BI

#macro test_include_declaration_macro(name)
private function name() as integer
	return 1
end function
#endmacro

test_include_declaration_macro(TestIncludeDeclarationMacro)

type TestIncludePrivateConstructor
    private:
        value as integer

    declare constructor()
end type

private constructor TestIncludePrivateConstructor()
end constructor

type TestIncludeOperator
    value as integer

    declare operator cast() as integer
end type

operator TestIncludeOperator.cast() as integer
    return value
end operator

#endif

/' end of test_include_declaration_macro_safe.bi '/
