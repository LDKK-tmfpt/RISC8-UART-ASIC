# =============================================================================
# Makefile  -  one-word commands for the P4 project (run inside the tool shell)
#   make tools     build the C++ helpers (assembler, signoff summary)
#   make rom       assemble programs/boot_echo.asm -> src/prog_rom.v
#   make sim       RTL simulation               (before D41)
#   make synth     Yosys synthesis              (D41-D43)
#   make sta       OpenSTA pre-layout timing    (D43, D45)
#   make lec       logic equivalence check      (D44)
#   make gls       gate-level simulation        (D44)
#   make flow      full RTL-to-GDSII run        (D46-D54)
#   make summary   signoff PASS/FAIL table      (D54-D55)
# =============================================================================
CXX      ?= g++
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra
FLOW     ?= librelane

.PHONY: tools rom sim synth sta lec gls flow summary clean sta_jitter sim_jitter

tools: scripts/asm8 scripts/signoff_summary

scripts/asm8: scripts/asm8.cpp
	$(CXX) $(CXXFLAGS) -o $@ $<

scripts/signoff_summary: scripts/signoff_summary.cpp
	$(CXX) $(CXXFLAGS) -o $@ $<

rom: scripts/asm8
	./scripts/asm8 programs/boot_echo.asm src/prog_rom.v

sim:
	bash scripts/run_sim.sh

synth:
	bash scripts/run_synth.sh

sta:
	bash scripts/run_sta.sh

sta_jitter:
	bash scripts/run_sta_jitter.sh

sim_jitter:
	bash scripts/run_sim_jitter.sh

lec:
	bash scripts/run_lec.sh

gls:
	bash scripts/run_gls.sh

flow:
	$(FLOW) config.json

summary: scripts/signoff_summary
	./scripts/signoff_summary

clean:
	rm -rf sim results reports scripts/asm8 scripts/signoff_summary
