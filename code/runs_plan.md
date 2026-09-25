# The remaining runs: ensemble bands and the SPE10 stress test

> Plan written 12 August 2026. These are the runs the manuscript's Section 9.5 owes
> (ensemble uncertainty bands; the SPE10 heterogeneity stress test) and the same runs the
> companion weights article will train on, so they are planned once and serve both. Every
> cost figure below is scaled from wall clocks stored in `results/*.mat`, not guessed.
> No number from these runs enters any manuscript except through claims registered in the
> verifiers after the runs exist.

## 0. Prerequisites, in order

1. Toolboxes: Deep Learning Toolbox is NOT needed for these runs; Parallel Computing
   Toolbox is optional but cuts the wall clock by roughly the worker count.
2. The SPE10 rock dataset: `probe_spe10_wiring` checks for it and stops with instructions
   if it is missing. The Egg permeability realizations already ship in the vendored MRST
   (`core/examples/data/Egg/Permeability_Realizations`, PERM1 to PERM100); nothing to
   download there.
3. A correction already applied: the stored base runs used `TestCase('egg_wo')` at its
   default, realization 0, the base deck (`mDARCY.INC`), which is not PERM1. The
   manuscript and supplement said "realization one" and have been corrected to "the
   standard (base) realization". The bands below are measured against members 1 to N,
   each against its own null.

## 1. Ensemble bands (manuscript Table for Section 9.5; EOR-2 training stratum 1)

| item | value |
|---|---|
| driver | `run_ensemble(reals, useParallel)`; default `1:10`, serial |
| per member | 3 full schedule simulations: null, low salinity, combination |
| construction | `lowsal_build('combo', r)`, byte identical physics to the verified base runs |
| measured cost basis | one full schedule simulation 35 to 45 min (stored wall clocks) |
| estimated cost | about 2 h per member; 10 members about 20 h serial, about 3.5 h on 7 workers |
| output | `results/res_ens_r<k>.mat` per member, resume safe |
| collector | `ensemble_analyze` prints the band table and saves `res_ensemble.mat` |

Scope decision, stated: the polymer solo leg is not rerun per member because it lives in
the legacy class; the bands cover the low salinity overlay and the combination, which are
the two abstract claims (3.50 and 12.90 percent on the base realization). Extending to 20
members is a rerun of the same driver with `1:20`; nothing else changes.

## 2. SPE10 stress test (manuscript Section 9.5; EOR-2 second reservoir family)

| item | value |
|---|---|
| gate | `probe_spe10_wiring`, minutes; prints the sector, wells, PV, contrast, and runs 3 coarse steps |
| context | `spe10_ctx`: Upper Ness layers 46:50, I 1:60, J 1:110, the channelized interval; same design box, same 23 step coarse grid, same deck as the Egg evaluator |
| driver | `run_spe10_budget(useParallel)`: LHS 10 designs (seed 42, generator verbatim from `run_budget_data`) + the same compass search to 20 calls |
| deliberately absent | surrogate route (budget statement already bounded on the Egg); proxy route (`bl_proxy_setup()` is Egg wired; adapting it is future work the probe names) |
| estimated cost | about 1 h per coarse call at the default sector (near twice the Egg cell count); 30 calls, so near 30 h serial; the LHS stage parallelizes, the search does not: about 22 h with 7 workers |
| output | `res_spe10_lhs.mat`, `res_spe10_direct.mat`, ledger `spe10_call_ledger.mat`, all resume safe |
| verdict | `spe10_analyze`: does the flat ridge survive, and which coordinate moved last; saves `res_spe10.mat` |

Layer choice, documented as the manuscript's TBD note demands: Upper Ness (layers 36 to
85) is the fluvial channel interval; the window 46:50 with a 60 by 110 areal cut gives a
sector near twice the Egg's active cell count, so one coarse call stays near an hour. The
Tarbert interval would stress nothing. Widening to more layers is a cost knob in
`spe10_ctx('layers', ...)`, not a code change.

## 3. Suggested schedule (serial machine, 7 workers where marked)

| day | what | wall |
|---|---|---|
| 1 | `probe_spe10_wiring`; `run_ensemble(1:10, true)` | probe minutes; ensemble ~3.5 h parallel |
| 1 | `ensemble_analyze`; start `run_spe10_budget(true)` stage 1 (LHS, parallel) | ~2 h |
| 2 | `run_spe10_budget` stage 2 (search, serial by nature) | ~20 h, overnight |
| 3 | `spe10_analyze`; register new claims in the verifiers; write Section 9.5 numbers | hours |

## 4. After the runs

1. Extend `verify_sandstone.m` with the band and stress claims as the numbers enter the
   text, raising its claim count assert deliberately; the number guard enforces this.
2. `ensemble_analyze` and `spe10_analyze` print; they never touch the manuscripts.
3. The same stored results become EOR-2 training strata 1 and 2; leave-one-reservoir-out
   folds are: each ensemble member, and the SPE10 sector as a held out family.
