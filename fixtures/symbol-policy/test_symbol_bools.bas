' Project: fb-linter regression fixtures
' File: test_symbol_bools.bas
' Purpose: Exercise canonical Boolean fields and caller-supplied formal slots.
' Responsibilities: Aliases, aggregates, prototypes, methods and ABI controls.
' This file intentionally does NOT require a foreign library or change an API.
#lang "fb"
Namespace BooleanPolicy
Type LogicalFlag As Boolean
Type OptionFlags ' EXPECT: FBL-DECL-025@OptionFlags
    As LogicalFlag Pending, Running
    Ready As Boolean = True
    Complete As Boolean
    BufferValues(0 To 3) As Boolean
    PointerValue As Boolean Ptr
    Static SharedFlag As Boolean
    Declare Sub Touch()
End Type
Dim OptionFlags.SharedFlag As Boolean
Sub OptionFlags.Touch()
End Sub
Type ThreeFlags
    As Boolean FirstFlag, SecondFlag, ThirdFlag
End Type
Type PackedFlags Field = 1
    As Boolean FirstFlag, SecondFlag, ThirdFlag, FourthFlag
End Type
Union AlternativeFlags
    As Boolean FirstFlag, SecondFlag, ThirdFlag, FourthFlag
End Union
Type FlagsBase Extends Object ' EXPECT: FBL-DECL-025@FlagsBase
    As Boolean FirstFlag, SecondFlag, ThirdFlag, FourthFlag
    Declare Abstract Sub Configure(ByVal FirstFlag As Boolean, ByRef SecondFlag As LogicalFlag, _
        ByVal ThirdFlag As Boolean, ByVal FourthFlag As Boolean) ' EXPECT-PREVIOUS: FBL-API-005@Configure
End Type
Type FlagsDerived Extends FlagsBase
    FifthFlag As Boolean
    Declare Sub Configure(ByVal FirstFlag As Boolean, ByRef SecondFlag As LogicalFlag, _
        ByVal ThirdFlag As Boolean, ByVal FourthFlag As Boolean) Override
End Type
Sub FlagsDerived.Configure(ByVal FirstFlag As Boolean, ByRef SecondFlag As LogicalFlag, _
    ByVal ThirdFlag As Boolean, ByVal FourthFlag As Boolean)
End Sub
Declare Sub PendingConfiguration(ByVal One As Boolean, ByVal Two As Boolean, _
    ByVal Three As Boolean, ByVal Four As Boolean) ' EXPECT-PREVIOUS: FBL-API-005@PendingConfiguration
Sub ConcreteConfiguration(ByVal One As LogicalFlag, ByRef Two As Boolean, _
    ByVal Three As Boolean, ByVal Four As Const LogicalFlag) ' EXPECT-PREVIOUS: FBL-API-005@ConcreteConfiguration
End Sub
Sub ArrayAndPointer(ByVal One As Boolean, ByVal Two As Boolean, ByVal Three As Boolean, _
    ArrayValue() As Boolean, ByVal PointerValue As Boolean Ptr)
End Sub
Type CallbackType As Sub(ByVal One As Boolean, ByVal Two As Boolean, ByVal Three As Boolean, ByVal Four As Boolean)
Type ConstructorFlags
    Value As Integer
    Declare Constructor(ByVal One As Boolean, ByVal Two As Boolean, ByVal Three As Boolean, ByVal Four As Boolean)
End Type
Constructor ConstructorFlags(ByVal One As Boolean, ByVal Two As Boolean, ByVal Three As Boolean, ByVal Four As Boolean) ' EXPECT: FBL-API-005@Constructor
End Constructor
Type PrototypeConstructorFlags ' EXPECT: FBL-API-005@PrototypeConstructorFlags; EXPECT: FBL-API-005@PrototypeConstructorFlags
    Value As Integer
    Declare Constructor(ByVal One As Boolean, ByVal Two As Boolean, ByVal Three As Boolean, ByVal Four As Boolean, ByVal ExtraValue As Byte)
    Declare Constructor(ByVal One As Boolean, ByVal Two As Boolean, ByVal Three As Boolean, ByVal Four As Boolean, ByVal ExtraValue As Short)
End Type
Declare Sub ForeignConfiguration Cdecl Alias "foreign_configuration"(ByVal One As Boolean, ByVal Two As Boolean, _
    ByVal Three As Boolean, ByVal Four As Boolean)
Type EnclosingOptions
    Type InnerOptions ' EXPECT: FBL-DECL-025@InnerOptions
        As Boolean FirstFlag, SecondFlag, ThirdFlag, FourthFlag
    End Type
    Values As InnerOptions
End Type
#If 0
Type InactiveFlags
    As Boolean FirstFlag, SecondFlag, ThirdFlag, FourthFlag
End Type
#EndIf
End Namespace
' end of test_symbol_bools.bas
