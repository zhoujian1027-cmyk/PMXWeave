# Fit execution budget

The shared runtime owns CPU, memory, estimator threads and job time. Use the configured limits and the actual hardware. The default local planning budget reserves two physical cores where possible, uses no more than six concurrent model workers and seven threads per fit, and reduces concurrency for memory or limited work.

Admit a task only if its estimated duration and safety margin fit the remaining window. An estimate that cannot fit a normal full window is a budget blocker. A normal checkpoint needs durable progress before continuation. Keep fitted results when CPU or report settings change.

See [CPU settings](../word-report/cpu_budget.R) for current defaults and [job handling](continuation.md) for progress and resumption.
