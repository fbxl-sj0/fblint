' Project: fb-linter upstream comparison fixtures
' File: test_upstream_boolean_comparisons.bas
' Purpose: Exercise the applicable ordinary Boolean-comparison policies.
' Responsibilities: Exact Boolean domains, original operands and quiet boundaries.
' This file intentionally does NOT execute raw pointer accesses or assertions.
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

' This comparison deliberately has application-defined, non-Boolean behavior.
Operator = (ByRef LeftValue As CustomComparison, ByVal RightValue As Boolean) As Integer
    Return LeftValue.Value
End Operator

Sub CheckParameter(ByVal LocalFlag As Boolean, ByRef ReferencedFlag As Boolean)
    Dim As Boolean LocalResult
    LocalResult = LocalFlag = True ' EXPECT: 014
    LocalResult = False <> ReferencedFlag ' EXPECT: 014
End Sub

#Macro CompareFlag(Operand)
    ((Operand) <> False)
#EndMacro

Dim As Boolean Flag = True, OtherFlag = False
Dim As Boolean Flags(0 To 1) = {True, False}
Dim As Boolean Ptr FlagAddress = @Flag
Dim As FlagBox Holder
Dim As CustomComparison CustomValue
Dim As Integer Number = 2, Result
Dim As Any Ptr NullAddress

Result = Flag = True ' EXPECT: 014
Result = Flag = False ' EXPECT: 014
Result = Flag <> True ' EXPECT: 014
Result = Flag <> False ' EXPECT: 014
Result = True = Flag ' EXPECT: 014
Result = False = Flag ' EXPECT: 014
Result = True <> Flag ' EXPECT: 014
Result = False <> Flag ' EXPECT: 014
Result = (Flag) = EnabledValue ' EXPECT: 014
Result = Holder.Enabled <> DisabledValue ' EXPECT: 014
Result = Holder.Checked = True ' EXPECT: 014
Result = Flags(Number Mod 2) = False ' EXPECT: 014
Result = *FlagAddress <> False ' EXPECT: 014
Result = ReadFlag(Flag) = True ' EXPECT: 014
Result = CBool(Number) = False ' EXPECT: 014
Result = (Number < 5) = True ' EXPECT: 014
Result = (Flag AndAlso OtherFlag) <> False ' EXPECT: 014
Result = (Flag OrElse _
    OtherFlag) = True ' EXPECT: 014
Result = CompareFlag(ReadFlag(Flag)) ' EXPECT: 014; ANCHOR: CompareFlag

' Python's singleton checks include constant expressions outside conditions.
' FreeBASIC folds these, but its original EX operands still identify the test.
Result = True = False ' EXPECT: 014
Result = True <> False ' EXPECT: 014
Result = EnabledValue = DisabledValue ' EXPECT: 014
Result = (3 < 5) = True ' EXPECT: 014

' These are not interchangeable with testing an exact native Boolean value.
Result = Number = True
Result = Number <> False
Result = NullAddress = 0
Result = CustomValue = True
Result = Flag = OtherFlag
Result = 0 = 0
Result = CInt(True) = -1
Result = SizeOf(Flag = True)
#if True = True
    Result += 1
#endif
#assert True <> False

' end of test_upstream_boolean_comparisons.bas
