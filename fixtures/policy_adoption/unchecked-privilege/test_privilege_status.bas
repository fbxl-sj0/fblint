' Project: fb-linter security policy controls
' File: test_privilege_status.bas
' Purpose: Distinguish six discarded privilege statuses from actual value uses.
' Responsibilities: Exact selected aliases, ABI arities and discard ownership.
' This file intentionally does NOT execute identity-changing calls.
#lang "fb"
Declare Function UserIdentity Cdecl Alias "setuid"(ByVal user_id As ULong) As Long
Declare Function GroupIdentity Cdecl Alias "setgid"(ByVal group_id As ULong) As Long
Declare Function EffectiveUser Cdecl Alias "seteuid"(ByVal user_id As ULong) As Long
Declare Function EffectiveGroup Cdecl Alias "setegid"(ByVal group_id As ULong) As Long
Declare Function RealEffectiveUser Cdecl Alias "setreuid"(ByVal real_id As ULong, ByVal effective_id As ULong) As Long
Declare Function RealEffectiveGroup Cdecl Alias "setregid"(ByVal real_id As ULong, ByVal effective_id As ULong) As Long

Sub ConsumeStatus(ByVal status_value As Long)
    Print status_value
End Sub

Sub ReviewPrivileges(ByVal identity_value As ULong)
    UserIdentity(identity_value) ' PRIV: UserIdentity
    GroupIdentity(identity_value) ' PRIV: GroupIdentity
    EffectiveUser(identity_value) ' PRIV: EffectiveUser
    EffectiveGroup(identity_value) ' PRIV: EffectiveGroup
    RealEffectiveUser(identity_value, identity_value) ' PRIV: RealEffectiveUser
    RealEffectiveGroup(identity_value, identity_value) ' PRIV: RealEffectiveGroup
    UserIdentity identity_value ' PRIV: UserIdentity
    Dim result_value As Long = UserIdentity(identity_value)
    result_value = GroupIdentity(identity_value)
    Print EffectiveUser(identity_value)
    ConsumeStatus(EffectiveGroup(identity_value))
    If RealEffectiveUser(identity_value, identity_value) <> 0 Then Print "failed"
    Print CInt(RealEffectiveGroup(identity_value, identity_value))
    Print SizeOf(UserIdentity(identity_value))
End Sub

Function ForwardStatus(ByVal identity_value As ULong) As Long
    Return UserIdentity(identity_value)
End Function
' end of test_privilege_status.bas
