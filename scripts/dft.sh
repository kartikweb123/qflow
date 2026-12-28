#!/bin/tcsh -f
#
# Placeholder for an optional post-synthesis DFT/scan stage.
#

if ( ${#argv} != 2 ) then
   echo "Usage: dft.sh <project_path> <module_name>"
   exit 1
endif

set projectpath = ${argv[1]}
set modulename = ${argv[2]}

if ( ! -f ${projectpath}/qflow_vars.sh ) then
   echo "Error: cannot find ${projectpath}/qflow_vars.sh"
   exit 1
endif

source ${projectpath}/qflow_vars.sh
cd ${projectpath}

if ( ! ${?logdir} ) then
   set logdir = ${projectpath}/log
endif
mkdir -p ${logdir}

set logfile = ${logdir}/dft.log
echo "Qflow DFT stage placeholder" > ${logfile}
echo "Project: ${projectpath}" >> ${logfile}
echo "Module:  ${modulename}" >> ${logfile}
echo "No scan insertion was performed." >> ${logfile}
echo "The synthesized netlists were left unchanged." >> ${logfile}
echo "DFT FLOW PLACEHOLDER" >> ${logfile}

echo "DFT stage is a placeholder; no scan insertion was performed."
echo "Log: ${logfile}"
exit 0
