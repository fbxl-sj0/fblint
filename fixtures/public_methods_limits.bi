' Project: fb-linter public API budget regressions
' File: public_methods_limits.bi
' Purpose: Check the default limit and distinguish direct from inherited APIs.
' Responsibilities: Independent 20/21 boundaries and expanded/inactive types.
' This file intentionally does NOT supply production method-counting logic.

#Pragma Once

Namespace PublicBudgetLimits

' FB-LINTER: DISABLE-NEXT-LINE FBL-DESIGN-010 -- deliberately retained public interface
Type IncludedMuted Extends Object ' SUPPRESSED-PUBLIC: 2
    Declare Sub firstEntry()
    Declare Static Sub secondEntry()
End Type

Type OverDefault Extends Object ' EXPECT-PUBLIC: 21
    Declare Sub entry01()
    Declare Sub entry02()
    Declare Sub entry03()
    Declare Sub entry04()
    Declare Sub entry05()
    Declare Sub entry06()
    Declare Sub entry07()
    Declare Sub entry08()
    Declare Sub entry09()
    Declare Sub entry10()
    Declare Sub entry11()
    Declare Sub entry12()
    Declare Sub entry13()
    Declare Sub entry14()
    Declare Sub entry15()
    Declare Sub entry16()
    Declare Sub entry17()
    Declare Sub entry18()
    Declare Sub entry19()
    Declare Sub entry20()
    Declare Sub entry21()
End Type

Type AtDefault Extends Object ' EXPECT-PUBLIC: 20
    Declare Sub entry01()
    Declare Sub entry02()
    Declare Sub entry03()
    Declare Sub entry04()
    Declare Sub entry05()
    Declare Sub entry06()
    Declare Sub entry07()
    Declare Sub entry08()
    Declare Sub entry09()
    Declare Sub entry10()
    Declare Sub entry11()
    Declare Sub entry12()
    Declare Sub entry13()
    Declare Sub entry14()
    Declare Sub entry15()
    Declare Sub entry16()
    Declare Sub entry17()
    Declare Sub entry18()
    Declare Sub entry19()
    Declare Sub entry20()
End Type

Type InheritedOnly Extends OverDefault ' EXPECT-PUBLIC: 0
End Type

#Macro DeclareExpandedApi(typeName)
    Type typeName Extends Object
        Declare Sub firstEntry()
        Declare Static Sub secondEntry()
    End Type
#EndMacro

DeclareExpandedApi(ExpandedApi) ' EXPANDED-PUBLIC: 2

#If 0
Type InactiveApi Extends Object
    Declare Sub firstEntry()
    Declare Sub secondEntry()
    Declare Sub thirdEntry()
End Type
#EndIf

End Namespace

' end of public_methods_limits.bi
