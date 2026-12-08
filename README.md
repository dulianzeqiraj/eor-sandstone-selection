# Enhanced oil recovery method selection for sandstone reservoirs

MATLAB code, stored results and figures for *Enhanced Oil Recovery Method Selection for
Sandstone Reservoirs: A Reproducible Screening, Simulation, and Optimization Workflow*, by
Dulian Zeqiraj, Department of Energy Resources, Faculty of Geology and Mining, Polytechnic
University of Tirana. The article is under review at SPE Journal (manuscript SJ-0926-0197).
Its text and its Supplementary Material are not in this repository while it is under review.

Everything executable here is MATLAB. The simulations run on the MATLAB Reservoir Simulation
Toolbox (MRST) 2026a, which is not redistributed here.

## Checking the numbers without running a simulation

`code/verify_r1.m` pairs each number of the revised paper and of the tables of its
Supplementary Material with the expression that computes it from `code/results/*.mat`.
From `code/`:

```
matlab -batch "verify_r1"
```

It checks 248 numerical values of the paper and 87 table rows of the Supplementary Material
(354 numbers) to half a unit of the last printed digit, and 16 statements that are true or
false. It includes a wrong value and a wrong table row that must be rejected. It reads only
the stored results and runs in seconds. When the manuscript and supplement sources are
available (paths in the environment variables `R1_MD` and `R1_SUPP`), it also requires each
value and each row to appear in the text as printed.

## Reproducing the runs

The runs of August 2026 used MATLAB R2026a. The low-salinity sensitivity runs of December
2026 used MATLAB R2026b; the two runs that they repeat returned the stored cumulative oil of
the R2026a runs with no difference. The Parallel Computing Toolbox is needed only for the
stages that were run in a parallel pool. No other toolbox is used; the surrogate is
`code/src/eor/mlp_train.m`.

1. Download MRST 2026a from SINTEF. Place its folder, the one holding `startup.m`, at
   `code/MRST-2026a`, or point the `MRST_ROOT` environment variable at it.
2. Copy the two files in `mrst_guards/` over their namesakes in
   `autodiff/ad-eor/properties/` of the MRST tree. They carry guards added for this study,
   each marked `Guard added 1 Aug 2026 for the EOR study`: floors under a square root and a
   logarithm, and clipping of interpolated effective saturations.
3. Run `code/setup.m`, then the steps below in order. Each writes its result file and a log.

| Step | Script | Result file | Used in the paper |
|---|---|---|---|
| 1 | `run_screening` | `res_screening.mat` | Section 5.1, Table 4 |
| 2 | `run_baseline` | `res_baseline.mat` | Section 5.2 (water cut) |
| 3 | `run_baseline_diag` | `res_baseline_opt.mat` | Section 5.2 |
| 4 | `run_polymer` | `res_polymer.mat` | Table 5, first polymer design |
| 5 | `run_fast_design` | `res_proxy_setup.mat`, `res_fast_design.mat` | Proxy of Section 4.2 |
| 6 | `run_npv_polymer`, `seed_verified_library` | `res_npv_polymer.mat`, `verified_designs.mat` | Table 5, second and third polymer designs |
| 7 | `run_lowsal` | `res_lowsal.mat` | Table 5 |
| 8 | `run_combo` | `res_combo.mat` | Table 5, Fig. 4 |
| 9 | `budget_plan` with `eval_batch` | `res_lhs.mat`, `res_direct.mat` | Table 8 |
| 10 | `budget_analyze` with `eval_batch` | `res_budget.mat` | Table 8 |
| 11 | `run_ensemble`, `ensemble_analyze` | `res_ens_r1` to `r10.mat`, `res_ensemble.mat` | Table 7 |
| 12 | `run_spe10_budget`, `spe10_analyze`, `spe10_ctx_facts` | `res_spe10_lhs.mat`, `res_spe10_direct.mat`, `res_spe10.mat`, `res_spe10_ctx.mat` | Table 9 |
| 13 | `run_amortize_lib`, `run_amortize_nominees`, `run_amortize_q4`, `amortize_stage2` | `res_amortize.mat` | Repricing exercise of the Supplementary Material |
| 14 | `probe_eval_determinism` | `res_determinism.mat` | Repeatability, Section 4.2 |
| 15 | `revision_analysis` | `res_revision.mat` | Injected volumes, NPV components, SPE10 analysis |
| 16 | `run_lowsal_sens`, `lssens_analyze` | `res_lssens_0` to `8.mat`, `res_lowsal_sens.mat` | Table 6 |
| 17 | `make_figures` | Figs. 1 to 6 | Figures |
| 18 | `verify_r1` | console report | All of the above |

Steps 9 and 10 ran as several MATLAB processes at once, and `code/run_parallel.m` launches
them the same way: `run_parallel('budget')`, then `run_parallel('analyze')`. The paper
reports that values obtained inside a parallel pool differ from those of separate processes
by a median of 0.146% and at most 0.958%, so the way a step is executed is part of its
result. Step 16 ran as nine separate processes, launched by `code/run_lssens.sh`.

The ensemble of step 11, ten realizations at three full-schedule simulations each, took 27.4
hours of summed run time. A full-schedule low-salinity run takes 30 to 50 minutes.

## Figures

`code/make_figures.m` redraws the six figures from the stored results into `code/figures/`.
The set in `figures/` is named by the number each figure carries in the paper:

| In the paper | Written by the code as |
|---|---|
| `Fig1_workflow.png` | `fig1_workflow.png` |
| `Fig2_membership.png` | `fig3_membership.png` |
| `Fig3_cascade.png` | `fig2_cascade.png` |
| `Fig4_recovery.png` | `fig4_recovery.png` |
| `Fig5_methods.png` | `fig5_methods.png` |
| `Fig6_budget.png` | `fig6_budget.png` |

## Changes in the revision of December 2026

The first release (September 2026) was read by a reviewer of the paper, who found that the
reproduction guide did not match the stored results and that one analysis script was wrong.
This release corrects both.

- `spe10_analyze.m` counted a call that returned the value of the current best design as an
  improvement. It now counts strict improvements only. On the SPE10 sector the search
  improved its best design through the concentration at calls 4, 9 and 14 and through the
  start volume at calls 6 and 11; the slug size never improved it. `res_spe10.mat` was
  rewritten by the corrected script.
- Removed, because they did not produce the stored results: `run_baseline_opt.m` (the stored
  `res_baseline_opt.mat` was written by `run_baseline_diag.m`), `run_budget_data.m` and
  `run_budget_experiment.m` (the stored results were written by `budget_plan.m` and
  `budget_analyze.m` with `eval_batch.m`), and `validate_evaluator.m` (its only run failed
  and its input file is lost). The ranking of designs on the coarse evaluator was not
  validated against the full-resolution model, and the paper says so.
- Removed, because they checked the text of the first submission: `verify_sandstone.m`,
  `verify_si.m`, `manuscript_numbers.m` and the reference log. `verify_r1.m` replaces them.
- `budget_plan.m` no longer contains the block that could reuse values from the ledger of an
  earlier stopped run. That ledger is lost; the log of the stored run shows that no value
  was reused.
- `src/screening/eor_catalog.m` now follows Table 3 of Taber et al. (1997), converted to SI
  units, and `run_screening.m` adds a sensitivity analysis of the three property sets.
- New: `run_lowsal_sens.m`, `lssens_analyze.m` and nine result files for the sensitivity of
  the low-salinity result to its inputs; `revision_analysis.m`, which computes from the
  stored results the injected volumes, the components of the NPV and the corrected SPE10
  analysis.
- Comments that cited section and table numbers of the first draft now cite the revised
  paper. Figure labels were reworded; the data plotted are unchanged.
- Removed: `amortization_design.md` and `code/runs_plan.md`, two planning notes of August
  2026 written before the repricing, ensemble and SPE10 runs. They described plans, not
  results, and cited the section numbers of the first draft. The three questions of the
  repricing are listed at the head of `code/amortize_stage1.m`.

The earlier files remain in the history of the repository.

## Run logs

The run logs in `code/results/` are as the runs wrote them, except that the start-up banner
of MATLAB is removed and, in the nine `lssens_*.log`, the absolute path of the saved file is
shortened to `results/`.

## What is not here

No thermal, gas, water-alternating-gas, foam or alkali simulation: none was built and none
was run. These methods are scored by the screening layer only. The surfactant/polymer
configuration that was tried did not converge, and no result is reported for it; the scripts
of those tests (`probe_sp*.m`) and their logs are included. No MRST. No manuscript text while
the article is under review.

## Licence

MIT, see `LICENSE`. MRST is distributed by SINTEF under its own licence.
