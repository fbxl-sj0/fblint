' Project: fb-linter upstream comparison fixtures
' File: test_upstream_boolean_assertions.bas
' Purpose: Cover compiler-typed comparisons in disabled assertion arguments.
' Responsibilities: Original bindings, compound inputs, macros and quiet domains.
' This file intentionally does NOT execute assertions or copy an expression parser.
#lang "fb"

Const EnabledValue As Boolean = CBool(1)
Const DisabledValue As Boolean = CBool(0)
Dim Shared As Integer ReadCount
Function ReadFlag(ByVal FlagValue As Boolean) As Boolean
    ReadCount += 1
    Return FlagValue
End Function
Type FlagBox
    Enabled As Boolean
    Declare Property Checked() As Boolean
End Type
Property FlagBox.Checked() As Boolean
    ReadCount += 1
    Return This.Enabled
End Property
Type CustomComparison
    Value As Integer
End Type
Operator = (ByRef LeftValue As CustomComparison, ByVal RightValue As Boolean) As Integer
    Return LeftValue.Value
End Operator
Sub CheckParameter(ByVal LocalFlag As Boolean, ByRef ReferencedFlag As Boolean)
    Assert(LocalFlag = True) ' EXPECT: 014; ANCHOR
    AssertWarn(False <> ReferencedFlag) ' EXPECT: 014; ANCHOR
End Sub
#Macro CheckFlag(Operand)
    Assert((Operand) <> False)
#EndMacro
Dim As Boolean Flag = True, OtherFlag = False
Dim As Boolean Flags(0 To 1) = {True, False}
Dim As Boolean Ptr FlagAddress = @Flag
Dim As FlagBox Holder
Dim As CustomComparison CustomValue
Dim As Integer Number = 2
Dim As Any Ptr NullAddress

Assert(Flag = True) ' EXPECT: 014; ANCHOR
AssertWarn(Flag = False) ' EXPECT: 014; ANCHOR
Assert(Flag <> True) ' EXPECT: 014; ANCHOR
AssertWarn(Flag <> False) ' EXPECT: 014; ANCHOR
Assert(True = Flag) ' EXPECT: 014; ANCHOR
AssertWarn(False = Flag) ' EXPECT: 014; ANCHOR
Assert(True <> Flag) ' EXPECT: 014; ANCHOR
AssertWarn(False <> Flag) ' EXPECT: 014; ANCHOR
Assert((Flag) = EnabledValue) ' EXPECT: 014; ANCHOR
Assert(Holder.Enabled <> DisabledValue) ' EXPECT: 014; ANCHOR
Assert(Holder.Checked = True) ' EXPECT: 014; ANCHOR
Assert(Flags(Number Mod 2) = False) ' EXPECT: 014; ANCHOR
Assert(*FlagAddress <> True) ' EXPECT: 014; ANCHOR
Assert(ReadFlag(Flag) = True) ' EXPECT: 014; ANCHOR
Assert(CBool(Number) = False) ' EXPECT: 014; ANCHOR
Assert((Number < 5) = True) ' EXPECT: 014; ANCHOR
Assert(IIf(Flag, True, False) = True) ' EXPECT: 014; ANCHOR
Assert((Flag AndAlso OtherFlag) <> False) ' EXPECT: 014; ANCHOR
Assert( _ ' EXPECT: 014; ANCHOR
    (Flag OrElse OtherFlag) = True)
CheckFlag(ReadFlag(Flag)) ' EXPECT: 014; ANCHOR
Assert(True = False) ' EXPECT: 014; ANCHOR
Assert(True <> False) ' EXPECT: 014; ANCHOR
Assert(EnabledValue = DisabledValue) ' EXPECT: 014; ANCHOR
Assert((3 < 5) = True) ' EXPECT: 014; ANCHOR

' These arguments are not redundant tests of a normalized Boolean value.
Assert(Flag)
AssertWarn(Flag)
Assert(Number = True)
Assert(False <> Number)
Assert(Flag = OtherFlag)
Assert(CustomValue = True)
Assert(NullAddress = 0)
Assert(3 = 5)
Assert(SizeOf(Flag = True) > 0)
Assert("True" = "False")
' end of test_upstream_boolean_assertions.bas
