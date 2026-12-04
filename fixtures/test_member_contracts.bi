' Project: fb-linter regression fixtures
' File: test_member_contracts.bi
' Purpose: Declare visibility, encapsulation and receiver contracts.
' Responsibilities: Real inheritance, fields and source-local suppressions.
' This file intentionally does NOT contain method implementations or repairs.

#Pragma Once

Type VisibilityBase Extends Object
Public:
    Declare Virtual Function Narrowed() As Integer
    Declare Virtual Function Unchanged() As Integer
Protected:
    Declare Virtual Function Widened() As Integer
Private:
    Declare Virtual Function PrivateSlot() As Integer
End Type

Type VisibilityChild Extends VisibilityBase
Private:
    Declare Function Narrowed() As Integer ' EXPECT: FBL-API-016@Narrowed
Public:
    Declare Function Widened() As Integer ' EXPECT: FBL-API-016@Widened
    Declare Function PrivateSlot() As Integer ' EXPECT: FBL-API-016@PrivateSlot
    Declare Function Unchanged() As Integer
End Type

Type SuppressedVisibility Extends VisibilityBase
Private:
    ' The changed access is an intentional adapter interface.
    Declare Function Narrowed() As Integer ' fblint: disable-line FBL-API-016 -- SUPPRESSED: FBL-API-016@Narrowed
End Type

Type ProtectedChild Extends VisibilityBase
Protected:
    Declare Function Narrowed() As Integer ' EXPECT: FBL-API-016@Narrowed
    Declare Function PrivateSlot() As Integer ' EXPECT: FBL-API-016@PrivateSlot
Private:
    Declare Function Widened() As Integer ' EXPECT: FBL-API-016@Widened
End Type

Type PrototypeChild Extends VisibilityBase
Private:
    Declare Abstract Function Unchanged() As Integer ' EXPECT: FBL-API-016@Unchanged
End Type

Type MemberLogic
Public:
    Exposed As Integer ' EXPECT: FBL-DECL-028@Exposed
    PointeeConst As Const Integer Ptr ' EXPECT: FBL-DECL-028@PointeeConst
    Immutable As Const Integer = 7
    FixedAddress As Integer Const Ptr = 0
    Static SharedCount As Integer
    Declare Sub UsesOwnField()
    Declare Function OtherObject(ByRef Other As MemberLogic) As Integer
    Declare Function OtherAlias(ByRef Other As MemberLogic) As Integer
    Declare Function CallsOther(ByRef Other As MemberLogic) As Integer
    Declare Function StaticOnly() As Integer
    Declare Function CompileTimeThis() As Integer
    Declare Function OwnAlias() As Integer
    Declare Function OwnAddress() As Any Ptr
    Declare Function MacroUsesThis() As Integer
    Declare Function SizeQueryThis() As Integer
    Declare Sub WithReceiver()
    Declare Function AssemblyBody() As Integer
    Declare Function SuppressedReceiver() As Integer
    Declare Static Function StaticHelper() As Integer
Protected:
    ExtensionState As Integer ' EXPECT: FBL-DECL-028@ExtensionState
Private:
    InternalState As Integer
End Type

Type ConstructedRecord
    StoredValue As Integer ' EXPECT: FBL-DECL-028@StoredValue
    Declare Constructor()
End Type

Type AdapterLogic
    ' Public layout is an intentional external contract.
    WireValue As Integer ' fblint: disable-line FBL-DECL-028 -- SUPPRESSED: FBL-DECL-028@WireValue
    Declare Sub SetValue(ByVal NewValue As Integer)
End Type

' end of test_member_contracts.bi
