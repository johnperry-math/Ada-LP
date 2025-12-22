pragma Ada_2022;

pragma Warnings (Off, "no entities of ""Ada.Text_IO"" are referenced");
with Ada.Text_IO;

package body Ada_LP.Glpk_Solvers is

   pragma Warnings (Off, "package ""IO"" is not referenced");
   package IO renames Ada.Text_IO;
   package UBS renames Ada.Strings.Unbounded;

   function To_UBString (Value : String) return UBString
   renames UBS.To_Unbounded_String;

   Snark : exception renames Solvers.Snark;

   -----------------------------------------------------------------------

   procedure Add_Rows
     (Program : Linear_Program'Class; Problem : access glpk_h.glp_prob)
   is
      pragma
        Warnings (Off, "variable ""Stuff_Added"" is assigned but never read");
      Stuff_Added : C.int;
      use all type C.double;
   begin
      --  set up the constraints, which are rows in Glpk_Solvers
      Stuff_Added :=
        glpk_h.glp_add_rows (Problem, C.int (Program.Num_Constraints));
      for Ith in 1 .. Program.Num_Constraints loop
         declare
            Lo, Hi    : C.double := C.double (0.0);
            Direction : C.int;
         begin
            if Optional_Coeffs.Is_Some (Program.Constraints (Ith).Lower_Bound)
            then
               Lo := C.double (Program.Constraints (Ith).Lower_Bound.Value);
               if Optional_Coeffs.Is_Some
                    (Program.Constraints (Ith).Upper_Bound)
               then
                  Hi := C.double (Program.Constraints (Ith).Upper_Bound.Value);
                  Direction :=
                    (if Lo = Hi then glpk_h.GLP_FX else glpk_h.GLP_DB);
               else
                  Direction := glpk_h.GLP_LO;
               end if;
            elsif Optional_Coeffs.Is_Some
                    (Program.Constraints (Ith).Upper_Bound)
            then
               Hi := C.double (Program.Constraints (Ith).Upper_Bound.Value);
               Direction := glpk_h.GLP_UP;
            else
               Direction := glpk_h.GLP_FR;
            end if;
            glpk_h.glp_set_row_bnds (Problem, C.int (Ith), Direction, Lo, Hi);
         end;
      end loop;

   end Add_Rows;

   procedure Add_Columns_And_Objective
     (Program : Linear_Program'Class; Problem : access glpk_h.glp_prob)
   is
      pragma
        Warnings (Off, "variable ""Stuff_Added"" is assigned but never read");
      Stuff_Added : C.int;
      use all type C.double;
   begin
      --  set up the objective funcion
      Stuff_Added := glpk_h.glp_add_cols (Problem, C.int (Program.Num_Vars));
      for Ith in 1 .. Program.Num_Vars loop
         glpk_h.glp_set_obj_coef
           (Problem, C.int (Ith), C.double (Program.Objective.Element (Ith)));
         declare
            Lo, Hi    : C.double := C.double (0.0);
            Direction : C.int;
         begin
            if Optional_Coeffs.Is_Some (Program.Variables (Ith).Lower_Bound)
            then
               Lo := C.double (Program.Variables (Ith).Lower_Bound.Value);
               if Optional_Coeffs.Is_Some (Program.Variables (Ith).Upper_Bound)
               then
                  Hi := C.double (Program.Variables (Ith).Upper_Bound.Value);
                  Direction :=
                    (if Lo = Hi then glpk_h.GLP_FX else glpk_h.GLP_DB);
               else
                  Direction := glpk_h.GLP_LO;
               end if;
            elsif Optional_Coeffs.Is_Some (Program.Variables (Ith).Upper_Bound)
            then
               Hi := C.double (Program.Variables (Ith).Upper_Bound.Value);
               Direction := glpk_h.GLP_UP;
            else
               Direction := glpk_h.GLP_FR;
            end if;
            glpk_h.glp_set_col_bnds (Problem, C.int (Ith), Direction, Lo, Hi);
         end;

      end loop;
   end Add_Columns_And_Objective;

   procedure Fill_Matrix
     (Program : Linear_Program'Class; Problem : access glpk_h.glp_prob)
   is
      Length : Natural := 0;
   begin
      for Constr of Program.Constraints when Constr.In_Use loop
         Length := @ + Natural (Constr.Coefficients.Length);
      end loop;
      declare
         Rows   : array (0 .. Length) of aliased C.int := [others => 0];
         Cols   : array (0 .. Length) of aliased C.int := [others => 0];
         Coeffs : array (0 .. Length) of aliased C.double := [others => 0.0];
         Ith    : Positive := 1;
      begin
         --  set up the coefficients
         for Row in
           1 .. Positive (Program.Constraints.Length)
           when Program.Constraints (Row).In_Use
         loop
            declare
               Constr : constant Constraint := Program.Constraints (Row);
            begin
               for Cursor in Constr.Coefficients.Iterate loop
                  Rows (Ith) := C.int (Row);
                  Cols (Ith) := C.int (Floating_Coeff_Maps.Key (Cursor));
                  Coeffs (Ith) :=
                    C.double (Floating_Coeff_Maps.Element (Cursor));
                  Ith := @ + 1;
               end loop;
            end;
         end loop;
         glpk_h.glp_load_matrix
           (Problem,
            C.int (Length),
            Rows (0)'Access,
            Cols (0)'Access,
            Coeffs (0)'Access);
      end;
   end Fill_Matrix;

   function Glpk_Status (Code : C.int) return Solution_Status
   is (case Code is
         when 0                  => Solution_Status'(State => Solvers.Optimal),

         when glpk_h.GLP_EBOUND  =>
           Solution_Status'
             (State   => Solvers.Failure,
              Message => To_UBString ("Incorrect bounds")),

         when glpk_h.GLP_EROOT   =>
           Solution_Status'
             (State   => Solvers.Failure,
              Message =>
                To_UBString ("Optimal basis for LP relaxation not provided")),

         when glpk_h.GLP_ENOPFS  =>
           Solution_Status'
             (State   => Solvers.None,
              Message => To_UBString ("No primal feasible solution")),

         when glpk_h.GLP_ENODFS  =>
           Solution_Status'
             (State   => Solvers.None,
              Message => To_UBString ("No dual feasible solution")),

         when glpk_h.GLP_EFAIL   =>
           Solution_Status'
             (State   => Solvers.Failure,
              Message => To_UBString ("Solver failure")),

         when glpk_h.GLP_EMIPGAP =>
           Solution_Status'
             (State   => Solvers.Suboptimal,
              Message => To_UBString ("Relative MIP gap tolerance reached")),

         when glpk_h.GLP_ETMLIM  =>
           Solution_Status'
             (State   => Solvers.Failure,
              Message => To_UBString ("Time limit exceeded")),

         when glpk_h.GLP_ESTOP   =>
           Solution_Status'
             (State   => Solvers.Failure,
              Message => To_UBString ("Premature termination by application")),

         when others             =>
           Solution_Status'
             (State   => Solvers.Failure,
              Message => To_UBString ("Unknown error")));

   -----------------------------------------------------------------------

   overriding
   procedure Finalize (Solver : in out Simplex_Solver) is
   begin
      if Optional_Solvers.Is_Some (Solver.Backend) then
         glpk_h.glp_delete_prob (Solver.Backend.Value);
      end if;
   end Finalize;

   procedure Setup_Simplex_Parameters
     (Parameters : aliased in out glpk_h.glp_smcp; Options : Simplex_Solver) is
   begin
      glpk_h.glp_init_smcp (Parameters'Access);
      case Options.Message_Level is
         when Off     =>
            Parameters.msg_lev := glpk_h.GLP_MSG_OFF;

         when Err     =>
            Parameters.msg_lev := glpk_h.GLP_MSG_ERR;

         when On      =>
            Parameters.msg_lev := glpk_h.GLP_MSG_ON;

         when Verbose =>
            Parameters.msg_lev := glpk_h.GLP_MSG_ALL;
      end case;
      case Options.Simplex_Method is
         when Primal      =>
            Parameters.meth := glpk_h.GLP_PRIMAL;

         when Dual        =>
            Parameters.meth := glpk_h.GLP_DUAL;

         when Dual_Primal =>
            Parameters.meth := glpk_h.GLP_DUALP;
      end case;
      if Options.Presolve then
         Parameters.presolve := glpk_h.GLP_ON;
      end if;
      case Options.Pricing is
         when Textbook                =>
            Parameters.pricing := glpk_h.GLP_PT_STD;

         when Projected_Steepest_Edge =>
            Parameters.pricing := glpk_h.GLP_PT_PSE;
      end case;
      case Options.Ratio_Test is
         when Textbook        =>
            Parameters.r_test := glpk_h.GLP_RT_STD;

         when Harris_Two_Pass =>
            Parameters.r_test := glpk_h.GLP_RT_HAR;
      end case;
      Parameters.tol_bnd := Options.Primal_Tolerance;
      Parameters.tol_dj := Options.Dual_Tolerance;
      Parameters.tol_piv := Options.Pivot_Tolerance;
      Parameters.obj_ll := Options.Objective_Lower_Limit;
      Parameters.obj_ul := Options.Objective_Upper_Limit;
      Parameters.it_lim := Options.Iteration_Limit;
      Parameters.tm_lim := Options.Time_Limit_Millis;
      Parameters.out_frq := Options.Output_Frequency;
      Parameters.out_dly := Options.Output_Delay;
   end Setup_Simplex_Parameters;

   overriding
   procedure Solve
     (Solver  : in out Simplex_Solver;
      Program : Linear_Program'Class;
      Result  : out Solution_Status)
   is
      Problem    : access glpk_h.glp_prob;
      Parameters : aliased glpk_h.glp_smcp;
   begin
      if Optional_Solvers.Is_None (Solver.Backend) then
         Solver.Backend :=
           Optional_Solvers.New_Some (Solver_Access (glpk_h.glp_create_prob));
      end if;
      Problem := Solver.Backend.Value;
      Setup_Simplex_Parameters (Parameters, Solver);
      glpk_h.glp_set_obj_dir
        (Problem,
         (if Program.Direction = Minimization
          then glpk_h.GLP_MIN
          else glpk_h.GLP_MAX));

      Add_Rows (Program, Problem);
      Add_Columns_And_Objective (Program, Problem);
      Fill_Matrix (Program, Problem);

      --  solve
      Result := Glpk_Status (glpk_h.glp_simplex (Problem, Parameters'Access));

   end Solve;

   overriding
   function Current_Solution (Solver : Simplex_Solver) return Floating_Coeff
   is (if Optional_Solvers.Is_Some (Solver.Backend)
       then Floating_Coeff (glpk_h.glp_get_obj_val (Solver.Backend.Value))
       else
         raise Snark
           with
             "Try solving the lineaA isr program first "
             & "before requesting a current solution");

   overriding
   function Current_Vertex_At
     (Solver : Simplex_Solver; Index : Positive) return Floating_Coeff
   is
      use all type C.int;
   begin
      if Optional_Solvers.Is_Some (Solver.Backend) then
         if C.int (Index) > glpk_h.glp_get_num_cols (Solver.Backend.Value) then
            raise Invalid_Index with Index'Image;
         end if;
         return
           Floating_Coeff
             (glpk_h.glp_get_col_prim (Solver.Backend.Value, C.int (Index)));
      else
         raise Snark
           with
             "Try solving the linear program first "
             & "before requesting a current solution";
      end if;
   end Current_Vertex_At;

   -----------------------------------------------------------------------

   overriding
   procedure Finalize (Solver : in out Branch_And_Cut_Solver) is
   begin
      if Optional_Solvers.Is_Some (Solver.Backend) then
         glpk_h.glp_delete_prob (Solver.Backend.Value);
      end if;
   end Finalize;

   overriding
   function Current_Solution
     (Solver : Branch_And_Cut_Solver) return Floating_Coeff
   is (if Optional_Solvers.Is_Some (Solver.Backend)
       then Floating_Coeff (glpk_h.glp_mip_obj_val (Solver.Backend.Value))
       else
         raise Snark
           with
             "Try solving the lineaA isr program first "
             & "before requesting a current solution");

   overriding
   function Current_Vertex_At
     (Solver : Branch_And_Cut_Solver; Index : Positive) return Floating_Coeff
   is
      use all type C.int;
   begin
      if Optional_Solvers.Is_Some (Solver.Backend) then
         if C.int (Index) > glpk_h.glp_get_num_cols (Solver.Backend.Value) then
            raise Invalid_Index with Index'Image;
         end if;
         return
           Floating_Coeff
             (glpk_h.glp_mip_col_val (Solver.Backend.Value, C.int (Index)));
      else
         raise Snark
           with
             "Try solving the linear program first "
             & "before requesting a current solution";
      end if;
   end Current_Vertex_At;

   procedure Setup_Branch_And_Cut_Parameters
     (Parameters : aliased in out glpk_h.glp_iocp;
      Options    : Branch_And_Cut_Solver) is
   begin
      glpk_h.glp_init_iocp (Parameters'Access);
      case Options.Message_Level is
         when Off     =>
            Parameters.msg_lev := glpk_h.GLP_MSG_OFF;

         when Err     =>
            Parameters.msg_lev := glpk_h.GLP_MSG_ERR;

         when On      =>
            Parameters.msg_lev := glpk_h.GLP_MSG_ON;

         when Verbose =>
            Parameters.msg_lev := glpk_h.GLP_MSG_ALL;
      end case;
      case Options.Branching_Technique is
         when First_Fractional =>
            Parameters.br_tech := glpk_h.GLP_BR_FFV;

         when Last_Fractional  =>
            Parameters.br_tech := glpk_h.GLP_BR_LFV;

         when Most_Fractional  =>
            Parameters.br_tech := glpk_h.GLP_BR_MFV;

         when Driebeck_Tomlin  =>
            Parameters.br_tech := glpk_h.GLP_BR_DTH;

         when Pseudo_Cost      =>
            Parameters.br_tech := glpk_h.GLP_BR_PCH;
      end case;
      case Options.Backtracking_Technique is
         when Depth_First_Search   =>
            Parameters.bt_tech := glpk_h.GLP_BT_DFS;

         when Breadth_First_Search =>
            Parameters.bt_tech := glpk_h.GLP_BT_BFS;

         when Best_Local_Bound     =>
            Parameters.bt_tech := glpk_h.GLP_BT_BLB;

         when Best_Projection      =>
            Parameters.bt_tech := glpk_h.GLP_BT_BPH;
      end case;
      case Options.Preprocessing_Technique is
         when None       =>
            Parameters.pp_tech := glpk_h.GLP_PP_NONE;

         when Root_Only  =>
            Parameters.pp_tech := glpk_h.GLP_PP_ROOT;

         when All_Levels =>
            Parameters.pp_tech := glpk_h.GLP_PP_ALL;
      end case;
      Parameters.sr_heur :=
        (if Options.Use_Simple_Rounding
         then glpk_h.GLP_ON
         else glpk_h.GLP_OFF);
      Parameters.fp_heur :=
        (if Options.Use_Feasibility_Pump
         then glpk_h.GLP_ON
         else glpk_h.GLP_OFF);
      Parameters.ps_heur :=
        (if Options.Use_Proximity_Search
         then glpk_h.GLP_ON
         else glpk_h.GLP_OFF);
      Parameters.ps_tm_lim := Options.Proximity_Search_Time_Limit_Millis;
      Parameters.gmi_cuts :=
        (if Options.Use_Gomoriy_Mixed_Integer_Cuts
         then glpk_h.GLP_ON
         else glpk_h.GLP_OFF);
      Parameters.mir_cuts :=
        (if Options.Use_Mixed_Integer_Rounding_Cut
         then glpk_h.GLP_ON
         else glpk_h.GLP_OFF);
      Parameters.cov_cuts :=
        (if Options.Use_Mixed_Cover_Cut
         then glpk_h.GLP_ON
         else glpk_h.GLP_OFF);
      Parameters.clq_cuts :=
        (if Options.Use_Clique_Cut then glpk_h.GLP_ON else glpk_h.GLP_OFF);
      Parameters.tol_int := Options.Integer_Feasibility_Tolerance;
      Parameters.tol_obj := Options.Objective_Value_Tolerance;
      Parameters.mip_gap := Options.MIP_Gap;
      Parameters.tm_lim := Options.Time_Limit_Millis;
      Parameters.out_frq := Options.Output_Frequency;
      Parameters.out_dly := Options.Output_Delay;
      Parameters.presolve :=
        (if Options.Presolve then glpk_h.GLP_ON else glpk_h.GLP_OFF);
      Parameters.binarize :=
        (if Options.Binarize then glpk_h.GLP_ON else glpk_h.GLP_OFF);
   end Setup_Branch_And_Cut_Parameters;

   procedure Adjust_Column_Types
     (Program : Linear_Program'Class; Problem : access glpk_h.glp_prob) is
   begin
      for Ith in 1 .. Natural (Program.Variables.Length) loop
         case Program.Variables (Ith).Kind is
            when Binary     =>
               glpk_h.glp_set_col_kind (Problem, C.int (Ith), glpk_h.GLP_BV);

            when Continuous =>
               glpk_h.glp_set_col_kind (Problem, C.int (Ith), glpk_h.GLP_CV);

            when Integer    =>
               glpk_h.glp_set_col_kind (Problem, C.int (Ith), glpk_h.GLP_IV);
         end case;
      end loop;
   end Adjust_Column_Types;

   overriding
   procedure Solve
     (Solver  : in out Branch_And_Cut_Solver;
      Program : Linear_Program'Class;
      Result  : out Solution_Status)
   is
      Problem    : access glpk_h.glp_prob;
      Parameters : aliased glpk_h.glp_iocp;
   begin
      if Optional_Solvers.Is_None (Solver.Backend) then
         Solver.Backend := Optional_Solvers.New_Some (glpk_h.glp_create_prob);
      end if;
      Problem := Solver.Backend.Value;
      Setup_Branch_And_Cut_Parameters (Parameters, Solver);
      glpk_h.glp_set_obj_dir
        (Problem,
         (if Program.Direction = Minimization
          then glpk_h.GLP_MIN
          else glpk_h.GLP_MAX));

      Add_Rows (Program, Problem);
      Add_Columns_And_Objective (Program, Problem);
      Adjust_Column_Types (Program, Problem);
      Fill_Matrix (Program, Problem);

      --  solve
      Result := Glpk_Status (glpk_h.glp_intopt (Problem, Parameters'Access));
   end Solve;

end Ada_LP.Glpk_Solvers;
