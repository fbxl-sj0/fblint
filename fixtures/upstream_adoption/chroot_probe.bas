' Project: fb-linter chroot checker qualification
' File: chroot_probe.bas
' Purpose: Exercise successful, failed and completed chroot paths.
' Responsibilities: Stable native call, result-routing and control-flow cases.
' This file intentionally does NOT provide POSIX implementations or link.

#Lang "fb"

Extern "C"
    Declare Function posix_chroot CDecl Alias "chroot" ( _
        ByRef path As Const ZString) As Long
    Declare Function posix_chdir CDecl Alias "chdir" ( _
        ByRef path As Const ZString) As Long
    Declare Sub ordinary_call CDecl Alias "ordinary_call" ()
End Extern

' -------------------------------------------------------------------------
' Upstream state transitions
' -------------------------------------------------------------------------

Sub WarnAfterUncheckedChroot()
    posix_chroot "/srv/jail"
    ordinary_call                         ' expect FBL-SEC-034
End Sub

Sub QuietAfterRootDirectory()
    posix_chroot "/srv/jail"
    posix_chdir "/"
    ordinary_call
End Sub

Sub WarnAfterOtherDirectory()
    posix_chroot "/srv/jail"
    posix_chdir "../"
    ordinary_call                         ' expect FBL-SEC-034
End Sub

Sub QuietWithoutLaterCall()
    posix_chroot "/srv/jail"
    posix_chdir "/usr"
End Sub

' -------------------------------------------------------------------------
' Return-value routing
' -------------------------------------------------------------------------

Sub QuietFailureBranch()
    Dim As Long result = posix_chroot("/srv/jail")
    If result = -1 Then
        ordinary_call
    End If
End Sub

Sub WarnSuccessBranch()
    Dim As Long result = posix_chroot("/srv/jail")
    If result = -1 Then
        posix_chdir "../"
    Else
        ordinary_call                     ' expect FBL-SEC-034
    End If
End Sub

Sub DirectResultBranches()
    If posix_chroot("/srv/jail") = 0 Then
        ordinary_call                     ' expect FBL-SEC-034
    Else
        posix_chdir "../"
    End If
End Sub

Sub DirectFailureBranch()
    If posix_chroot("/srv/jail") = -1 Then
        ordinary_call
    End If
End Sub

' -------------------------------------------------------------------------
' Literal, identity and reset boundaries
' -------------------------------------------------------------------------

Sub RootFromVariable()
    Dim As ZString * 2 root_path = "/"
    posix_chroot "/srv/jail"
    posix_chdir root_path
    ordinary_call                         ' expect FBL-SEC-034
End Sub

Sub RootFromFoldedExpression()
    posix_chroot "/srv/jail"
    posix_chdir Left("/ignored", 1)
    ordinary_call                         ' expect FBL-SEC-034
End Sub

Sub ReenteredAfterCompletedJail()
    posix_chroot "/first"
    posix_chdir "/"
    posix_chroot "/second"
    ordinary_call                         ' expect FBL-SEC-034
End Sub

Namespace LocalApi
    Declare Function local_chroot(ByRef path As Const ZString) As Long
    Declare Function local_chdir(ByRef path As Const ZString) As Long
End Namespace

Sub LocalLookalikesStayQuiet()
    LocalApi.local_chroot "/srv/jail"
    LocalApi.local_chdir "/"
    ordinary_call
End Sub

' -------------------------------------------------------------------------
' Multi-call source evaluation
' -------------------------------------------------------------------------

Function ValueCall(ByVal value As Long) As Long
    ordinary_call
    Return value
End Function

Sub OrdinaryCallConsumesChrootResult()
    ValueCall(posix_chroot("/srv/jail"))   ' expect FBL-SEC-034
End Sub

' end of chroot_probe.bas
