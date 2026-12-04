' Project: fb-linter native array use
' File: collection_read.bas
' Purpose: Exercise mutated and meaningfully used native collections.
' Responsibilities: Independent declaration-site expectations and access boundaries.
' This file intentionally does NOT execute uninitialized pointer examples.
#lang "fb"

type plain_item
    value as long
end type
declare sub expose(values() as long)

sub only_mutations()
    dim fixed_values(0 to 3) as long ' COLLECTION: fixed_values
    fixed_values(0) = 1
    fixed_values(1) += 2
    dim dynamic_values() as long ' COLLECTION: dynamic_values
    redim dynamic_values(0 to 3)
    dynamic_values(0) = 9
    redim preserve dynamic_values(0 to 7)
    erase dynamic_values
    dim cleared(0 to 1) as long ' COLLECTION: cleared
    erase cleared
    dim words(0 to 1) as string ' COLLECTION: words
    words(0) = "retained allocation effects"
    dim records(0 to 1) as plain_item ' COLLECTION: records
    records(0).value = 7
    dim pointers(0 to 1) as plain_item ptr ' COLLECTION: pointers
    pointers(0) = 0
end sub

sub queries()
    dim read_values(0 to 3) as long
    read_values(0) = 1
    print read_values(0)
    dim bounded() as long
    redim bounded(0 to 3)
    print ubound(bounded)
    dim located(0 to 1) as long
    located(0) = 1
    dim escaped as long ptr = @located(0)
    dim passed() as long
    redim passed(0 to 3)
    expose(passed())
    dim self_index(0 to 3) as long
    self_index(0) = 1
    self_index(self_index(0)) = 2
    dim explicit_update(0 to 1) as long
    explicit_update(0) = explicit_update(0) + 1
    dim pointed(0 to 1) as plain_item ptr
    pointed(0)->value = 7
    dim size_query(0 to 3) as long
    size_query(0) = sizeof(size_query)
    dim self_bounds() as long
    redim self_bounds(0 to 3)
    redim preserve self_bounds(0 to ubound(self_bounds) + 1)
end sub

sub no_access()
    dim unused(0 to 1) as long
    dim initialized(0 to 1) as long = {1, 2}
    static retained(0 to 1) as long
    retained(0) = 3
end sub

sub scopes()
    dim values(0 to 1) as long
    values(0) = 1
    scope
        dim values(0 to 1) as long ' COLLECTION: values
        values(0) = 7
    end scope
    print values(0)
end sub

#macro mutate(values)
    values(0) = 1
#endmacro
sub generated_use()
    dim values(0 to 1) as long
    mutate(values)
end sub

sub expose(values() as long)
    values(0) = 7
end sub
' end of collection_read.bas
