#!/usr/bin/env bash
# Run from the repo root. Removes the incorrect "aligned" design and everything that depends on it.
set -e
rm -rf python/__pycache__
rm -f rtl/systolic_array_aligned.v rtl/systolic_slice_aligned.v \
      testbench/systolic_array_aligned_tb.sv testbench/aligned_trace_tb.sv testbench/aligned_feedback_tb.sv \
      python/aligned_reference.py python/cycle_compare.py python/feedback_reference.py python/interleaved_test.py \
      waveforms/aligned_*.vcd \
      reports/aligned_simulation.txt reports/aligned_synthesis.log \
      reports/rtl_cycle_trace.csv reports/rtl_cycle_trace.txt reports/rtl_feedback_trace.csv \
      reports/python_cycle_trace.csv reports/python_feedback_trace.csv
mkdir -p simulation waveforms reports
echo "cleanup done"
