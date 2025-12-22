generic
package Ada_LP.Abstract_Solvers is

   type Abstract_Solver is interface;
   --  Use Glpk for the glpk solver -- widely used, long history, very fast --
   --  and Toy for a custom Ada solver that is best meant for demonstration

   type Solution_Variant is (Optimal, Suboptimal, None, Failure);
   --  how well the solver did its job
   --  @value Optimal an optimal feasible solution to the linear program
   --  @value Suboptimal a feasible solution, but not an optimal one
   --  @value None no feasible solution exists
   --  @value Failure the solver encountered an internal error
   --    and cannot recover

   type Solution_Status (State : Solution_Variant := None) is record
      case State is
         when Optimal =>
            null;

         when others =>
            Message : UBString;
      end case;
   end record;

   procedure Solve
     (Solver  : in out Abstract_Solver;
      Program : Linear_Program'Class;
      Result  : out Solution_Status)
   is abstract;
   --  @param Result check this upon return, as the solver may terminate:
   --     - with a suboptimal value,
   --     - after having determined that there is no solution, or even
   --     - in a failed state

   Snark : exception;
   --  a snarky exception: you did something you shouldn't have,
   --  and you should have known better!

   function Current_Solution (Solver : Abstract_Solver) return Floating_Coeff
   is abstract;
   --  @return the most recent solution to the objective function
   --  @exception Snark if the program is not yet solved

   function Current_Vertex_At
     (Solver : Abstract_Solver; Index : Positive) return Floating_Coeff
   is abstract;
   --  @return a value of the indexed variable
   --  that corresponds to a vertex of the program's current solution
   --  @exception Snark if the program is not yet solved
   --  @exception Invalid_Index if you try to index a variable
   --     beyond the number already added


private

end Ada_LP.Abstract_Solvers;
