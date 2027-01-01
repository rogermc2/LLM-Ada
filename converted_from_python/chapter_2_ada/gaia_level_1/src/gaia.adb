--  From Build_AI_Agent_From_Scratch 
--  Listing 2.10 Loading GAIA level-1 problems,
--  Listing 2.11 Pydantic model for GAIA responses and
--  Listing 2.12 Provider-specific rate limiting.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded;  use Ada.Strings.Unbounded;
with Ada.Integer_Text_IO;

with Common; use Common;
with Gaia_Types; use Gaia_Types;
with HF_Datasets;

package body Gaia is

   --  PROVIDER_SEMAPHORES
   Openai_Semaphore    : Semaphore (30);
   Anthropic_Semaphore : Semaphore (10);

   procedure Gaia_Translation is
      Level1_Problems : constant HF_Datasets.Dataset :=
      HF_Datasets.Load_Dataset ("gaia-benchmark/GAIA", "2023_level1",
         Split=>"validation");
      Level1_Count    : Natural := Level1_Problems.Rows.Length;
      Sample          : Gaia_Output;
   begin
      --  Note: load_dataset ("gaia-benchmark/GAIA", ...)
      --  from  Hugging Face has no direct Ada equivalent.
      --  The dataset must be loaded from an external source
      --  (e.g., a CSV/JSON file) and its length computed accordingly.

      Put ("Number of Level 1 problems: ");
      Ada.Integer_Text_IO.Put (Level1_Count, Width => 0);
      New_Line;

      Put_Line (Get_Provider ("anthropic/claude-3-opus"));
      Put_Line (Get_Provider ("openai/gpt-4o"));
      
end Gaia_Translation;

end Gaia;