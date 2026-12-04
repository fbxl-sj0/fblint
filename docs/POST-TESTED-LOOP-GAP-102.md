<!-- Project: fb-linter upstream audit; File: POST-TESTED-LOOP-GAP-102.md -->

# Bottom-tested loop evidence

`cppcoreguidelines-avoid-do-while` remains deferred. No linter rule or completed
mapping is claimed for this probe. The
[primary LLVM implementation](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/cppcoreguidelines/AvoidDoWhileCheck.cpp)
matches real do-statements, including macros by default. Its readability concern
has a useful FreeBASIC counterpart in `Do ... Loop While/Until`, not every `Do`.

The fixed compiler `83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160`
accepted `post_tested_loop_probe_102.bas` in fb, fblite, deprecated and qb modes
for both win32 and Linux frontends. Output bodies were not executed. The eight
models are `post-tested-loop-102-<dialect>-<target>.tsv` in this directory.

Direct and constant bottom conditions have expression ownership on the closing
statement. That does not establish complete coverage. The two loops opened at
physical lines 63 and 66 use `CloseLoop` at lines 65 and 68. Both are genuinely
bottom-tested, but their generated closing statements own no `E` expressions.
An unconditional `Loop` can also own no expression. Absence is not proof that
a bottom condition was not written, and neither replacement-text matching nor
a fixture-name exception repairs that missing compiler observation.

A producer extension should record the accepted DO condition placement
(top, bottom or absent), its While/Until sense and source or expansion ownership
directly in the parser, before folding removes a constant condition. A consumer
can then classify all accepted forms without reconstructing them from source.
That compiler extension is left to coordinated FBC work. This isolated task
instead advances the assembler policy, whose native constructs and macro
origins are already available.

Probe source SHA256:
`72B66995226E4D90D5450C39A8F3290B0F8FFBB5CC0411F85728F2DAA4EBA96E`.
Source lint reported zero errors and three expected empty-body/loop advisories.

<!-- end of POST-TESTED-LOOP-GAP-102.md -->
