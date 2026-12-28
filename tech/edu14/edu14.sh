#!/bin/tcsh
# EDU14 Qflow technology initialization.

# Load project-local path and corner settings before resolving the PDK.
if ( ${?projectpath} ) then
    set edu14_project_env = "${projectpath}/project_vars.generated.sh"
    set edu14_project_env = `echo "${edu14_project_env}" | sed -e "s#^~#${HOME}#"`
    if ( -f "${edu14_project_env}" ) then
        source "${edu14_project_env}"
    endif
endif

set edu14_pdk = ""
if ( ${?EDU14_PDK_ROOT} ) then
    set edu14_pdk = "${EDU14_PDK_ROOT}"
endif

if ( "${edu14_pdk}" == "" ) then
    set edu14_candidate = "${techdir}/../../../edu14"
    if ( -d "${edu14_candidate}" ) then
        set edu14_pdk = `realpath "${edu14_candidate}"`
    endif
endif

if ( ! -d "${edu14_pdk}" ) then
    echo "Error: EDU14 PDK not found."
    echo "Set EDU14_PDK_ROOT to the edu14 checkout."
    exit 1
endif

set edu14_flow = ""
if ( ${?EDU14_FLOW_ROOT} ) then
    set edu14_flow = "${EDU14_FLOW_ROOT}"
endif
if ( "${edu14_flow}" == "" ) then
    set edu14_flow_candidate = "${edu14_pdk}/../edu14_flow"
    if ( -d "${edu14_flow_candidate}" ) then
        set edu14_flow = `realpath "${edu14_flow_candidate}"`
    endif
endif

set edu14_corner = "tt_025C_0v80"
if ( ${?EDU14_QFLOW_CORNER} ) then
    set edu14_corner = "${EDU14_QFLOW_CORNER}"
endif

switch (${edu14_corner})
    case tt_025C_0v80:
    case ss_125C_0v72:
    case ff_m40C_0v88:
        breaksw
    default:
        echo "Error: Unknown EDU14 corner ${edu14_corner}"
        echo "Use tt_025C_0v80, ss_125C_0v72, or ff_m40C_0v88."
        exit 1
endsw

# Technology and library inputs.
set leffile = "${edu14_pdk}/libs.ref/edu14_sc/lef/edu14_sc.lef"
set techleffile = "${edu14_pdk}/libs.tech/openroad/edu14_tech.lef"
set libertyfile = "${edu14_pdk}/libs.ref/edu14_sc/lib/edu14_sc__${edu14_corner}__abc.lib"
set spicefile = edu14_sc_abstract.sp

# Functional cell mapping. Current EDU14 flops have no reset or preset.
set flopcell = DFF_X1
set flopcells = "DFF_X1 EDFF_X1"
set floppinout = Q
set floppinin = D
set floppinclk = CLK

set bufcell = BUF_X1
set bufpin_in = A
set bufpin_out = Y
set clkbufcell = CLKBUF_X8
set clkbufpin_in = A
set clkbufpin_out = Y
set inverter = INV_X1
set invertpin_in = A
set invertpin_out = Y

set norgate = NOR2_X1
set norpin_in1 = A
set norpin_in2 = B
set norpin_out = Y
set nandgate = NAND2_X1
set nandpin_in1 = A
set nandpin_in2 = B
set nandpin_out = Y

set fillcell = FILL_X1
set decapcell = ""
set antennacell = ""
set antennapin_in = ""
set bodytiecell = ""

set tiehi = TIEHI_X1
set tiehipin_out = Y
set tielo = TIELO_X1
set tielopin_out = Y

set vddnet = "VDD"
set gndnet = "VSS"

# EDU14 uses names such as INV_X1 and DFF_X4.
set separator = "_X"

# Routed-DEF milestone settings. Signal pins are on met3.
set base_units = "1000"
set route_layers = 9
set num_layers = 9
set via_stacks = "2"
set mbit_width = 4
set graywolf_options = "-n"

# Magic and GDS support are intentionally not claimed yet.
set techfile = ""
set magicrc = edu14.magicrc
set gdsfile = ""

set fanout_options = "-l 200 -c 30"
set vesta_options = "--summary reports --long"
set addspacers_options = "-stripe 0.4 20.0 PG"
