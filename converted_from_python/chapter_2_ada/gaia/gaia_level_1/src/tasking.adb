
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package body Tasking is

   procedure Run_Tasks  (Problems : Problem_Vectors.Vector;
                         Models   : Model_Vectors.Vector) is

      Total : constant Natural :=
         Natural (Problems.Length) * Natural (Models.Length);
      Jobs  : array (1 .. Total) of Eval_Task;
      Idx   : Natural := 0;
   begin
    --  Each task plays the role of one coroutine (evaluate_gaia_single call)
      task type Eval_Task is
            entry Start (P : Problem_Record; M : Unbounded_String);
            entry Get (R : out Result_Record);
      end Eval_Task;

      task body Eval_Task is
         Cur_P : Problem_Record;
         Cur_M : Unbounded_String;
         Res   : Result_Record;
      begin
         accept Start (P : Problem_Record; M : Unbounded_String) do
            Cur_P := P;
            Cur_M := M;
         end Start;

         Res := Evaluate_Gaia_Single (Cur_P, Cur_M);

         accept Get (R : out Result_Record) do
            R := Res;
         end Get;

      end Eval_Task;
       --  Launch all tasks (problem outer loop, model inner loop)
      for P_Index in Problems.First_Index .. Problems.Last_Index loop
         for M_Index in Models.First_Index .. Models.Last_Index loop
            Idx := Idx + 1;
            Jobs (Idx).Start (Problems (P_Index),
                To_Unbounded_String (Models (M_Index)));
         end loop;
      end loop;

   end Run_Iasks;

end Tasking;