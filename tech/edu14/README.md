# EDU14 technology profile for Qflow

This profile connects the EDU14 synthetic digital PDK to Qflow's
synthesis, placement, and routing stages.

The setup is currently limited to the routed-DEF milestone:

- Yosys synthesis
- Graywolf placement
- Qrouter detailed routing
- pre- and post-route timing where supported by Qflow

EDU14 does not yet provide transistor-level GDS, Magic rules, or SPICE
models, so Qflow's `migrate`, `drc`, `lvs`, `gdsii`, and `display` stages
are not supported.

## Requirements

Build Qflow and ensure `yosys`, `graywolf`, and `qrouter` are available.
Keep the EDU14 PDK beside the Qflow checkout:

    ~/pdk/edu14
    ~/pdk/edu14_flow
    ~/pdk/qflow

When Qflow is installed elsewhere, set:

    export EDU14_PDK_ROOT=$HOME/pdk/edu14
    export EDU14_FLOW_ROOT=$HOME/pdk/edu14_flow
    export QFLOW_TECH_DIR=$HOME/pdk/qflow/tech

## Corner selection

The default corner is `tt_025C_0v80`. Override it for the whole run:

    export EDU14_QFLOW_CORNER=ss_125C_0v72

Supported values are:

- `tt_025C_0v80`
- `ss_125C_0v72`
- `ff_m40C_0v88`

Changing the corner requires a fresh Qflow project so synthesis and timing
do not mix library files.

## Project example

    mkdir -p /tmp/edu14_qflow/source
    cp design.v /tmp/edu14_qflow/source/
    cd /tmp/edu14_qflow
    qflow -T edu14 design synthesize
    qflow -T edu14 design place
    qflow -T edu14 design route

Graywolf parameters are generated from EDU14's canonical layer, via, and
nominal RC data:

    python3 ~/pdk/qflow/scripts/generate_edu14_tech.py

The generated abstract SPICE shells support netlist conversion only and
contain no devices.

The optional post-synthesis MBIT stage calls
`edu14_flow/scripts/synthesis/mbit_bank.py`. It replaces single-bit
EDU14 flops with compatible DFF2/DFF4/DFF8 cells while retaining the
original netlist as `<module>_prembit.v`.

The maximum bank width defaults to 4. Override it in `project_vars.sh`
with `set mbit_width = 8` before running MBIT.

Selected banks can be expanded back into single-bit cells through
`mbit_bank.py` options or the TOML keys `debank_types`,
`debank_buses`, and `debank_instances`. Wildcards such as
`EDFF4_*` or `cpuregs*` are supported.

After banking or debanking, the MBIT stage invokes `vlogFanout` again on
the banked multibit cells before it regenerates `rtl.v`,
`rtlnopwr.v`, and `rtlbb.v`. The post-MBIT pass can be controlled through
`resize`, `resize_latency_ps`, `resize_load_ff`, and
`resize_max_fanout`.

Qflow selects the `__abc.lib` Liberty view for Yosys mapping. It contains
every logical cell except the MUX8 family, which is retained in the full
Liberty file for STA and explicit instantiation.

Qflow currently permits signal routing on met1-met10. EDU14 pins begin on
met3, so the profile limits the stack to met1-met10 but does not yet express
a minimum signal-routing layer.
