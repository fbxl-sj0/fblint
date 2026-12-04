' Project: fb-linter whole-binding conversion controls
' File: binding_cast.bas
' Purpose: Exercise local type choices with independently written expected sites.
' Responsibilities: Integer domains, all-use closure and observable boundaries.
' This file intentionally does NOT execute or provide runtime equivalence proof.
#lang "fb"
declare sub by_value(byval argument as longint)
declare sub by_reference(byref argument as longint)
declare function obtain() as long
dim shared shared_value as long = 7

sub positive()
    dim widened as long = 7 ' BINDING: widened
    by_value(clngint(widened))
    print clngint(widened)
    dim narrowed as longint = 7 ' BINDING: narrowed
    print clng(narrowed), clng(narrowed)
    dim sign_changed as long = 7 ' BINDING: sign_changed
    print culng(sign_changed), culng(sign_changed)
    dim negative_value as short = -32768 ' BINDING: negative_value
    print clngint(negative_value), clngint(negative_value)
    dim largest as ulongint = 18446744073709551615ull
    print clngint(largest), clngint(largest)
    dim zero_value as ulongint = 0 ' BINDING: zero_value
    print clngint(zero_value), clngint(zero_value)
    dim grouped as long = 7 ' BINDING: grouped
    print cast(longint, (grouped)), clngint((grouped))
    dim arithmetic as long = 2 + 3 ' BINDING: arithmetic
    print clngint(arithmetic), clngint(arithmetic)
end sub

sub quiet_controls(byval parameter_value as long)
    print clngint(parameter_value), clngint(parameter_value)
    print clngint(shared_value), clngint(shared_value)
    static static_value as long = 7
    print clngint(static_value), clngint(static_value)
    dim single_use as long = 7 ' BINDING: single_use
    print clngint(single_use)
    dim mixed_targets as long = 7
    print clngint(mixed_targets), cshort(mixed_targets)
    dim uncast_read as long = 7
    print clngint(uncast_read), clngint(uncast_read), uncast_read
    dim reassigned as long = 7
    reassigned = 9
    print clngint(reassigned), clngint(reassigned)
    dim modified as long = 7
    modified += 1
    print clngint(modified), clngint(modified)
    dim uninitialized as long = any
    print clngint(uninitialized), clngint(uninitialized)
    dim default_zero as long
    print clngint(default_zero), clngint(default_zero)
    dim returned as long = obtain() ' BINDING: returned
    print clngint(returned), clngint(returned)
    dim byref_value as long = 7
    by_reference(clngint(byref_value))
    print clngint(byref_value)
    dim pointer_value as long = 7
    dim alias_pointer as long ptr = @pointer_value
    print clngint(pointer_value), clngint(pointer_value)
    dim storage_size as long = 7
    print sizeof(storage_size), clngint(storage_size), clngint(storage_size)
    dim same_type as long = 7
    print clng(same_type), clng(same_type)
    dim too_large as longint = 2147483648ll
    print clng(too_large), clng(too_large)
    dim truncated as byte = 300
    print clngint(truncated), clngint(truncated)
    dim floating_value as single = 7 ' BINDING: floating_value
    print cdbl(floating_value), cdbl(floating_value)
    dim float_target as long = 7 ' BINDING: float_target
    print cdbl(float_target), cdbl(float_target)
    dim rounded_initializer as single = 0.1
    print cdbl(rounded_initializer), cdbl(rounded_initializer)
    dim fractional as double = 1.5
    print clng(fractional), clng(fractional)
    dim integral_float as double = 7.0 ' BINDING: integral_float
    print clng(integral_float), clng(integral_float)
    dim values(0 to 1) as long = {7, 8}
    print clngint(values(0)), clngint(values(0))
    var inferred = 7
    print clngint(inferred), clngint(inferred)
end sub

sub by_value(byval argument as longint)
    print argument
end sub
sub by_reference(byref argument as longint)
    argument += 1
end sub
function obtain() as long
    return 7
end function
' end of binding_cast.bas
