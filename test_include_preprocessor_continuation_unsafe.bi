/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_include_preprocessor_continuation_unsafe.bi

    Purpose:

        Verify detection of executable work at public-include scope.

    Responsibilities:

        * Keep a focused positive fixture for FBL-INC-005.

    This file intentionally does NOT contain:

        * Routine bodies that would legitimately contain executable code.
'/

#ifndef TEST_INCLUDE_PREPROCESSOR_CONTINUATION_UNSAFE_BI
#define TEST_INCLUDE_PREPROCESSOR_CONTINUATION_UNSAFE_BI

declare sub RunIncludeSideEffect( )

RunIncludeSideEffect( )

#endif

/' end of test_include_preprocessor_continuation_unsafe.bi '/
