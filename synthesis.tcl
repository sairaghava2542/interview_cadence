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


*fhdjks*
