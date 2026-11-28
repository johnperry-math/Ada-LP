pragma Ada_2022;

--  standard library dependencies
with Ada.Containers.Hashed_Maps;
with Ada.Containers.Vectors;
with Ada.Finalization;
with Ada.Strings.Unbounded;

--  external dependencies
with Functional.Option;

-----------------------------------------------------------------------

--  @summary
--  Linear programming solvers and utilities for, and sometimes in, Ada.
--
--  @details
--  This package provides types and routines
--  to describe and solve linear programs.

generic
   type Floating_Coeff is digits <>;
   --  preferably Float or a subrange
   with
     function "+" (Left, Right : Floating_Coeff) return Floating_Coeff is <>;
   with
     function "*" (Left, Right : Floating_Coeff) return Floating_Coeff is <>;
package Ada_LP is

   -----------------------------------------------------------------------

   subtype Controlled is Ada.Finalization.Controlled;
   subtype UBString is Ada.Strings.Unbounded.Unbounded_String;

   use all type UBString;
   function To_UBString (Value : String) return UBString
   renames Ada.Strings.Unbounded.To_Unbounded_String;

   function To_String (Value : UBString) return String
   renames Ada.Strings.Unbounded.To_String;

   package Optional_Coeffs is new Functional.Option (T => Floating_Coeff);
   subtype Maybe_Coeff is Optional_Coeffs.Option;
   function Some_Coeff (Value : Floating_Coeff) return Maybe_Coeff
   renames Optional_Coeffs.New_Some;

   -----------------------------------------------------------------------

   type Problem_Direction is (Minimization, Maximization);
   --  whether you want to miminize or maximize the objective function

   type Expression is tagged private;
   --  a linear expression; e.g., 2x + 4y -z

   function "*"
     (Coefficient : Floating_Coeff; Expr : Expression) return Expression;
   --  @return the scalar multiple of Expr

   function "+" (Left, Right : Expression) return Expression;
   --  @return the sum of Left and Right

   -----------------------------------------------------------------------

   type Variable_Type is (Binary, Continuous, Integer);

   type Lower_Bounded_Constraint is private;
   --  an Expression with lower bounds

   type Upper_Bounded_Constraint is private;
   --  an Expression with upper bounds

   type Double_Bounded_Constraint is private;
   --  an Expression with lower and upper bounds

   type Constraint is private;
   --  an Expression with lower and upper bounds, as well as a name,
   --  ready to be added to a linear program

   type Linear_Program;

   type Variable_Reference (Program : access Linear_Program) is tagged private
   with Implicit_Dereference => Program;
   --  a reference to a variable in a linear program

   function Name (Variable : Variable_Reference) return String;

   function Lower_Bound (Variable : Variable_Reference) return Maybe_Coeff;

   function Upper_Bound (Variable : Variable_Reference) return Maybe_Coeff;

   function Kind (Variable : Variable_Reference) return Variable_Type;

   function Index (Variable : Variable_Reference) return Positive;
   --  you are strongly discouraged from using this for anything other than
   --  diagnostic purposes

   procedure Set_Kind (Self : Variable_Reference; Kind : Variable_Type);

   procedure Set_Bounds
     (Self         : Variable_Reference;
      Lower, Upper : Maybe_Coeff := Optional_Coeffs.None);

   procedure Free_Bounds
     (Self : Variable_Reference; Lower, Upper : Boolean := True);

   function "+" (Left, Right : Variable_Reference) return Expression'Class;

   function "+"
     (Left : Expression; Right : Variable_Reference'Class)
      return Expression'Class;

   function "*"
     (Left : Floating_Coeff; Right : Variable_Reference)
      return Expression'Class;

   function Variable_Expression
     (Program : aliased in out Linear_Program; Index : Positive)
      return Variable_Reference;
   --  @exception Invalid_Index if you haven't added this many variables yet

   -----------------------------------------------------------------------

   type Linear_Program is new Ada.Finalization.Controlled with private
   with Variable_Indexing => Variable_Expression;
   --  a linear program with the indicated number of variables and constraints.
   --  for a problem like
   --      Minimize x + y + z, subject to
   --      x + y + z <= 4
   --      x +     z >= 2
   --      x, y, z >= 0
   --  use Num_Vars = 3 and Num_Constraints = 2.
   --  (the nonnegativity constraints are typically specified separately.)
   --

   overriding
   procedure Initialize (Program : in out Linear_Program);
   --  initializes a new linear program, or resets an existing one.
   --  the default direciton is minimization.
   --  sets up default variable names as x_1, x_2, etc.
   --  and default Expr names as y_1, y_2, etc.
   --  initially there are no constraints, no variables, no objective function.
   --  see also Clear, but this does a bit more.

   procedure Set_Name (Program : in out Linear_Program; Name : String);
   --  you can specify a name for the linear program.
   --  this has no effect on how the problem is solved.

   function Get_Name (Program : Linear_Program) return String;

   procedure Set_Direction
     (Program : in out Linear_Program; Direction : Problem_Direction);
   --  specifies whether the program seeks to minimize or maximize
   --  the objective function.

   procedure Clear_Objective (Program : in out Linear_Program);
   --  sets objective coefficients to 0

   Invalid_Index : exception;
   --  raised whenever a client attempts to reference
   --  an invalid variable or constraint

   -----------------------------------------------------------------------

   function Num_Vars (Program : Linear_Program) return Natural;

   Preexisting : exception;

   procedure Add_Variable (Program : in out Linear_Program);
   --  use this when you don't care about the index of your new variable;
   --  e.g., you are keeping track of this yourself

   procedure Add_Variable
     (Program : in out Linear_Program; Index : out Positive);
   --  @param Index references the new variable in the Program

   procedure Add_Variable
     (Program : in out Linear_Program; Name : String; Index : out Positive);
   --  @param Index references the new variable in the Program
   --  @exception Preexisting if the variable name already exists

   procedure Set_Var_Name
     (Program : in out Linear_Program; Index : Positive; Name : String);
   --  you can specify a name for the indicated variable.
   --  this has no effect on how the problem is solved.

   function Get_Var_Name
     (Program : Linear_Program; Index : Positive) return String;
   --  @exception Invalid_Index if you haven't added this many variables yet

   procedure Bound_Variable
     (Program                  : in out Linear_Program;
      Index                    : Positive;
      Lower_Bound, Upper_Bound : Maybe_Coeff := Optional_Coeffs.None);
   --  sets bounds on the indexed variable;
   --  a value of None indicates that the variable is unbounded
   --  in that direction
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added

   procedure Free_Variable
     (Program      : in out Linear_Program;
      Index        : Positive;
      Above, Below : Boolean := True);
   --  clears lower and/or upper bounds on the indicated variable;
   --  the default is to free both bounds;
   --  it is possible to free neither, though that would be strange
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added

   procedure Make_Variable_Binary
     (Program : in out Linear_Program; Index : Positive);
   --  the MILP solver will treat the indexed variable as binary: that is,
   --  it will only assume the values 0 or 1
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added

   procedure Make_Variable_Continuous
     (Program : in out Linear_Program; Index : Positive);
   --  the MILP solver will treat the indexed variable as continuous;
   --  that is, it need not have an integer solution
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added

   procedure Make_Variable_Integer
     (Program : in out Linear_Program; Index : Positive);
   --  the MILP solver will treat the indexed variable as integer
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added

   -----------------------------------------------------------------------

   function Num_Constraints (Program : Linear_Program) return Natural;

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Lower_Bounded_Constraint);
   --  use this when you don't care about the index of your new constraint;
   --  e.g., you are keeping track of this yourself

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Upper_Bounded_Constraint);
   --  use this when you don't care about the index of your new constraint;
   --  e.g., you are keeping track of this yourself

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Double_Bounded_Constraint);
   --  use this when you don't care about the index of your new constraint;
   --  e.g., you are keeping track of this yourself

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Constraint);
   --  use this when you don't care about the index of your new constraint;
   --  e.g., you are keeping track of this yourself

   procedure Add_Constraint
     (Program : in out Linear_Program; Constr : Constraint; Name : String);
   --  @exception Preexisting if the constraint name already exists

   procedure Add_Constraint
     (Program : in out Linear_Program;
      Constr  : Constraint;
      Index   : out Positive);
   --  @param Index references the new constraint in the Program

   procedure Add_Constraint
     (Program : in out Linear_Program;
      Constr  : Constraint;
      Name    : String;
      Index   : out Positive);
   --  @param Index references the new constraint in the Program
   --  @exception Preexisting if the constraint name already exists

   procedure Set_Constraint_Name
     (Program : in out Linear_Program; Index : Positive; Name : String);
   --  you can specify a name for the indicated Expr.
   --  this has no effect on how the problem is solved.

   procedure Set_Constraint
     (Program : in out Linear_Program; Index : Positive; Constr : Constraint);
   --  overwrites any existing Expr
   --  @exception Invalid_Index if you haven't added this many variables yet

   procedure Set_Constraint
     (Program                  : in out Linear_Program;
      Index                    : Positive;
      Dense_Coefficients       : Expression'Class;
      Lower_Bound, Upper_Bound : Maybe_Coeff);
   --  overwrites any existing Expr
   --  @exception Invalid_Index if you haven't added this many variables yet

   function Get_Constraint_Name
     (Program : Linear_Program; Index : Positive) return String;
   --  @exception Invalid_Index if you haven't added this many variables yet

   procedure Clear (Program : in out Linear_Program);
   --  clears constraints (including bounds) and objects

   procedure Clear_Constraint
     (Program : in out Linear_Program; Index : Positive);
   --  also clears out the cosntraint's bounds
   --  @exception Invalid_Index if you haven't added this many variables yet

   procedure Reactivate_Constraint
     (Program : in out Linear_Program; Index : Positive);
   --  @exception Invalid_Index if you haven't added this many variables yet

   -----------------------------------------------------------------------

   function "="
     (Scalar : Floating_Coeff; Expr : Expression)
      return Double_Bounded_Constraint;

   function "="
     (Expr : Expression; Scalar : Floating_Coeff)
      return Double_Bounded_Constraint;

   function "<="
     (Bound : Floating_Coeff; Expr : Expression)
      return Lower_Bounded_Constraint;

   function "<="
     (Expr : Expression; Bound : Floating_Coeff)
      return Upper_Bounded_Constraint;

   function ">="
     (Bound : Floating_Coeff; Expr : Expression)
      return Upper_Bounded_Constraint;

   function ">="
     (Expr : Expression; Bound : Floating_Coeff)
      return Lower_Bounded_Constraint;

   -----------------------------------------------------------------------

   function "<="
     (Bound : Floating_Coeff; Constr : Upper_Bounded_Constraint)
      return Double_Bounded_Constraint;

   function "<="
     (Constr : Lower_Bounded_Constraint; Bound : Floating_Coeff)
      return Double_Bounded_Constraint;

   function ">="
     (Constr : Upper_Bounded_Constraint; Bound : Floating_Coeff)
      return Double_Bounded_Constraint;

   function ">="
     (Bound : Floating_Coeff; Constr : Lower_Bounded_Constraint)
      return Double_Bounded_Constraint;

   -----------------------------------------------------------------------

   function To_Constraint
     (Expr : Expression; Name : String := "unknown") return Constraint;

   function To_Constraint
     (Constr : Lower_Bounded_Constraint; Name : String := "unknown")
      return Constraint;

   function To_Constraint
     (Constr : Upper_Bounded_Constraint; Name : String := "unknown")
      return Constraint;

   function To_Constraint
     (Constr : Double_Bounded_Constraint; Name : String := "unknown")
      return Constraint;

   -----------------------------------------------------------------------

   procedure Set_Coefficient
     (Program                 : in out Linear_Program;
      Constr_Index, Var_Index : Positive;
      Value                   : Floating_Coeff);
   --  overwrites any existing coefficient
   --  @exception Invalid_Index if you try to index a constraint or a variable
   --     beyond the number already added

   type List_Of_Indices is array (Positive range <>) of Positive;

   type List_Of_Coeffs is array (Positive range <>) of Floating_Coeff;

   Inconsistent_Lengths : exception;
   --  used when data fed to Set_Coefficients does not line up

   procedure Set_Coefficients
     (Program                     : in out Linear_Program;
      Constr_Indices, Var_Indices : List_Of_Indices;
      Values                      : List_Of_Coeffs);
   --  overwrites any existing coefficients;
   --  the idea is that for any given Index, Values (index) is the entry
   --  to place in Constr_Indices (Index) and Var_Indices (Index)
   --  @exception Invalid_Index if you try to index a constraint or a variable
   --     beyond the number already added

   procedure Bound_Constraint
     (Program                  : in out Linear_Program;
      Index                    : Positive;
      Lower_Bound, Upper_Bound : Maybe_Coeff := Optional_Coeffs.None);
   --  sets bounds on the indexed constraint;
   --  a value of None indicates that the constraint is unbounded
   --  in thata direction
   --  @exception Invalid_Index if you try to index a constraint
   --     beyond the number already added

   procedure Free_Constraint
     (Program      : in out Linear_Program;
      Index        : Positive;
      Above, Below : Boolean := True);
   --  clears lower and/or upper bounds on the indexed constraint;
   --  the default is to free both bounds;
   --  it is possible to free neither, though that would be strange
   --  @exception Invalid_Index if you try to index a constraint
   --     beyond the number already added

   -----------------------------------------------------------------------

   procedure Set_Objective
     (Program : in out Linear_Program; Dense_Coeffs : List_Of_Coeffs);
   --  dense vector of coefficients
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added

   procedure Set_Objective
     (Program       : in out Linear_Program;
      Indices       : List_Of_Indices;
      Sparse_Coeffs : List_Of_Coeffs);
   --  sparse vector of indexed coefficients
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added

   -----------------------------------------------------------------------

private

   -----------------------------------------------------------------------

   function Hash (Value : Positive) return Ada.Containers.Hash_Type
   is (Ada.Containers.Hash_Type (Value));

   package Floating_Coeff_Maps is new
     Ada.Containers.Hashed_Maps
       (Key_Type        => Positive,
        Element_Type    => Floating_Coeff,
        Equivalent_Keys => "=",
        Hash            => Hash);
   type Expression is new Floating_Coeff_Maps.Map with null record;

   -----------------------------------------------------------------------

   type Variable is record
      Name                     : UBString;
      Lower_Bound, Upper_Bound : Maybe_Coeff;
      Kind                     : Variable_Type;
   end record;

   package Variable_Vectors is new
     Ada.Containers.Vectors (Index_Type => Positive, Element_Type => Variable);
   subtype List_Of_Variables is Variable_Vectors.Vector;

   type Linear_Program_Access is access all Linear_Program;

   type Variable_Reference (Program : access Linear_Program) is tagged record
      Index : Positive;
   end record;

   -----------------------------------------------------------------------

   type Constraint is record
      Name                     : UBString;
      Coefficients             : Expression;
      Lower_Bound, Upper_Bound : Maybe_Coeff;
      In_Use                   : Boolean;
   end record;

   type Unbounded_Constraint is record
      Coefficients : Expression;
   end record;

   type Lower_Bounded_Constraint is record
      Coefficients : Expression;
      Lower_Bound  : Floating_Coeff;
   end record;

   type Upper_Bounded_Constraint is record
      Coefficients : Expression;
      Upper_Bound  : Floating_Coeff;
   end record;

   type Double_Bounded_Constraint is record
      Coefficients             : Expression;
      Lower_Bound, Upper_Bound : Floating_Coeff;
   end record;

   -----------------------------------------------------------------------

   package Constraint_Vectors is new
     Ada.Containers.Vectors
       (Index_Type   => Positive,
        Element_Type => Constraint);
   subtype List_Of_Constraints is Constraint_Vectors.Vector;

   type Linear_Program is new Ada.Finalization.Controlled with record
      Direction    : Problem_Direction;
      Problem_Name : UBString;
      Variables    : List_Of_Variables;
      Constraints  : List_Of_Constraints;
      Objective    : Expression;
   end record;

end Ada_LP;
