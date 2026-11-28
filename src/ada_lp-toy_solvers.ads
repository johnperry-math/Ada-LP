with Ada_LP.Abstract_Solvers;

generic
package Ada_LP.Toy_Solvers is

   package Solvers is new Ada_LP.Abstract_Solvers;
   subtype Solution_Status is Solvers.Solution_Status;
   subtype Abstract_Solver is Solvers.Abstract_Solver;

   type Simplex_Solver is new Abstract_Solver with private;

   Malformed_Program : exception;

   overriding
   procedure Solve
     (Solver  : in out Simplex_Solver;
      Program : Linear_Program'Class;
      Result  : out Solution_Status);

   overriding
   function Current_Solution (Solver : Simplex_Solver) return Floating_Coeff;

   overriding
   function Current_Vertex_At
     (Solver : Simplex_Solver; Index : Positive) return Floating_Coeff;

private

   type Simplex_Solver is new Abstract_Solver with record
      null;
   end record;

end Ada_LP.Toy_Solvers;
