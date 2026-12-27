
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Gaia_Types; use Gaia_Types;
with Experiment; use Experiment;

package Tasking is

   task type Eval_Task is
      entry Start (P : Problem_Record; M : Unbounded_String);
      entry Get (R : out Result_Record);
   end Eval_Task;

   procedure Run_Tasks  (Problems : Problem_Vectors.Vector;
                         Models   : Model_Vectors.Vector);
end Tasking;