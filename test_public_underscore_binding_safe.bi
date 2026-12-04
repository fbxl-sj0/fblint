/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_public_underscore_binding_safe.bi

    Purpose:

        Preserve the normal C ABI convention where a public binding symbol
        begins with an underscore.

    This file intentionally does NOT contain:

        - private FreeBASIC implementation code
        - executable program logic
'/

#ifndef FB_LINTER_PUBLIC_UNDERSCORE_BINDING_SAFE_BI
#define FB_LINTER_PUBLIC_UNDERSCORE_BINDING_SAFE_BI

declare function _abi_public_entry(byval value as integer) as integer

#endif

/' end of test_public_underscore_binding_safe.bi '/
