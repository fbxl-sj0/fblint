' Project: fb-linter Core Foundation ownership qualification
' File: cf_retain_probe.bas
' Purpose: Measure compiler facts for Core Foundation reference-count flow.
' Responsibilities:
'   - Declare representative bodyless Core Foundation C interfaces.
'   - Exercise creation, borrowing, retaining, releasing, aliases and branches.
'   - Preserve physical markers for later focused rule qualification.
' This file intentionally does NOT contain:
'   - Core Foundation implementations or linkable runtime behavior.
'   - Objective-C ownership, autorelease-pool or interprocedural modeling.
' Targets: Darwin semantic frontend qualification; no executable is linked.
' Module API: Fixture procedures are semantic-model entry points only.

Type CFTypeRef As Const Any Ptr

Declare Function CFThingCreate Cdecl Alias "CFThingCreate" () As CFTypeRef
Declare Function CFThingCopy Cdecl Alias "CFThingCopy" () As CFTypeRef
Declare Function CFThingGetShared Cdecl Alias "CFThingGetShared" () As CFTypeRef
Declare Function CFRetain Cdecl Alias "CFRetain" ( _
    ByVal Value As CFTypeRef) As CFTypeRef
Declare Sub CFRelease Cdecl Alias "CFRelease" (ByVal Value As CFTypeRef)
Declare Function CFMakeCollectable Cdecl Alias "CFMakeCollectable" ( _
    ByVal Value As CFTypeRef) As CFTypeRef
Declare Function CFAutorelease Cdecl Alias "CFAutorelease" ( _
    ByVal Value As CFTypeRef) As CFTypeRef
Declare Sub CFThingUse Cdecl Alias "CFThingUse" (ByVal Value As CFTypeRef)

Sub LeakedCreate()
    Dim ObjectValue As CFTypeRef = CFThingCreate() ' EXPECT-LEAK:
End Sub

Sub BalancedCreate()
    Dim ObjectValue As CFTypeRef = CFThingCreate()
    CFRelease(ObjectValue)
End Sub

Sub DoubleRelease()
    Dim ObjectValue As CFTypeRef = CFThingCreate()
    CFRelease(ObjectValue)
    CFRelease(ObjectValue) ' EXPECT-RELEASED:
End Sub

Sub UseAfterRelease()
    Dim ObjectValue As CFTypeRef = CFThingCopy()
    CFRelease(ObjectValue)
    CFThingUse(ObjectValue) ' EXPECT-RELEASED:
End Sub

Sub ReleaseBorrowed()
    Dim ObjectValue As CFTypeRef = CFThingGetShared()
    CFRelease(ObjectValue) ' EXPECT-NOT-OWNED:
End Sub

Sub RetainedBorrowed()
    Dim ObjectValue As CFTypeRef = CFThingGetShared()
    CFRetain(ObjectValue)
    CFRelease(ObjectValue)
End Sub

Sub AliasRelease()
    Dim ObjectValue As CFTypeRef = CFThingCreate()
    Dim AliasValue As CFTypeRef = ObjectValue
    CFRelease(AliasValue)
End Sub

Sub BranchLeak(ByVal ReleaseIt As Long)
    Dim ObjectValue As CFTypeRef = CFThingCreate()
    If ReleaseIt <> 0 Then
        CFRelease(ObjectValue)
    End If
End Sub ' EXPECT-LEAK-PATH:

Sub NullCalls()
    CFRetain(0) ' EXPECT-NULL:
    CFRelease(0) ' EXPECT-NULL:
    CFMakeCollectable(0) ' EXPECT-NULL:
    CFAutorelease(0) ' EXPECT-NULL:
End Sub

Sub NullLocalAlias()
    Dim ObjectValue As CFTypeRef = 0
    Dim AliasValue As CFTypeRef = ObjectValue
    CFRelease(AliasValue) ' EXPECT-NULL-ALIAS:
End Sub

Sub GuardedCreate()
    Dim ObjectValue As CFTypeRef = CFThingCreate()
    If ObjectValue <> 0 Then
        CFRelease(ObjectValue)
    End If
End Sub

Sub GuardedNullLocal()
    Dim ObjectValue As CFTypeRef = 0
    If ObjectValue <> 0 Then
        CFRelease(ObjectValue)
    End If
End Sub

' end of cf_retain_probe.bas
