
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

-- with GAIA_Support; use GAIA_Support;
with Tasking; use Tasking;

package body Experiment is

   function "=" (L, R : String) return Boolean is
   begin
      return R = L;
   end "=";

   function "=" (L, R : Dict) return Boolean is
   begin
      return R = L;
   end "=";

   --  Assumed to be provided elsewhere
   --  (equivalent of the async evaluate_gaia_single)
   --  function Evaluate_Gaia_Single (Problem : Problem_Record;
   --    Model   : Unbounded_String) return Result_Record is abstract;

   --  Equivalent of: async def
   --  run_experiment(problems, models) -> dict[str, list]
   --  procedure Run_Experiment (Problems : Dict_Vectors.Vector;
   procedure Run_Experiment (Problems : Problem_Vectors.Vector;
    Models : Model_Vectors.Vector; Results : out Results_Maps.Map) is
      Total : constant Natural :=
         Natural (Problems.Length) * Natural (Models.Length);

      --   Each task plays the role of one coroutine
      --  (evaluate_gaia_single call)
      --  task type Eval_Task is
      --       entry Start (P : Problem_Record; M : Unbounded_String);
      --       entry Get (R : out Result_Record);
      --  end Eval_Task;

      --  task body Eval_Task is
      --    Cur_P : Problem_Record;
      --    Cur_M : Unbounded_String;
      --    Res   : Result_Record;
      --  begin
      --    accept Start (P : Problem_Record; M : Unbounded_String) do
      --       Cur_P := P;
      --       Cur_M := M;
      --    end Start;

      --    Res := Evaluate_Gaia_Single (Cur_P, Cur_M);

      --    accept Get (R : out Result_Record) do
      --       R := Res;
      --    end Get;

      --  end Eval_Task;

      Jobs        : array (1 .. Total) of Eval_Task;
      All_Results : array (1 .. Total) of Result_Record;
      Idx         : Natural := 0;
   begin
      --  Launch all tasks (problem outer loop, model inner loop)
      for P_Index in Problems.First_Index .. Problems.Last_Index loop
         for M_Index in Models.First_Index .. Models.Last_Index loop
            Idx := Idx + 1;
            Jobs (Idx).Start (Problems (P_Index),
                     To_Unbounded_String (Models (M_Index)));
         end loop;
      end loop;

      --  Collect all results (equivalent of tqdm_asyncio.gather)
      for K in 1 .. Total loop
         Jobs (K).Get (All_Results (K));
      end loop;

      --  Initialize result map: one empty list per model
      Results.Clear;
      for M_Index in Models.First_Index .. Models.Last_Index loop
         Results.Insert (Models (M_Index), Result_Vectors.Empty_Vector);
         --  Results.Insert (Models (M_Index), Dict_Vectors.Empty_Vector);
         --  Results.Insert (Models (M_Index), Result_Vectors.Empty_Vector);
      end loop;

      --  Group results by model
      for K in 1 .. Total loop
         declare
            Key : constant String := To_String (All_Results (K).Model);
            --  Result : Dict_Vectors.Vector := Results.Element (Key);
            Result : Result_Vectors.Vector := Results.Element (Key);
            V      : Result_Vectors.Vector := Result;
         begin
            V.Append (All_Results (K));
            Results.Replace (Key, V);
         end;
      end loop;

   end Run_Experiment;

end Experiment;
