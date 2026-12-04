# Project: fb-linter release publication
# File: publish_079.psd1
# Purpose: Declare exact evidence and inventory changes for the issue-link batch.
# Responsibilities: Immutable images, focused counts, warning reviews and smoke.
# This file intentionally does NOT execute publication or compiler rebuilding.
@{
    Ruleset='2026.10.079'
    LinterSHA256='AFEC129889EF602764FEBFC375089D0B9D3AD08F05CFBAD5355B666351AC03BF'
    PreviousSHA256='C6B8D3FB0C0682F2867F8756229ABCE0138B2BB6BDED0FD636A80D4BCA1BCD89'
    CompilerSHA256='D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E'
    PreviousReceipt='docs\UPSTREAM-AUDIT-078-INSTALL.json'
    Receipt='docs\UPSTREAM-AUDIT-079-INSTALL.json'
    CompiledInputs=104
    CatalogRules=560
    AggregateSuiteCount=77
    AffectedSuites=@('todo_comments','todo_links','recurring_rules','parameter_modes','decoded_suppressions',
        'source_unicode_rules','semantic_status','product_cli')
    FocusedEvidence=@(
        @{Suite='todo_links';Pattern='policy passed: 47 cases'},
        @{Suite='todo_comments';Pattern='policy passed: 41 cases'}
    )
    NativeControls=2
    LintReport='source-bounded-lint-079.jsonl'
    LintFiles=6
    ReviewedWarnings=59
    LintReview='Twenty-one existing main/SDK/include/complexity, length, I/O, growth and platform warnings retain their reviewed .078 intent. One paired initialization is deliberate. One explanatory HACK mention in the source comment and thirty-six deliberate fixture markers belong to the existing FBL006 policy, not default enforcement of the new issue-link rule.'
    BuildLog='linter-build-079.log'
    GccWarnings=12
    GccWarningReview='The same twelve initialized locals/output values/generated loop temporaries reviewed in .078 remain in unchanged CollectPath, PreserveBooleanReplayEncoding, SourceCacheRetainUnicode, included-suppression and formal-span routines. Guarded initialization is retained; no warning is disabled. The new comment helpers produce no GCC warning. FreeBASIC runtime checking remains enabled.'
    Inventory='docs\inventory-candidate-079.csv'
    InventoryCounts=@{mapped=135;partial=390;deferred=447;'not applicable'=2130}
    NewlyCompletedEntries=@('Ruff|TD003')
    SupportPaths=@('README.md','generate_rule_catalog.ps1','generate_upstream_rule_inventory.ps1','test_all.ps1',
        'test_todo_comments.ps1','test_todo_links.ps1','docs\RULES.md','docs\TODO-COMMENT-CHECKS.md',
        'docs\prepare_inventory_079.ps1','docs\publish_verified_linter.ps1','docs\publish_079.psd1',
        'fixtures\todo_links\todo_links_probe.bas','fixtures\todo_links\todo_links_controls.bas',
        'fixtures\todo_links\todo_links_policy.bas')
    Smoke=@(
        @{Name='probe';Path='fixtures\todo_links\todo_links_probe.bas';Rule='FBL-DOC-TODO-007';Sites=19;HonorSuppressions=$true},
        @{Name='controls';Path='fixtures\todo_links\todo_links_controls.bas';Rule='FBL-DOC-TODO-007';Sites=0;HonorSuppressions=$true},
        @{Name='policy';Path='fixtures\todo_links\todo_links_policy.bas';Rule='FBL-DOC-TODO-007';Sites=1;HonorSuppressions=$true},
        @{Name='policy-no-suppressions';Path='fixtures\todo_links\todo_links_policy.bas';Rule='FBL-DOC-TODO-007';Sites=4;HonorSuppressions=$false}
    )
    NextImplementation='Wide-encoding EOF newline policies, then the least complex remaining native families'
}
# end of publish_079.psd1
