
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Gaia_Types is

   type Request_Config is record
      Endpoint : Unbounded_String;
      API_Key  : Unbounded_String;
      Model    : Unbounded_String;
      Prompt   : Unbounded_String;
   end record;

   --  Equivalent of the pydantic BaseModel GaiaOutput
   type Gaia_Output is record
      Is_Solvable : Boolean := False;
      Unsolvable_Reason : Unbounded_String := Null_Unbounded_String;
      Final_Answer : Unbounded_String := Null_Unbounded_String;
   end record;

   --  Mirrors the Python dict[str, ...] problem entries
   type Problem_Record is record
      Question : Unbounded_String;
   end record;

   package Problem_Vectors is new Ada.Containers.Vectors
      (Index_Type => Natural, Element_Type => Problem_Record);

   --  Mirrors the Python dict returned by evaluate_gaia_single
   type Result_Record is record
      Model  : Unbounded_String;
      Answer : Unbounded_String;
   end record;

   package Result_Vectors is new Ada.Containers.Vectors
      (Index_Type => Natural, Element_Type => Result_Record);

end Gaia_Types;