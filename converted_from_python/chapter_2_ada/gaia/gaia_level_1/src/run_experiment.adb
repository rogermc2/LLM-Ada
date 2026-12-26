
with Ada.Text_IO; use Ada.Text_IO;

with Gaia_Types; use Gaia_Types;
with Experiment; use Experiment;

procedure Run_Experiment is
   --  Problems : Dict_Vectors.Vector;
   Problems : Problem_Vectors.Vector;
   Models   : Model_Vectors.Vector;
   Results  : Results_Maps.Map;

begin
   Put_Line ("Run_Experiment starting.");
   Run_Experiment (Problems, Models, Results);
   Put_Line ("Run_Experiment finished.");

end Run_Experiment;