/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: translated_binding.bi

    Purpose:

        Model translated Windows ABI declarations for path-aware lint checks.

    Responsibilities:

        - provide a pointer-bearing native header structure
        - provide Any Ptr arithmetic that mirrors an external API macro

    This file intentionally does NOT contain:

        - application-owned serialized data
        - executable production behavior
'/

#ifndef FB_LINTER_TRANSLATED_BINDING_BI
#define FB_LINTER_TRANSLATED_BINDING_BI

type EXTERNAL_NOTIFICATION_HEADER
	window_handle as any ptr
	control_id as ulongint
end type

private function externalOffset _
	( _
		byval base_address as any ptr, _
		byval byte_offset as uinteger _
	) as any ptr
	function = base_address + byte_offset
end function

#endif

/' end of translated_binding.bi '/
