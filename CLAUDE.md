# CLAUDE.md — DEV_G2M_AI

**Take every record in the granted source tables and land all of it at
source-line grain, where any record can be traced from source to
destination:** every fact record classified into the semantic detail layer,
every pacing record in its own transformation stream (pacing has no semantic
model, D-21).

This document describes a **repeatable process**, not a one-time build. It
names no company, no lane and no table count. Those are declared per build.

Two companion documents. **Read them; do not summarise from this file.**

| | |
|---|---|
| `docs/sources.md` | This build's lanes and what M1 measured about them. Written during M1, not before. |
| `docs/design-rationale.md` | Why the architecture is shaped this way. Read once; consult when a rule looks arbitrary. |

Downstream consumer, not part of any build: `docs/workiva.md` (the Workiva reporting table, built today from iLevel). Read it only when a decision changes how these semantic tables could be consumed: investment key, currency, operating metrics.

Records of previous builds are in `docs/completed-builds/`. They are history,
not instructions: useful for seeing how a similar source was handled, never
authoritative for this one.

---

## 1. Invariants

These hold every run of every build. A build that breaks one is wrong even if
it reconciles.

1. **No filtering.** No `WHERE` clause anywhere excludes a source record.
2. **No aggregation.** Source-line grain from staging through semantic.
3. **No repair.** Malformed codes, inverted signs and contradictory labels are
   reported, never fixed. Fixing is inference.
4. **No invention.** No surrogate keys, no fuzzy matching, no bucketing an
   unclassified account into a plausible neighbour. `Unclassified` is a value.
5. **Completeness is a count.** `COUNT(*)`, per lane, exact, at every boundary.
6. **The classification table is the only classifier.**
7. **Seven tables in `SEMANTIC`**: the six detail tables and `SEM_AI_PACING`
   (D-51), and nothing else besides the procedures that build them. Drop every
   scratch object before a procedure returns.

---

## 2. What a build is

**One build covers one to three companies.** It runs in `DEV_G2M_AI`, is verified
against all six checks, and is then promoted out manually. **`DEV_G2M_AI`
accumulates:** each build adds its lanes' objects alongside every earlier
build's, and nothing is cleared.

```
the owner names the source schema CLN.<SOURCE>, arranges a load freeze on it
with its owner, and grants this build's tables
  -> M1 to M6 in DEV_G2M_AI, reading CLN.<SOURCE>
  -> all six checks pass
  -> the owner approves
  -> the owner promotes the code (CLN.UTIL.SPROC_PROMOTE) and inserts
     this build's classifications into the master
  -> the repo is archived (below)
  -> the load freeze ends; this build's CLN.<SOURCE> grants are revoked;
     its objects stay in DEV_G2M_AI
  -> next build
```

**Lanes are declared, never assumed.** A lane is one coherent source set that
gets its own staging and transformation models. The number of lanes, their
names and which tables belong to each are inputs to M1 — **ask the owner, do
not infer them.** A source system's own name is often not the lane name the
owner wants.

**Scope is the tables belonging to the declared lanes, not everything
visible.** A previous build's grants may not have been revoked, so the role can
see tables that have nothing to do with this build. M1 lists everything it can
see, then **assigns each table to a declared lane or marks it out of scope**,
and the owner confirms before any model is written. An out-of-scope table is
never staged and never profiled beyond identifying it.

**No count is fixed and none is reconciled against.** If the grants change
mid-build, that is a finding to report, not a check to fail.

**The source is one `CLN` schema, declared per build, and held still for the
whole build.** The owner names it at the start (`CLN.CLEAN`,
`CLN.BOX_INVESTMENT_DATA`, ...; called `CLN.<SOURCE>` here) and arranges a load
freeze on it with its owner for the length of the build. **Throughout this
document, the source `CLN.CLEAN` means this build's `CLN.<SOURCE>`**; code
names it directly. M1 records the source schema and the freeze window in
`docs/sources.md`, and the `last_altered` time of every in-scope table. **Before
each milestone's checks, compare `last_altered` with that record; if any table
changed, stop and tell the owner** — a reload mid-build moves figures between
milestones and the reconciliation no longer describes one extract. If the
build will outrun the freeze window, say so at M1 (D-43).

**Nothing is cleared between builds.** Every staging and transformation object
is lane-named, so a new build's tables and procedures sit beside earlier
builds' without collision. Three things are shared and grow by one piece per
lane: the classification table (rows keyed by `SOURCE_LANE`), the seeder (one
derivation branch per lane) and the six semantic models (one lane block each).
`SPROC_SEM_AI_MAIN` stays a `CREATE OR REPLACE` union of every lane's
transformation tables, earlier builds' included.

**A build changes only its own lanes.** It never edits, redeploys, drops or
calls another build's staging or transformation objects, never edits another
lane's seeder branch or semantic lane block, and never deletes or updates
another lane's classification rows. Earlier builds' `CLN.CLEAN` grants are
revoked, so their MAINs cannot run and are never called. Adding a branch to
the seeder and a block to each semantic model is the only change a build makes
to code that serves other lanes.

**A build may rebuild an existing lane (D-44).** The owner declares it at M1:
which existing lanes are rebuilt, and why (a source table changed, replaced or
was removed). A rebuilt lane keeps its name, so its classification rows and
the master's rows for it, corrections included, still apply. For a rebuilt
lane the build may:

- replace the lane's staging models, its transformation procedure and its
  three MAINs;
- replace the lane's branch in the seeder and its lane block in each of the six
  semantic models;
- retire objects that only the rebuilt lanes used (drop the procedure and its
  table in `DEV_G2M_AI` and remove its file from `sql/`). In a promoted
  environment the owner drops them by hand, because promotion never deletes.

It may not delete or update the lane's classification rows (except a re-seed under D-44). The merge stays
insert-only (the build's own snapshot, except a re-seed under D-44 or an attribute fill under D-53; the master follows D-47): existing keys keep their classification, and only keys new to
this extract are proposed.

**A rebuild must prove its keys did not move.** The key rule (D-05, D-06,
D-07) is the same as before, so the five-part key of every source line comes
out as it did. At M4, report for each rebuilt lane:

- existing keys the new staging reproduces;
- keys that are new in this extract, which must be explained by new data
  (new accounts, sites, months), never by a changed derivation;
- existing keys no longer produced (dead keys, kept, D-14).

If an existing account comes out under a different key, stop: that is a
derivation change, and it would orphan the master rows people have corrected.

Before the first redeploy, hash every downstream stream and semantic table both in full and excluding the columns this build changes, so M4 can show a column-level before/after diff.

Every lane not being rebuilt is covered by the earlier-build baseline in
check 5 as usual. The rebuilt lanes are excluded from that baseline and
covered by the key report above.

**The build's records are archived; its code is not.** Before a new build
starts, move into `docs/completed-builds/<build-name>/`:

- the whole of `docs/findings/`
- `docs/sources.md`
- `scripts/run_build.sql` and each `scripts/reconcile_{LANE}.sql`

**`sql/` stays.** It matches what is deployed in `DEV_G2M_AI`, every lane of
every build, and parity checks all of it. **What else stays** is what no build
changes: `scripts/parity_check.py`, `scripts/check_line_endings.py`,
`scripts/probes/SPROC_PROBE_FAULT.sql` (the parity self-test's probe, never
deployed), `scripts/MASTER_MERGE_D47.sql` (the owner-run D-47 merge, used at
every promotion), `.gitattributes`, these documents, and `docs/open-items.md` (items
raised by a build for the source owner or a later build; a build adds to it and
never archives it). Each build writes its own
lanes' MAINs and models and its own `run_build.sql`, and adds its branches to
the seeder and its blocks to the six semantic models.

**The owner does the archive, not the agent.** It happens between builds, when
no build is running, and it is the one operation that moves a `docs/findings/`
memo — which `AGENTS.md` otherwise forbids touching. **M1 confirms it has
happened before doing anything else:** `docs/findings/` should be empty,
`docs/sources.md` a blank template, `scripts/` holding only `parity_check.py`,
`check_line_endings.py`, `MASTER_MERGE_D47.sql` and `probes/SPROC_PROBE_FAULT.sql`, every lane found
under `sql/` or as a `SOURCE_LANE` in `DEV_G2M_AI` recorded in
`docs/completed-builds/`, and a parity check of `sql/` against `DEV_G2M_AI`
clean. **If
`docs/completed-builds/` does not exist, this is the first build; say so and
continue.** **If anything else is still populated, stop and tell the owner** —
a half-archived repo produces a build that silently rebuilds someone else's
company.
**Leave the old records in place and a new `M1.md` would overwrite a memo
`AGENTS.md` forbids touching.**

**Lane names must be unique across every build, not just within one.** The
master accumulates rows keyed by lane, so two companies both declaring a lane
called `GL` collide there and neither can be separated afterwards. At M1, check
the proposed names against `docs/completed-builds/` and against the
`SOURCE_LANE` values already in `DEV_G2M_AI` (the classification table and the
six semantic tables), and tell the owner what you found. **The build may read the master only to report the key-match rate and
conflicts with reviewed rows** (D-03), so report whether it holds any of the
proposed lanes; it never writes it, and the owner still confirms (§7). Do not build until the owner confirms the names are
free.

---

## 3. Architecture

```
CLN.CLEAN ──► STAGING ──► [seed] ──► TRANSFORMATION ──► SEMANTIC
                             │              ▲
                             └──────────────┘
              XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION
```

| Layer | Does | Reads |
|---|---|---|
| `STAGING` | Standardise. Types, dates, empty-string handling, unpivots, structural decomposition of account numbers. **Lossless.** Facts **and dictionaries** — anything the seed needs is staged. | `CLN.CLEAN` |
| *seed* | Extract every distinct classification key, propose a classification, insert keys not already present. | `STAGING` → writes `XREF_SNAPSHOT` |
| `TRANSFORMATION` | Join the classification, apply the sign, split into five streams. Lanes stay separate. | `STAGING` + `XREF_SNAPSHOT` |
| `SEMANTIC` | Union the lanes into six tables. Lanes converge here and only here. | `TRANSFORMATION` |

**Staging diverges by source. Transformation converges. Semantic is one place.**

Each source arrives in its own shape, so each gets its own staging model and no
two look alike. **Transformation is where that stops:** every lane produces the
same four `H1`-routed streams, with the same columns, at the same grain, under
the same rules. The fifth, `PACING`, keeps the lane's own columns (D-24). By the time anything reaches `SEMANTIC` the lanes are already comparable.

Adding a lane means staging models shaped like its source, one transformation
procedure shaped like everyone else's, and **six `UNION ALL` branches in
`SEMANTIC`.** If a new source seems to require a different semantic shape, that
is a signal the transformation layer has not finished its job.

**Reads flow downhill.** `SEMANTIC` never reads `CLN` or `XREF_SNAPSHOT`. **The
seed reads `STAGING` only** — which is why source dictionaries get staging
models alongside the facts.

**Staging carries the raw join keys through** — site code, department, account,
statistic account, `SOURCE_ITEM_ID`, the lane's line identifier, the record-type discriminator. A
key dropped in staging cannot be recovered downstream.

### Staging is lossless

No filters, no classification, no dropped rows, no aggregation. Duplicates are
kept, including duplicate lines within one file.

Source-to-staging reconciles in one of two forms, and **which form applies is
stated per model**:

| Source shape | Identity |
|---|---|
| Long | `count(source) = count(staged)` |
| Wide | `count(source) × columns unpivoted = count(staged)` |

The wide form is not `× 12` by default. Count the columns unpivoted and state
the number.

Splitting an account number into its segments is structural and belongs in
staging. Deciding what a segment means is a classification and does not.

**`RECORD_TYPE` is the one declared exception.** On a lane that states it in a
column, normalising two values is structural. On a lane that does not, deriving
it *is* a classification act — and it happens in staging anyway, because it is
a key part and the seed cannot resolve a key it has not been given. Derive it,
record the rule in `RECORD_TYPE_SOURCE`, and carry that column through to
semantic. It is the only classification staging performs.

### Five streams per lane

```
XFRM_{LANE}_INCOME_STATEMENT     H1 in Revenue, Expense, Below the Line,
                                    Allocations & Reserves
XFRM_{LANE}_BALANCE_SHEET        H1 = Balance Sheet
XFRM_{LANE}_OPERATING_METRICS    H1 = Statistic
XFRM_{LANE}_PACING               from the lane's pacing and pickup sources
XFRM_{LANE}_UNKNOWN              H1 = Unclassified, or the category does not
                                    resolve, or the row loses a source-precedence
                                    rule listed in D-48 (DUPLICATE_DETAIL)
```

**Four streams route on `H1`; pacing routes on its source.** A row from a
pacing or pickup table goes to `XFRM_{LANE}_PACING` whatever its account
classifies as, because it is a different kind of record rather than an
unclassified version of a normal one. Every other row routes on `H1`, with one
addition: **a row whose category does not resolve goes to unknown regardless of
`H1`.** Said as *category*, not *scenario* — what fails to resolve differs by
lane (§6).

**Pacing is not `UNKNOWN`.** `UNKNOWN` is a queue of records that should fit a
classified stream and could not, and the point of watching it is that it
shrinks. Pacing records would never leave, so putting them there buries the
signal.

**The five are mutually exclusive and exhaustive against staging, per lane.**

**Category and scenario are columns here**, not tables. The split into three
income statement tables happens once, in semantic.

### Pacing and pickup

**A pacing or pickup source measures the same period more than once**, from
different vantage points in time — a forward booking position as it stood last
week against how it stands today, and the movement between the two. That needs
an **as-of date distinct from the period it describes**, which no other stream
in this build carries.

**It reaches semantic only through `SEM_AI_PACING`** (D-51), in its own long
shape, because its grain is not the one the six detail tables share. Its
transformation stream keeps the lane's own columns.

**M1 establishes whether pacing is derivable at all**, for each table whose
name or content suggests it:

- Is there an as-of or snapshot date on the row, distinct from the period?
- If not, does each extract represent one snapshot, with the date in the table
  name or a load column — making `SOURCE_TABLE` the as-of?
- If neither, **the source holds only current values and pacing cannot be
  built from it.** Say so plainly; do not synthesise a snapshot date.

**Build the stream either way.** Where an as-of exists, carry it. Where it does
not, carry what is there and **state in the memo exactly what is missing and
what the source would need to supply** — an empty or partial table with a
stated reason is worth more than no table and no explanation.

**Its shape is whatever the source holds.** The stream keeps the lane's own
columns rather than conforming to the semantic common block. Record the shape
in `docs/sources.md`.

### One procedure per lane

All five tables for a lane are built by one procedure from one join. Separate
procedures joining independently can disagree — and a disagreement does not
break the count, because a misrouted row still lands in exactly one stream.

```
SPROC_XFRM_{LANE}              the lane's five tables
SPROC_XFRM_{LANE}_MAIN         the lane's orchestrator, builds nothing
```

**The procedure reads the classification in exactly one place**: a CTE marked
`-- CLASSIFICATION SOURCE: swap to the master at promotion`, selecting by name
only the columns the join needs. No other reference to the classification table
appears anywhere in the procedure. In the build it reads
`XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION` (D-03); at promotion the owner
points that one CTE at the master, a one-line change.

### Naming

| Object | Pattern |
|---|---|
| Per-source orchestrator | `SPROC_{STG\|XREF\|XFRM}_{LANE}_MAIN` |
| Semantic orchestrator | `SPROC_SEM_AI_MAIN`, one, shared by every lane |
| Seeder | `SPROC_XREF_ACCOUNT_CLASSIFICATION`, one for the environment, named for its table |
| Model procedure | `SPROC_{STG\|XFRM}_{SUBJECT}`, or `SPROC_SEM_AI_{SUBJECT}` in `SEMANTIC` |
| Staging table | `STG_{LANE}_{SUBJECT}`, dictionaries included |
| Transformation table | `XFRM_{LANE}_{STREAM}` |
| Semantic table | `SEM_AI_{SUBJECT}` |

**Semantic objects carry the `AI` infix** (`SEM_AI_*`, `SPROC_SEM_AI_*`) so they
read as the same objects in `DEV_G2M_AI` and in the promoted database, where
other semantic objects exist without it.

`{LANE}` is whatever the owner declared at M1. Streams are
`INCOME_STATEMENT`, `BALANCE_SHEET`, `OPERATING_METRICS`, `PACING`, `UNKNOWN`. No `_OLD`,
`_NEW`, `_BKUP`, no dated copies.

**A dictionary serving more than one lane is staged once per lane**, as
`STG_{LANE}_{SUBJECT}`, losslessly each time. Shared staging names would
collide across builds in an environment that accumulates (D-42). The existing
`STG_SHARED_CHART_OF_ACCOUNTS` belongs to the build that created it; no later
build reuses or redefines it.

### Orchestration: per-source MAINs, not a cascade

**Each lane gets its own MAIN in each per-source layer, and no MAIN calls
another.** Each can be called on its own, with no arguments. Run them in
sequence: STG, then XREF, then XFRM, then SEM.

| Schema | Orchestrator | Calls |
|---|---|---|
| `STAGING` | `SPROC_STG_{LANE}_MAIN` | every staging model for that lane |
| `XREF_SNAPSHOT` | `SPROC_XREF_{LANE}_MAIN` | the seeder with that lane (`P_LANE`), then the three review views |
| `TRANSFORMATION` | `SPROC_XFRM_{LANE}_MAIN` | `SPROC_XFRM_{LANE}` |
| `SEMANTIC` | `SPROC_SEM_AI_MAIN` | the six semantic models, which union every lane |

**Semantic is shared, not per-source.** The six semantic models are the one
place every source comes together, so they have one MAIN. Transformation is
where each lane is aligned to the semantic shape; semantic only unions.

**Every MAIN stamps its own `RUN_ID`** when it starts (timestamp-derived, e.g.
`RUN_20261015_143005_123`) and passes it to the procedures it calls. MAINs take
no parameters. Layers do not share a `RUN_ID` and nothing needs them to. A
shared staging model called by two lanes' MAINs is deterministic and rebuilds
identically.

**`scripts/run_build.sql` is a test harness, not part of the pipeline.** A
script under `scripts/`, never deployed, so parity never sees it. It calls this
build's lanes' MAINs and then `SPROC_SEM_AI_MAIN`, in sequence, and stops at the
first failure, so checks 5 and 6 can run the whole build in one step. It never
calls an earlier build's MAINs.

**Nothing catches exceptions.** Not the models, not the MAINs. A failure
propagates out of the MAIN unchanged, so whatever called it stops and the
error names its origin. Notification hooks belong to the promoted environment.

**Semantic models are built from marked lane blocks.** Each semantic model's
body is a `UNION ALL` of one block per lane:

```sql
-- BEGIN LANE <LANE>
select <the semantic columns, by name, in section 4 order>
from DEV_G2M_AI.TRANSFORMATION.XFRM_<LANE>_<STREAM>
-- END LANE <LANE>
```

**Each block is self-contained**: no CTE or alias shared with another lane's
block, columns listed by name, nothing outside the markers that the block
depends on. At promotion the owner lifts the block out and pastes it into the
master semantic model as one more `UNION ALL` branch.

**Only MAINs call models. A procedure not in a MAIN does not exist.**

### Procedure standards

`LANGUAGE SQL`, `EXECUTE AS OWNER`, `RETURNS VARCHAR`, `$$`-delimited.

Every table is `CREATE OR REPLACE TABLE ... AS SELECT`, **except
`XREF_ACCOUNT_CLASSIFICATION`**, which is `CREATE TABLE IF NOT EXISTS` followed
by `MERGE`. The seeder issues the `IF NOT EXISTS` every run — a `MERGE` with no
target fails, and the first run of a build is exactly that case.

House style: banner comments marking CTE sections, leading-comma columns,
`where 1=1`, lowercase SQL inside an uppercase procedure header.

**Write the file first, then execute that same text.** Compose the body once
and send the identical string to both. Retyping drops comment blocks and parity
then fails on a procedure whose logic is correct.

```
sql/staging/          staging models and each SPROC_STG_{LANE}_MAIN
sql/xref_snapshot/    the seeder and each SPROC_XREF_{LANE}_MAIN
sql/transformation/   the lane models and each SPROC_XFRM_{LANE}_MAIN
sql/semantic/         semantic models and SPROC_SEM_AI_MAIN
scripts/              parity_check.py and check_line_endings.py (permanent);
                      run_build.sql and reconcile_{LANE}.sql (per build)
.gitattributes        forces LF line endings (repo root)
scripts/probes/       fault-injection files, never deployed
docs/                 sources, rationale, findings
docs/findings/        this build's milestone memos and deliverables
docs/completed-builds/ records of previous builds; history, not instructions
```

Nothing else under `sql/`. The parity check walks that tree, so a stray `.sql`
is a failure.

---

## 4. The deliverable

**Six tables in `DEV_G2M_AI.SEMANTIC`, all at source-line grain, identical in
every build.** This shape does not change when a lane is added. If a new source
seems to require a different one, the transformation layer has not finished its
job.

```
SEM_AI_INCOME_STATEMENT_ACTUAL      SEM_AI_BALANCE_SHEET
SEM_AI_INCOME_STATEMENT_BUDGET      SEM_AI_OPERATING_METRICS
SEM_AI_INCOME_STATEMENT_FORECAST    SEM_AI_UNKNOWN
```

**A seventh table, `SEM_AI_PACING`, holds every lane's pacing** (D-51). It has
its own columns, not the common block, because pacing's grain carries a
snapshot date the six do not. It is long: one row per pacing row and metric
column. It is outside the fact count identity; its own identity is
`XFRM_{LANE}_PACING rows x k = SEM_AI_PACING rows`, per source table, with k
the metric columns that table populates. **Snapshots are never summed
across:** a sum over it is valid only within one SNAPSHOT_DATE (or
IS_LATEST_SNAPSHOT), one VANTAGE, one CURRENCY_CODE, and IS_ADDITIVE.

### One row per source line

**No aggregation anywhere.** Staging copies, transformation classifies and
signs, semantic unions the lanes. Nothing sums, groups or collapses.

That is what makes the completeness claim provable by counting:

```sql
-- per lane, every run, exact; fact staging only. Pacing staging rows
-- equal XFRM_{LANE}_PACING instead, which has no semantic table.
fact staging rows  =  SEM_AI_INCOME_STATEMENT_ACTUAL
              +  SEM_AI_INCOME_STATEMENT_BUDGET
              +  SEM_AI_INCOME_STATEMENT_FORECAST
              +  SEM_AI_BALANCE_SHEET
              +  SEM_AI_OPERATING_METRICS
              +  SEM_AI_UNKNOWN
```

### Common columns

Every semantic table carries these, in this order:

```sql
RUN_ID                   VARCHAR       -- timestamp-derived; the only run stamp
SOURCE_LANE              VARCHAR       -- as declared at M1
SOURCE_SITE_CODE         VARCHAR
ASSET_NAME               VARCHAR
DEPARTMENT               VARCHAR
DEPARTMENT_NAME          VARCHAR       -- null where the lane supplies no name
ACCOUNT_NUMBER           VARCHAR       -- raw, malformed included
STAT_ACCOUNT             VARCHAR       -- raw, where the lane has one
ACCOUNT_KEY              VARCHAR       -- the key part actually used
RECORD_TYPE              VARCHAR       -- AMOUNT | STATISTIC
RECORD_TYPE_SOURCE       VARCHAR       -- stated by the source, or the rule used
STAT_UNIT_FAMILY         VARCHAR       -- where the lane carries one (D-29)
ACCOUNT_DESC             VARCHAR
PERIOD_END               DATE
CATEGORY                 VARCHAR       -- ACTUAL | BUDGET | FORECAST
SCENARIO                 VARCHAR       -- verbatim, never flattened, never null (D-45)
H1, H2, H3, H4, H5       VARCHAR
P_L_SECTION              VARCHAR       -- fixed function of H2
NORMAL_BALANCE           VARCHAR       -- Debit | Credit | Mixed | null
IS_SUBTOTAL              BOOLEAN       -- the source's own total or rollup row
SUBTOTAL_SOURCE          VARCHAR       -- how it was identified, or that it cannot be
SOURCE_AMOUNT            FLOAT         -- as booked, sign included
CURRENCY_CODE            VARCHAR       -- ISO code of SOURCE_AMOUNT, per lane from
                                       -- source evidence or owner confirmation;
                                       -- 'MIXED' / 'UNCONFIRMED' where not settled
STAT_VALUE               FLOAT         -- the statistic measure
SOURCE_LINE_KEY          VARCHAR       -- null where the lane has no natural key
SOURCE_TABLE             VARCHAR       -- which source table the row came from; never null
```

**`SOURCE_AMOUNT` and `STAT_VALUE` are the only two measures and are never
added together.** There is no separate metric value column.

**Five columns exist in both staging and the classification table, and semantic
takes the staging value.** `ASSET_NAME`, `DEPARTMENT_NAME`, `ACCOUNT_NUMBER`,
`STAT_ACCOUNT` and `ACCOUNT_DESC` are per-row facts here, showing what that
source line actually held. The classification table's copies are `MIN()`-picked
per key (§5) and exist only so a reviewer can read a row in the master — **never
join to them for a semantic value.** A row whose description differs from its
key's displayed description is not an error; it is the source varying.

**`SOURCE_AMOUNT` is carried as booked, sign included.** A source that books
expenses negative keeps those negatives. The build applies no sign of its own;
that is `VALUE`.

**One exception: a stated unit scale.** Where a lane's source states that its
figures are in thousands (or another unit) and the data proves it, staging
carries the value as booked with `SOURCE_UNIT_SCALE` and its evidence in
`SOURCE_UNIT_SCALE_SOURCE`, and transformation multiplies `SOURCE_AMOUNT` and
`STAT_VALUE` by it. Only measures the data proves are scaled; the rest carry
scale 1. Approved per lane and listed in D-49. The reconcile states CLN = STG
as booked, and CLN x scale = STG x scale = XFRM = SEM.

**`CURRENCY_CODE` states the currency of `SOURCE_AMOUNT` and `VALUE`.** Set
per lane, from what the source states or the owner confirms, and recorded in
`docs/sources.md`. It is never converted. Where a lane holds more than one
currency and its rows cannot yet carry their own, the value is `MIXED`; where
nothing states it, `UNCONFIRMED`. Both are logged in `docs/open-items.md`.
Amounts in different currencies are never summed.

### Subtotals the source supplies

**A source may carry its own total lines** — a "Total Revenue" row, a regional
rollup, a grand total. They are records, so the no-filter rule keeps them
(D-25). Sum the table without accounting for them and every one is
double-counted.

**`IS_SUBTOTAL` marks them.** Set in staging, per row, default `FALSE`. A
subtotal is a property of the source line, not of the account, so it is a
staging column and not part of the classification.

**Identify them from what the source itself says** — a level or depth column, a
total flag, a description that is a section name rather than an account name, a
row whose site or department is a rollup value rather than a real one. **Record
the rule in `SUBTOTAL_SOURCE`** alongside it, the same way `RECORD_TYPE_SOURCE`
works. Where a lane supplies no way to tell, say so at M1 and leave the flag
`FALSE` on every row — an unmarked subtotal is a known gap, a wrongly marked
detail row is a silently missing figure.

**Verify the rule against the source where you can.** Compare a sample of
flagged rows with the sum of the detail they should total, and report the match
rate either way. A rule justified by structure alone is acceptable if you say
so; a rule you claim is verified must show the comparison.

**Borderline groups go to the owner.** Where a group of rows looks like a total
by one signal and like detail by another, list each group in
`open-questions.md` with sample identifiers, descriptions and row counts, say
how each reads, and let the owner decide. Do not pick a side and report it as
settled.

**Nothing is removed.** The flag exists so a consumer can exclude them, and so
`reconciliation.md` can state the detail total and the subtotal total
separately. The count invariant counts both.

**Computed measures are not records.** EBITDA, NOI, gross margin and the like
are sums over the hierarchy, not rows — gross profit is `P_L_SECTION = 'Gross
Profit'`, operating profit adds `Operating`, and so on. The build stores none
of them, which is what D-21 means by the detail supporting anything a consumer
needs.

**`SOURCE_TABLE` is never null** (check 2(i)), so duplication from overlapping
extracts is addressable rather than invisible.

### Per-table additions

Appended in the order shown, after the common block.

| Table | Adds, in order |
|---|---|
| The three income statement tables | `VALUE_SIGN NUMBER(2,0)`, `VALUE FLOAT` |
| `SEM_AI_BALANCE_SHEET` | `VALUE_SIGN NUMBER(2,0)`, `VALUE FLOAT` — both null unless someone signs balance sheet accounts. Carried for shape consistency; do not read them as a measure. |
| `SEM_AI_OPERATING_METRICS` | `METRIC_UNIT VARCHAR`, `AGGREGATION_TYPE VARCHAR` — and **no** `VALUE_SIGN` or `VALUE`. A count has no polarity. The measure is `STAT_VALUE` from the common block, except on a classifier override (§5), where an amount row lands here with `STAT_VALUE` null and its number in `SOURCE_AMOUNT`. |
| `SEM_AI_UNKNOWN` | `UNKNOWN_REASON VARCHAR` — `UNCLASSIFIED_ACCOUNT`, `NOT_IN_MASTER`, `SOURCE_ROLLUP`, `PLANNING_INPUT`, `DUPLICATE_DETAIL`, `UNRESOLVED_CATEGORY` or `BOTH` — then `UNRESOLVED_CATEGORY_VALUE VARCHAR`, `METRIC_UNIT VARCHAR`, `AGGREGATION_TYPE VARCHAR`, all nullable. |

**`CATEGORY` and `H1`–`H5` are null only where they genuinely did not resolve.**
In `SEM_AI_UNKNOWN` that means `CATEGORY` is null on an `UNRESOLVED_CATEGORY` or
`BOTH` row and **populated on an `UNCLASSIFIED_ACCOUNT` row**, whose category
resolved fine; `H1`–`H5` are the other way round. Nulling a column because of
the table it is in throws away work that was done.

### `SEM_AI_UNKNOWN`

**Every record that reached no classified stream, with a stated reason, and
carrying whatever did resolve.** It is a destination, not a failure.

Two independent causes. An unclassified account has a known category and no
destination. An unresolved category has a good account and no table to land in.
A row can have both. They are resolved by different people doing different
things, which is why `UNKNOWN_REASON` separates them.

**An unclassified account may carry a more specific reason**, where the owner
approves one for the lane. Each replaces `UNCLASSIFIED_ACCOUNT` only (category
resolved, `H1` unclassified); a row whose category also fails stays `BOTH`.

- `SOURCE_ROLLUP`: the source's own total of other members, also marked
  `IS_SUBTOTAL` (D-25).
- `PLANNING_INPUT`: a planning or assumption member, such as an indicated
  forecast or a saved assumption, not a booked amount.
- `DUPLICATE_DETAIL`: a measured restatement of amounts already booked
  elsewhere in the lane, kept so nothing is lost.

**`NOT_IN_MASTER`: the line's key has no classification row at all** (the
classification join found nothing, so `H1`-`H5` are null), while its `CATEGORY`
resolved. It is an account reason (N-77, build 27). A line whose category also
fails stays `BOTH`. In a complete build it should not occur, since the seeder
proposes every key; it is the marker if one is missed.

**One exception: a classified row under a source-precedence rule (D-48).**
Where two source tables of a lane carry the same lines, and the owner has
approved a precedence rule for that lane and it is listed in D-48, the losing
rows go to `UNKNOWN` as `DUPLICATE_DETAIL` even though their account is
classified. They keep `H1`-`H5` and `CATEGORY`. No other classified row may
carry an `UNKNOWN_REASON`.

**Within a build, this table is the measure of how much the source resisted
classification.** It is not comparable across builds — each one is a different
company with a different chart of accounts, so a larger unknown population says
nothing about whether the rules got worse.

### Invariants

**Seven tables in `SEMANTIC`, and nothing else besides the procedures that
build them.** Drop every temporary table before a procedure returns; a `LOCAL TEMPORARY` table still occupies the schema
namespace while the session lasts.

**Every column typed, every column present.** A column that cannot be filled
for a lane is null of the right type, never absent.

**Never invent a key.** No surrogate ids, no hashing a name into an id, no
fuzzy matching. `Unclassified` is a value.

---

## 5. The classification table

`DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION`. Generated from this
build's source data, machine-proposed, and **not edited by anyone here.**

### What it is, and what it is not

**It is the pipeline's classification output.** Every distinct source
combination gets a row with a best-guess hierarchy derived from the source's
own structure. That is its whole job.

**Nobody edits it in `DEV_G2M_AI`.** `REVIEW_STATUS` is always `UNREVIEWED`
here. Human correction happens after promotion, in the master table (§7), and
**nothing flows back** — a later build seeds only its own lanes and never
reads the master.

**It persists across runs and across builds**, one set of rows per lane, which
is what keeps the review report stable. A build's seeder calls touch only its
own lanes' rows.

### The key — five parts, unique

```
SOURCE_LANE  |  SOURCE_SITE_CODE  |  DEPARTMENT  |  ACCOUNT_KEY  |  RECORD_TYPE
```

**Unique, with no wildcards, no inheritance and no precedence.** Every staged
row resolves to exactly one classification row.

**`ACCOUNT_KEY` is built in staging, not at join time:**

```sql
ACCOUNT_KEY = coalesce( nullif(trim(ACCOUNT_NUMBER), '')
                      , nullif(trim(STAT_ACCOUNT),   '')
                      , nullif(trim(SOURCE_ITEM_ID), '')
                      , '~BLANK~' )
```

`SOURCE_ITEM_ID` is the lane's own line-item identifier (an item tag, a pay
label), established per lane at M1 and recorded in `docs/sources.md`; null on a
lane that has none. It is a staging column only. The raw columns are all
carried through unchanged alongside the key. Falling back to the statistic
account or the item identifier is not invention — each is the source's own
identifier for rows that have no other. Without it, every blank-account row on a site and
department collapses to one key, and a measure split across many statistic
segments resolves to a single classification with a single unit.

**`RECORD_TYPE` is the lane's money-versus-statistic discriminator**,
normalised to `AMOUNT` or `STATISTIC` in staging (§3). **Check every new lane
for this trap:** a lane may carry the same account number as both an amount row
and a statistic row, distinguished only by a type column. Without `RECORD_TYPE`
in the key those two share one classification and one is permanently misrouted,
with nothing in the build able to detect it.

**`RECORD_TYPE` is what the source says; `H1` is what the classifier decides.**
Where they disagree, the classifier wins and the disagreement is reported.

**The measure follows the row, not the stream.** A row carries `SOURCE_AMOUNT`
and `STAT_VALUE` unchanged into whichever stream `H1` sends it. Neither is
corrected. Check 3 states its bridge per measure per table, so an override
shows as a stated shift rather than an unexplained gap.

**Every key part is sentinel-coalesced**,
`coalesce(nullif(trim(x),''),'~BLANK~')`, using the **identical expression at
seed time and at join time.** A null key part drops the row silently on a left
join: no error, no warning, and the count invariant breaks with nothing to
point at.

### The table

```sql
XREF_ACCOUNT_CLASSIFICATION
  SOURCE_LANE              VARCHAR       -- key
  SOURCE_SITE_CODE         VARCHAR       -- key
  DEPARTMENT               VARCHAR       -- key
  ACCOUNT_KEY              VARCHAR       -- key
  RECORD_TYPE              VARCHAR       -- key: AMOUNT | STATISTIC
  ASSET_NAME               VARCHAR       -- attribute
  DEPARTMENT_NAME          VARCHAR       -- attribute
  ACCOUNT_NUMBER           VARCHAR       -- attribute: the raw account, or null
  STAT_ACCOUNT             VARCHAR       -- attribute: the raw statistic account
  ACCOUNT_DESC             VARCHAR       -- attribute
  H1                       VARCHAR       -- routes the row; never null
  H2                       VARCHAR       -- Level 1, or unit family
  H3                       VARCHAR       -- Level 2
  H4, H5                   VARCHAR       -- reserved; UNCLASSIFIED
  P_L_SECTION              VARCHAR       -- fixed function of H2
  NORMAL_BALANCE           VARCHAR       -- Debit | Credit | Mixed | null
  VALUE_SIGN               NUMBER(2,0)   -- +1 | -1 | null; follows NORMAL_BALANCE
  METRIC_UNIT              VARCHAR       -- H1 = Statistic only
  AGGREGATION_TYPE         VARCHAR       -- H1 = Statistic only
  REVIEW_STATUS            VARCHAR       -- always UNREVIEWED here
  SEED_SOURCE              VARCHAR       -- how H1/H2 were derived
  FIRST_SEEN_RUN_ID        VARCHAR
  LAST_SEEN_RUN_ID         VARCHAR
```

**The attribute columns exist so a person can read the row.** `ACCOUNT_KEY` on
its own does not say whether a value is a real account number or the
`STAT_ACCOUNT` fallback, and a reviewer correcting the hierarchy in the master
needs to know which. Carrying the raw `ACCOUNT_NUMBER` and `STAT_ACCOUNT`
alongside it answers that at a glance.

**They are attributes, not key parts.** Names get re-spelled between extracts,
and a key that moves breaks the merge.

**Because they are not in the key they can differ across the source rows
sharing one key, so the pick must be deterministic: take `MIN()` of each
attribute in the extract step.** Not `ANY_VALUE`, and not "the row that created
the key" — every row of that key in the first run qualifies, so neither
identifies one row.

**Check 5 would not catch this**, because the insert-only merge (the build's own snapshot; the master follows D-47) freezes the
attributes after the first run and a second run inserts nothing. The risk is
one run further out: two clean builds of the same company, on the same extract,
showing different descriptions with nothing to explain the difference.

`MIN()` is arbitrary but stable, which is all that is needed.

They are for reading, never for joining.

### `H1` — the statement, and the router

| `H1` | Stream |
|---|---|
| `Revenue` | Income statement |
| `Expense` | Income statement |
| `Below the Line` | Income statement |
| `Allocations & Reserves` | Income statement |
| `Balance Sheet` | Balance sheet |
| `Statistic` | Operating metrics |
| `Unclassified` | Unknown |

The sign is not derived from `H1`. It follows `NORMAL_BALANCE`, below.

Seven values, exhaustive, never null.

### The standard hierarchy

**`H2` is Level 1 and `H3` is Level 2 of a standard chart of accounts.** The
vocabulary is fixed across every build so that lanes stay comparable; what
differs per lane is how a source account is mapped onto it.

| `H2` — Level 1 | `H3` — Level 2 | `P_L_SECTION` | `NORMAL_BALANCE` |
|---|---|---|---|
| Revenue | Product Revenue | Gross Profit | Credit |
| Revenue | Service Revenue | Gross Profit | Credit |
| Revenue | Other Revenue | Gross Profit | Credit |
| Revenue | Revenue Adjustments | Gross Profit | Credit |
| Cost of Goods Sold | Product COGS | Gross Profit | Debit |
| Cost of Goods Sold | Service COGS | Gross Profit | Debit |
| Cost of Goods Sold | Inventory Adjustments | Gross Profit | Debit |
| Payroll | Salaries & Wages | Operating | Debit |
| Payroll | Payroll Taxes | Operating | Debit |
| Payroll | Employee Benefits | Operating | Debit |
| Payroll | Other Personnel Costs | Operating | Debit |
| Operating Expenses | Facilities | Operating | Debit |
| Operating Expenses | Technology | Operating | Debit |
| Operating Expenses | Sales & Marketing | Operating | Debit |
| Operating Expenses | Professional Fees | Operating | Debit |
| Operating Expenses | Travel & Entertainment | Operating | Debit |
| Operating Expenses | General & Administrative | Operating | Debit |
| Depreciation & Amortization | Depreciation | Operating | Debit |
| Depreciation & Amortization | Amortization | Operating | Debit |
| Other Income / (Expense) | Interest | Non-Operating | Mixed |
| Other Income / (Expense) | Non-Operating Gains / (Losses) | Non-Operating | Mixed |
| Income Taxes | Income Tax Expense | Non-Operating | Debit |

**`P_L_SECTION` and `NORMAL_BALANCE` are a fixed function of `H2`** — never
guessed independently, never set per account. Check 2(k) asserts they agree
with the row's `H2`.

**Four `H1` values sit outside this table**, and their rows carry a null
`P_L_SECTION` and a null `NORMAL_BALANCE`:

| `H1` | `H2` | Why no section or balance |
|---|---|---|
| `Balance Sheet` | `Assets`, `Liabilities`, `Equity` | Not an income statement row. |
| `Statistic` | the unit family | Not money. |
| `Allocations & Reserves` | `UNCLASSIFIED` | A digit-9 range is a catch-all with no settled position or direction. These rows therefore sit on the awaiting-sign floor until someone classifies them. |
| `Unclassified` | `UNCLASSIFIED` | Nothing derived. |

**Check 2(k) tests only rows whose `H2` appears in the hierarchy table above.**
A null `P_L_SECTION` or `NORMAL_BALANCE` on one of the four is correct, not a
violation.

`H4` and `H5` are reserved and seed `UNCLASSIFIED`. They are filled in the
master, by people.

### Seeding the hierarchy from a section digit

Most financial sources number accounts on a conventional scheme. Where a lane
carries a section digit, it seeds **`H1` only**:

| Digit | `H1` |
|---|---|
| 1, 2, 3 | Balance Sheet |
| 4 | Revenue |
| 5, 6, 7 | Expense |
| 8 | Below the Line |
| 9 | Allocations & Reserves |

**`H2` seeds `UNCLASSIFIED` unless the lane's own `H2` mapping (below)
assigns it.** A digit says which statement an account belongs to, not which
Level 1 section.

**Which digit, and where it sits, is established per lane at M1** — it may be
the leading digit of a whole code, of a middle segment, or absent entirely.
Never carry one lane's position to another.

### `H2` comes from a per-lane mapping

**`H2` is assigned by a mapping established at M1 from that lane's own
evidence**, of one of three kinds:

- **account blocks**: numbered ranges the lane's chart groups together, shown
  by the data;
- **a source dictionary or class**: a column that states the section in words;
- **a hierarchy parent**: the rollup or total line an account sits under.

**Record the mapping in `docs/sources.md`** with the evidence for each entry
and example accounts. **It needs the owner's approval at stop 1 or stop 3,
like any other mapping**, before the seeder that uses it is written at M4.
Where nothing in the lane supports an entry, `H2` stays `UNCLASSIFIED` and is
corrected in the master.

**Never reuse another lane's mapping**, including a lane of the same company
or the same source system. A mapping is evidence about one chart.

**At M1, report each lane's chart structure**: how accounts are numbered
(segments, lengths, where the digit sits), how they are grouped (blocks,
classes, parents), and how many accounts each group holds, so the owner can
approve the `H2` mapping before M4.

**The mapping reaches Level 1 and no further.** `H3` is not derivable from a
digit or a block and seeds `UNCLASSIFIED` unless the source supplies something
better — a dictionary that states a sub-category, or an account description
that matches a Level 2 name unambiguously. **Do not keyword-guess `H3` from
loose description matches;** a wrong Level 2 that looks settled is worse than
an honest `UNCLASSIFIED`.

**`Depreciation & Amortization` and `Income Taxes` are often hard to find.**
They tend to sit inside an operating or below-the-line block. Where the lane's
evidence identifies them, map them; otherwise they take whatever the approved
mapping gives their block, or `UNCLASSIFIED`, and get corrected in the master.
**Report how many accounts this affects** so the owner knows what is waiting.

**Where a lane has no digit**, a source dictionary usually states a section in
words. Map its vocabulary onto `H1`/`H2` at M1 under the same rules and record
the mapping in `docs/sources.md`. A source section that mixes income and
expense maps to `Below the Line`, not to `Expense`.

**Unit families for statistics come out of M1 profiling per lane.**

**Label with what the source says, never with an invented name.** A statistic's
`H2` is the family name the source states; where it states none, use the
source's own code (for example `STAT_90`) and record the vocabulary in
`docs/sources.md`. A plausible English label for a code is invention, and it is
often wrong.

**`METRIC_UNIT` is a unit** (a count, hours, currency, a percentage), **not a
description.** Where the source does not state one, it is null. Report how many
`Statistic` keys have a null unit.

### `VALUE_SIGN` follows `NORMAL_BALANCE`

| `NORMAL_BALANCE` | `VALUE_SIGN` |
|---|---|
| `Credit` | `+1` |
| `Debit` | `-1` |
| `Mixed` | **null** |
| null — balance sheet, statistic, unclassified | **null** |

`Mixed` is the honest answer for `Other Income / (Expense)`, which holds
interest expense and gains together: no class-level sign is correct there, so
the amount publishes unsigned until someone decides per account.

**`VALUE` also depends on how the source books (D-50).** `VALUE_SIGN` is a
property of the class; whether a source line already carries the class's sign
is a property of the source table. Staging states the table's convention in
`SOURCE_SIGN_CONVENTION`, and transformation computes `VALUE` from both:
`PRESENTED` multiplies by `VALUE_SIGN`, `DEBIT` negates, `PROFIT` keeps the
amount. A null `VALUE_SIGN` still means a null `VALUE`.

**A null sign means the record carries `SOURCE_AMOUNT` and no `VALUE`.** It
appears in its stream, it is counted, and it contributes nothing to any total.
An unsigned amount is honest; a wrongly signed one is a wrong number that
reconciles.

**`METRIC_UNIT` and `AGGREGATION_TYPE` are per key, not per row.** That is
sound only if no key holds two units — **check 2(d) asserts it.**
`AGGREGATION_TYPE` is `FLOW`, `STOCK` or `UNRATIFIED`, seeded from the source
where the source states it, and `UNRATIFIED` only where nothing is known.
Defaulting to `FLOW` asserts a count can be summed across periods, which for a
stock multiplies it by the number of periods.

### Seeding

Four steps, in order, every run.

1. **Extract.** One row per distinct five-part key across the lane's fact
   staging tables, **every key part, `DEPARTMENT` included, through the full
   expression `coalesce(nullif(trim(x),''),'~BLANK~')`**, textually identical
   to the join. **Pacing tables never feed the seeder** (D-37). Attributes are
   picked with `MIN()`.
2. **Propose.** **`RECORD_TYPE = 'STATISTIC'` sets `H1 = 'Statistic'` before
   any section digit is read** — a statistic account's code may carry a digit
   that would otherwise seed a money section. Then derive `H1` and `H2` from the
   staged source, per the lane rules M1 established, then `P_L_SECTION` and
   `NORMAL_BALANCE` from `H2`. **`H3`
   only where the source states a sub-category outright** (D-11) — otherwise
   `UNCLASSIFIED`, and never from a loose description match. `H4` and `H5` are
   always `UNCLASSIFIED`. Where nothing derives, `H1` is `Unclassified` and
   `SEED_SOURCE` says so.
3. **Merge.** A key not present is inserted with its proposal and
   `REVIEW_STATUS = 'UNREVIEWED'`. A key already present has
   **`LAST_SEEN_RUN_ID` updated and nothing else touched** (except a re-seed under D-44, or a D-53 fill of a blank `ASSET_NAME`, `DEPARTMENT_NAME` or `ACCOUNT_DESC`).
4. **Join and route.** Transformation left-joins on the five-part key, appends
   the classification, applies the sign, routes on `H1`.

**One seeder for the environment**, `SPROC_XREF_ACCOUNT_CLASSIFICATION(P_RUN_ID,
P_LANE)`, with one derivation branch per lane. Each build adds its lanes'
branches and leaves existing branches untouched. Each lane's XREF MAIN calls it
with its own lane, so a call seeds only that lane's keys.

**Classification derivation exists only in step 2**, once per new key. It never
runs on the row-level path. Category derivation is separate and necessarily
row-level (§6).

**A proposal competes with nothing.** The merge never touches an existing row
(except a re-seed under D-44), so there is no precedence mechanism and none is to be built.

**Dead keys are not deleted.** Extracts vary. `LAST_SEEN_RUN_ID` makes a key
that stopped appearing visible.

### The review report

Three views in the `XREF_SNAPSHOT` schema — `VW_XREF_NEW_THIS_RUN`,
`VW_XREF_UNCLASSIFIED`, `VW_XREF_AWAITING_SIGN` — created with
`CREATE OR REPLACE VIEW` inside every `SPROC_XREF_{LANE}_MAIN`, with identical
text, every run. Not standalone
files under `sql/`: parity walks that tree and a `.sql` with no matching
procedure reports as a stray file.

| View | Definition |
|---|---|
| **New this run** | `FIRST_SEEN_RUN_ID` = that lane's latest `LAST_SEEN_RUN_ID` (`RUN_ID` is a fixed-format timestamp, so the maximum is the latest). Per lane, so one lane's run never hides another's new keys, and the view text needs no parameter. |
| **Unclassified** | not new, `H1 = 'Unclassified'` |
| **Awaiting sign** | not new, not unclassified, `VALUE_SIGN` null, `H1` in `Below the Line`, `Allocations & Reserves`, `Balance Sheet` |

**This is a report, not a worklist.** It says what the pipeline could not
classify, so the owner knows what will need attention in the master after
promotion. Nobody acts on it inside `DEV_G2M_AI`.

**Report each list per lane, by count and by amount, sorted by amount.** Neither
number alone is honest — a lane can have many small misses or few large ones.
Say where the tail was cut.

**Awaiting sign has a permanent floor.** Those three `H1` values seed null by
design. Report it as a floor.

Plus a fourth, from a different mechanism: **values awaiting a category** (§6),
grouped by the unresolved value itself.

---

## 6. Category and scenario

**No lane has a category column.** It is derived per lane, row by row, in
**`SPROC_XFRM_{LANE}`** — the transformation model, never the staging one.

Where category comes from differs by lane and is established at M1. Common
shapes: a scenario name on the fact row matched by keyword; a measure or type
column; or the source table the row came from, carried through staging as
`SOURCE_TABLE`.

**Every lane can fail to resolve a category.** A keyword rule will not claim a
scenario name nobody anticipated; a new extract may arrive with a table name
that is not in the mapping.

**An unresolved category sends the whole row to `UNKNOWN`** with `CATEGORY`
null, `UNKNOWN_REASON = 'UNRESOLVED_CATEGORY'`, and
`UNRESOLVED_CATEGORY_VALUE` carrying whatever did not resolve. Not to the income
statement with a null category, which would put a fourth value in a three-table
split.

**`UNRESOLVED_CATEGORY_VALUE` is what makes the report work across lanes.** A
list named after one lane's mechanism misses the others; grouping by the
unresolved value describes all of them.

**An unresolved category never blocks the build.** Ask the owner about a value
you cannot map, record it in `open-questions.md`, and carry on: until answered,
it routes to `UNKNOWN` as above. That is the design working, not a gap.

**A status or state column is an attribute, not a category signal**, unless the
owner says otherwise. A posted/pending flag, a batch status, an export state:
carry it verbatim in staging, where `SOURCE_LINE_KEY` reaches it, and do not
route on it.

**Never flatten a scenario into its category and never merge two named
scenarios.** A lane may carry several budgets or several forecasts. Category
chooses the table; scenario is carried so a consumer can filter to one.

**Every fact row has a SCENARIO (D-45).** Where the source names a scenario,
SCENARIO carries that name verbatim. Where it names none, and the category
comes from the source table or from an unpivoted measure column, SCENARIO
carries that table's name (without schema, e.g. `CUR_PROFITSWORD_KSL_DAILY_EXTENDED`)
or that column's name, verbatim. This is not a label invented for the row:
it is the source's own name for where the row came from. Record which rule
applies per model in `docs/sources.md`. A lane gets this at its next build
or rebuild; until then its SCENARIO may be null where the source names none.

---

## 7. Promotion and the master table

**`CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY`** accumulates account classifications
across every company, and is where people correct and complete the hierarchy.

**It carries the full five-part key** — lane, site, department, account key and
record type — matching the build's classification table exactly, so a row
inserted from a build lands at the same grain it was produced at.

**Its columns are every column of `XREF_ACCOUNT_CLASSIFICATION` (§5), same
names, plus five for review and promotion.** A transformation procedure reads
the master by name once promoted, so a classification column missing here
breaks it.

```sql
KSL_MASTER_ACCOUNT_HIERARCHY
  SOURCE_LANE, SOURCE_SITE_CODE, DEPARTMENT, ACCOUNT_KEY, RECORD_TYPE   -- key
  ASSET_NAME, DEPARTMENT_NAME, ACCOUNT_NUMBER, STAT_ACCOUNT, ACCOUNT_DESC
  H1, H2, H3, H4, H5, P_L_SECTION, NORMAL_BALANCE, VALUE_SIGN
  METRIC_UNIT, AGGREGATION_TYPE, REVIEW_STATUS, SEED_SOURCE
  FIRST_SEEN_RUN_ID, LAST_SEEN_RUN_ID
  REVIEWED_BY           VARCHAR         -- review: who corrected the row
  REVIEWED_AT           TIMESTAMP_LTZ   -- review: when
  PROMOTED_FROM_RUN_ID  VARCHAR         -- promotion: the run the key came from
  PROMOTED_AT           TIMESTAMP_LTZ   -- promotion: when it was inserted
  LAST_UPDATED_AT       TIMESTAMP_LTZ   -- any change to the row
```

A change to the classification table's columns is a change to the master's
too, made by the owner before the next promotion.

**Promotion is manual and one-way.** The owner moves the code to its permanent
home and inserts this build's classifications into the master. **The build
environment never writes that table, and reads it only to report the key-match
rate and conflicts with reviewed rows** (D-03). Classification never derives
from `CLN.XREF`; no legacy lookup in that schema is consulted.

**What promotion moves, and how:**

| Built here | At promotion |
|---|---|
| Staging models and `SPROC_STG_{LANE}_MAIN` | Moved whole. |
| `SPROC_XFRM_{LANE}` and `SPROC_XFRM_{LANE}_MAIN` | Moved whole; the one marked classification CTE is pointed at the master. |
| `SPROC_SEM_AI_*` | Moved whole. They union every lane of this process, and `SEM_AI_*` in the target holds nothing else. |
| The seeder and `SPROC_XREF_{LANE}_MAIN` | Moved whole; each promoted environment seeds its own snapshot. |
| `XREF_ACCOUNT_CLASSIFICATION` rows | Merged into the master by the owner at promotion step 1, under the guarded merge of D-47 (`scripts/MASTER_MERGE_D47.sql`; Snowflake does not enforce the master's primary key). After that, `CLN.UTIL.SPROC_RUN_PIPELINE` inserts each run's new keys itself. |
| `scripts/run_build.sql` | Build tool; not promoted. A promoted environment runs through `CLN.UTIL.SPROC_RUN_PIPELINE`. |

`CLN.UTIL.SPROC_PROMOTE(FROM, TO, DRY_RUN)` does every code move above, along
the allowed paths only.

**Semantic grants survive a rebuild (build 29, N-83).** Each `SPROC_SEM_AI_*`
rebuilds its table with `CREATE OR REPLACE TABLE ... COPY GRANTS`, so the
table keeps its own grants. **A role added later to the schema's future grants
must also be granted on the existing `SEM_AI_*` tables directly:** future grants
apply only to objects created after them, and `COPY GRANTS` carries the existing
table's list, not the schema's.

**`CLN.UTIL.SPROC_RUN_PIPELINE(ENV, LANE default null)`** (build 29) runs every
lane, or one lane and then the full semantic rebuild. It holds a run lock (a
second run is refused with the holder and start time; a lock older than 4 hours
is stale; a failed run releases it), fails on any exact duplicate five-part key
before touching the master, inserts only the keys its own XREF MAINs saw (their
returned `RUN_ID`), and refreshes `LAST_SEEN_RUN_ID` on every master key its XREF MAINs saw (D-47). Neither utility is part of a build, and the agent
never calls either.

**Deploying a `CLN.UTIL` procedure (build 29, owner lessons).**
- Drop an old signature before creating one that would overload it ambiguously:
  run the DROP as its own statement and confirm it with `SHOW PROCEDURES` before
  the CREATE (build 30: a create run before its drop had executed failed again).
  `SPROC_RUN_PIPELINE(VARCHAR, VARCHAR DEFAULT NULL)` cannot be created while
  `SPROC_RUN_PIPELINE(VARCHAR)` exists. Record the old signature's grants and
  callers first; a grant made by hand on it is not inherited.
- `CLN.UTIL` has future grants on procedures, so a new procedure inherits USAGE
  and MONITOR. After creating an owner-only one (`SPROC_RETIRE_KEYS`), revoke
  what it inherited.
- A runbook's expected new-keys figure reflects only the environment's last
  snapshot run; a source reload since then can raise it. The per-lane
  inserted-by-this-run check after the run is the gate.
- A crash that leaves the run lock held is cleared by the owner, after
  confirming no run is active:
  `update CLN.UTIL.PIPELINE_RUN_LOCK set RELEASED_AT = current_timestamp(), LAST_RESULT = 'RESET BY OWNER' where LOCK_NAME = 'SPROC_RUN_PIPELINE' and RELEASED_AT is null;`
  Otherwise it goes stale 4 hours after `STARTED_AT`.

**The master is a worklist, not verified truth.** Everything the pipeline sends
it is a machine-derived best guess. Its value is that every combination is
present with a reasonable starting point and the source's own values visible
alongside, so a person can correct in bulk.

---

## 8. Traps

The general ones. This build's lane-specific findings go in `docs/sources.md`
as M1 measures them.

| | |
|---|---|
| `REGEXP_LIKE` matches the whole string | `regexp_like('4004','^[0-9]')` is false. Use `try_to_number(substr(x,1,1))`. |
| `UNPIVOT` drops NULL cells | Always `INCLUDE NULLS`, or a wide source loses its empty months. |
| `UNPIVOT` consumes the source alias | After the clause the alias is the unpivot's, not the table's. Wrap it in a CTE and select from that. |
| `COUNT(DISTINCT a,b,c)` skips rows where any expression is null | Concatenate with `COALESCE`. |
| A nullable join key drops rows silently | Hence the sentinel, at seed and at join, identically. |
| The section digit sits in a different position per lane | Leading digit of a whole code, of a middle segment, or absent entirely with a dictionary stating it. **Establish it per lane; never carry one lane's rule to another.** |
| Labels contain the delimiter | Split on the **first** occurrence, and verify the split round-trips on every row. |
| Missing values may be empty strings, not nulls | `NULLIF(TRIM(col),'')` on every text column, and verify it happened. |
| Two columns on one row may use different conventions | Read a statistic segment from the statistic column, never the account column. |
| Malformed codes carry real data | Report, never repair. Stripping a prefix to recover a digit is inference. |
| Statistics sit **inside** the money sections | The section digit does not identify them. `RECORD_TYPE` does. |
| A sign column in a source dictionary may be constant | Sign comes from `NORMAL_BALANCE` (§5), not from the source. |
| A source dictionary may not be unique on its own key | Deduplicate on the join or the uniqueness guarantee is gone. |
| `INFORMATION_SCHEMA` is privilege-filtered | An empty result is not an empty database. |
| Non-ASCII in a procedure body | An em-dash is 3 UTF-8 bytes against 1 for a hyphen, so the file and the deployed definition differ in length and check 4 reports a mismatch on a correct procedure. ASCII only. |
| CRLF line endings | Snowflake stores procedure text with LF. Same failure, and Windows tools write CRLF to new files by default. `.gitattributes` forces LF in the repo; **run `scripts/check_line_endings.py` after writing any file and before every parity check**, because a file is CRLF on disk until it is normalised. |
| Comparing a partial period with a full one | A daily or transaction feed covering part of a month cannot be checked against a monthly total; a mismatch proves nothing. Compare only complete periods, or record the comparison as undetermined. |
| A code column in a non-financial table is not an account | A pacing or booking table's `ACCOUNT_CODE` is usually a client, CRM or rate code. Never map it to `ACCOUNT_NUMBER`; test it against the GL format first. |

---

## 9. Checks

Six. Each runs as soon as it has something to run against, and every run.

**A check is `PASS` with evidence, or `N/A` with a stated reason. Never `PASS`
by assertion.** Say which did not apply and why.

### 1. Completeness, by count

**Per lane, exact, at every boundary.**

```sql
-- source to staging: long sources
count(source) = count(STG)
-- source to staging: wide sources
count(source) × <columns unpivoted> = count(STG)

-- staging to transformation, the partition
count(STG) = count(XFRM_IS) + count(XFRM_BS) + count(XFRM_METRICS)
           + count(XFRM_PACING) + count(XFRM_UNKNOWN)

-- transformation to semantic
count(XFRM, four streams excluding PACING) = count(SEM, six tables)
--   the income statement stream fans out to three tables by category;
--   the other three map one to one; PACING is excluded from this identity
--   but not from the partition above

-- transformation pacing to SEM_AI_PACING (D-51), per lane and source table
count(XFRM_{LANE}_PACING rows of a table) x k = count(SEM_AI_PACING rows of it)
--   k = the metric columns that table populates; and every lane whose
--   XFRM_{LANE}_PACING has rows has rows in SEM_AI_PACING
```

**`COUNT(*)`, never `SUM()`.** A zero-amount row leaves a total unmoved and
there are thousands of those; a sum matching while a count does not is a lost
population hiding behind arithmetic.

**Every identity is grouped by `SOURCE_LANE`.** Two lanes wrong in opposite
directions net to zero and pass.

### 2. Classification integrity

Every one must return zero. **The object column matters:**

| | Assertion | Runs against |
|---|---|---|
| a | The five-part key is unique | `XREF_SNAPSHOT` |
| b | No null `H1`, no null key part | `XREF_SNAPSHOT` |
| c | No staged row fails to find a classification | `STAGING` joined to `XREF_SNAPSHOT` |
| d | No key carries more than one `METRIC_UNIT`, or more than one `AGGREGATION_TYPE` | `XREF_SNAPSHOT` |
| e | No row in a stream whose `H1` does not route there; in `UNKNOWN`, the only rows with a routed `H1` are those of a D-48 rule, with `UNKNOWN_REASON = 'DUPLICATE_DETAIL'`, and those whose category did not resolve, with `UNKNOWN_REASON = 'UNRESOLVED_CATEGORY'` (a good account with no table to land in, §6; e.g. PEREGRINE_RESORTS Budget 4 / Budget 5, build 27) | the four `H1`-routed `XFRM` streams; `PACING` is exempt, it routes on source |
| f | No row with `H1 = 'Statistic'` and a non-null `VALUE_SIGN` | `XREF_SNAPSHOT` and `XFRM` |
| g | No row in `SEM_AI_INCOME_STATEMENT_<CAT>` whose `CATEGORY <> '<CAT>'` | `SEMANTIC` |
| h | No row where `SOURCE_AMOUNT` and `VALUE_SIGN` are **both** non-null and `VALUE` is null or differs beyond `0.005` from the D-50 value (`PRESENTED` SOURCE_AMOUNT x VALUE_SIGN, `DEBIT` -SOURCE_AMOUNT, `PROFIT` SOURCE_AMOUNT); and none where `VALUE` is non-null while `VALUE_SIGN` is null | the income statement `XFRM` streams, which carry `SOURCE_SIGN_CONVENTION`; and `SEMANTIC` for the null-sign half |
| i | No row with a null `SOURCE_TABLE` | `SEMANTIC` |
| j | No row where `UNRESOLVED_CATEGORY_VALUE` is null while `UNKNOWN_REASON` is `UNRESOLVED_CATEGORY` or `BOTH`, or non-null otherwise; and none whose `UNKNOWN_REASON` is outside the seven values in §4 (`NOT_IN_MASTER`, `SOURCE_ROLLUP`, `PLANNING_INPUT` and `DUPLICATE_DETAIL` are account reasons, so they count as "otherwise") | `SEM_AI_UNKNOWN` |
| k | Of rows whose `H2` appears in the standard hierarchy, none whose `P_L_SECTION` or `NORMAL_BALANCE` disagrees with it; and of rows whose `H2` does not, none with either column non-null | `XREF_SNAPSHOT` and `SEMANTIC` |
| l | No row whose `VALUE_SIGN` disagrees with its `NORMAL_BALANCE`, except a contra line listed in D-13, which carries the opposite sign | `XREF_SNAPSHOT` |
| m | For each D-48 rule, no entity / account / month / scenario cell counted in the income statement from both competing source tables | `SEMANTIC` (the three income statement tables) |
| n | `SEM_AI_INCOME_STATEMENT_ACTUAL` holds only actual scenarios: no row whose (`SOURCE_LANE`, `SCENARIO`) is outside that lane's ACTUAL scenario list in `docs/sources.md`, and none whose `SCENARIO` reads as a plan (budget, forecast, fcst, plan, bgt); every lane, every build (build 28, Q-09) | `SEMANTIC` |

**Label every assertion with the letter in this table and run it exactly as
defined here.** Never renumber, merge or substitute one; an assertion with the
right letter and a different meaning is a false pass.

**(c) cannot fail today** — the seed makes a miss structurally impossible. Keep
it: the day something changes that, this says so rather than rows quietly
appearing in unknown.

**(d) is what licenses storing the unit per key.** If it fires, the key is too
coarse for that lane and the answer is a key change, not a workaround.

**(h) is worded around the classifier override**, not carelessly. A statistic
row overridden to a money `H1` lands with a sign, a null amount and therefore a
null `VALUE`. That is legal. A `VALUE` with no sign behind it is not.

Report alongside: the review lists, and rows where `RECORD_TYPE` and `H1`
disagree — meaning `H1 = 'Statistic'` with `RECORD_TYPE = 'AMOUNT'`, or `H1` in
the five money values with `RECORD_TYPE = 'STATISTIC'`. `Unclassified` is not a
disagreement in either direction.

### 3. Amount reconciliation

At every boundary, `SUM()` every numeric measure — `SOURCE_AMOUNT` and
`STAT_VALUE` separately, never added. This catches a value corrupted in transit
while the row survives, which check 1 cannot see.

Reconcile `SOURCE_AMOUNT`, not `VALUE`: the sign is intended to change the
total. Check 2(h) covers `VALUE`.

**State the bridge per measure, per table, per lane**, so a classifier override
shows as a stated shift rather than a gap on one side. **Show the figures** —
both sides and the difference — for every numeric column, pacing's own columns
included. A line saying the totals match is not evidence.

**Compare with a tolerance**, `abs(a-b) > 0.005`, never by rounding both sides
and testing equality. Rounding is discontinuous at the boundary, so two
independently rounded floats can differ by a cent from a difference of 1e-10.

**This check must run at the staging-to-transformation boundary**, not only end
to end. Comparing transformation to semantic cannot test the join; a corruption
there shows both sides matching and both wrong.

### 4. File / object parity

MD5 of each `$$` body against `PROCEDURE_DEFINITION`. Confirming a file exists
is not parity.

**The deployed side comes from a live query, never from a cached tool output.**

**The script must not connect to Snowflake** (§11). It reads files and prints
hashes; you supply the deployed side as an argument.

**Redeploy immediately after rewriting any `.sql` file**, before running this
check. Rewrite-then-forget is the most common cause of a false mismatch.

**Run `scripts/check_line_endings.py` first.** It fails on any CRLF file under
`sql/`, `scripts/` or `docs/`, and on any non-ASCII byte in a `.sql` file. A
failure there is fixed before parity runs, because either one makes a correct
procedure report a mismatch.

**Test the check itself.** A parity check that cannot fail is worse than none:

| Fault | Expect |
|---|---|
| clean baseline | pass — without this the rest means nothing |
| a wrong hash | reported as a mismatch |
| a stray `.sql` under `sql/` deployed nowhere | reported |
| a deployed object with no file | reported |
| a file in the wrong layer folder | **fails on folder, not on hash** |
| the recursion finding nothing | a distinct failure, not a clean pass |

**Three exit codes:** pass, fault detected, check broken. A missing or
malformed input file is **check broken**, not fault detected. Remove probe
files in a `finally` block and assert the tree is clean afterwards.

### 5. Idempotency

Run the whole build twice through `scripts/run_build.sql`, then `HASH_AGG` over
full content of every table, excluding `RUN_ID` and `LAST_SEEN_RUN_ID`.
**Matching row counts are not idempotency;** compare the hashes.

**Expect bit-identical results everywhere.** No layer aggregates, so there is no
floating-point addition and no order-dependent drift. **Any difference at all is
a defect** — there is no known-benign category to dismiss it into.

**The classification table needs its own assertion:** a second run inserts zero
rows and changes no classification value.

**Earlier builds need their own assertion:** every earlier lane's staging and
transformation tables, and its rows in the classification table and the six
semantic tables, hash identically before this build's first run and after its
last. That is the evidence a build touched only its own lanes.

### 6. Fault propagation

A success return proves only that the procedure ran — `QUERY_HISTORY` does not
log statements executed inside a procedure, and `CALL` binds at runtime, so a
clean `CREATE` proves nothing about the wiring. **Fault one procedure, run
`scripts/run_build.sql`, and confirm three things:** the error surfaces with
its origin named, every MAIN before the faulted one completed, and nothing
after it ran. Restore from file and re-verify parity.

**Twice per build:** at M2, faulting an empty per-source MAIN itself; at M6,
faulting a model inside a MAIN, so a model's error is shown to propagate
through its MAIN.

### The blind spot

**A case shift in a key column is invisible to all six.** Counts pass because
nothing was lost, reconciliation because no amount moved, idempotency because it
was consistently wrong, parity because the file matched the object. **Read the
output, not only the check results:** after staging, profile each fact table by
`RECORD_TYPE`, `IS_SUBTOTAL`, blank `ACCOUNT_KEY`, null `DEPARTMENT` and
`STAT_UNIT_FAMILY`, and compare every figure with `docs/sources.md`.

---

## 10. How to work

**Analyse first.** The cheapest query is the one that tells you what a column
actually contains. Read the columns nobody mentioned — a disposition flag, a
notes field, a cutoff date, a coverage count. That is where answers tend to be.

**Nothing about a new lane is known until measured.** Records of previous
builds in `docs/completed-builds/` show how similar sources behaved; they are
not evidence about this one.

**Ask rather than work around.** A question costs a message; the same question
worked around silently costs a run. New questions go in `docs/findings/open-questions.md`.

**Prefer a measurement to a convention.** A rule that holds for one lane rarely
holds for the next.

**Counting right is not classifying right.** The count invariant proves nothing
was lost. It does not prove anything landed in the correct stream — a misrouted
row is still exactly one row.

**So find an independent anchor** — a stated total, a rollup row, a note in a
dictionary — and check your figure against it. That catches what arithmetic
cannot.

**Check your own arithmetic before reporting it.** Add up every breakdown
against its own total.

**Every figure in a document comes from a query run in this session.** Never
from memory, an earlier memo or a summary. The M6 documents in particular are
generated from live queries against the deployed objects, and any figure that
differs from an earlier milestone is explained, not silently replaced.

**Never assert a table is used without naming the procedure and the column.**

**Rewrite files; never string-replace.** Read the file, rewrite it in full.

**Never run a bulk rewrite over the repo before the files are committed or
copied.** Any in-place rewrite reads the whole file before opening it for
writing: opening for write truncates first, so a one-line
`open(p,'wb').write(open(p,'rb').read()...)` empties the file (build 29,
2026-12-01: 34 uncommitted files emptied, recovered from the session).
Every write sets UTF-8 explicitly (`encoding='utf-8'`, or bytes encoded as
UTF-8): the Windows default (cp1252) turns a non-ASCII character into bytes
that are not UTF-8 (build 30: an em-dash in `docs/sources.md`).

**Compile or parse any generated file before offering it for review.**

**Say when this document is wrong.**

### Where the numbers live

| | Exact currency figures | Counts, bands, variances |
|---|---|---|
| `sql/` files, everything in `docs/findings/` including milestone memos | ✓ | ✓ |
| Chat summaries, these process documents | ✗ — point to the memo | ✓ |

**Row counts are not currency and are not restricted.**

---

## 11. Environment

Everything is built in **`DEV_G2M_AI`**. Warehouse `G2M_MCP_AGENT_WH`.

```sql
USE WAREHOUSE G2M_MCP_AGENT_WH;
```

| | Where |
|---|---|
| **Source data** | `CLN.<SOURCE>`, this build's declared source schema, held under a load freeze (§2): the tables assigned to this build's declared lanes. **Classification never derives from `CLN.XREF`**; the master is read only as D-03 allows. |
| **Build target** | `DEV_G2M_AI` — schemas `STAGING`, `XREF_SNAPSHOT`, `TRANSFORMATION`, `SEMANTIC` |
| **Metadata** | `DEV_G2M_AI.INFORMATION_SCHEMA`, `CLN.INFORMATION_SCHEMA`, `SNOWFLAKE.ACCOUNT_USAGE` where granted |

If a value cannot be derived from the staged source, it is `Unclassified` and
routes to unknown. That is the answer, not a reason to reach outside.

**`CLN.XREF` is a schema, not a word.** A `CLN.CLEAN` table whose name contains
`XREF` is in scope like any other. The boundary is the schema.

### One path to the database

**There is exactly one execution path per run, stated in `AGENTS.md`.** Three
rules hold whatever it is:

**No script ever connects.** No connection profile, no key file, no driver
import, no credentials in anything under `scripts/`. A utility that needs data
takes it as an **argument**.

**Nothing runs outside the session's own connection.** No second tool, no
ad-hoc client, no shelling out to a different profile. **One exception:**
`snow sql -f <file> --enable-templating NONE` may deploy and run files, so what
runs is exactly the file text, but only after the agent has shown, before the
build's first DDL, that it reports the same `CURRENT_ROLE`, `CURRENT_USER`,
account and warehouse as the session. Record that evidence in `M2.md`; if any
of the four differs, stop.

**The role is the boundary.** What the agent cannot reach under its grants, it
reports rather than routing around.

---

## 12. Milestones

**Every milestone writes `docs/findings/M{n}.md`. The build stops and waits
for approval four times; at M2, M4 and M5 it summarises in one line and
continues.** Phase *n* produces
milestone **M*n***; there is no offset.

| Stop | When | Wait for |
|---|---|---|
| 1 | M1, after listing the granted tables and proposing how they group | The owner's lane names and scope |
| 2 | End of M1 | Approval of the findings and open questions |
| 3 | End of M3 | Approval of staging |
| 4 | End of M6 | Approval of the build. For a rebuilt lane, also: classification changes vs the previous `DEV_G2M_AI` snapshot — keys whose `H1`/`H2` would change, old → new, with counts; these are exactly the rows of the snapshot re-seeded under D-44. The owner's step 2 query in the merge script is the definitive check against the master. |

**Stop 4 runbook (build 32, owner).** For a build that only adds or changes lanes (no retirements, no `CLN.UTIL` procedure deploys, no drops), stop 4 gives the standard promotion steps inline with their expected counts: backup, D-47 merge, `SPROC_PROMOTE`, expected new keys, first run and gate, reconciles, grants. No separate runbook file. A build with retirements, deploys or drops still writes `findings/deploy/RUNBOOK_BUILD<n>.sql`.

M2, M4 and M5 run straight on once their checks pass. **Stop anyway, at any
point, when:**

- a check fails and the fix is not both obvious and contained to the current
  phase;
- a question only the owner can answer blocks the next step. A question that
  does not block is recorded in `open-questions.md` and the build continues;
- a rule in this document looks wrong for the source in front of you;
- you are about to decide something the owner should (a borderline subtotal
  group, a category mapping, a key composition).

Approval at a stop covers every phase up to the next stop, DDL included.

| Phase | Do | Milestone |
|---|---|---|
| **M1. Analysis** | **Confirm the repo is archived (§2) before anything else.** For a rebuild (D-44), list the lanes being rebuilt and read their archived build record in `docs/completed-builds/` first: it shows how the key was built, and the rebuild must build it the same way. List every granted `CLN.CLEAN` table and propose how they group into lanes, without naming them. **Stop (stop 1): the owner names the lanes and confirms which tables are in scope.** Check each name against `docs/completed-builds/` and report; the owner confirms it is unused in the master (D-32). Profile the in-scope tables. Establish per lane: `RECORD_TYPE` derivation, `ACCOUNT_KEY` composition, the section or dictionary giving `H1`/`H2`, statistic unit vocabulary, category derivation, `SOURCE_LINE_KEY`, period derivation, **how the source marks its own subtotal and rollup rows, and how its accounts map onto the standard hierarchy**. Write `docs/sources.md`. No DDL. | Findings, the lane declaration, and `docs/findings/open-questions.md` |
| **M2. Skeleton** | Four schemas, created if not present. Per lane, the three per-source MAINs with zero model calls; `SPROC_SEM_AI_MAIN` with zero calls if it does not yet exist, otherwise left as it is until M6; `scripts/run_build.sql`. Confirm `.gitattributes`, `scripts/check_line_endings.py` and `scripts/parity_check.py` are present, and run the parity check's six-fault self-test. | `run_build.sql` runs it; line-ending check clean; checks 4 and 6 pass |
| **M3. Staging** | One model per source subject — facts, pacing and dictionaries alike — dictionaries staged per lane even where several lanes share one. Lossless. | Checks 1, 3, 4, 5 pass; identity form stated per model; the output profile (§9, the blind spot) compared with `sources.md` |
| **M4. Classification** | The seeder, the table, the three review views | Check 2(a)–(d), (f), (k), (l); checks 4 and 5 including the classification assertion; the review report |
| **M5. Transformation** | One procedure per lane, five streams each | Check 1 partition per lane; checks 2(e), 2(f), 3, 4, 5; the four lists; `RECORD_TYPE`/`H1` disagreements |
| **M6. Semantic** | Six tables, lanes unioned in marked lane blocks | All six checks; five documents; `scripts/reconcile_{LANE}.sql` run with zero failures |

**A build ends at M6.** Hardening - notification hooks and run logging - is a
one-time task for the promoted environment, not part of any company build. Do
not start it, and do not stop to ask about it.


**`scripts/reconcile_{LANE}.sql` is a standard M6 deliverable.** A read-only
anonymous block comparing row count and every numeric sum per source table
across CLN, STG, XFRM and SEM, with PASS or FAIL per row and a total failure
count. Take the CLN-side column names from the deployed staging code, never from memory.
Zero failures is required.

**M1 is the largest phase and the most valuable.** Nearly every expensive
mistake would have been caught by one more query at M1.

### Reporting

**File first, then chat.** Write the memo, then summarise: what was built, the
most important finding, anything blocking, the file path. Never summarise a
memo you have not written. At a milestone that does not stop, the summary is
one line.

**Every milestone from M4 reports the four lists** — new, unclassified,
awaiting sign, values awaiting a category — per lane, by count and amount,
sorted by amount, with the awaiting-sign floor stated.

**At M6, five documents.** Each answers one question and only that one; where
one needs a figure another owns, it points rather than repeats.

| Document | The question |
|---|---|
| `reconciliation.md` | Does every record arrive? |
| `field-lineage.md` | Where does each **column** come from? |
| `classification-coverage.md` | Which **accounts** are classified, and correctly? |
| `table-usage.md` | How were the **tables** wired? |
| `open-questions.md` | What needs a person? |

**`classification-coverage.md`** carries coverage first, then the harder
question — did each account find the *right* classification? Two tests:

**Keyword contradiction.** A description saying one thing against a
classification saying another. A candidate list, not proof: contra accounts
legitimately look like this. Report them; do not reclassify them.

**Sign anomaly, the stronger of the two.** Group by classification and compare
each account's amount direction against the prevailing direction for its `H1`
on that lane. **An account running the opposite way to every other account in
its class is either misclassified or a contra account**, and both are worth
knowing.

`SOURCE_AMOUNT` is carried **as booked**, so the source's own signs survive. A
lane that books expenses negative, or a forecast that arrives pre-signed, shows
up here. The test is not about whether a class reads positive or negative in
absolute terms, which varies by source convention. It is about the outliers
within a class.

This is the one test in the build that can catch a misclassification the counts
cannot see; every other check confirms only that nothing was lost or moved.
**Run it, and report the outliers by count and amount** - do not reclassify
them.

**`table-usage.md`** covers every granted table without exception, including
unused ones, with the procedure and column named for every "used". An unread
table is otherwise invisible, and a reader cannot tell a deliberate omission
from an oversight.

---

## 13. Decisions

**Decisions are the register; questions are not kept here.**

**Decisions are the process and carry across every build.** They are settled.
If one looks wrong for the source in front of you, say so and wait — do not
quietly build something else. A decision changes only by the owner's agreement,
and then it changes here, for every build after.

**Questions belong to one build and do not carry.**

### Decisions

| | Item | Decision |
|---|---|---|
| D-01 | Filtering | Invariant 1. |
| D-02 | Aggregation | Invariant 2. |
| D-03 | `CLN.XREF` | Classification never derives from CLN.XREF. The build may read KSL_MASTER_ACCOUNT_HIERARCHY only to report the key-match rate and conflicts with reviewed rows; it never writes. |
| D-04 | The classifier | `XREF_ACCOUNT_CLASSIFICATION` is the only classifier. Derivation proposes at insert; after insert a row is never re-proposed (except a re-seed under D-44; a D-53 attribute fill is not a re-proposal). No runtime precedence exists and none is to be built. |
| D-05 | Classification grain | Five parts: lane, site, department, `ACCOUNT_KEY`, `RECORD_TYPE`. Unique. No wildcards, no inheritance, no precedence. |
| D-06 | `ACCOUNT_KEY` | `coalesce(nullif(trim(ACCOUNT_NUMBER),''), nullif(trim(STAT_ACCOUNT),''), nullif(trim(SOURCE_ITEM_ID),''), '~BLANK~')`, built in staging, raw columns carried alongside. `SOURCE_ITEM_ID` is the lane's own line-item identifier, declared at M1, null where the lane has none. The `nullif(trim())` is not optional — without it an empty string becomes the key instead of the sentinel. No lane-specific exception. |
| D-07 | `RECORD_TYPE` | In the key, normalised in staging. Where a lane does not state it, staging derives it — the one declared exception to staging doing no classification — and records the rule in `RECORD_TYPE_SOURCE`. |
| D-08 | Blank key parts | `'~BLANK~'`, identical expression at seed and at join. |
| D-09 | `H1` | The statement. Seven values, exhaustive, never null, and the only thing that routes a row. |
| D-10 | `H2` | Section for money, unit family for statistics. |
| D-11 | The hierarchy | `H2` is Level 1 and `H3` is Level 2 of the standard chart of accounts in §5, fixed across every build. `H4` and `H5` are reserved and seed `UNCLASSIFIED`. The lane's `H2` mapping reaches Level 1 and no further; `H3` seeds `UNCLASSIFIED` unless the source states a sub-category outright. Loose keyword guessing at Level 2 is rejected. |
| D-12 | `P_L_SECTION` and `NORMAL_BALANCE` | A fixed function of `H2`, never guessed independently and never set per account. Asserted by check 2(k). |
| D-13 | Polarity | `VALUE_SIGN` follows `NORMAL_BALANCE`: Credit `+1`, Debit `-1`, Mixed null, and null outside the income statement. `SOURCE_AMOUNT` is carried as booked with the source's own signs; `VALUE` is null wherever the sign is. Exception: a contra line approved by the owner for a lane and listed here carries the opposite sign; it keeps its `H2`, `P_L_SECTION` and `NORMAL_BALANCE`. Asserted by check 2(l). **Contra lines:** ALTERRA (build 11): Revenue - Home Owners. |
| D-14 | The merge | Insert-only (the build's own snapshot, except a re-seed under D-44; the master follows D-47) on classification columns; an existing key has only `LAST_SEEN_RUN_ID` updated, except a D-53 attribute fill. `CREATE TABLE IF NOT EXISTS` precedes it every run. No row is deleted, except by an owner-run retirement under D-54. |
| D-15 | Persistence | The classification table persists across runs **and across builds**, one set of rows per lane, which keeps the review report stable. A build seeds only its own lanes, and nothing is ever read back into it. |
| D-16 | Category | A column in transformation. In semantic the income statement splits into three tables by category; balance sheet and operating metrics each carry `CATEGORY` in one table. |
| D-17 | Scenario | Never flattened, never merged, always verbatim. An unresolved category sends the whole row to `UNKNOWN`. |
| D-18 | Statistics | No sign, no `VALUE`. The statistic measure is `STAT_VALUE`; there is no separate metric value column. |
| D-19 | `AGGREGATION_TYPE` and `METRIC_UNIT` | Stored per classification key, asserted one-per-key by check 2(d). |
| D-20 | Operating metrics | Its own stream and its own semantic table. |
| D-21 | Semantic shape | Detail only. Six detail tables, fixed and identical across lanes and builds, and `SEM_AI_PACING` (D-51). No aggregated layer. **Pacing reaches semantic only through `SEM_AI_PACING`**, in its own long shape: its grain carries a snapshot date the six do not. |
| D-22 | Completeness | Invariant 5. |
| D-23 | Transformation procedures | One per lane, five tables from one join, reading the classification in one marked CTE so promotion swaps it in one line. |
| D-24 | Pacing and pickup | Their own transformation stream, routed on source rather than `H1`, counted in the partition, and keeping the lane's own columns. It reaches semantic only through `SEM_AI_PACING` (D-51). Not `UNKNOWN`, which is a queue that should shrink. M1 establishes whether an as-of date exists; where it does not, the stream is still built and the memo states what the source would need to supply. |
| D-25 | Duplicates and subtotals | Kept everywhere. Duplicate extracts are tagged with `SOURCE_TABLE`; the source's own total and rollup rows are tagged with `IS_SUBTOTAL`, set in staging per row with the rule recorded in `SUBTOTAL_SOURCE`. Nothing is removed, and no computed measure is stored. Deduplication is a decision and this build makes none. |
| D-26 | Dictionaries | Staged like facts, so the seed reads `STAGING` only. Staged per lane as `STG_{LANE}_*`, even when several lanes share one; no new `STG_SHARED_*` objects. |
| D-27 | `RUN_ID` | Stamped by each MAIN when it starts and passed to the procedures it calls. MAINs take no parameters. On every table except the classification table, which carries `FIRST_SEEN_RUN_ID` and `LAST_SEEN_RUN_ID` instead. The only run stamp. |
| D-28 | Schemas | `STAGING`, `XREF_SNAPSHOT`, `TRANSFORMATION`, `SEMANTIC` in `DEV_G2M_AI`. `XREF_SNAPSHOT` is a standard dual-purpose schema in the process databases. |
| D-29 | `STAT_UNIT_FAMILY` | Where a lane carries a statistic value alongside a money amount on one row, staging derives a `STAT_UNIT_FAMILY` attribute from the statistic account. It is not `METRIC_UNIT` and does not change the key or the routing. Retyping such rows as `STATISTIC` is rejected: it routes rows carrying real P&L amounts out of the income statement. |
| D-30 | `AGGREGATION_TYPE` seeding | From the source where the source states it; `UNRATIFIED` only where nothing is known. |
| D-31 | The master table | `CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY` carries the full five-part key including `RECORD_TYPE` and `SOURCE_LANE`, matching the build's grain exactly. |
| D-32 | Lanes | Declared per build by the owner at M1. Never hard-coded in these documents, never inferred from a source system's name. **A lane's name is derived from its source's `SOURCE_FOLDER`** (the folder the source tables load from, as their `CLN_<FOLDER>_*` names show; e.g. `HERITAGE_GOLF`, `JW_MARRIOTT_VENICE`, `NEWBURY_BOSTON`, `PIG_HOTELS`, build 34). **A lane whose source has no folder is named by the owner** (BECKONS, HAI_HOSPITALITY, TORTUGA, KSL_SELECT_SERVICE, PEREGRINE_RESORTS). **A lane name must be unique across every build ever run**, because the master is keyed by lane and two builds sharing a name collide there irreversibly. M1 checks the proposed names against `docs/completed-builds/` and the `SOURCE_LANE` values in `DEV_G2M_AI`, and reports; the owner checks the master and confirms. A rebuild re-declares an existing lane under its existing name (D-44); that and a rename under D-44 are the only reuses of a name. |
| D-33 | The one-way loop | Nobody edits the classification table in `DEV_G2M_AI`. `REVIEW_STATUS` is always `UNREVIEWED` there. Human correction happens in the master after promotion and never flows back. |
| D-34 | Environment lifecycle | `DEV_G2M_AI` accumulates: nothing is cleared between builds, and `sql/` stays with it. Only a build's records are archived. Promotion is manual and the agent does not perform it. |
| D-35 | Orchestration | One MAIN per lane in each of `STAGING`, `XREF_SNAPSHOT` and `TRANSFORMATION`; one shared `SPROC_SEM_AI_MAIN`. No MAIN calls another; each runs on its own, in sequence. Nothing catches exceptions. |
| D-36 | Semantic lane blocks | Each semantic model is a `UNION ALL` of self-contained blocks marked `BEGIN LANE` / `END LANE`, so a lane's block can be pasted into the master semantic model unchanged. |
| D-37 | Pacing and the seeder | Pacing tables never feed the seeder, and their code columns are never mapped to `ACCOUNT_NUMBER`. |
| D-38 | Labels and units | No invented labels. A statistic's `H2` is the source's stated family or its own code; `METRIC_UNIT` is null unless the source states a unit. |
| D-39 | The seeder | One for the environment, `SPROC_XREF_ACCOUNT_CLASSIFICATION(P_RUN_ID, P_LANE)`, named for its table, one derivation branch per lane. A build adds its own lanes' branches and changes no other. |
| D-40 | Line endings | LF everywhere, enforced by `.gitattributes` and checked by `scripts/check_line_endings.py` before parity. |
| D-41 | Unresolved categories | Never blocking. Unanswered values route to `UNKNOWN`; a status column is an attribute, not a category signal. |
| D-42 | Accumulation | A build creates and changes only its own lanes' objects. To shared code it only adds: a branch to the seeder and a lane block to each of the six semantic models. Earlier builds' MAINs are never called, and check 5 proves earlier lanes are unchanged. Except for lanes the owner declares rebuilt (D-44). |
| D-43 | Held source | Each build declares one source schema `CLN.<SOURCE>` and reads it directly under a load freeze the owner arranges for the build. M1 records every in-scope table's `last_altered`; a change before any milestone's checks is a stop. |
| D-44 | Rebuilding a lane | The owner may declare existing lanes rebuilt at M1. The build may replace those lanes' code, seeder branch and lane blocks, and retire objects only they used. Classification rows are never deleted. The key rule is unchanged, and M4 proves it: existing keys reproduced, new keys explained by new data, dead keys kept. Any existing account appearing under a different key is a stop. Exception: when the owner approves a changed H2 mapping for a rebuilt lane (D-46), the build re-seeds that lane's classification columns in its own snapshot (DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION). Keys are never added, removed or moved by this (a key is removed only by an owner-run retirement under D-54); only H1-H5, section, balance, sign, `METRIC_UNIT`, `AGGREGATION_TYPE` and seed source change, and only to the values the approved mapping gives. The master is updated only through D-47. **Rename (build 34):** the owner may declare a rebuilt lane renamed (to its D-32 name). The rebuild is mechanical: every object, seeder branch and lane block takes the new name, no logic changes, and M3-M6 prove each table hash-equal to the old lane's on the same extract (excluding run stamps and `SOURCE_LANE`). The new lane's classification rows are a one-time owner-approved relabel copy of the old lane's (every column unchanged but `SOURCE_LANE`), merged into the master through D-47; the old lane's objects are dropped and its keys retired by an owner-run script under a D-54 exception, each key with its exact successor under the new name (build 34: `RETIRE_RENAMED_LANES_B34.sql`; N-96). |
| D-45 | Scenario never null | Where the source names a scenario, SCENARIO is that name verbatim. Where it names none and the category comes from the source table or an unpivoted measure column, SCENARIO is that table name (no schema) or column name, verbatim. Applied to each lane at its next build or rebuild. |
| D-46 | `H2` seeding | A section digit seeds `H1` only (1-3 Balance Sheet, 4 Revenue, 5-7 Expense, 8 Below the Line, 9 Allocations & Reserves); `H2` seeds `UNCLASSIFIED` unless the lane's mapping assigns it. `H2` comes from a per-lane mapping established at M1 from that lane's own evidence (account blocks, a source dictionary or class, or a hierarchy parent), recorded in `docs/sources.md` with examples and approved by the owner at stop 1 or stop 3 like any other mapping. M1 reports each lane's chart structure so the mapping is approved before M4. Never reuse another lane's mapping. Recorded from Q-13 (INVITED_CLUBS) and Q-09 (DAVIDSON). |
| D-47 | Guarded master merge | Promotion step 1 is a guarded merge into CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY, run by the owner after approval (script: `scripts/MASTER_MERGE_D47.sql`). New keys are inserted. An existing key is updated only when REVIEWED_BY is null and the approved seed changed; the old row is archived to KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY first. Rows a person reviewed are never changed, only listed. SPROC_RUN_PIPELINE inserts new keys (only keys seen in that execution) and refreshes LAST_SEEN_RUN_ID on keys seen in that execution, and nothing else; every classification and attribute change goes through this merge (build 29). The build itself never writes the master, and reads it only as D-03 allows. |
| D-48 | Source precedence | A classified row may go to `UNKNOWN` as `DUPLICATE_DETAIL` only under a source-precedence rule approved by the owner for that lane and listed here; it keeps its `H1`-`H5`. Asserted by check 2(e) and 2(m). **Rules:** HERSHA (build 10): for `ACTUAL`, `CLN_HERSHA_FIN_TRIAL_BALANCE` beats `CLN_HERSHA_FIN_PL_MONTHLY` at every hotel (`COMPANY_ID`) TB carries; for `FORECAST`, `CLN_HERSHA_FIN_PL_MONTHLY` beats `CLN_HERSHA_FIN_TRIAL_BALANCE`. ALTERRA (build 11): the resorts' "... - Rentals & Repairs - Ski Butlers" lines in `CLN_ALTERRA_FIN_PL_MONTHLY` beat the Ski Butlers entity's "Alterra Resorts" section copy of them. JW_MARRIOTT_VENICE (build 12): for `ACTUAL`, `CLN_JW_VENICE_FIN_PL_DEPARTMENT` beats `CLN_JW_VENICE_FIN_PL_SUMMARY` for the `CLN_JW_VENICE_FIN_PL_DEPARTMENT` months (2025-08 and 2026-08); within `CLN_JW_VENICE_FIN_PL_DEPARTMENT`, `PERIOD_TYPE` MONTH beats YTD, the TOT_HTL sheet beats every other sheet (the 16 department sheets, CB included), and the first 98xxxx hours block beats its repeat (`<code> \| <text> \| #n`). UNDER_CANVAS (build 14): the P&L detail (`CLN_UNDER_CANVAS_FIN_GL_DETAIL_REVENUE`, `CLN_UNDER_CANVAS_FIN_GL_DETAIL_OPEX`, `CLN_UNDER_CANVAS_FIN_GL_DETAIL_NON_OPEX`, `CLN_UNDER_CANVAS_OPS_STATS_MONTHLY`) beats `CLN_UNDER_CANVAS_FIN_PL_SUMMARY` for every row; all CONSOLIDATED_PL rows go to `UNKNOWN` as `DUPLICATE_DETAIL`, including its below-GOP lines (N-25). Build 28 (Q-06): the rule covers every scenario (Actuals, 2026 Budget, 2026 Forecast) and every file. HERITAGE_GOLF (build 15): within `CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS`, the latest `FILE_DATE` wins per entity + month + scenario; an older file's rows count only for entity-months the latest file lacks entirely. BEAUMIER (build 15): the same rule within `CLN_BEAUMIER_FIN_FORECAST_VERSIONS`. HERSHA (build 19): within `CLN_HERSHA_OPS_STATS_MONTHLY`, `PREFERRED_ROW` true beats false; and for `COMPANY_ID` 149 (Cadillac Hotel & Beach Club) and 230 (Parrot Key), DAVIDSON (sites RMICAD, RINPKR) is the source for `ACTUAL`, `FORECAST` and `BUDGET` in 2026, so HERSHA's rows for those hotels and that year go to `UNKNOWN`. HERITAGE_GOLF (build 19): the `CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY` member accounts (999-94xxx / 95xxx) beat `CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY` per club + month + account; its Ending Member Count lines, which have no account, are not covered. HICV (build 23): `CLN_HICV_FIN_PL_MONTHLY` beats `CLN_HICV_FIN_GL_MONTHLY` in every month the P&L carries (every GL month, Sep 2025 and Sep 2026); all GL lines go to `UNKNOWN` as `DUPLICATE_DETAIL`, keeping `H1`-`H5` and `CATEGORY` (Q-03, Q-12). DAVIDSON (build 24): `CLN_DAVIDSON_FIN_PL_MONTHLY` beats `CLN_DAVIDSON_FIN_PL_SUMMARY` for every hotel-month; all summary money lines go to `UNKNOWN` (classified: `DUPLICATE_DETAIL`, keeping `H1`-`H5` and `CATEGORY`, `IS_SUBTOTAL` marking totals; unclassified totals, roll-ups and repeats: `SOURCE_ROLLUP`; other unclassified: `DUPLICATE_DETAIL`); summary statistic lines stay in operating metrics. KSL_SELECT_SERVICE, PEREGRINE_RESORTS (build 25): for `ACTUAL`, `CUR_PROFITSWORD_{KSL,PEREGRINE}_MONTHLY_EXTENDED` (IS_ACTUALS) beats `_DAILY_EXTENDED` and `_LEDGER_BATCHES` at every site-month it carries; `_DAILY_EXTENDED` beats `_LEDGER_BATCHES` where monthly is absent; every section; every ledger line goes to `UNKNOWN` as `DUPLICATE_DETAIL`. TORTUGA (build 32): within `CLN_TORTUGA_INCOME_STATEMENT`, for `ACTUAL`, the latest `AS_OF_MONTH` (forecast version) wins per property + month; an older version's actual rows (amount and KPI) go to `UNKNOWN` as `DUPLICATE_DETAIL`; every forecast version is kept (Q-05). A rule may name another lane as the winning source; it is applied in the losing lane's transformation by site and period alone, never by reading the other lane. Lane names as renamed in build 34 (HHG, JW_VENICE, NEWBURY, THE_PIG to HERITAGE_GOLF, JW_MARRIOTT_VENICE, NEWBURY_BOSTON, PIG_HOTELS; D-32); CLN table names are the source's own and unchanged. |
| D-49 | Unit scale | A lane's stated source unit is applied in transformation from a staged `SOURCE_UNIT_SCALE`, only for measures the data proves, as approved by the owner and listed here. Staging stays as booked. **Scales:** ATLANTIC_AVIATION (build 12): x1000 for every dollar line, Fuel Margin and Gallons ("(000's)"; Fuel Revenue / Gallons = 5.11 per gallon as stored); MPG, Landings, Trips x1 (N-17). |
| D-50 | Source sign convention | Each fact staging table states how its source books money in `SOURCE_SIGN_CONVENTION`, one value per table with its evidence in `SOURCE_SIGN_CONVENTION_SOURCE`, proved at M1 against the source's own totals or structure and approved by the owner: `PRESENTED` (revenue and costs both positive), `DEBIT` (debits positive, credits negative), `PROFIT` (revenue positive, costs negative). Transformation applies it: `PRESENTED` VALUE = SOURCE_AMOUNT x VALUE_SIGN; `DEBIT` VALUE = -SOURCE_AMOUNT; `PROFIT` VALUE = SOURCE_AMOUNT; VALUE is null wherever VALUE_SIGN is null. SOURCE_AMOUNT stays as booked; the classification's VALUE_SIGN is unchanged (D-13), so no classification row changes. Carried on the transformation streams. **Conventions:** HERSHA (build 15): FIN_PL_MONTHLY, FIN_TRIAL_BALANCE DEBIT; OPS_STATS_MONTHLY PRESENTED. BEAUMIER (build 15): FIN_FORECAST_VERSIONS, FIN_BUDGET_MONTHLY PROFIT. HERITAGE_GOLF (build 15): FIN_FORECAST_VERSIONS PROFIT; FIN_PL_MONTHLY, OPS_ROUNDS_DAILY, FIN_BUDGET_MONTHLY PRESENTED. (Table names as renamed 2026-11-10, build 16.) JW_MARRIOTT_VENICE, NEWBURY_BOSTON (build 15): every table PRESENTED. HERSHA (build 19): FIN_PL_MONTHLY's BUDGET branch DEBIT, as the table. HERITAGE_GOLF (build 19): OPS_MEMBERSHIP_MONTHLY PRESENTED (counts signed by movement as stated). JW_MARRIOTT_VENICE (build 19): FIN_CAPEX PRESENTED. HICV (build 23): FIN_PL_MONTHLY, FIN_GL_MONTHLY PROFIT; Interest On Senior Notes (777805) is booked positive in FIN_PL_MONTHLY against the table's convention and negative in FIN_GL_MONTHLY, reported as booked (N-60). BEAUMIER (build 23): FIN_BUDGET_MONTHLY_USALI PROFIT. KSL_SELECT_SERVICE, PEREGRINE_RESORTS (build 25): LEDGER_BATCHES DEBIT; DAILY_EXTENDED, MONTHLY_EXTENDED, DAILY_LABOR PRESENTED. Set in transformation by `SOURCE_TABLE`, not in staging: the build was transformation-only (owner Q-01) and these lanes' staging states no convention (Q-11). BECKONS (build 26): CLN_BECKONS_INCOME_STATEMENT_ACTUALS PROFIT, except location UNKNOWN (no LODGE_CODE) DEBIT; CLN_BECKONS_INCOME_STATEMENT_BUDGET PROFIT, except ATA, PAT, SAN PRESENTED (per table and entity, proved by sign by section; owner Q-03). HAI_HOSPITALITY (build 26): CLN_HAI_HOSPITALITY_INCOME_STATEMENT PRESENTED. A lane not listed is PRESENTED until its next build or rebuild. Lane names as renamed in build 34 (HHG, JW_VENICE, NEWBURY, THE_PIG to HERITAGE_GOLF, JW_MARRIOTT_VENICE, NEWBURY_BOSTON, PIG_HOTELS; D-32); CLN table names are the source's own and unchanged. |
| D-51 | Semantic pacing | `SEM_AI_PACING` is the seventh semantic table: the union of every lane's `XFRM_{LANE}_PACING` in marked lane blocks (D-36), one row per pacing row x metric column, built by `SPROC_SEM_AI_PACING`, called last by `SPROC_SEM_AI_MAIN`. Columns: RUN_ID, SOURCE_LANE, SITE, SITE_NAME, SNAPSHOT_DATE, SNAPSHOT_SOURCE, STAY_PERIOD_START, STAY_PERIOD_END, STAY_GRAIN (`DAY`, `MONTH`, `EVENT`), SEGMENT, SEGMENT_SOURCE, BOOKING_STATUS, VANTAGE, METRIC_NAME (the source column, verbatim), METRIC_UNIT, IS_ADDITIVE, VALUE, CURRENCY_CODE (currency and rate metrics only), IS_LATEST_SNAPSHOT, SOURCE_TABLE, SOURCE_LINE_KEY, ATTRIBUTES (OBJECT: every other column of the stream as stored). Each source table unpivots the metric columns it populates, `INCLUDE NULLS`, with k stated per table; an all-null cell of an undeclared column is not emitted, and every non-null value and every undeclared table always is. VALUE is never scaled, signed or recomputed. METRIC_UNIT and IS_ADDITIVE come from a per-lane mapping approved by the owner: rates, ratios and percent changes are not additive. IS_LATEST_SNAPSHOT marks SNAPSHOT_DATE = the maximum per lane, site and source table. A sum over it is valid only within one SNAPSHOT_DATE (or IS_LATEST_SNAPSHOT), one VANTAGE, one CURRENCY_CODE, and IS_ADDITIVE. SOURCE_LINE_KEY is null where the lane has no unique line id. Pacing never feeds the seeder (D-37). Reconciled per lane, source table, metric and snapshot (rows, non-null count, sum) by `reconcile_PACING.sql`, which also fails for **any process lane (one with `SPROC_XFRM_{LANE}_MAIN` in the same database) whose `XFRM_{LANE}_PACING` has rows and `SEM_AI_PACING` has none**, so a new lane's pacing fails loudly until it has a block; any other `XFRM_..._PACING` table is listed as "not a process lane, not checked", with no PASS or FAIL, and is not counted. **Exception, TORTUGA (build 32, Q-13):** `CLN_TORTUGA_OPERATIONAL_PACING` rows carry ATTRIBUTES null (an object of its other columns added ~151 s per rebuild, the descriptive columns alone 67-81 s; null adds ~15 s). SOURCE_LINE_KEY spells out every line-key part; the descriptive columns are in `XFRM_TORTUGA_PACING` only, which semantic consumers cannot read (N-93). Build 17: NEWBURY_BOSTON `CLN_NEWBURY_BOSTON_OPS_RATE_SHOPS` stays in transformation only (competitor rates, not pace); KSL_SELECT_SERVICE and PEREGRINE_RESORTS have a null SOURCE_LINE_KEY (N-42). Lane names as renamed in build 34 (HHG, JW_VENICE, NEWBURY, THE_PIG to HERITAGE_GOLF, JW_MARRIOTT_VENICE, NEWBURY_BOSTON, PIG_HOTELS; D-32); CLN table names are the source's own and unchanged. |
| D-52 | Attribute precedence | Where two landed dictionaries give one attribute different values, the owner names the source, listed here; the other dictionary keeps its value as booked (not repaired) and is never the source downstream. **Rules:** HERITAGE_GOLF (build 19): `ACQUISITION_DATE` comes from `CLN_HERITAGE_GOLF_REF_PROPERTY_STATUS` (`STG_HERITAGE_GOLF_CLUB_LIST`, the rounds-file club list); `STG_HERITAGE_GOLF_ASSET_CODES` keeps the chart-of-accounts value (`CLN_HERITAGE_GOLF_REF_PROPERTIES`). No transformation or semantic table carries it today; the rule binds any future use (N-4, N-46). Lane names as renamed in build 34 (HHG, JW_VENICE, NEWBURY, THE_PIG to HERITAGE_GOLF, JW_MARRIOTT_VENICE, NEWBURY_BOSTON, PIG_HOTELS; D-32); CLN table names are the source's own and unchanged. |
| D-53 | Attribute fill | The seeder's merge sets `ASSET_NAME`, `DEPARTMENT_NAME` and `ACCOUNT_DESC` on an existing key only where the stored value is null or blank and the source states one; a stored value is never overwritten, and no classification column changes. The value is the one the seeder already proposes for an insert. BEAUMIER: `DEPARTMENT_NAME` = `STG_BEAUMIER_HIERARCHY.DEPARTMENT` on `LINE_ITEM` (`REF_HIERARCHY_PL_LINE`), `SPA` normalised to `Spa`; DAVIDSON: `DEPARTMENT_NAME` = `STG_DAVIDSON_DEPARTMENTS.DEPARTMENT_NAME` on department code; each names its source in `DEPARTMENT_NAME_SOURCE` (build 27). |
| D-54 | Key retirement | Master and snapshot rows are deleted only through `CLN.UTIL.SPROC_RETIRE_KEYS(env, lane, expected count, allow-no-successor default false)`, run by the owner, never by a build. Candidates are the lane's keys not seen in its latest run in that env. It refuses, changing nothing, unless exactly the expected count qualifies, none is reviewed, none is seen in the current extract, and every key has a successor (same site, account key and record type under another department) unless keys without one are explicitly allowed. In one transaction it writes a history row per key to `KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY`, then deletes the key from the master, from the env's `XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION` and from `DEV_G2M_AI`'s, so neither `SPROC_RUN_PIPELINE` nor the next D-47 merge can re-add it (N-84, build 29). **Scope `SNAPSHOT_ONLY`** (fifth argument, default `MASTER`; build 30, N-79): for keys that exist only in `DEV_G2M_AI`'s snapshot and never reached the master. Env must be `DEV_G2M_AI`; candidates are the lane's `DEV_G2M_AI` snapshot keys not seen in its latest run there and absent from the master (not-seen keys that are in the master are reported, never retired by this scope); the same guards apply. In one transaction it writes a history row per key (the snapshot row in the master's shape) and deletes it from `DEV_G2M_AI`'s snapshot only; the master and every other snapshot are never touched. |

### Questions

**None here, ever.** This document holds only decisions, which carry across
every build.

**A build's questions live in `docs/findings/open-questions.md`**, numbered
`Q-01` upward within that build. That file is created at M1, maintained as the
build runs, and archived with `docs/findings/` when the build closes (§2) — so
questions reset on their own and never leak into the next company.

It is also the only place the agent can keep them: `AGENTS.md` permits writing
under `docs/`, and this document is not the agent's to edit.

A question is anything ambiguous that a decision above does not settle: a field
that could mean two things, a link that might exist, a table with no obvious
purpose, a rule that does not survive contact with the data. **Raise it; do not
build around it.**
