pragma Ada_2022;

with Ada.Strings.Fixed;
pragma Warnings (Off, "no entities of ""Ada.Text_IO"" are referenced");
with Ada.Text_IO;

package body Ada_LP is

   pragma Warnings (Off, "package ""IO"" is not referenced");
   package IO renames Ada.Text_IO;

   -----------------------------------------------------------------------

   function Trimmed (Padded : String) return String
   is (Ada.Strings.Fixed.Trim (Padded, Ada.Strings.Both));

   -----------------------------------------------------------------------

   Constraints_String : constant String := "constraints";
   Variables_String   : constant String := "variables";

   procedure Verify_Index (Index, Limit : Positive; Index_Type : String) is
   begin
      if Index > Limit then
         raise Invalid_Index
           with "there are only" & Limit'Image & " " & Index_Type;
      end if;
   end Verify_Index;

   -----------------------------------------------------------------------

   function Name (Variable : Variable_Reference) return String
   is (To_String (Variable.Program.Variables (Variable.Index).Name));

   function Lower_Bound (Variable : Variable_Reference) return Maybe_Coeff
   is (Variable.Program.Variables (Variable.Index).Lower_Bound);

   function Upper_Bound (Variable : Variable_Reference) return Maybe_Coeff
   is (Variable.Program.Variables (Variable.Index).Upper_Bound);

   function Index (Variable : Variable_Reference) return Positive
   is (Variable.Index);

   function Kind (Variable : Variable_Reference) return Variable_Type
   is (Variable.Program.Variables (Variable.Index).Kind);

   procedure Set_Kind (Self : Variable_Reference; Kind : Variable_Type) is
   begin
      case Kind is
         when Binary     =>
            Self.Program.Make_Variable_Binary (Self.Index);

         when Continuous =>
            Self.Program.Make_Variable_Continuous (Self.Index);

         when Integer    =>
            Self.Program.Make_Variable_Integer (Self.Index);
      end case;
   end Set_Kind;

   procedure Set_Bounds
     (Self         : Variable_Reference;
      Lower, Upper : Maybe_Coeff := Optional_Coeffs.None) is
   begin
      Self.Program.Bound_Variable (Self.Index, Lower, Upper);
   end Set_Bounds;

   procedure Free_Bounds
     (Self : Variable_Reference; Lower, Upper : Boolean := True) is
   begin
      Self.Program.Free_Variable (Self.Index, Upper, Lower);
   end Free_Bounds;

   -----------------------------------------------------------------------

   overriding
   procedure Initialize (Program : in out Linear_Program) is
   begin

      Program.Problem_Name := To_UBString ("Linear Program");
      Program.Direction := Minimization;
      Clear (Program);
   end Initialize;

   procedure Clear (Program : in out Linear_Program) is
   begin
      Program.Objective.Clear;
      Program.Constraints.Clear;
      Program.Variables.Clear;
   end Clear;

   procedure Set_Objective
     (Program       : in out Linear_Program;
      Indices       : List_Of_Indices;
      Sparse_Coeffs : List_Of_Coeffs) is
   begin
      for Index of Indices loop
         Verify_Index (Index, Program.Num_Vars, Variables_String);
      end loop;
      for Ith in Indices'Range loop
         Program.Objective.Include (Indices (Ith), Sparse_Coeffs (Ith));
      end loop;
   end Set_Objective;

   procedure Clear_Objective (Program : in out Linear_Program) is
   begin
      Program.Objective.Clear;
   end Clear_Objective;

   procedure Set_Name (Program : in out Linear_Program; Name : String) is
   begin
      Program.Problem_Name := To_UBString (Name);
   end Set_Name;

   function Get_Name (Program : Linear_Program) return String
   is (To_String (Program.Problem_Name));

   procedure Set_Direction
     (Program : in out Linear_Program; Direction : Problem_Direction) is
   begin
      Program.Direction := Direction;
   end Set_Direction;

   procedure Set_Objective
     (Program : in out Linear_Program; Dense_Coeffs : List_Of_Coeffs) is
   begin
      Verify_Index (Dense_Coeffs'Last, Program.Num_Vars, Variables_String);
      for Ith in Dense_Coeffs'Range loop
         Program.Objective.Include (Ith, Dense_Coeffs (Ith));
      end loop;
   end Set_Objective;

   -----------------------------------------------------------------------

   function Num_Vars (Program : Linear_Program) return Natural
   is (Natural (Program.Variables.Length));

   function Variable_Expression
     (Program : aliased in out Linear_Program; Index : Positive)
      return Variable_Reference is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      return Variable_Reference'(Program'Access, Index);
   end Variable_Expression;

   procedure Add_Variable (Program : in out Linear_Program) is
      Number : constant Positive := Natural (Program.Variables.Length) + 1;
      Name   : constant UBString :=
        To_UBString ("x_" & Trimmed (Number'Image));
   begin
      Program.Variables.Append
        (Variable'
           (Name,
            Lower_Bound => Optional_Coeffs.None,
            Upper_Bound => Optional_Coeffs.None,
            Kind        => Continuous));
   end Add_Variable;

   procedure Add_Variable
     (Program : in out Linear_Program; Index : out Positive)
   is
      Number : constant Positive := Natural (Program.Variables.Length) + 1;
      Name   : constant UBString :=
        To_UBString ("x_" & Trimmed (Number'Image));
   begin
      Index := Number;
      Program.Variables.Append
        (Variable'
           (Name,
            Lower_Bound => Optional_Coeffs.None,
            Upper_Bound => Optional_Coeffs.None,
            Kind        => Continuous));
   end Add_Variable;

   procedure Add_Variable
     (Program : in out Linear_Program; Name : String; Index : out Positive)
   is
      Number  : constant Positive := Natural (Program.Variables.Length) + 1;
      UB_Name : constant UBString := To_UBString (Name);
   begin
      if (for some Var of Program.Variables => Var.Name = UB_Name) then
         raise Preexisting with Name & Variables_String;
      end if;
      Index := Number;
      Program.Variables.Append
        (Variable'
           (Name        => UB_Name,
            Lower_Bound => Optional_Coeffs.None,
            Upper_Bound => Optional_Coeffs.None,
            Kind        => Continuous));
   end Add_Variable;

   procedure Set_Var_Name
     (Program : in out Linear_Program; Index : Positive; Name : String) is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      Program.Variables (Index).Name := To_UBString (Name);
   end Set_Var_Name;

   function Get_Var_Name
     (Program : Linear_Program; Index : Positive) return String is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      return To_String (Program.Variables (Index).Name);
   end Get_Var_Name;

   procedure Bound_Variable
     (Program                  : in out Linear_Program;
      Index                    : Positive;
      Lower_Bound, Upper_Bound : Maybe_Coeff := Optional_Coeffs.None) is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      if Optional_Coeffs.Is_Some (Lower_Bound) then
         Program.Variables (Index).Lower_Bound := Lower_Bound;
      end if;
      if Optional_Coeffs.Is_Some (Upper_Bound) then
         Program.Variables (Index).Upper_Bound := Upper_Bound;
      end if;
   end Bound_Variable;

   procedure Free_Variable
     (Program      : in out Linear_Program;
      Index        : Positive;
      Above, Below : Boolean := True) is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      if Above then
         Program.Variables (Index).Upper_Bound := Optional_Coeffs.None;
      end if;
      if Below then
         Program.Variables (Index).Lower_Bound := Optional_Coeffs.None;
      end if;
   end Free_Variable;

   procedure Make_Variable_Binary
     (Program : in out Linear_Program; Index : Positive) is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      Program.Variables (Index).Kind := Binary;
   end Make_Variable_Binary;

   procedure Make_Variable_Continuous
     (Program : in out Linear_Program; Index : Positive) is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      Program.Variables (Index).Kind := Continuous;
   end Make_Variable_Continuous;

   procedure Make_Variable_Integer
     (Program : in out Linear_Program; Index : Positive) is
   begin
      Verify_Index (Index, Program.Num_Vars, Variables_String);
      Program.Variables (Index).Kind := Integer;
   end Make_Variable_Integer;

   -----------------------------------------------------------------------

   function Num_Constraints (Program : Linear_Program) return Natural
   is (Natural (Program.Constraints.Length));

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Lower_Bounded_Constraint) is
   begin
      Program.Add_Constraint (To_Constraint (Constr));
   end Add_Constraint;

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Upper_Bounded_Constraint) is
   begin
      Program.Add_Constraint (To_Constraint (Constr));
   end Add_Constraint;

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Double_Bounded_Constraint) is
   begin
      Program.Add_Constraint (To_Constraint (Constr));
   end Add_Constraint;

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Constraint)
   is
      Number : constant Positive := Natural (Program.Constraints.Length) + 1;
   begin
      Program.Constraints.Append (Constr);
      Program.Constraints (Number).In_Use := True;
   end Add_Constraint;

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Constraint; Name : String)
   is
      Number  : constant Positive := Natural (Program.Constraints.Length) + 1;
      UB_Name : constant UBString := To_UBString (Name);
   begin
      if (for some Constr of Program.Constraints => Constr.Name = UB_Name) then
         raise Preexisting with Name & Constraints_String;
      end if;
      Program.Constraints.Append (Constr);
      Program.Constraints (Number).Name := UB_Name;
      Program.Constraints (Number).In_Use := True;
   end Add_Constraint;

   procedure Add_Constraint
     (Program : in out Linear_Program;
      Constr  : Constraint;
      Index   : out Positive)
   is
      Number : constant Positive := Natural (Program.Constraints.Length) + 1;
   begin
      Index := Number;
      Program.Constraints.Append (Constr);
      Program.Constraints (Number).In_Use := True;
   end Add_Constraint;

   procedure Add_Constraint
     (Program : in out Linear_Program;
      Constr  : Constraint;
      Name    : String;
      Index   : out Positive)
   is
      Number  : constant Positive := Natural (Program.Constraints.Length) + 1;
      UB_Name : constant UBString := To_UBString (Name);
   begin
      if (for some Constr of Program.Constraints => Constr.Name = UB_Name) then
         raise Preexisting with Name & Constraints_String;
      end if;
      Index := Number;
      Program.Constraints.Append (Constr);
      Program.Constraints (Number).Name := UB_Name;
      Program.Constraints (Number).In_Use := True;
   end Add_Constraint;

   procedure Set_Constraint
     (Program : in out Linear_Program; Index : Positive; Constr : Constraint)
   is
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      Set_Constraint
        (Program,
         Index,
         Constr.Coefficients,
         Constr.Lower_Bound,
         Constr.Upper_Bound);
   end Set_Constraint;

   procedure Set_Constraint
     (Program                  : in out Linear_Program;
      Index                    : Positive;
      Dense_Coefficients       : Expression'Class;
      Lower_Bound, Upper_Bound : Maybe_Coeff)
   is
      Ith : Positive;
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      for Cursor in Dense_Coefficients.Iterate loop
         Verify_Index
           (Floating_Coeff_Maps.Key (Cursor),
            Program.Num_Vars,
            Variables_String);
      end loop;
      for Cursor in Dense_Coefficients.Iterate loop
         Ith := Floating_Coeff_Maps.Key (Cursor);
         Program.Constraints (Index).Coefficients.Include
           (Ith, Dense_Coefficients (Ith));
         if Optional_Coeffs.Is_Some (Lower_Bound) then
            Program.Constraints (Index).Lower_Bound := Lower_Bound;
         end if;
         if Optional_Coeffs.Is_Some (Upper_Bound) then
            Program.Constraints (Index).Upper_Bound := Upper_Bound;
         end if;
      end loop;
   end Set_Constraint;

   function Get_Constraint_Name
     (Program : Linear_Program; Index : Positive) return String is
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      return To_String (Program.Constraints (Index).Name);
   end Get_Constraint_Name;

   procedure Set_Constraint_Name
     (Program : in out Linear_Program; Index : Positive; Name : String) is
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      Program.Constraints (Index).Name := To_UBString (Name);
   end Set_Constraint_Name;

   procedure Clear_Constraint
     (Program : in out Linear_Program; Index : Positive) is
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      Program.Constraints (Index).In_Use := False;
   end Clear_Constraint;

   procedure Reactivate_Constraint
     (Program : in out Linear_Program; Index : Positive) is
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      Program.Constraints (Index).In_Use := True;
   end Reactivate_Constraint;

   procedure Bound_Constraint
     (Program                  : in out Linear_Program;
      Index                    : Positive;
      Lower_Bound, Upper_Bound : Maybe_Coeff := Optional_Coeffs.None) is
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      if Optional_Coeffs.Is_Some (Lower_Bound) then
         Program.Constraints (Index).Lower_Bound := Lower_Bound;
      end if;
      if Optional_Coeffs.Is_Some (Upper_Bound) then
         Program.Constraints (Index).Upper_Bound := Upper_Bound;
      end if;
   end Bound_Constraint;

   procedure Free_Constraint
     (Program      : in out Linear_Program;
      Index        : Positive;
      Above, Below : Boolean := True) is
   begin
      Verify_Index (Index, Program.Num_Constraints, Constraints_String);
      if Above then
         Program.Constraints (Index).Upper_Bound := Optional_Coeffs.None;
      end if;
      if Below then
         Program.Constraints (Index).Lower_Bound := Optional_Coeffs.None;
      end if;
   end Free_Constraint;

   -----------------------------------------------------------------------

   function "*"
     (Coefficient : Floating_Coeff; Expr : Expression) return Expression
   is
      Result : Expression;
   begin
      for Ith in Expr.Iterate loop
         Result.Include
           (Floating_Coeff_Maps.Key (Ith), Coefficient * Expr (Ith));
      end loop;
      return Result;
   end "*";

   function "+" (Left, Right : Expression) return Expression is
      Result : Expression := Left;
      Ith    : Positive;
   begin
      for Cursor in Right.Iterate loop
         Ith := Floating_Coeff_Maps.Key (Cursor);
         if Result.Contains (Ith) then
            Result.Replace (Ith, Result (Ith) + Right (Ith));
         else
            Result.Insert (Ith, Right (Ith));
         end if;
      end loop;
      return Result;
   end "+";

   -----------------------------------------------------------------------

   function "+" (Left, Right : Variable_Reference) return Expression'Class is
      Result : Expression;
   begin
      Result.Insert (Left.Index, 1.0);
      Result.Insert (Right.Index, 1.0);
      return Expression'Class (Result);
   end "+";

   function "*"
     (Left : Floating_Coeff; Right : Variable_Reference)
      return Expression'Class
   is
      Result : Expression;
   begin
      Result.Insert (Right.Index, Left);
      return Expression'Class (Result);
   end "*";

   function "+"
     (Left : Expression; Right : Variable_Reference'Class)
      return Expression'Class
   is
      Result : Expression := Left;
   begin
      if Result.Contains (Right.Index) then
         Result.Replace
           (Right.Index, Result.Element (Right.Index) + Floating_Coeff (1.0));
      else
         Result.Include (Right.Index, 1.0);
      end if;
      return Result;
   end "+";

   -----------------------------------------------------------------------

   function "="
     (Scalar : Floating_Coeff; Expr : Expression)
      return Double_Bounded_Constraint
   is (Coefficients => Expr, Lower_Bound => Scalar, Upper_Bound => Scalar);

   function "="
     (Expr : Expression; Scalar : Floating_Coeff)
      return Double_Bounded_Constraint
   is (Coefficients => Expr, Lower_Bound => Scalar, Upper_Bound => Scalar);

   function "<="
     (Bound : Floating_Coeff; Expr : Expression)
      return Lower_Bounded_Constraint
   is (Coefficients => Expr, Lower_Bound => Bound);

   function "<="
     (Expr : Expression; Bound : Floating_Coeff)
      return Upper_Bounded_Constraint
   is (Coefficients => Expr, Upper_Bound => Bound);

   function ">="
     (Bound : Floating_Coeff; Expr : Expression)
      return Upper_Bounded_Constraint
   is (Coefficients => Expr, Upper_Bound => Bound);

   function ">="
     (Expr : Expression; Bound : Floating_Coeff)
      return Lower_Bounded_Constraint
   is (Coefficients => Expr, Lower_Bound => Bound);

   function "<="
     (Bound : Floating_Coeff; Constr : Upper_Bounded_Constraint)
      return Double_Bounded_Constraint
   is (Coefficients => Constr.Coefficients,
       Lower_Bound  => Bound,
       Upper_Bound  => Constr.Upper_Bound);

   function "<="
     (Constr : Lower_Bounded_Constraint; Bound : Floating_Coeff)
      return Double_Bounded_Constraint
   is (Coefficients => Constr.Coefficients,
       Upper_Bound  => Bound,
       Lower_Bound  => Constr.Lower_Bound);

   function ">="
     (Constr : Upper_Bounded_Constraint; Bound : Floating_Coeff)
      return Double_Bounded_Constraint
   is (Coefficients => Constr.Coefficients,
       Lower_Bound  => Bound,
       Upper_Bound  => Constr.Upper_Bound);

   function ">="
     (Bound : Floating_Coeff; Constr : Lower_Bounded_Constraint)
      return Double_Bounded_Constraint
   is (Coefficients => Constr.Coefficients,
       Upper_Bound  => Bound,
       Lower_Bound  => Constr.Lower_Bound);

   -----------------------------------------------------------------------

   function To_Constraint
     (Expr : Expression; Name : String := "unknown") return Constraint
   is (Name         => To_UBString (Name),
       Coefficients => Expr,
       Lower_Bound  => Optional_Coeffs.None,
       Upper_Bound  => Optional_Coeffs.None,
       In_Use       => False);

   function To_Constraint
     (Constr : Lower_Bounded_Constraint; Name : String := "unknown")
      return Constraint
   is (Name         => To_UBString (Name),
       Coefficients => Constr.Coefficients,
       Lower_Bound  => Optional_Coeffs.New_Some (Constr.Lower_Bound),
       Upper_Bound  => Optional_Coeffs.None,
       In_Use       => False);

   function To_Constraint
     (Constr : Upper_Bounded_Constraint; Name : String := "unknown")
      return Constraint
   is (Name         => To_UBString (Name),
       Coefficients => Constr.Coefficients,
       Lower_Bound  => Optional_Coeffs.None,
       Upper_Bound  => Optional_Coeffs.New_Some (Constr.Upper_Bound),
       In_Use       => False);

   function To_Constraint
     (Constr : Double_Bounded_Constraint; Name : String := "unknown")
      return Constraint
   is (Name         => To_UBString (Name),
       Coefficients => Constr.Coefficients,
       Lower_Bound  => Optional_Coeffs.New_Some (Constr.Lower_Bound),
       Upper_Bound  => Optional_Coeffs.New_Some (Constr.Upper_Bound),
       In_Use       => False);

   -----------------------------------------------------------------------

   procedure Set_Coefficient
     (Program                 : in out Linear_Program;
      Constr_Index, Var_Index : Positive;
      Value                   : Floating_Coeff) is
   begin
      Verify_Index (Constr_Index, Program.Num_Constraints, Constraints_String);
      Verify_Index (Var_Index, Program.Num_Vars, Variables_String);
      Program.Constraints (Constr_Index).Coefficients.Include
        (Var_Index, Value);
   end Set_Coefficient;

   procedure Set_Coefficients
     (Program                     : in out Linear_Program;
      Constr_Indices, Var_Indices : List_Of_Indices;
      Values                      : List_Of_Coeffs) is
   begin
      for Row of Constr_Indices loop
         Verify_Index (Row, Program.Num_Constraints, Constraints_String);
      end loop;
      for Col of Var_Indices loop
         Verify_Index (Col, Program.Num_Vars, Variables_String);
      end loop;
      if Constr_Indices'Length /= Var_Indices'Length
        or else Constr_Indices'Length /= Values'Length
      then
         raise Inconsistent_Lengths
           with
             "rows:"
             & Natural'Image (Constr_Indices'Length)
             & " columns:"
             & Natural'Image (Var_Indices'Length)
             & " values:"
             & Natural'Image (Values'Length)
             & " must be equal";
      end if;
      for Ith in Constr_Indices'Range loop
         Program.Constraints (Constr_Indices (Ith)).Coefficients.Include
           (Var_Indices (Ith), Values (Ith));
      end loop;
   end Set_Coefficients;

end Ada_LP;
