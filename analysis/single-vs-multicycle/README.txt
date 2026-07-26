single vs multicycle dataset

Files
- single_vs_multi_overview.csv: core-level summary combining simulation averages and synthesis metrics.
- single_vs_multi_test_compare.csv: per-test cycle comparison between singlecycle and multicycle.
- single_vs_multi_suite_summary.csv: grouped averages for ISA/control/memory/ALU/workloads.
- single_vs_multi_pcp_long.csv: tidy long-form dataset for parallel coordinates plot.
- single_vs_multi_metric_catalog.csv: metric metadata for plotting.
- single_vs_multi_visualization.ipynb: notebook template that reads the CSVs in this folder only.

Source policy
- Reads raw verification outputs from C:\rv32i_verify_runs.
- Reads synthesis reports from the Desktop rpt files.
- Does not modify anything under C:\rv32i_verify_runs.
