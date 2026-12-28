#!/bin/tcsh -f
#
# Optional post-synthesis multi-bit flop banking for Qflow.
#

if ( ${#argv} != 2 ) then
   echo "Usage: mbit.sh <project_path> <module_name>"
   exit 1
endif

set projectpath = ${argv[1]}
set modulename = ${argv[2]}
set rootname = ${modulename}

if ( ! -f ${projectpath}/qflow_vars.sh ) then
   echo "Error: cannot find ${projectpath}/qflow_vars.sh"
   exit 1
endif

source ${projectpath}/qflow_vars.sh
source ${techdir}/${techname}.sh
cd ${projectpath}

if ( -f project_vars.sh ) then
   source project_vars.sh
endif

if ( ! ${?logdir} ) then
   set logdir = ${projectpath}/log
endif
mkdir -p ${logdir}

set logfile = ${logdir}/mbit.log
echo "Qflow MBIT banking log" > ${logfile}
echo "Project: ${projectpath}" >> ${logfile}
echo "Module:  ${modulename}" >> ${logfile}

set sourcev = ${synthdir}/${modulename}.v
set backupv = ${synthdir}/${modulename}_prembit.v

if ( ! -f ${sourcev} ) then
   echo "Error: synthesized netlist not found: ${sourcev}" |& tee -a ${logfile}
   echo "MBIT FLOW FAILED" >> ${logfile}
   exit 1
endif

if ( -f ${layoutdir}/${modulename}_unroute.def ) then
   if ( -M ${layoutdir}/${modulename}_unroute.def >= -M ${sourcev} ) then
      echo "Error: placement already exists; MBIT must run before placement." \
         |& tee -a ${logfile}
      echo "Use a fresh project if placement must be repeated." \
         |& tee -a ${logfile}
      echo "MBIT FLOW FAILED" >> ${logfile}
      exit 1
   endif
   echo "Ignoring stale placement from an older synthesis run." \
      |& tee -a ${logfile}
endif

if ( ! -f ${backupv} ) then
   cp ${sourcev} ${backupv}
endif

if ( ! ${?mbit_width} ) then
   set mbit_width = 4
else if ( "x${mbit_width}" == "x" ) then
   set mbit_width = 4
endif

set workdir = ${synthdir}/${modulename}_mbit_work
set report = ${synthdir}/${modulename}_mbit.json
set outputv = ${synthdir}/${modulename}_mbit.v
mkdir -p ${workdir}
rm -f ${outputv}

set yosysexe = ${bindir}/yosys
if ( ! -x ${yosysexe} ) then
   set yosysexe = `which yosys`
endif

if ( "x${yosysexe}" == "x" ) then
   echo "Error: Yosys not found." |& tee -a ${logfile}
   echo "MBIT FLOW FAILED" >> ${logfile}
   exit 1
endif

if ( ! ${?edu14_flow} ) then
   echo "Error: EDU14 flow checkout not found." |& tee -a ${logfile}
   echo "Set EDU14_FLOW_ROOT to the edu14_flow checkout." \
      |& tee -a ${logfile}
   echo "MBIT FLOW FAILED" >> ${logfile}
   exit 1
else if ( "x${edu14_flow}" == "x" ) then
   echo "Error: EDU14 flow checkout not found." |& tee -a ${logfile}
   echo "Set EDU14_FLOW_ROOT to the edu14_flow checkout." \
      |& tee -a ${logfile}
   echo "MBIT FLOW FAILED" >> ${logfile}
   exit 1
endif

set banker = ${edu14_flow}/scripts/synthesis/mbit_bank.py
if ( ! -f ${banker} ) then
   echo "Error: MBIT banking script not found: ${banker}" \
      |& tee -a ${logfile}
   echo "MBIT FLOW FAILED" >> ${logfile}
   exit 1
endif

set floplist = ${flopcell}
if ( ${?flopcells} ) then
   set floplist = "${flopcells}"
endif

if ( ! ${?mbit_debank_types} ) then
   set mbit_debank_types = ""
endif
if ( ! ${?mbit_debank_buses} ) then
   set mbit_debank_buses = ""
endif
if ( ! ${?mbit_debank_instances} ) then
   set mbit_debank_instances = ""
endif

echo "Banking ${floplist}, maximum width ${mbit_width}" \
   |& tee -a ${logfile}
python3 ${banker} \
   --input-verilog ${backupv} \
   --output-verilog ${outputv} \
   --liberty ${libertyfile} \
   --top ${modulename} \
   --flop-cells "${floplist}" \
   --debank-types "${mbit_debank_types}" \
   --debank-buses "${mbit_debank_buses}" \
   --debank-instances "${mbit_debank_instances}" \
   --max-width ${mbit_width} \
   --yosys ${yosysexe} \
   --work-dir ${workdir} \
   --report ${report} >>& ${logfile}

set errcond = ${status}
if ( ${errcond} != 0 ) then
   echo "MBIT banking failed." |& tee -a ${logfile}
   echo "MBIT FLOW FAILED" >> ${logfile}
   exit 1
endif

set banks = `grep '^Banks created:' ${logfile} | tail -1 | awk '{print $3}'`
if ( "x${banks}" == "x" ) then
   set banks = 0
endif

if ( ${banks} == 0 ) then
   echo "No eligible flip-flops were banked." |& tee -a ${logfile}
   echo "MBIT FLOW PASSED" >> ${logfile}
   exit 0
endif

# Build the LEF options used by Qflow's Verilog post-processor.
set lefoptions = ""
foreach f (${leffile})
   if ( "`echo ${f} | cut -c1`" == "/" ) then
      set p = ${f}
   else
      set p = ${techdir}/${f}
   endif
   set lefoptions = "${lefoptions} -l ${p}"
end

if ( "${techleffile}" != "" ) then
   if ( "`echo ${techleffile} | cut -c1`" == "/" ) then
      set p = ${techleffile}
   else
      set p = ${techdir}/${techleffile}
   endif
   set lefoptions = "${lefoptions} -l ${p}"
endif

cp ${outputv} ${sourcev}

set rtlv = ${synthdir}/${modulename}.rtl.v
set nopwrv = ${synthdir}/${modulename}.rtlnopwr.v
set bbv = ${synthdir}/${modulename}.rtlbb.v
set tmprtlv = ${synthdir}/${modulename}.rtl.v.mbit
set tmpnopwrv = ${synthdir}/${modulename}.rtlnopwr.v.mbit
set tmpbbv = ${synthdir}/${modulename}.rtlbb.v.mbit

${bindir}/vlog2Verilog -c -v ${vddnet} -g ${gndnet} ${lefoptions} \
   -o ${tmprtlv} ${sourcev} >>& ${logfile}
set vstatus = ${status}

if ( ${vstatus} == 0 ) then
   ${bindir}/vlog2Verilog -c -p -v ${vddnet} -g ${gndnet} ${lefoptions} \
      -o ${tmpnopwrv} ${sourcev} >>& ${logfile}
   set vstatus = ${status}
endif

if ( ${vstatus} == 0 ) then
   ${bindir}/vlog2Verilog -c -p -b -n -v ${vddnet} -g ${gndnet} \
      ${lefoptions} -o ${tmpbbv} ${sourcev} >>& ${logfile}
   set vstatus = ${status}
endif

if ( ${vstatus} != 0 ) then
   echo "Failed to regenerate Qflow Verilog views; restoring original netlist." \
      |& tee -a ${logfile}
   cp ${backupv} ${sourcev}
   rm -f ${tmprtlv} ${tmpnopwrv} ${tmpbbv}
   echo "MBIT FLOW FAILED" >> ${logfile}
   exit 1
endif

mv ${tmprtlv} ${rtlv}
mv ${tmpnopwrv} ${nopwrv}
mv ${tmpbbv} ${bbv}

echo "Updated Qflow netlists:" |& tee -a ${logfile}
echo "  ${sourcev}" |& tee -a ${logfile}
echo "  ${rtlv}" |& tee -a ${logfile}
echo "  ${nopwrv}" |& tee -a ${logfile}
echo "  ${bbv}" |& tee -a ${logfile}
echo "MBIT FLOW PASSED" >> ${logfile}
exit 0
