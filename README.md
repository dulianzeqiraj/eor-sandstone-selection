# Selecting the enhanced oil recovery method for a sandstone reservoir

MATLAB code, stored results and figures for *Selecting the enhanced oil recovery method for a
sandstone reservoir: a reproducible workflow from screening criteria to verified designs*, by
Dulian Zeqiraj, Department of Energy Resources, Faculty of Geology and Mining, Polytechnic
University of Tirana. The article is submitted to SPE Journal. Its text and its supplementary
information are not in this repository while they are under review.

Everything executable here is MATLAB. The simulations run on the MATLAB Reservoir Simulation
Toolbox (MRST) 2026a, which is not redistributed here.

## Checking the numbers without running a simulation

Every number the article prints is paired, in `code/verify_sandstone.m`, with the expression
that reads it back from `code/results/*.mat`, and `code/verify_si.m` does the same for the
supplementary information. From `code/`:

```
matlab -batch "verify_sandstone; verify_si"
```

Without the documents, as here, each runs its data half: every printed value against the
stored result it came from, to half a unit in the last printed place, with a wrong value
control that must fail. On this repository they report 160 and 103 printed values, all
agreeing, and `DATA CLEAN, text half not checked`. With the documents beside them they also
require every value to appear in the text as printed, with a second control, an absent text,
that must fail, and `code/manuscript_numbers.m` walks the text for any number no claim covers.
Each runs in seconds and reads only the stored results.

## Reproducing the runs

MATLAB R2026a. The Parallel Computing Toolbox is optional and only shortens the parallel
stages; no other toolbox is used, and the surrogate is the self contained
`code/src/eor/mlp_train.m`.

1. Download MRST 2026a from SINTEF. Either place its folder, the one holding `startup.m`, at
   `code/MRST-2026a`, or point the `MRST_ROOT` environment variable at it; `code/mrst_root.m`
   looks in both.
2. Copy the two files in `mrst_guards/` over their namesakes in
   `autodiff/ad-eor/properties/` of the MRST tree. They carry three guards this study added,
   each marked `Guard added 1 Aug 2026 for the EOR study`: floors under a square root and a
   logarithm whose derivatives go infinite in stagnant cells while their values stay finite,
   and the clipping of interpolated effective saturations at the saturation walls. Without
   them the surfactant runs put non finite entries into the Jacobian on this grid. They are
   being reported upstream.
3. Run `code/setup.m`, then the stages below in order. Each writes its own `results/*.mat`
   and its own log; `code/runs_plan.md` records the cost calibration and the scope decisions
   made before the ensemble and SPE10 runs were launched. Stages 10 to 12 ran on several
   MATLAB processes at once, and `code/run_parallel.m` launches them the same way:
   `run_parallel('budget')`, `run_parallel('analyze')`, `run_parallel('validate')`. The
   separate processes are part of the result, not an optimization: the article measures how
   far a value moves between execution configurations.

| stage | script | writes | reads |
|---|---|---|---|
| 1 | `run_screening.m` | `res_screening.mat` | catalog, AHP matrix |
| 2 | `run_baseline.m` | `res_baseline.mat` | packed suite run |
| 3 | `run_baseline_opt.m` | `res_baseline_opt.mat` | stage 2 |
| 4 | `run_polymer.m` | `res_polymer.mat` | stage 3 |
| 5 | `run_lowsal.m` | `res_lowsal.mat` | stage 3 |
| 6 | `run_combo.m` | `res_combo.mat` | stages 4, 5 |
| 7 | `run_npv_polymer.m` | `res_npv_polymer.mat` | stages 3, 4, proxy |
| 8 | `seed_verified_library.m` | `verified_designs.mat` | stage 7 |
| 9 | `run_fast_design.m` | `res_fast_design.mat`, `res_proxy_setup.mat` | stage 3 |
| 10 | `run_budget_data.m` | `res_lhs.mat`, `res_direct.mat` | stage 9, `coarse_ctx` |
| 11 | `run_budget_experiment.m` | `ledger_w*.mat` | stage 10 |
| 12 | `budget_analyze.m` | `res_budget.mat` | stages 10, 11 |
| 13 | `run_ensemble.m` | `res_ens_r*.mat`, one per member | `lowsal_build` per member |
| 14 | `ensemble_analyze.m` | `res_ensemble.mat` | stage 13 |
| 15 | `spe10_ctx_facts.m` | `res_spe10_ctx.mat` | `spe10_ctx` |
| 16 | `probe_spe10_wiring.m` | console gate verdict | `spe10_ctx`, dataset |
| 17 | `run_spe10_budget.m` | `res_spe10_lhs.mat`, `res_spe10_direct.mat`, 30 calls on the ledger `spe10_call_ledger.mat` | stage 16 gate |
| 18 | `spe10_analyze.m` | `res_spe10.mat` | stage 17 |
| 19 | `amortize_stage1.m` | `res_amortize_stage1.mat` | stored results only |
| 20 | `run_amortize_lib.m` | `res_amortize_lib.mat` | stage 19 finding |
| 21 | `run_amortize_nominees.m` | `res_amortize_nom.mat` | proxy re rank |
| 22 | `run_amortize_q4.m` | `res_amortize_q4.mat` | Q4 re rank |
| 23 | `probe_eval_determinism.m` | `res_determinism.mat` | worst deviator of stage 20 |
| 24 | `amortize_stage2.m` | `res_amortize.mat` | stages 20, 21, 22 |
| 25 | `make_figures.m` | `figures/` | stored results |
| 26 | `verify_sandstone.m`, `verify_si.m` | console verdicts | all stored results |

The ensemble stage, ten members at three full schedule simulations each, took 27.4 hours on
four workers, and the SPE10 stage half a day; everything else runs in minutes to hours.

## Figures

`code/make_figures.m` redraws all six figures from the stored results into `code/figures/`,
pixel identical to the set in `figures/`, which is named by the number each figure carries in
the article:

| In the paper | Written by the code as |
|---|---|
| `Fig1_workflow.png` | `fig1_workflow.png` |
| `Fig2_membership.png` | `fig3_membership.png` |
| `Fig3_cascade.png` | `fig2_cascade.png` |
| `Fig4_recovery.png` | `fig4_recovery.png` |
| `Fig5_methods.png` | `fig5_methods.png` |
| `Fig6_budget.png` | `fig6_budget.png` |

## Records that travel with the code

- `amortization_design.md`: the amortization measurement, registered on 14 August 2026 before
  any re scoring existed, including the storage defect it predicted.
- `code/runs_plan.md`: the plan of the ensemble and SPE10 runs, written before either was
  launched.
- `REFERENCE_CHECK.md`: the reference verification log, a running record with dated verdicts.

The run logs in `code/results/` are as the runs wrote them, except that MATLAB's start-up
banner is removed from them, and one administrative prerequisite is removed from the run
plan; nothing else in either is changed.

## What is not here

No thermal, gas, water alternating gas, foam or alkali implementation, because none was built
and none was run; the article says so where it lists the inventory. No screening classifier.
No MRST. No manuscript text while the article is under review.

## Licence

MIT, see `LICENSE`. MRST is distributed by SINTEF under its own licence.
