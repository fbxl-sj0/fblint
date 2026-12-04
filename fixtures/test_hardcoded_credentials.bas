' Project: fb-linter hardcoded credential tests
' File: test_hardcoded_credentials.bas
' Purpose: Describe independent Ruff S105, S106 and S107 propositions.
' Responsibilities: Source names, literal contexts, controls and suppressions.
' This file intentionally does NOT contain usable credentials or execute calls.
#Lang "fb"

Type CredentialBox
    Password As String
    Ordinary As String
End Type

Declare Sub AcceptSecrets(ByVal api_token As String, _
    ByVal ordinary As String = "ordinary-call-default")
Declare Sub CredentialDefaults(ByVal password As String = "password-default", ByVal ordinary As String = "ordinary-default", ByVal empty_token As String = "") ' CRED:FBL-SEC-018:"password-default":1:1
Declare Sub SuppressedDefault(ByVal secret As String = "suppressed-default") ' fblint: disable-line FBL-SEC-018 CRED-SUPPRESSED:FBL-SEC-018:"suppressed-default":1:1

#Define CREDENTIAL_LITERAL "macro-secret"

Sub ExerciseCredentials(ByVal passphrase As String)
    Dim Password As String = "initializer-secret" ' CRED:FBL-SEC-016:"initializer-secret":1:1
    Dim Token As String
    Token = "assignment-token" ' CRED:FBL-SEC-016:"assignment-token":1:1
    passphrase = "parameter-assignment" ' CRED:FBL-SEC-016:"parameter-assignment":1:1
    Dim Item As CredentialBox
    Item.Password = "field-assignment" ' CRED:FBL-SEC-016:"field-assignment":1:1
    Dim api_token_value As String
    api_token_value = CREDENTIAL_LITERAL ' CRED:FBL-SEC-016:CREDENTIAL_LITERAL:1:1
    If Password = "comparison-value" Then Print Password ' CRED:FBL-SEC-016:"comparison-value":1:1
    If "reverse-comparison" <> passphrase Then Print passphrase ' CRED:FBL-SEC-016:"reverse-comparison":1:1
    AcceptSecrets("call-token", "ordinary-call") ' CRED:FBL-SEC-017:"call-token":1:1
    AcceptSecrets("suppressed-call", "ordinary-call") ' fblint: disable-line FBL-SEC-017 CRED-SUPPRESSED:FBL-SEC-017:"suppressed-call":1:1
    Token = "suppressed-assignment" ' fblint: disable-line FBL-SEC-016 CRED-SUPPRESSED:FBL-SEC-016:"suppressed-assignment":1:1

    Dim Compass As String = "not-a-password-name"
    Dim PasswordHash As String = "camel-case-does-not-match"
    Dim Tokenizer As String = "not-a-token-segment"
    Dim Secretary As String = "not-a-secret-segment"
    Dim Ordinary As String = "ordinary-literal"
    Token = ""
    Token = "joined" + "literal"
    AcceptSecrets("", "ordinary-call")
End Sub

' end of test_hardcoded_credentials.bas
