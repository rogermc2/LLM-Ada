
--  From Build_AI_Agent_From_Scratch Listing 2.10 Loading GAIA level-1 problems
with Ada.Text_IO; use Ada.Text_IO;

with HF_Datasets;
with Setup; use Setup;

procedure Load_Problems is
   Level1_Problems : HF_Datasets.Dataset;
      Level1_Count  : Natural;
begin
   Put_Line ("Load_Problems starting.");
   Setup_Environment;
<<<<<<< Updated upstream:converted_from_python/chapter_2_ada/load_gaia_level_1_problems/src/load_problems.adb
-- "gaia-benchmark/GAIA", "2023_level1",split="validation"
||||||| Stash base:converted_from_python/chapter_2_ada/gaia/load_gaia_level_1_problems/src/load_problems.adb

=======
   Put_Line ("Load_Problems Setup_Environment done.");

>>>>>>> Stashed changes:converted_from_python/chapter_2_ada/gaia/load_gaia_level_1_problems/src/load_problems.adb
   Level1_Problems :=
      HF_Datasets.Load_Dataset ("gaia-benchmark/GAIA", "2023_level1",
         Split=>"validation");
      Level1_Count := Natural (Level1_Problems.Rows.Length);
   Put_Line ("Number of Level 1 problems: " & Integer'Image (Level1_Count));

end Load_Problems;
