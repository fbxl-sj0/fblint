' Project: fb-linter option-default policy fixtures
' File: option_base_policy.bas
' Purpose: Check the directive itself even when no array uses its default.
' Responsibilities: Repeats, keyword expansions, operand spelling and suppression.
' This file intentionally does NOT infer indexing defects or require array use.
#Lang "fblite"
#Define DefaultKind Base
#Define OptionKeyword Option
#Define WholeDirective Option Base 2
#Define WrappedDirective WholeDirective
Option Base 1 ' EXPECT-BASE:Option
Option Base 1 ' EXPECT-BASE:Option
Option DefaultKind 1 ' EXPECT-BASE:Option
OptionKeyword Base 1 ' EXPECT-BASE:OptionKeyword
WrappedDirective ' EXPECT-BASE:WrappedDirective
Option Base &H2 ' EXPECT-BASE:Option
    Option Base 2 ' EXPECT-BASE-SUPPRESSED:Option; fblint:disable-line FBL-OPT-004
Option Base _ ' EXPECT-BASE:Option
    3
Option Base 0
End 0
' end of option_base_policy.bas
