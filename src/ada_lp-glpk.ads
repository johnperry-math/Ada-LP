with Ada.Finalization;

with Interfaces.C;

--  C interface
with glpk_h;

generic
package Ada_LP.Glpk is

   package C renames Interfaces.C;

   type Glpk_Msg_Level is (Off, Err, On, Verbose);
   --  level of verbosity. glpk uses "all" instead of "Verbose",
   --  but Ada 2022 reserves "all" as a keyword, so "verbose" it is
   type Glpk_Simplex_Method is (Primal, Dual, Dual_Primal);
   --  see glpk documentation for detailed information
   type Glpk_Pricing is (Textbook, Projected_Steepest_Edge);
   --  see glpk documentation for detailed information
   type Glpk_Ratio_Test is (Textbook, Harris_Two_Pass);
   --  see glpk documentation for detailed information

   type Solver_Access is access all glpk_h.glp_prob;

   package Optional_Solver is new Functional.Option (T => Solver_Access);
   subtype Maybe_Solver is Optional_Solver.Option;

   type Simplex is new Ada.Finalization.Controlled and Solver_Record
   with record
      Message_Level         : Glpk_Msg_Level := Verbose;
      Simplex_Method        : Glpk_Simplex_Method := Primal;
      Pricing               : Glpk_Pricing := Projected_Steepest_Edge;
      Ratio_Test            : Glpk_Ratio_Test := Harris_Two_Pass;
      Primal_Tolerance      : C.double := 1.0E-10;
      Dual_Tolerance        : C.double := 1.0E-7;
      Pivot_Tolerance       : C.double := 1.0E-9;
      Objective_Lower_Limit : C.double := C.double'First;
      Objective_Upper_Limit : C.double := C.double'Last;
      Iteration_Limit       : C.int := C.int'Last;
      Time_Limit_Millis     : C.int := C.int'Last;
      Output_Frequency      : C.int := 500;
      Output_Delay          : C.int := 0;
      Presolve              : Boolean := False;
      Backend               : Maybe_Solver := Optional_Solver.None;
   end record;
   --  see glpk documentation for detailed information
   --  returns a choice of options corresponding to the default values
   --  described in the glpk documentation

   overriding
   procedure Finalize (Solver : in out Simplex);

   overriding
   procedure Solve (Solver : in out Simplex; Program : Linear_Program'Class);

   overriding
   function Current_Solution (Solver : Simplex) return Floating_Coeff;

   overriding
   function Current_Vertex_At
     (Solver : Simplex; Index : Positive) return Floating_Coeff;

   type Glpk_Branching_Technique_Option is
     (First_Fractional,
      Last_Fractional,
      Most_Fractional,
      Driebeck_Tomlin,
      Pseudo_Cost);
   --  see glpk documentation for detailed information
   type Glpk_Backtracking_Technique_Option is
     (Depth_First_Search,
      Breadth_First_Search,
      Best_Local_Bound,
      Best_Projection);
   --  see glpk documentation for detailed information
   type Glpk_Preprocessing_Technique_Option is (None, Root_Only, All_Levels);
   --  see glpk documentation for detailed information

   type Branch_And_Cut is new Ada.Finalization.Controlled and Solver_Record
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
      Proximity_Search_Time_Limit_Millis : C.int := C.int'Last;
      Use_Gomoriy_Mixed_Integer_Cuts     : Boolean := False;
      Use_Mixed_Integer_Rounding_Cut     : Boolean := False;
      Use_Mixed_Cover_Cut                : Boolean := False;
      Use_Clique_Cut                     : Boolean := False;
      Integer_Feasibility_Tolerance      : C.double := 1.0E-5;
      Objective_Value_Tolerance          : C.double := 1.0E-7;
      MIP_Gap                            : C.double := 0.0;
      Time_Limit_Millis                  : C.int := C.int'Last;
      Output_Frequency                   : C.int := 500;
      Output_Delay                       : C.int := 0;
      Presolve                           : Boolean := False;
      Binarize                           : Boolean := False;
      Backend                            : Maybe_Solver :=
        Optional_Solver.None;
   end record;
   --  see glpk documentation for detailed information

   overriding
   procedure Finalize (Solver : in out Branch_And_Cut);

   overriding
   procedure Solve
     (Solver : in out Branch_And_Cut; Program : Linear_Program'Class);

   overriding
   function Current_Solution (Solver : Branch_And_Cut) return Floating_Coeff;

   overriding
   function Current_Vertex_At
     (Solver : Branch_And_Cut; Index : Positive) return Floating_Coeff;

end Ada_LP.Glpk;
