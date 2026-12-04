' Project: fb-linter compiler-owned design policies
' File: fb_linter_address_operator_rules.bi
' Purpose: Apply the opt-in restriction on native address-of overloads.
' Responsibilities: Select compiler operator identities and shared source anchors.
' This file intentionally does NOT parse signatures, ban other operators or rewrite APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ADDRESS_OPERATOR_RULES_BI
#Define FB_LINTER_ADDRESS_OPERATOR_RULES_BI

' -------------------------------------------------------------------------
' Address-overload policy
' -------------------------------------------------------------------------

' FreeBASIC spells unary address-of as @, not C++'s unary &. Its accepted
' procedure contract already distinguishes it from concatenation and And.
' Canonical prototype/body ownership and source freshness belong to the
' common operator pass, so this selector cannot diverge from that contract.
Sub RunAddressOperatorChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DESIGN-013", SelectedOperator = "address-of"
    RunSelectedOperatorPolicyChecks RootPath, RuleId, SelectedOperator
End Sub

#EndIf
' end of fb_linter_address_operator_rules.bi
