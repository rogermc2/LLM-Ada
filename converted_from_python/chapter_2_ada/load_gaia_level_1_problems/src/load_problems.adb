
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
-- "gaia-benchmark/GAIA", "2023_level1",split="validation"
   Level1_Problems :=
      HF_Datasets.Load_Dataset ("gaia-benchmark/GAIA", "2023_level1",
         Split=>"validation");
      Level1_Count := Natural (Level1_Problems.Rows.Length);
   Put_Line ("Number of Level 1 problems: " & Integer'Image (Level1_Count));

end Load_Problems;
