# PMXWeave routing index

Use the selected toolkit and the user-named study. See [workspace rules](AGENTS.md) for scope and [runtime setup](analyses_template/tools/runtime_paths.md) for the worker.

| Request | Start here |
|---|---|
| Author or translate a model | [Model authoring](references/model_authoring.md), then its [NONMEM](references/nonmem_rules.md) or [mrgsolve](references/mrgsolve_rules.md) rules and the applicable examples below. |
| Regression analysis/report | [Study configuration](analyses_template/README.md#regression). Run `sh analyses_template/tools/run_study.sh regression <study> --data=<file>` or use a matching optional regression preset. |
| NLME analysis/report | [NLME workflow](references/fit_workflow.md) and [study configuration](analyses_template/README.md#nonlinear-mixed-effects). An existing base proceeds to fit/SCM. Run `sh analyses_template/tools/run_study.sh nlme <study> --follow-chain --data=<file>`. New structures use the same entry and full Word layout. |
| PK-first NLME estimation | [Sequential PK and response estimation](references/sequential_pk.md) when the user requests fixed population PK before fitting a response. |
| New-model comparison | [Candidate screening](references/screening_rules.md). |
| Report generation or refresh | [Report rules](references/report_rules.md), [Word assembly](word-report/README.md) and [study layout](references/study_layout.md). |
| Job in progress or named error | [Continuation](references/continuation.md) or [troubleshooting](references/troubleshooting.md). |
| Model diagram or PsN inputs | [Deliverables](references/rules_deliverables.md). |

## Model templates

List filenames only in the requested dialect directory and read the closest complete template.
Route and structure follow the request/data, not a report-family default.

| Structure | NONMEM filename tokens | mrgsolve filename tokens |
|---|---|---|
| Linear PK | PK_*_1cpt/2cpt/3cpt_IV/PO_* | pk_1cmt_iv, pk_1cmt_po, pk_2cmt_po |
| Transit / parallel absorption | ADVAN5_* / ADVAN13_*parallel_abs* | pk_transit / pk_parallel |
| Nonlinear / time-varying clearance | ADVAN13_*mm* / PK_*TVCL* | pk_mm / pk_tvcl |
| Direct / effect compartment / turnover | DIRECT_* / EFFCMT_* / IRM_* | pd_direct / pd_effcmt / pd_irm |
| Parent-metabolite | PM_LINEAR_* / PM_EMAX_* | pm_emax |
| TMDD | TMDDFULL_* / TMDDQSS_* / TMDDQE_* / TMDDIRR_* | tmdd_full / tmdd_qss / tmdd_qe / tmdd_irr |
| TGI | TGI_* / TGIGOMP_* / TGISIM_* / TGICLARET_* | tgi_gompertz / tgi_simeoni / tgi_claret |
| Correlated IIV | *_BLK* | block_omega |

Tokens: add/prop/comb/logAdd = residual form; BW/SEX/AGE = covariates; BLK = correlated IIV;
TLAG = lag; F1IIV = fraction with logit-scale IIV; IOV = occasion variability.
SAEM/BAYES need a compatible NONMEM/PsN backend; the bundled nlmixr2 pipeline uses FOCEI.


## Distribution examples

The optional example directory contains synthetic PPK, PK/PD, TMDD, ER and c-QTc studies. Use the study path supplied by the user. For a batch, run `sh analyses_template/tools/run_study.sh --list <study-parent>` once, account for every requested study, and complete one at a time. The regression launcher recognizes the matching ER and c-QTc examples. TGI uses the general NLME route.
