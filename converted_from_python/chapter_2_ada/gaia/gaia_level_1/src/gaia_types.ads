
package Gaia_Types is

   --  Equivalent of the pydantic BaseModel GaiaOutput
   type Gaia_Output is record
      Is_Solvable : Boolean := False;
      Unsolvable_Reason : Unbounded_String := Null_Unbounded_String;
      Final_Answer : Unbounded_String := Null_Unbounded_String;
   end record;

end Gaia_Types;