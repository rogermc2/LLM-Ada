
--  From Build_AI_Agent_From_Scratch Listing 2.10 Loading GAIA level-1 problems
with Ada.Text_IO; use Ada.Text_IO;

with Gaia_Types; use Gaia_Types;
with HF_Datasets;

procedure Load_Problems is
   Level1_Problems : constant HF_Datasets.Dataset :=
      HF_Datasets.Load_Dataset ("gaia-benchmark/GAIA", "2023_level1",
         Split => "validation");
      Level1_Count  : Natural := Natural (Level1_Problems.Rows.Length);
begin
   Put_Line ("Load_Problems starting.");
   Put_Line ("Number of Level 1 problems: " & Integer'Image (Level1_Count));

end Load_Problems;
