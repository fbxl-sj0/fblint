/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_nested_type_scope_safe.bi

    Purpose:

        Preserve the declaration scope of an outer C++ type after a nested
        type ends.  C++ getter and setter overloads are valid members, not
        duplicate global declarations.

    This file intentionally does NOT contain:

        - a linked C++ implementation
        - executable program logic
'/

#pragma once

extern "c++"

type SampleContainer
    type Entry
        value as long
    end type

private:
    reserved as long
public:
    declare sub value(byval new_value as long)
    declare function value() as long
end type

end extern

/' end of test_nested_type_scope_safe.bi '/
