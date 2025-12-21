with Ada.Finalization;

with Interfaces.C;

--  C interface
with glpk_h;

--  solver interface
with Ada_LP.Abstract_Solvers;

-----------------------------------------------------------------------

--  @summary
--  Types and routines to solve linear programs using Glpk_Solvers,
--  the gnu linear programming toolkit.
--
--  @description
--  This package provides a thick binding between Ada and Glpk_Solvers.
--  Clients can specify constraints in a natural mathematical format
--  that looks exactly like inequalities.
--  Warm-starting the solver is also allowed.

generic
package Ada_LP.Glpk_Solvers is

   package C renames Interfaces.C;

   package Solvers is new Ada_LP.Abstract_Solvers;
   subtype Solution_Status is Solvers.Solution_Status;
   subtype Solver_Record is Solvers.Solver_Record;

   -----------------------------------------------------------------------

   --  level of verbosity
   --  @value Off no output
   --  @value Err error and warning messages only
   --  @value On normal output
   --  @value Verbose full output, including informational messages;
   type Glpk_Msg_Level is (Off, Err, On, Verbose);

   --  method to use when solving with simplex.
   --  if you want to warm-boot from a previous solution,
   --  use Dual or Dual_Primal.
   --  @value Primal two-phase primal simplex
   --  @value Dual two-phase dual simplex
   --  @value Dual_Primal two-phase dual simplex, with primal as fallback
   type Glpk_Simplex_Method is (Primal, Dual, Dual_Primal);

   --  pricing technique.
   --  @value Textbook standard or "textbook" pricing
   --  @value Projected_Steepest_Edge projected steepest edge
   type Glpk_Pricing is (Textbook, Projected_Steepest_Edge);

   --  ratio test technique.
   --  @value Textbook standard or "textbook"
   --  @value Harris' two-pass ratio test
   type Glpk_Ratio_Test is (Textbook, Harris_Two_Pass);

   type Solver_Access is access all glpk_h.glp_prob;

   package Optional_Solver is new Functional.Option (T => Solver_Access);
   subtype Maybe_Solver is Optional_Solver.Option;

   --  Glpk_Solvers solver options for the simplex algorithm;
   --  for details on fields of enumeration type,
   --  see the enumeration's documentation
   type Simplex_Options is abstract
     new Ada.Finalization.Controlled
     and Solver_Record
   with record
      Message_Level         : Glpk_Msg_Level := Verbose;
      Simplex_Method        : Glpk_Simplex_Method := Primal;
      Pricing               : Glpk_Pricing := Projected_Steepest_Edge;
      Ratio_Test            : Glpk_Ratio_Test := Harris_Two_Pass;
      Primal_Tolerance      : C.double := 1.0E-10;
      --  tolerance used to check if the basic solution is primal feasible.
      --  (Do not change this without a detailed understanding of its purpose.)
      Dual_Tolerance        : C.double := 1.0E-7;
      --  tolerance used to check if the basic solution is dual feasible.
      --  (Do not change this without a detailed understanding of its purpose.)
      Pivot_Tolerance       : C.double := 1.0E-9;
      --  tolerance used to choose
      --  eligible pivtal elements of the simplex table.
      --  (Do not change this without a detailed understanding of its purpose.)
      Objective_Lower_Limit : C.double := C.double'First;
      --  (dual simplex only) lower limit of the objective function;
      --  the solver terminates the search if the objective function
      --  reaches this limit and continus decreasing.
      Objective_Upper_Limit : C.double := C.double'Last;
      --  (dual simplex only) upper limit of the objective function;
      --  the solver terminates the search if the objective function
      --  reaches this limit and continues increasing.
      Iteration_Limit       : C.int := C.int'Last;
      --  simplex iteration limit
      Time_Limit_Millis     : C.int := C.int'Last;
      --  searching time limit, in milliseconds
      Output_Frequency      : C.int := 500;
      --  frequency of terminal output, in iterations
      Output_Delay          : C.int := 0;
      --  number of milliseconds the solver should wait
      --  before sending the terminal information about the solution process
      Presolve              : Boolean := False;
      --  whether to enable the presolver;
      --  set to False when you want to warm start from a previous solution
   end record;

   --  Glpk_Solvers simplex solver
   type Simplex is new Simplex_Options with private;

   overriding
   procedure Finalize (Solver : in out Simplex);

   overriding
   procedure Solve
     (Solver  : in out Simplex;
      Program : Linear_Program'Class;
      Result  : out Solution_Status);

   overriding
   function Current_Solution (Solver : Simplex) return Floating_Coeff;

   overriding
   function Current_Vertex_At
     (Solver : Simplex; Index : Positive) return Floating_Coeff;

   -----------------------------------------------------------------------

   --  branching technique option
   --  @value First_Fractional first fractional variable
   --  @value Last_Fractional last fractional variable
   --  @value Most_Fractional most fractional variable
   --  @value Driebeck_Tomlin heuristic by Driebeck and Tomlin
   --  @value Pseudo_Cost hybrid pseudo-cost heuristic
   type Glpk_Branching_Technique_Option is
     (First_Fractional,
      Last_Fractional,
      Most_Fractional,
      Driebeck_Tomlin,
      Pseudo_Cost);

   --  backtracking technique options;
   --  variants are not documented because the names indicate the purpose
   type Glpk_Backtracking_Technique_Option is
     (Depth_First_Search,
      Breadth_First_Search,
      Best_Local_Bound,
      Best_Projection);

   --  preprocessing technique
   --  @value None disables preprocessing
   --  @value Root_Only perform preprocessing only at the root level
   --  @value All_Levels perform preprocessing at all levels
   type Glpk_Preprocessing_Technique_Option is (None, Root_Only, All_Levels);

   --  Glpk_Solvers solver options for the branch-and-cut algorithm;
   --  for details on fields of enumeration type,
   --  see the enumeration's documentation
   type Branch_And_Cut_Options is abstract
     new Ada.Finalization.Controlled
     and Solver_Record
   with record
      Message_Level                      : Glpk_Msg_Level := Verbose;
      Branching_Technique                : Glpk_Branching_Technique_Option :=
        Driebeck_Tomlin;
      Backtracking_Technique             :
        Glpk_Backtracking_Technique_Option := Best_Local_Bound;
      Preprocessing_Technique            :
        Glpk_Preprocessing_Technique_Option := All_Levels;
      Use_Simple_Rounding                : Boolean := True;
      Use_Feasibility_Pump               : Boolean := False;
      Use_Proximity_Search               : Boolean := False;
      --  also known as Fischetti-Monaci Proximity Search, this algorithm
      --  is often capable of rapidly improving a feasible solution
      --  for an MIP with binary variable.
      Proximity_Search_Time_Limit_Millis : C.int := C.int'Last;
      Use_Gomoriy_Mixed_Integer_Cuts     : Boolean := False;
      Use_Mixed_Integer_Rounding_Cut     : Boolean := False;
      Use_Mixed_Cover_Cut                : Boolean := False;
      Use_Clique_Cut                     : Boolean := False;
      Integer_Feasibility_Tolerance      : C.double := 1.0E-5;
      --  absolute tolerance to check integer feasibility of optimal solution
      --  (Do not change this without a detailed understanding of its purpose.)
      Objective_Value_Tolerance          : C.double := 1.0E-7;
      --  relative tolerance to check if
      --  current LP relaxation's objective value
      --  is not better than best known integer feasible solution
      --  (Do not change this without a detailed understanding of its purpose.)
      MIP_Gap                            : C.double := 0.0;
      --  relative MIP gap tolerance;
      --  if gap for currently known best integer feasible solution
      --  falls below this value, the solver terminates the search,
      --  allowing suboptimal solutions if optimality takes too long
      Time_Limit_Millis                  : C.int := C.int'Last;
      --  searching time limit
      Output_Frequency                   : C.int := 500;
      --  frequency of terminal output, in iterations
      Output_Delay                       : C.int := 0;
      --  number of milliseconds the solver should wait
      --  before sending the terminal information about the solution process
      Presolve                           : Boolean := False;
      Binarize                           : Boolean := False;
      --  used only if presolver is enabled
   end record;

   --  Glpk_Solvers branch-and-cut solver
   type Branch_And_Cut is new Branch_And_Cut_Options with private;

   overriding
   procedure Finalize (Solver : in out Branch_And_Cut);

   overriding
   procedure Solve
     (Solver  : in out Branch_And_Cut;
      Program : Linear_Program'Class;
      Result  : out Solution_Status);

   overriding
   function Current_Solution (Solver : Branch_And_Cut) return Floating_Coeff;

   overriding
   function Current_Vertex_At
     (Solver : Branch_And_Cut; Index : Positive) return Floating_Coeff;

   -----------------------------------------------------------------------

private

   -----------------------------------------------------------------------

   type Simplex is new Simplex_Options with record
      Backend : Maybe_Solver := Optional_Solver.None;
   end record;

   -----------------------------------------------------------------------

   type Branch_And_Cut is new Branch_And_Cut_Options with record
      Backend : Maybe_Solver := Optional_Solver.None;
   end record;

end Ada_LP.Glpk_Solvers;
