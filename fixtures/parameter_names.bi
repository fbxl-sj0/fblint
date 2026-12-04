'' Project: fb-linter parameter naming tests
'' File: parameter_names.bi
'' Purpose: Verify prototype names independently of final canonical names.
'' Responsibilities: Exact positive sites and intentionally unnamed interfaces.
'' This file intentionally does NOT provide foreign-library implementations.

declare sub HeaderUnnamed(byval as long, byref as long) ' EXPECT-NAME: byval,byref
sub HeaderUnnamed(byval FirstValue as long, byref SecondValue as long)
    print FirstValue + SecondValue
end sub

declare sub NamedPrototype(byval SourceName as long)
sub NamedPrototype(byval DifferentBodyName as long)
end sub

declare sub NoDefinition(byval as long)
declare function Imported cdecl alias "foreign_name"(byval as long) as long

type Callback as function(byval as long) as long
declare sub WithCallback(byval Handler as function(byval as long) as long)
sub WithCallback(byval Handler as function(byval as long) as long)
end sub

declare sub WithVariadic cdecl(byval as long, ...) ' EXPECT-NAME: byval
sub WithVariadic cdecl(byval ActualValue as long, ...)
end sub

declare sub SplitFormal(byval _ ' EXPECT-NAME: byval
    as long)
sub SplitFormal(byval ActualValue as long)
end sub

declare sub NoMode(as long) ' EXPECT-NAME: as
sub NoMode(ActualValue as long)
end sub

declare sub StringDefault(byref as string = "/' not a comment '/") ' EXPECT-NAME: byref
sub StringDefault(byref ActualValue as string = "/' not a comment '/")
end sub

declare sub WithJumpTable(byval as long) ' EXPECT-NAME: byval
sub WithJumpTable(byval SelectorValue as long)
    select case as const SelectorValue
    case 1, 3, 5
        print SelectorValue
    case else
        print 0
    end select
end sub

declare sub Commented(byval /' intentionally unused '/ as long)
sub Commented(byval ActualValue as long)
end sub
declare sub NestedCommented(byval /' tag /' nested '/ marker '/ as long)
sub NestedCommented(byval ActualValue as long)
end sub

namespace NamedTags
    type Tag
        Value as long
    end type
    declare sub TakeTag(byval as Tag) ' EXPECT-NAME-TAG: byval
    sub TakeTag(byval ActualTag as Tag)
    end sub
    declare sub TakePointer(byval as Tag ptr) ' EXPECT-NAME: byval
    sub TakePointer(byval ActualTag as Tag ptr)
    end sub
    declare sub TakeArray(() as Tag) ' EXPECT-NAME: ()
    sub TakeArray(ActualTags() as Tag)
    end sub
    declare sub TakeDimensions((any, any) as Tag) ' EXPECT-NAME: (any
    sub TakeDimensions(ActualTags(any, any) as Tag)
    end sub
end namespace

type BaseInterface extends object
    declare virtual sub Invoke(byval ActualValue as long)
end type
sub BaseInterface.Invoke(byval ActualValue as long)
end sub
type DerivedInterface extends BaseInterface
    declare sub Invoke(byval as long) override ' EXPECT-NAME: byval
end type
sub DerivedInterface.Invoke(byval ActualValue as long)
end sub
type AbstractInterface extends BaseInterface
    declare abstract sub Invoke(byval as long) override ' EXPECT-NAME: byval
end type

#define PARAM_TYPE long
declare sub ExpandedType(byval as PARAM_TYPE)
sub ExpandedType(byval ActualValue as long)
end sub
#define FORMAL_FROM_MACRO byval as long
declare sub ExpandedFormal(FORMAL_FROM_MACRO)
sub ExpandedFormal(byval ActualValue as long)
end sub

declare sub Suppressed(byval as long) ' fblint:disable-line FBL-API-020; EXPECT-NAME-SUPPRESSED: byval
sub Suppressed(byval ActualValue as long)
end sub

const EmojiPrefix = "😁": declare sub UnicodeSite(byval as long) ' EXPECT-NAME: byval
sub UnicodeSite(byval ActualValue as long)
end sub

'' end of parameter_names.bi
