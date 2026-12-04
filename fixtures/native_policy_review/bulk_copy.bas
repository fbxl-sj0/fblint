' Project: fb-linter native array bulk copying
' File: bulk_copy.bas
' Purpose: Measure original scalar FOR and indexed-copy observations.
' Responsibilities: Native bounds, offsets, ownership and assignment shapes.
' This file intentionally does NOT execute uninitialized copy examples.
#lang "fb"

sub copies()
    dim source_values(2 to 10) as long
    dim destination(3 to 11) as long
    for index_value as long = 2 to 10 ' BULKCOPY: for
        destination(index_value + 1) = source_values(index_value)
    next index_value
    for reverse_index as long = 10 to 2 step -1 ' BULKCOPY: for
        destination(reverse_index + 1) = source_values(reverse_index)
    next reverse_index
    dim second_source(0 to 3) as long
    dim second_destination(0 to 3) as long
    for multiple_index as long = 0 to 3 ' BULKCOPY: for
        destination(multiple_index + 3) = source_values(multiple_index + 2)
        second_destination(multiple_index) = second_source(multiple_index)
    next multiple_index
end sub

sub nontrivial_elements()
    dim strings_source(0 to 1) as string
    dim strings_destination(0 to 1) as string
    for string_index as long = 0 to 1
        strings_destination(string_index) = strings_source(string_index)
    next string_index
    dim floats_source(0 to 1) as single
    dim floats_destination(0 to 1) as single
    for float_index as long = 0 to 1
        floats_destination(float_index) = floats_source(float_index)
    next float_index
end sub
sub unsafe_copies()
    dim a(0 to 7) as long
    dim b(0 to 7) as long
    for self_index as long = 0 to 6
        a(self_index + 1) = a(self_index)
    next self_index
    for stride_index as long = 0 to 6 step 2
        b(stride_index) = a(stride_index)
    next stride_index
    for other_work as long = 0 to 3
        b(other_work) = a(other_work)
        print other_work
    next other_work
    for unsafe_limit as long = 0 to 8
        b(unsafe_limit) = a(unsafe_limit)
    next unsafe_limit
    for dependent as long = 0 to 6
        b(dependent) = a(dependent)
        a(dependent) = b(dependent + 1)
    next dependent
end sub
' end of bulk_copy.bas
