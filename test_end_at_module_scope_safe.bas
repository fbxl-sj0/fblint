/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_end_at_module_scope_safe.bas

    Purpose:

        Verify that a module-level `End` is not reported as if it were inside
        a procedure.

    Responsibilities:

        * Exercise the module-scope boundary of FBL-CF-005.

    This file intentionally does NOT contain:

        * A routine-level process termination.
'/

#lang "fb"

end

/' end of test_end_at_module_scope_safe.bas '/
