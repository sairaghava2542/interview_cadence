Logic synthesis is the process of translating our RTL code into a timing- and area-optimized gate-level netlist mapped 
to a specific technology library, while meeting the design's PPA targets and SDC constraints.

In my experience, I look at it in three main phases: translation, where the tool converts RTL into generic,
technology-independent logic like GTECH; optimization, where it restructures Boolean logic, shares common 
subexpressions, and removes redundant logic; and technology mapping, where it binds those generic gates to
actual standard cells from our .lib—picking the right drive strengths and VT flavors to meet setup timing and leakage targets.

From a Physical Design perspective, the quality of synthesis directly dictates how clean our Place and Route
closure will be. At advanced nodes where interconnect delay dominates cell delay, traditional Wire Load Models 
fall short. That is why we rely on physically aware synthesis—feeding an initial floorplan DEF and LEF files into 
the synthesis tool so it can perform coarse placement, optimize long nets early, insert Integrated Clock Gating cells,
and bank multibit flip-flops. Ultimately, a good synthesis run hands off a netlist with balanced logic depth, clean SDCs, 
and minimal congestion hotspots so we aren't fighting unroutable timing paths later in PnR."


==============================================================================================================================
synthisis flow 
===============================================================================================================================
First is Setup and Input Validation. Before compiling anything, I load the target .lib timing and power views, technology LEF 
files, RTL, SDC constraints, and the UPF file for multi-voltage domains. If we are running a physically aware synthesis flow—which
is standard at advanced nodes—I also bring in an initial floorplan DEF so the tool has macro locations, die boundaries, and pin
positions. I immediately run check_timing and check_design to catch missing clock definitions, unconstrained paths,
or unresolved blackboxes early.

Second is Elaboration and Translation. The tool parses the RTL, resolves parameters, infers sequential elements like flip-flops 
and latches, and translates the design into an unoptimized, technology-independent generic netlist—such as GTECH in Design Compiler
. At this stage, I check for unintended latch inference or combinational feedback loops.

Third is Constraint Application and Generic Optimization. Once the SDC and UPF are applied, the tool performs technology-independent 
Boolean optimization—structuring the logic, sharing common subexpressions, propagating constants, and removing dead logic. It also 
inserts Integrated Clock Gating (ICG) cells to save dynamic power and maps datapath operators like adders and multipliers using 
DesignWare or arithmetic architectures suited for our timing targets.

Fourth is Technology Mapping and Physical Optimization. Here, the generic gates are mapped to actual standard cells from our 
foundry .lib. The tool selects drive strengths and threshold-voltage flavors—balancing LVT, SVT, and HVT cells—to meet setup timing 
while keeping leakage under control. With physical guidance enabled, it runs coarse placement to estimate real wire delays, performs
Multibit Flip-Flop (MBFF) banking to cut clock power and area, and buffers high-fanout nets or long interconnects across the floorplan.

Fifth is DFT Insertion and Incremental Compile. Depending on the methodology, scan replacement and scan-chain stitching happen either 
inside synthesis or right after initial mapping. The tool swaps regular flops for scan flops, inserts lockup latches across clock domain 
crossings, and runs an incremental compile so scan routing and test logic don't degrade functional setup timing.

Finally, we do Verification and PnR Handoff. Before passing the gate-level netlist, updated SDC, and UPF to Place and Route,
I verify three things: Logical Equivalence Checking (LEC) using Formality or Conformal to prove the gate-level netlist matches the RTL 
functionally, UPF power checks to ensure isolation cells and level shifters are properly inserted, and a QoR sanity check on WNS, TNS, cell density, 
and logic depth so we aren't handing off an unroutable block."
=====================================================================================================================================================
Logical Equivalence Checking—or LEC
=====================================================================================================================================================
in our flow, we compare a Golden reference design—such as the original RTL or pre-layout netlist—against a Revised design, like a post-synthesis,
post-CTS, or post-route ECO netlist. Because logic synthesis and physical optimization aggressively restructure Boolean logic, merge multibit 
flip-flops, insert clock gating, and clone buffers, we run LEC at every major handoff to guarantee that timing or area optimizations haven't 
accidentally altered the functional behavior of the chip."
As shown in the diagram, an LEC tool does not try to verify the entire multimillion-gate netlist as one giant block. Instead, it partitions
both the Golden and Revised designs into smaller combinational logic cones bounded by state-holding elements and ports, then mathematically 
proves Boolean equivalence for each cone independently.


How LEC Works: The 3 Core Stages

    Setup
    We read in the Golden and Revised designs along with the target technology .lib files (so the tool understands the Boolean function of every 
    standard cell and macro). We also load guidance files (.svf in Synopsys or .do scripts in Cadence) generated during synthesis or PnR, and apply 
    pin constraints—such as tying scan_enable to 0 so the tool verifies functional mode rather than test shift mode.

    Mapping (Key Point Matching)
    The tool identifies Key Points (also called Compare Points) in both designs—specifically Primary Outputs (POs), Flip-Flops (DFFs), Latches, 
    and Blackboxes (like SRAMs or analog IP)—and pairs them using name-based matching, structural signatures, and synthesis guidance records.

    Compare (Formal Proof)
    For every matched compare point, the tool traces backward to the driving inputs (Primary Inputs or upstream registers) to extract the combinational 
    logic cone. It then uses formal engines—such as Binary Decision Diagrams (BDDs) and Boolean Satisfiability (SAT) solvers—to prove that for all possible
    input combinations, the Golden cone and Revised cone produce the exact same output.

Common LEC Failures & How a PD Engineer Debugs Them

    Unmapped Key Points (MBFF Banking & Register Merging):
    When synthesis or PnR banks single-bit flops into Multibit Flip-Flops (MBFFs) or removes constant/unloaded registers, naming conventions change. 
    Fix: Ensure the .svf or guidance file from synthesis/PnR is loaded properly so the LEC tool maps bit-slices (reg_0, reg_1) to the banked register (reg_mbff_0_1).

    Phase Inversion / Bubble Pushing:
    Tools frequently invert a register's Q output and push the inverter through downstream logic to save area or improve timing. 
    Fix: Enable phase-inversion mapping in the LEC setup (set_compare_rule or automated SVF handling) so the tool recognizes inverted state points as equivalent.

    DFT / Scan Chain Interference:
    If scan_enable is left unconstrained, the LEC tool evaluates the scan-shift path (SI pin) instead of the functional data path (D pin), causing massive false failures. 
    Fix: Constrain test_mode and scan_enable pins to their inactive functional states during functional LEC, and run a separate scan-mode LEC check.

    Undriven / Floating Nets & Blackboxes:
    Missing .lib models for hard macros or tied-off spare cells can create unknown (X) states that propagate through logic cones. 
    Fix: Verify all macro .lib views are loaded, check X-handling rules, and ensure tie-high/tie-low cells are properly defined.

    ======================================================================================================================================================================
      log file analysis 
    
    ======================================================================================================================================================================
Version: 21.14-s082_1
OS: CentOS Linux release 8.5
Checking out license: Genus_Synthesis
Periodic Lic check successful
*************************
I first check the tool version, license status, operating system and execution environment.
****************************************************
set SYN_EFF medium
set MAP_EFF medium
set OPT_EFF medium

set_attribute syn_generic_effort $SYN_EFF
set_attribute syn_map_effort $MAP_EFF
set_attribute syn_opt_effort $OPT_EFF
****************************************************
Medium effort provides a reasonable balance between synthesis runtime and optimization quality. High effort can explore more optimization opportunities, but may increase runtime.

I select the effort based on design complexity and project timing requirements.

Remember: High effort does not automatically guarantee better PPA.

******************************************88888
set_attribute library 
****************************************
A Liberty .lib file contains the logical and timing characteristics of standard cells and macros.

It provides:
- Cell functionality.
- Cell area.
- Timing arcs.
- Setup and hold requirements.
- Input capacitance.
- Transition information.
- Leakage and internal power information.
*******************************************************
Why do we need the slow library?

The slow library represents a slow operating corner used to evaluate timing under slower cell conditions.

In a real multi-corner flow, I would check all required process, voltage and temperature corners rather than relying on a single library.

************************************************************88888
set_attribute lef_library == Genus uses Liberty for timing-driven technology mapping and LEF for physical estimation and consistency.

This is important because the mapped netlist will later be imported into Innovus.
*************************************************************88
Warning 1: Inconsistent nominal operating conditions
*************************************************************
Timing depends on process, voltage and temperature.

If your standard-cell library is characterized at 0.9 V but your PLL or SRAM is characterized at 1.08 V, you must
verify that the operating conditions match the intended design architecture.

Interview answer:

I would check the nominal voltage, process and temperature of every library. I would verify whether different voltage 
domains are intentional and ensure that the timing analysis uses compatible operating conditions.

I would not simply suppress this warning.
******************************************************************************************************
Warning 2: Missing area attribute
*************************************************************************************
Then your synthesis area report may not represent the actual physical footprint.

Your log later reports a timing-model area of 9,477.555 and a separate macro area contribution, so I would 
inspect how each macro is represented before using the total as a floorplanning estimate.

What would you do?

    Check the macro area in LEF.

    Check the macro area in Liberty.

    Verify the mapping and physical association.

    Confirm the final macro area in Innovus.
    ******************************************************************
    Missing a function attribute in output pin.
[LBR-41]

CDK_R512x16/ROM_OUT[0]
CDK_S128x16/DATA_OUT[0]
    ***********************************************************************************
pin(Y) {
    direction : output;
    function : "A & B";
}

Without a valid function, the tool may treat the cell as a timing model rather than a fully usable logical cell.

Interview justification:

For a memory macro, I would verify whether the macro is intentionally represented as a black box or timing-only model,
and whether its logical functionality is correctly represented elsewhere.

I would not assume that a macro is correctly mapped just because it appears in the library list.
*************************************************************
Warning 4: Unusable sequential cells

HOLDX1
TLATNSRX4
TLATNSRXL
TLATSRX2
TLATSRX4
TLATNSRX2
TLATSRX1
TLATSRXL
TLATNSRX1

Genus reads the Liberty file and checks whether each cell has valid logical and timing information.

For sequential cells, it needs information such as:

    ff() – flip-flop definition.

    latch() – latch definition.

    clocked_on – clock or gate-control condition.

    next_state – next-state function.

    clear / preset – asynchronous reset or set conditions, where applicable.

    Timing arcs and related pin definitions.

If required information is missing or invalid, Genus may mark the cell unusable.

Your log specifically points to problems with the clock-function definitions of the TLAT... cells.


###how to fix 
Open your slow.lib file and search for:
cell ("TLATNSRX4") {
k the clock function
For each unusable TLAT... cell, verify:
1. Is the clock or gate pin correctly defined?
2. Is the clock/gate condition correctly specified?
3. Are the set/reset functions correctly described?
4. Are the timing arcs consistent with the actual cell behavior?


****************************************************************
Warning 5: Missing physical cell definitions
My interview answer:

I would cross-check the logical and physical libraries to ensure every required mapped cell has a corresponding physical abstract.

I would resolve missing cell definitions before proceeding with physical implementation.
**************************************************************************************
===============================================================================================================
=============================================================================================================
4. RTL reading – read_hdl
==================================================================================================================
=================================================================================================================
Because the top-level design contains multiple submodules. Genus needs to understand module definitions, 
hierarchy, ports, signals and interconnections before elaboration.
**************************************888888

Warning: Ignoring unsynthesizable delay
specifier (#<n>) [VLOGPT-35]
assign #1 sign = accum[`S_ACC_SIGN];
*******************************************
5. Elaboration – elaborate
====================================================================================
laboration converts RTL descriptions into an internal design representation that the synthesis tool can understand and optimize.

Genus performs:

    Module hierarchy resolution.

    Parameter and macro resolution.

    Signal and port connectivity checks.

    Width checking.

    Process interpretation.

    Identification of registers, latches and combinational logic.
    Critical RTL warning 1: Bitwidth mismatch

    Critical RTL warning 2: Counter width mismatch
    Critical RTL warning 3: Missing sensitivity list signals
    Critical RTL warning 4: Undriven ports
    Critical RTL warning 4: Undriven ports

    What is an undriven signal?

A signal that does not have a valid driver.

****************************************************************************
Unused module input port. [CDFG-500]
Count: 20

Unused module inout port. [CDFG-501]
Count: 5

Removing unused register. [CDFG-508]
Count: 4
f temp is never used, the corresponding register may be removed.

Interview answer:

I check unused signals and registers to identify dead logic, incomplete RTL connections and unnecessary hardware.

However, I verify whether the signals are intentionally unused before accepting the optimization.
==================================================================================================================
6. Logic optimization – Generic synthesis

Your log:
Identified sum-of-products logic
to be optimized during syn_generic.

Common subexpression eliminated. [CDFG-738]
Common subexpression kept. [CDFG-739]

What is common subexpression elimination?

Suppose RTL contains:

assign x = a & b;
assign y = a & b;

The tool may share the common AND operation instead of implementing two separate AND gates.

This can reduce area.

However, sharing logic can increase fanout and potentially affect timing.

Genus therefore evaluates whether sharing is beneficial.

Your log also shows:
Optimizing datapath logic. [DPOPT-1]
Done optimizing datapath logic. [DPOPT-2]
Optimized a mux chain. [DPOPT-10]

This tells us Genus performed datapath optimization.

For your design, this is relevant because the RTL contains arithmetic and DSP-related modules, including:

    alu_32

    mult_32_dp

    accum_stat

    tdsp_core

Interviewer: What is datapath optimization?

Answer:

Datapath optimization improves arithmetic and data-selection structures such as adders, multipliers, comparators and mux networks to improve area and timing.
===================================================================================================================================================
7. SDC constraints – One of the most important sections
=========================================================================================================================================
8. Generic synthesis, technology mapping and optimization
Generic synthesis – syn_generic
The tool transforms RTL into generic logic.

For example:

assign y = a + b;
At this stage, the tool identifies the addition operation and builds an internal logic representation.
===============================================================================================================================================
Technology mapping – syn_map
The tool maps the generic logic into actual cells from the loaded libraries.
==============Incremental optimization – syn_opt===================================================
The tool further optimizes the mapped design based on timing, area and power constraints.


Interviewer: What is the difference between mapping and optimization?

Mapping chooses library cells to implement logic.

Optimization improves the resulting mapped circuit to meet the specified design objectives.



============================================================================
9. Timing analysis – Most important for Physical Design
==================================================================================

Cost Group : refclk

Timing slack : 3045 ps

Start-point:
TDSP_CORE_INST_DATA_BUS_MACH_INST/
cb_seqi/data_out_reg[0]/CK

End-point:
TDSP_CORE_INST_EXECUTE_INST/acc_reg[14]/D

************************************************************************************
Launch register

data_out_reg[0] to comb to Capture register

acc_reg[14]

==================================================================================
10. Power analysis – Very important
=============================================================================
=Started 'vectorless' power computation.

Finished power computation.

Completed successfully.

Info=6, Warn=2, Error=0, Fatal=0

What is vectorless power analysis?

Vectorless power estimation calculates power using statistical switching activity assumptions instead of actual simulation-generated switching activity.

There are two common approaches:

Vectorless
	1 Uses estimated activity
	

2 Uses simulation activity

3 No actual workload required
	

Vector-based



1 ses VCD/SAIF activity

2 Early power estimation
	

3 Workload-dependent estimation
======================================================
Important warning: Dynamic power ignored
======================================================
Warning: Ignoring dynamic power during
power optimization. [POPT-501]

Reason
Both max_leakage_power and max_dynamic_power
attributes are set but opt_leakage_to_dynamic_ratio
is not set.

This means the intended dynamic power optimization is not being incorporated as configured.
How would you fix it?

Review the power optimization settings and define the intended leakage-to-dynamic optimization ratio.

For example, conceptually:  set_db design:dtmf_recvr_core .opt_leakage_to_dynamic_ratio 0.5

Verify the supported attribute and configuration in your installed Genus release before using this exact command.

Overall power and area report
4,256
Total instances

22,175.331
Total reported area

376.638
Leakage power (nW)

381,673.157
Internal power (nW)



Cell area distribution
Cell category	Instances	Area
Sequential	517	4,855.716
Logic	3,307	7,486.380
Inverter	373	261.288
Buffer	55	94.392
Timing model	4	9,477.555
Physical cells	0	0

interviewer: Why is timing-model area so high?
Answer:

I would investigate the four timing-model instances and their physical representations.

In this design, memory and PLL libraries are present. I would verify the actual macro dimensions from LEF and distinguish macro area from standard-cell area.

I would never use the total synthesis area blindly for core-area estimation.

=====================================================================================================
Interviewer: What is the difference between RTL and a gate-level netlist?

RTL
	

Gate-level netlist

Behavioral description
	

Structural description

Verilog operators
	

Standard-cell instances

Technology independent
	

Technology dependent

Describes intended functionality
	

Describes mapped hardware

For example:


=====================================================
15. Commands I expect a 3+ years PD engineer to know

After synthesis, I would run the following checks. Exact command options can differ between Genus releases and UI modes.

Purpose
	

Command

Check design issues
	

check_design

Check timing constraints
	

report_timing -lint

Report clocks
	

report_clocks

Report area
	

report_area

Report timing
	

report_timing

Report power
	

report_power

Report sequential cells
	

report_sequential

Report deleted sequential cells
	

report sequential -deleted

Write synthesized netlist
	

write_hdl

Write SDC
	

write_sdc

For a practical synthesis review, I would additionally generate:

    Setup timing reports.

    Hold timing reports.

    Maximum transition reports.

    Maximum fanout reports.

    Unconstrained endpoint reports.

    Cell usage reports.

    Macro mapping reports.

    =========================================
    16. How to explain your complete synthesis log in an interview
    ==========================================
    "I performed RTL synthesis of the DTMF receiver core using Cadence Genus 21.14.

Initially, I configured the synthesis environment and loaded the standard-cell Liberty libraries, macro Liberty libraries and corresponding LEF files.

Then I read the RTL files and elaborated the top-level module dtmf_recvr_core to resolve the complete design hierarchy.

After elaboration, I loaded the SDC constraints, which contained seven clock definitions along with input delays, output delays, false paths and other design constraints.

Next, I performed generic synthesis, where Genus optimized the RTL logic, followed by technology mapping into the available standard-cell libraries.

I then reviewed the mapping and timing reports, checking the critical paths and slack for the different clock groups.

I also analyzed the area and power reports. The reported design contained 4,256 instances, with a total reported area of 22,175.331.

During log analysis, I identified issues such as bitwidth mismatches, undriven ports, unusable library cells, missing LEF definitions and inconsistent library operating conditions.

I would resolve and verify these issues before handing over the netlist for Innovus physical implementation.

Finally, I generated the synthesized gate-level Verilog netlist."

