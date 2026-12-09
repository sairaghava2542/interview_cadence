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
