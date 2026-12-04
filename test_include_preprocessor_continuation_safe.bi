/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_include_preprocessor_continuation_safe.bi

    Purpose:

        Verify that continued preprocessor conditions stay declarative.

    Responsibilities:

        * Exercise a parenthesized continuation line in a guarded include.
        * Prevent FBL-INC-005 from treating the condition as executable code.

    This file intentionally does NOT contain:

        * Include-scope executable statements.
'/

#ifndef TEST_INCLUDE_PREPROCESSOR_CONTINUATION_SAFE_BI
#define TEST_INCLUDE_PREPROCESSOR_CONTINUATION_SAFE_BI

#if (defined( __FB_WIN32__ ) or defined( __FB_LINUX__ )) and _
    not defined( __FB_64BIT__ )
    #define TEST_INCLUDE_CALLING_MODE stdcall
#else
    #define TEST_INCLUDE_CALLING_MODE cdecl
#endif

declare sub TestIncludePreprocessorContinuation TEST_INCLUDE_CALLING_MODE ( )

#endif

/' end of test_include_preprocessor_continuation_safe.bi '/
