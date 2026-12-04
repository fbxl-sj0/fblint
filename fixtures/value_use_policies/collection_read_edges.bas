' Project: fb-linter native array use
' File: collection_read_edges.bas
' Purpose: Exercise additional storage and source-origin boundaries.
' Responsibilities: Multidimensional stores, indirect writes and folded queries.
' This file intentionally does NOT execute pointer examples.
#lang "fb"

type nested_item
    value as long
end type
type outer_item
    inner as nested_item
end type

sub additional_stores()
    dim matrix(1 to 2, 3 to 4) as long ' COLLECTION: matrix
    matrix(1, 3) = 9
    dim compound(0 to 1) as long ' COLLECTION: compound
    compound(0) += 7
    dim first(0 to 1) as long ' COLLECTION: first
    dim second(0 to 1) as long ' COLLECTION: second
    erase first, second
    dim nested(0 to 1) as outer_item ' COLLECTION: nested
    nested(0).inner.value = 7
    redim declared_here(0 to 1) as long ' COLLECTION: declared_here
    declared_here(0) = 3
end sub

sub declaration_only()
    redim initialized_here(0 to 1) as long
end sub

sub meaningful_queries()
    dim folded(0 to 3) as long
    folded(0) = 9
    print lbound(folded)
    dim index_pointer(0 to 1) as long ptr
    *(index_pointer(0) + 1) = 9
    dim same_statement(0 to 3) as long
    same_statement(0) = ubound(same_statement)
    dim measured(0 to 3) as long
    measured(0) = 9
    print sizeof(measured)
end sub

#define ERASE_TARGET generated
sub expanded_erase()
    dim generated(0 to 1) as long
    erase ERASE_TARGET
end sub
' end of collection_read_edges.bas
