'' Project: fb-linter parameter naming tests
'' File: parameter_names.bas
'' Purpose: Exercise names in actual compiler-owned prototype occurrences.
'' Responsibilities: Definitions, overrides, callbacks and deliberate exclusions.
'' This file intentionally does NOT implement signature parsing or ABI changes.

#include once "parameter_names.bi"

declare sub RootUnnamed(byval as long) ' EXPECT-NAME: byval
sub RootUnnamed(byval ActualValue as long)
    print ActualValue
end sub

RootUnnamed(7)
HeaderUnnamed(11, 13)

'' end of parameter_names.bas
