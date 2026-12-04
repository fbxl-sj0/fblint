'' Project: fb-linter denied declaration tests
'' File: denied_declarations.bas
'' Purpose: Test distinct named kinds, real body formals and inherited contracts.
'' Responsibilities: Positive declarations, foreign controls and native behavior.
'' This file intentionally does NOT parse names or redefine compiler keywords.
#lang "fb"
#include "denied_declarations.bi"

namespace ProcedureNames
    declare sub foo(byval foo as long) ' EXPECT-NAME: foo,1
    sub foo(byval readableValue as long)
    end sub
    declare sub Unimplemented(byval foo as long)
    declare sub Renamed(byval foo as long)
    sub Renamed(byval readableValue as long)
    end sub
    sub ActualBody(byval quux as long) ' EXPECT-NAME: quux,1
        dim baz as long ' EXPECT-NAME: baz,1
    end sub
end namespace

namespace PropertyNames
    type RecordValue
        Storage as long
        declare property foo() as long ' EXPECT-NAME: foo,1
        declare property foo(byval quux as long) ' EXPECT-NAME: foo,1
    end type
    property RecordValue.foo() as long
        return 0
    end property
    property RecordValue.foo(byval quux as long) ' EXPECT-NAME: quux,1
    end property
end namespace

type InheritedBase extends object
    declare virtual sub foo(byval quux as long) ' EXPECT-NAME: foo,1
end type
sub InheritedBase.foo(byval quux as long) ' EXPECT-NAME: quux,1
end sub
type InheritedChild extends InheritedBase
    declare sub foo(byval quux as long) override
end type
sub InheritedChild.foo(byval quux as long)
    dim baz as long ' EXPECT-NAME: baz,1
end sub

namespace ForeignNames
    extern foo alias "external_foo" as long
    declare sub baz cdecl alias "external_baz"(byval quux as long)
    type ForeignRecord alias "external_record"
        foo as long
        declare sub baz()
    end type
end namespace

namespace PatternNames
    dim shared badOne as long ' EXPECT-PATTERN: badOne,1
    dim shared BAD2 as long ' EXPECT-PATTERN: BAD2,1
    dim shared notbadOne as long
    dim shared badAllowed as long
    const badConstant as long = 1 ' EXPECT-PATTERN: badConstant,1
end namespace

const UnicodeText as string = "😀": dim foo as long ' EXPECT-NAME: foo,1
dim baz as long ' fblint: disable-line FBL-NAME-008 REASON: suppression control. EXPECT-NAME-SUPPRESSED: baz,1
#if 0
dim quux as long
#endif

dim record as TypeNames.foo
record.baz = ConstantNames.foo
print record.baz

#define quux 7 ' EXPECT-NAME: quux,1
'' end of denied_declarations.bas
