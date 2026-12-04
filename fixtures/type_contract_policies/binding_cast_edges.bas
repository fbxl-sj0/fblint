' Project: fb-linter whole-binding conversion boundaries
' File: binding_cast_edges.bas
' Purpose: Exercise lexical identity, macro ownership and integer limits.
' Responsibilities: Independently marked positive and quiet edge cases.
' This file intentionally does NOT provide runtime equivalence proof.
#lang "fb"
#define converted(value) clngint(value)
declare sub readonly_reference(byref value as const longint)

sub edge_controls()
    dim lower_limit as longint = -9223372036854775807ll - 1
    print culngint(lower_limit), culngint(lower_limit)
    dim unsigned_limit as ulongint = 4294967295ull ' BINDING: unsigned_limit
    print culng(unsigned_limit), culng(unsigned_limit)
    dim negative as long = -1
    print culng(negative), culng(negative)
    dim fits_byte as long = 255 ' BINDING: fits_byte
    print cubyte(fits_byte), cubyte(fits_byte)
    dim misses_byte as long = 256
    print cubyte(misses_byte), cubyte(misses_byte)
    dim shadowed as long = 7 ' BINDING: shadowed
    print clngint(shadowed), clngint(shadowed)
    scope
        dim shadowed as short = 8 ' BINDING: shadowed
        print clngint(shadowed), clngint(shadowed)
    end scope
    dim generated_read as long = 7
    print converted(generated_read), converted(generated_read)
    dim unevaluated as long = 7
    print clngint(unevaluated), clngint(unevaluated), sizeof(unevaluated)
    dim readonly_value as long = 7
    readonly_reference(clngint(readonly_value))
    print clngint(readonly_value)
    dim counted as long = 7
    for counted = 1 to 2
        print clngint(counted), clngint(counted)
    next counted
    type scalar_alias as long
    dim aliased_type as scalar_alias = 9 ' BINDING: aliased_type
    print clngint(aliased_type), clngint(aliased_type)
    dim negative_zero as double = -0.0 ' BINDING: negative_zero
    print csng(negative_zero), csng(negative_zero)
    dim precision_loss as ulongint = 9007199254740993ull
    print cdbl(precision_loss), cdbl(precision_loss)
    dim conditional_reference as long = 7
    readonly_reference(iif(-1, clngint(conditional_reference), 0ll))
    print clngint(conditional_reference)
    dim arithmetic_reference as long = 7
    readonly_reference(clngint(arithmetic_reference) + 0)
    print clngint(arithmetic_reference)
end sub
sub readonly_reference(byref value as const longint)
    print value
end sub
' end of binding_cast_edges.bas
