' Project: fb-linter method-shadowing tests
' File: test_method_shadowing.bi
' Purpose: Declare inherited APIs with matching and distinct callable shapes.
' Responsibilities: Exact header sites and intentional overload controls.
' This file intentionally does NOT define bodies or run the observations.
#Pragma Once

Type PayloadAlias As Long
Type MethodBase Extends Object
    Hit As Long
    Declare Sub Reset()
    Declare Sub Change(ByRef ValueText As Long)
    Declare Sub AliasValue(ByVal ValueText As Long)
    Declare Sub Descriptor(Values(Any, Any) As Long)
    Declare Sub UnknownRank(Values() As Long)
    Declare Function Result(ByVal ValueText As Long) As Long
    Declare Const Function View() As Long
    Declare Virtual Function Dispatch() As Long
    Declare Property Setting() As Long
    Declare Property Setting(ByVal ValueText As Long)
    Declare Operator +=(ByVal ValueText As Long)
    Declare Static Function SharedResult(ByVal ValueText As Long) As Long
    Declare Sub Expanded()
    Declare Function NewVirtual() As Long
    Declare Sub RankControl(Values(Any) As Long)
    Declare Sub ScalarControl(ByVal ValueText As Long)
    Declare Const Function ConstControl() As Long
    Declare Sub ReferenceControl(ByRef ValueText As Const Long)
    Declare Sub TypeControl(ByVal ValueText As Long)
    Declare Sub CountControl()
    Declare Static Function StaticControl() As Long
    Declare Sub PrivateDerivedControl()
    Declare Property AccessorControl(ByVal IndexValue As Long) As Long
    Declare Sub ResetOverload Overload(ByVal ValueText As Long)
    Declare Sub ResetOverload Overload(ByVal ValueText As Double)
Protected:
    Declare Sub ProtectedReset()
Private:
    Declare Sub PrivateBaseControl()
End Type

#Define EXPANDED_METHOD Declare Sub Expanded()
Type MethodDerived Extends MethodBase ' EXPECT: FBL-METH-003@MethodDerived
    Declare Sub Reset() ' EXPECT: FBL-METH-003@Reset
    Declare Sub Change(ByVal ValueText As Long) ' EXPECT: FBL-METH-003@Change
    Declare Sub AliasValue(ByVal ValueText As PayloadAlias) ' EXPECT: FBL-METH-003@AliasValue
    Declare Sub Descriptor(Values(Any, Any) As Long) ' EXPECT: FBL-METH-003@Descriptor
    Declare Sub UnknownRank(Values(Any, Any) As Long) ' EXPECT: FBL-METH-003@UnknownRank
    Declare Sub Result(ByVal ValueText As Long) ' EXPECT: FBL-METH-003@Result
    Declare Const Function View() As Long ' EXPECT: FBL-METH-003@View
    Declare Function Dispatch() As Long
    Declare Property Setting() As Long ' EXPECT: FBL-METH-003@Setting
    Declare Property Setting(ByVal ValueText As Long) ' EXPECT: FBL-METH-003@Setting
    Declare Operator +=(ByVal ValueText As Long)
    Declare Function SharedResult(ByVal ValueText As Long) As Long ' EXPECT: FBL-METH-003@SharedResult
    EXPANDED_METHOD
    Declare Virtual Function NewVirtual() As Long ' EXPECT: FBL-METH-003@NewVirtual
    Declare Sub RankControl(Values(Any, Any) As Long)
    Declare Sub ScalarControl(Values(Any) As Long)
    Declare Function ConstControl() As Long
    Declare Sub ReferenceControl(ByRef ValueText As Long)
    Declare Sub TypeControl(ByVal ValueText As Double)
    Declare Sub CountControl(ByVal ValueText As Long)
    Declare Static Function ResetStatic() As Long
    Declare Static Function StaticControl() As Long
    Declare Sub PrivateBaseControl()
    Declare Property AccessorControl(ByVal ValueText As Long)
    Declare Sub ResetOverload(ByVal ValueText As Long) ' EXPECT: FBL-METH-003@ResetOverload
Protected:
    Declare Sub ProtectedReset() ' EXPECT: FBL-METH-003@ProtectedReset
Private:
    Declare Sub PrivateDerivedControl()
End Type

Type MethodMiddle Extends MethodBase
End Type
Type MethodLeaf Extends MethodMiddle
    Declare Sub Reset() ' EXPECT: FBL-METH-003@Reset
End Type
Type MethodSuppressed Extends MethodBase
    Declare Sub Reset() ' fblint: disable-line FBL-METH-003; intentional static API specialization. SUPPRESSED: FBL-METH-003@Reset
End Type
' end of test_method_shadowing.bi
