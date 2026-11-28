pragma Ada_2022;

package body Ada_LP.Toy_Solvers is

   type Tableau is
     array (Positive range <>, Positive range <>) of Floating_Coeff;

   function Ready_For_Phase_II (Matrix : Tableau) return Boolean is
   begin
      return True;
   end Ready_For_Phase_II;

   procedure Ensure_Constraints_Are_Maximized (Program : in out Linear_Program)
   is
   begin
      for C of Program.Constraints loop
         if C.Upper_Bound.Has_Value then
            if C.Lower_Bound.Has_Value then
               declare
                  New_Constraint : Constraint := C;
               begin
                  New_Constraint.Upper_Bound :=
                    Optional_Coeffs.New_Some
                      (C.Lower_Bound.Value * Floating_Coeff (-1.0));
                  C.Lower_Bound := Optional_Coeffs.None;
                  for Ith in C.Coefficients.Iterate loop
                     C.Coefficients (Ith) := -@.Element.all;
                  end loop;
                  Program.Add_Constraint (New_Constraint);
               end;
               C.Lower_Bound := Optional_Coeffs.None;
            else
               --  this is fine
               null;
            end if;
         else
            if C.Lower_Bound.Has_Value then
               C.Upper_Bound :=
                 Optional_Coeffs.New_Some (-C.Lower_Bound.Value);
               C.Lower_Bound := Optional_Coeffs.None;
               for Ith in C.Coefficients.Iterate loop
                  C.Coefficients (Ith) := -@.Element.all;
               end loop;
            else
               raise Malformed_Program
                 with "this shouldn't have happened: " & C'Image;
            end if;
         end if;
      end loop;
   end Ensure_Constraints_Are_Maximized;

   procedure Ensure_Objective_Is_Maximized (Program : in out Linear_Program) is
   begin
      if Program.Direction = Minimization then
         Program.Direction := Maximization;
         for Value of Program.Objective loop
            Value := -@;
         end loop;
      end if;
   end Ensure_Objective_Is_Maximized;

   type Variable_Remapping is record
      Original, Adjunct : Variable;
   end record;

   package Variable_Remapping_Lists is new
     Ada.Containers.Vectors (Positive, Variable_Remapping);
   subtype Variable_Remapping_List is Variable_Remapping_Lists.Vector;

   procedure Remap_Variables_To_Maximize
     (Program    : in out Linear_Program;
      Remappings : out Variable_Remapping_List)
   is
      New_Variables : List_Of_Variables;
   begin
      for X of Program.Variables loop
         if (not X.Lower_Bound.Has_Value) or else X.Lower_Bound.Value < 0.0
         then
            declare
               Y : constant Variable :=
                 (Name        => To_UBString ("Balance_" & To_String (X.Name)),
                  Lower_Bound => Optional_Coeffs.New_Some (0.0),
                  Upper_Bound => Optional_Coeffs.None,
                  Kind        => X.Kind);
            begin
               New_Variables.Append (Y);
               X.Lower_Bound := Optional_Coeffs.New_Some (0.0);
               Remappings.Append (Variable_Remapping'(X, Y));
            end;
         end if;
      end loop;
      for Remapping of Remappings loop
         Program.Variables.Append (Remapping.Adjunct);
         declare
            Original_Index : constant Positive :=
              Program.Variables.Find_Index (Remapping.Original);
            Adjunct_Index  : constant Positive := Program.Variables.Last_Index;
         begin
            for Constraint of Program.Constraints loop
               if Constraint.Coefficients.Contains (Original_Index) then
                  Constraint.Coefficients.Insert
                    (Adjunct_Index, -Constraint.Coefficients (Original_Index));
               end if;
            end loop;
         end;
      end loop;
   end Remap_Variables_To_Maximize;

   procedure Ensure_Standard_Program
     (Program    : in out Linear_Program;
      Remappings : out Variable_Remapping_List) is
   begin
      Ensure_Constraints_Are_Maximized (Program);
      Ensure_Objective_Is_Maximized (Program);
      Remap_Variables_To_Maximize (Program, Remappings);
   end Ensure_Standard_Program;

   overriding
   procedure Solve
     (Solver  : in out Simplex_Solver;
      Program : Linear_Program'Class;
      Result  : out Solution_Status)
   is
      Matrix            :
        Tableau
          (1 .. Positive (Program.Constraints.Length),
           1 .. Positive (Program.Variables.Length)) :=
          [others => [others => 0.0]];
      Alternate_Program : Linear_Program := Linear_Program (Program);
      Remappings        : Variable_Remapping_List;
   begin
      Ensure_Standard_Program (Alternate_Program, Remappings);
      for Ith in
        Alternate_Program.Constraints.First_Index
        .. Alternate_Program.Constraints.Last_Index
      loop
         declare
            Constraint : Constraint_Vectors.Constant_Reference_Type :=
              Alternate_Program.Constraints.Constant_Reference (Ith);
         begin
            for Cursor in Constraint.Coefficients.Iterate loop
               Matrix (Ith, Floating_Coeff_Maps.Key (Cursor)) :=
                 Constraint.Coefficients (Cursor);
            end loop;
         end;
      end loop;

   end Solve;

   overriding
   function Current_Solution (Solver : Simplex_Solver) return Floating_Coeff
   is (0.0);

   overriding
   function Current_Vertex_At
     (Solver : Simplex_Solver; Index : Positive) return Floating_Coeff
   is (0.0);

end Ada_LP.Toy_Solvers;
