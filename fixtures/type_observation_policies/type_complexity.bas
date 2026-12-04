' Project: fb-linter written type complexity controls
' File: type_complexity.bas
' Purpose: Provide independently calculated declaration scores and boundaries.
' Responsibilities: Aliases, native callbacks, arrays, pointers and foreign ABI.
' This file intentionally does NOT execute callback storage.
#lang "fb"
type callback_alias as function(byval x as long, byval y as long) as long
type pointer_alias as long ptr
dim nested as function(byval a as function(byval x as long, byval y as long) as long, byval b as long) as long ' SHAPE: function|280
dim aliased as function(byval a as callback_alias, byval b as long) as long ' SHAPE: function|110
dim queried as typeof(nested) ' SHAPE: typeof|10
dim explicit_abi as function cdecl(byval a as long, byval b as long) as long ' SHAPE: function|30
dim as function(byval a as function(byval x as long, byval y as long) as long, byval b as long) as long callback_array(0 to 1), callback_scalar ' SHAPE: function|440
type holder
    fields(0 to 1) as function(byval a as function(byval x as long, byval y as long) as long, byval b as long) as long ' SHAPE: function|440
end type
declare sub consume(byval callback as function(a() as long) as long) ' SHAPE: function|120
print sizeof(function(byval a as function(byval x as long, byval y as long) as long, byval b as long) as long)
dim casted as any ptr = cptr(function(byval a as function(byval x as long, byval y as long) as long, byval b as long) as long, 0) ' SHAPE: any|11
dim at_limit as sub(byval a0 as long, byval a1 as long, byval a2 as long, byval a3 as long, byval a4 as long, byval a5 as long, byval a6 as long, byval a7 as long, byval a8 as long, byval a9 as long) ' SHAPE: sub|250
dim above_limit as sub(byval a0 as long, byval a1 as long, byval a2 as long, byval a3 as long, byval a4 as long, byval a5 as long, byval a6 as long, byval a7 as long, byval a8 as long, byval a9 as long) ptr ' SHAPE: sub|251
dim pointer_value as pointer_alias ptr ' SHAPE: pointer_alias|11
dim scalar_array(0 to 2) as long ' SHAPE: long|30
dim matrix(0 to 1, 0 to 1) as long ' SHAPE: long|30
dim dynamic_callbacks() as function(byval a as long) as long ' SHAPE: function|170
declare sub callback_array_parameter(callbacks() as function(byval a as long) as long) ' SHAPE: function|170
dim foreign_empty as sub cdecl() ' SHAPE: sub|0
extern "C"
    dim foreign_context as function(byval a as long, byval b as long) as long ' SHAPE: function|30
end extern
#define generated_callback function(byval a as function(byval x as long, byval y as long) as long, byval b as long) as long
dim macro_type as generated_callback
#define generated_argument function(byval x as long, byval y as long) as long
dim mixed_macro as function(byval a as generated_argument, byval b as long) as long ' SHAPE: function|280
' end of type_complexity.bas
