/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_variantinit_output_safe.bas

    Purpose:

        Verify that VariantInit's documented output pointer initializes the
        target symbol for later data-flow analysis.

    Responsibilities:

        - declare a minimal VariantInit-style output API
        - initialize a local through its address
        - read the initialized local

    This file intentionally does NOT contain:

        - COM bindings
        - uninitialized local reads
'/

#Lang "fb"

Declare Sub VariantInit (ByVal target As Any Ptr)

Dim As Integer initialized_value = Any

VariantInit(@initialized_value)
Print initialized_value

' end of test_variantinit_output_safe.bas
