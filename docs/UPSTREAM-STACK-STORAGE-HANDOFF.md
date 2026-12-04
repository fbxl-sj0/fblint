# Complete fixed stack-storage inputs

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private packet:
`C:\fblint\build\stack-storage-work`, parent label-presence READY
`6B4A2B14FB901BDD13E2036E33279294E69C26DA13F2991D89E6585F4FF87BAA`.

Existing FBL524 and FBL525 use native compiler sizes. Their actual gap was
silent omission: a missing fixed-array element count was treated as zero
storage. The parent accepts the damaged control and publishes only the first
procedure's warnings. The revised consumer refuses both policies atomically
when the later eligible local lacks resolved size or procedure ownership.
It also checks raw source revisions before publishing, including clean roots.

The single logical source change is `src/fb_linter_stack_storage_rules.bi`.
The `src/fb_linter.bas` private copy is unchanged include routing. Byte-exact
adoption patch: `stack-storage-consumer-adoption.patch`, SHA256
`B84AB630DC01F8563204F921D63B49887C495C8C8D513E21ACD7C3D896C61086`.
Use `STACK-STORAGE-ADOPTION01.json` for exact preimages. Apply after the parent
chain; reconcile intervening shared edits rather than overwrite them.

Consumer: `C:\fblint\build\stack-storage-work\fb_linter.exe`
SHA256 `BF8C3D1114DEC7D3B297062EA28A4FB21B8969746B3BA4172B70265064B28A8B`.
Reused compiler: `C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
No compiler rebuild, new capability, reader grammar, registry, defaults or
threshold changes were needed. Compiler facts already supply these sizes.

Qualification: 28 focused behavior checks plus one byte-exact patch
replay, 817 pinned graph files and 875 actual includes. The
runtime-checked streamed consumer build passed with zero source drift.
The checks cover exact/over thresholds, scoped frame accumulation and scalar
aggregates on Win64, Win32 and Linux x86-64; binary transport; static/shared,
dynamic and parameter exclusions; header/macro locations; missing/zero/negative
array counts; missing/invalid owners; zero element bytes; atomic refusal;
stale large and clean roots; automatic compiler export; worker routing;
rule independence; suppression; no-semantic operation; no-write fixes; and
UTF-8 BOM/UTF-16 little- and big-endian sources.

Installed strict source lint: 15 changed/routing and fixture files,
zero errors, 4 inherited warnings from the unchanged main routing file.
Generated C and objects were removed, freeing 112076009 bytes.
The redundant exploratory probe was also removed after retaining its actual
output and exact deletion identities in `PROBE-CLEANUP01.json`.

Scope remains a declared-storage advisory: fixed arrays and explicit automatic
values. Backend frame padding, compiler temporaries, parameters, return storage
and dynamic payloads remain excluded. Source verification holds one file at a
time with the existing declaration-policy cumulative allowance of 64 MiB.
No large-storage fixture procedure is executed. There is no automatic rewrite.

Dedicated integration owns shared composition, combined acceptance, installation
and official inventory decisions. This packet applies no shared source changes,
claims no installed/current-source acceptance and grants zero inventory credit.
The global rule-implementation goal remains open. Preserve peer reservations
and all sealed parent packets.
