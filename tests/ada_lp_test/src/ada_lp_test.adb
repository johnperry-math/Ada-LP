pragma Ada_2022;

with Ada.Text_IO;

with Ada_LP;
with Ada_LP.Glpk_Solvers;

procedure Ada_Lp_Test is

   package IO renames Ada.Text_IO;

   package Linear_Programs is new Ada_LP (FLoating_Coeff => Float);
   use all type Linear_Programs.Expression;

   package Glpk_Solvers is new Linear_Programs.Glpk_Solvers;
   package Solvers renames Glpk_Solvers.Solvers;

   package Optional_Coeffs renames Linear_Programs.Optional_Coeffs;
   subtype Maybe_Coeff is Linear_Programs.Maybe_Coeff;
   function New_Some (Value : Float) return Maybe_Coeff
   renames Optional_Coeffs.New_Some;

   Program : Linear_Programs.Linear_Program;

   Glpk_Simplex        : Glpk_Solvers.Simplex_Solver;
   Glpk_Branch_And_Cut : Glpk_Solvers.Branch_And_Cut_Solver;

   Status : Glpk_Solvers.Solution_Status;
   use all type Solvers.Solution_Variant;

begin
   Glpk_Simplex.Message_Level := Glpk_Solvers.Off;
   Linear_Programs.Set_Direction (Program, Linear_Programs.Maximization);
   Program.Add_Variable;
   Program.Add_Variable;
   Program.Add_Variable;

   declare
      X : constant Linear_Programs.Variable_Reference'Class := Program (1);
      Y : constant Linear_Programs.Variable_Reference'Class := Program (2);
      Z : constant Linear_Programs.Variable_Reference'Class := Program (3);
   begin
      Program.Add_Constraint (X + Y + Z <= 100.0);
      Program.Add_Constraint (10.0 * X + 4.0 * Y + 5.0 * Z <= 600.0);
      Program.Add_Constraint (2.0 * X + 2.0 * Y + 6.0 * Z <= 300.0);
      X.Set_Bounds (Lower => New_Some (0.0));
      Y.Set_Bounds (Lower => New_Some (0.0));
      Z.Set_Bounds (Lower => New_Some (0.0));
   end;
   --  Linear_Programs.Set_Coefficients
   --    (Program,
   --     [1, 1, 1, 2, 2, 2, 3, 3, 3],
   --     [1, 2, 3, 1, 2, 3, 1, 2, 3],
   --     [1.0, 1.0, 1.0, 10.0, 4.0, 5.0, 2.0, 2.0, 6.0]);
   --  Linear_Programs.Bound_Constraint
   --    (Program, 1, Upper_Bound => New_Some (100.0));
   --  Linear_Programs.Bound_Constraint
   --    (Program, 2, Upper_Bound => New_Some (600.0));
   --  Linear_Programs.Bound_Constraint
   --    (Program, 3, Upper_Bound => New_Some (300.0));
   --  Linear_Programs.Bound_Variable (Program, 1, Lower_Bound => New_Some (0.0));
   --  Linear_Programs.Bound_Variable (Program, 2, Lower_Bound => New_Some (0.0));
   --  Linear_Programs.Bound_Variable (Program, 3, Lower_Bound => New_Some (0.0));
   Linear_Programs.Set_Objective (Program, [10.0, 6.0, 4.0]);

   Glpk_Simplex.Solve (Program, Status);

   if Status.State /= Optimal then
      IO.Put_Line
        ("Solution is either suboptimal or erroneous; do not trust it!");
   end if;

   IO.Put_Line (Glpk_Simplex.Current_Solution'Image);
   for Ith in 1 .. 3 loop
      IO.Put_Line
        ("x" & Ith'Image & " =" & Glpk_Simplex.Current_Vertex_At (Ith)'Image);
   end loop;

   Glpk_Branch_And_Cut.Presolve := True;
   for Ith in 1 .. 3 loop
      Linear_Programs.Make_Variable_Integer (Program, Ith);
   end loop;
   Glpk_Branch_And_Cut.Solve (Program, Status);

   if Status.State /= Optimal then
      IO.Put_Line
        ("Solution is either suboptimal or erroneous; do not trust it!");
   end if;

   IO.Put_Line (Glpk_Branch_And_Cut.Current_Solution'Image);
   for Ith in 1 .. 3 loop
      IO.Put_Line
        ("x"
         & Ith'Image
         & " ="
         & Glpk_Branch_And_Cut.Current_Vertex_At (Ith)'Image);
   end loop;

end Ada_Lp_Test;
