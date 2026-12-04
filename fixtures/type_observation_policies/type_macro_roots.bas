' Project: fb-linter written type origin controls
' File: type_macro_roots.bas
' Purpose: Distinguish a physical callback root from a generated child type.
' Responsibilities: Equivalent inline, mixed and wholly generated type shapes.
' This file intentionally does NOT execute callbacks or change their ABI.
#lang "fb"
#define ChildCallback function (byval as function (byval as long) as long) as long
#define WholeCallback function (byval as ChildCallback) as long
dim InlineValue as function (byval as function (byval as function (byval as long) as long) as long) as long ' SHAPE_MACRO: function
dim MixedValue as function (byval as ChildCallback) as long ' SHAPE_MACRO: function
dim GeneratedValue as WholeCallback
dim TailValue as function (byval as function (byval as long) as long) as ChildCallback ' SHAPE_MACRO: function
' end of type_macro_roots.bas
