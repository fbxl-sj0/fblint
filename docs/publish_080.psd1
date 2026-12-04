# Project: fb-linter release publication
# File: publish_080.psd1
# Purpose: Pin the verified wide-source EOF and mixed-ending batch.
# Responsibilities: Exact images, native tests, source reviews and installed smoke.
# This file intentionally does NOT rebuild FBC or normalize installed sources.
@{
    Ruleset='2026.10.080'
    LinterSHA256='176F141E9DF3CA7D91A884193B75156585000F0DBE2E991201B19882D5A44DB9'
    PreviousSHA256='AFEC129889EF602764FEBFC375089D0B9D3AD08F05CFBAD5355B666351AC03BF'
    CompilerSHA256='D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E'
    PreviousReceipt='docs\UPSTREAM-AUDIT-079-INSTALL.json'
    Receipt='docs\UPSTREAM-AUDIT-080-INSTALL.json'
    CompiledInputs=105
    CatalogRules=560
    AggregateSuiteCount=78
    AffectedSuites=@('source_endings','todo_comments','todo_links','recurring_rules','string_literal_rules',
        'decoded_suppressions','semantic_status','product_cli','fix_rules','footer_rules','source_unicode_rules',
        'bidi_rules','semantic_schema27','semantic_metadata')
    FocusedEvidence=@(
        @{Suite='source_endings';Pattern='policy passed: 125 cases'},
        @{Suite='todo_links';Pattern='policy passed: 47 cases'},
        @{Suite='todo_comments';Pattern='policy passed: 41 cases'}
    )
    NativeControls=6
    LintReport='source-bounded-lint-080.jsonl'
    LintFiles=3
    ReviewedWarnings=23
    LintReview='Twenty-one existing main/SDK warnings retain the reviewed include-cycle, complexity/length, initialized scope, bounded growth, Windows paths, security-pattern, guarded file-close and Print intent. Two paired declarations in the new source-ending scalar loops intentionally initialize their cursors together. No diagnostic was disabled and no new module error remains.'
    BuildLog='linter-build-080.log'
    GccWarnings=12
    GccWarningReview='The same twelve previously reviewed initialized locals, output values and generated loop temporaries remain in CollectPath, PreserveBooleanReplayEncoding, SourceCacheRetainUnicode, included-suppression and formal-span readers. Added cache facts are initialized explicitly; new ending helpers emit no GCC warning. FreeBASIC runtime checks remain enabled; no warning is disabled.'
    Inventory='docs\inventory-candidate-080.csv'
    InventoryCounts=@{mapped=140;partial=385;deferred=447;'not applicable'=2130}
    NewlyCompletedEntries=@('Pylint|C0304','Pylint|C0305','Pylint|C0327','Ruff|W292','Ruff|W391')
    SupportPaths=@('README.md','generate_rule_catalog.ps1','generate_upstream_rule_inventory.ps1','test_all.ps1',
        'test_proposed_rules.ps1','test_source_endings.ps1','docs\RULES.md','docs\SOURCE-ENDING-CHECKS.md',
        'docs\prepare_inventory_080.ps1','docs\publish_verified_linter.ps1','docs\publish_080.psd1')
    Smoke=@(
        @{Name='missing-utf16le';SourceText='Dim eof_value As Integer';Encoding='utf16le';Rule='FBL-FMT-001';Sites=1;Line=1;Column=25;HonorSuppressions=$true},
        @{Name='extra-utf32be';SourceText="Dim eof_value As Integer`r`n`r`n";Encoding='utf32be';Rule='FBL-FMT-002';Sites=1;Line=2;Column=1;HonorSuppressions=$true},
        @{Name='mixed-utf16be';SourceText="Dim eof_value As Integer`r`nDim eof_other As Integer`n";Encoding='utf16be';Rule='FBL-FMT-003';Sites=1;Line=2;Column=1;HonorSuppressions=$true},
        @{Name='empty-utf32le';SourceText='';Encoding='utf32le';Rule='FBL-FMT-001';Sites=0;HonorSuppressions=$true},
        @{Name='suppressed-utf16le';SourceText="' FB-LINTER: DISABLE-NEXT-LINE FBL-FMT-001`nDim eof_value As Integer";Encoding='utf16le';Rule='FBL-FMT-001';Sites=0;HonorSuppressions=$true}
    )
    NextImplementation='Configured uniform-ending policy C0328, then Unicode trailing-whitespace coverage'
}
# end of publish_080.psd1
