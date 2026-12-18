VERILATOR ?= verilator
RISCV_CC  ?= riscv64-unknown-elf-gcc
RISCV_OC  ?= riscv64-unknown-elf-objcopy
PYTHON    ?= python3

TOP       := origo_soc
BUILD     := build
OBJROOT   ?= /tmp/origo_verilator
RTL_SRCS  := $(sort $(shell find rtl -name '*.sv'))
TB_SRCS   := $(sort $(shell find tb -name '*.sv'))

.PHONY: all lint firmware test clean

all: lint test

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/firmware.hex: sw/firmware.S sw/link.ld tools/bin2hex.py | $(BUILD)
	$(RISCV_CC) -march=rv32i_zicsr -mabi=ilp32 -nostdlib -nostartfiles \
		-T sw/link.ld -o $(BUILD)/firmware.elf sw/firmware.S
	$(RISCV_OC) -O binary $(BUILD)/firmware.elf $(BUILD)/firmware.bin
	$(PYTHON) tools/bin2hex.py $(BUILD)/firmware.bin 1024 > $@

firmware: $(BUILD)/firmware.hex

lint:
	$(VERILATOR) --lint-only -Wall --top-module $(TOP) $(RTL_SRCS)

$(BUILD)/sim_soc: $(RTL_SRCS) tb/tb_soc.sv $(BUILD)/firmware.hex | $(BUILD)
	mkdir -p $(OBJROOT)
	$(VERILATOR) --binary --timing -Wall --top-module tb_soc \
		-Mdir $(OBJROOT)/obj_soc -o sim_soc $(RTL_SRCS) tb/tb_soc.sv
	cp $(OBJROOT)/obj_soc/sim_soc $@

$(BUILD)/sim_alu: $(RTL_SRCS) tb/tb_alu.sv | $(BUILD)
	mkdir -p $(OBJROOT)
	$(VERILATOR) --binary --timing -Wall --top-module tb_alu \
		-Mdir $(OBJROOT)/obj_alu -o sim_alu rtl/cpu/alu.sv tb/tb_alu.sv
	cp $(OBJROOT)/obj_alu/sim_alu $@

$(BUILD)/sim_regfile: $(RTL_SRCS) tb/tb_regfile.sv | $(BUILD)
	mkdir -p $(OBJROOT)
	$(VERILATOR) --binary --timing -Wall --top-module tb_regfile \
		-Mdir $(OBJROOT)/obj_regfile -o sim_regfile rtl/cpu/regfile.sv tb/tb_regfile.sv
	cp $(OBJROOT)/obj_regfile/sim_regfile $@

test: $(BUILD)/sim_soc $(BUILD)/sim_alu $(BUILD)/sim_regfile
	$(BUILD)/sim_soc
	$(BUILD)/sim_alu
	$(BUILD)/sim_regfile

clean:
	rm -rf $(BUILD) obj_dir
