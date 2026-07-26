# singlecycle RTL source drop folder

Place the editable single-cycle RTL source files in this directory.

Keep these files outside src:
- ../core_wrapper.sv
- ../run_sim.sh

Safe update workflow:
1. Delete or replace everything under rtl/singlecycle/src.
2. Copy the latest RTL source set into rtl/singlecycle/src.
3. Leave core_wrapper.sv and run_sim.sh untouched unless the hierarchy changes.

The automation script collects rtl/singlecycle/src/*.sv automatically.
