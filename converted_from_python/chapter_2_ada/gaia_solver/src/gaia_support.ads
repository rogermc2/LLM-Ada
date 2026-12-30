
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with GNATCOLL.JSON; use GNATCOLL.JSON;

with Gaia_Types; use Gaia_Types;

package GAIA_Support is
   
   function Evaluate_Gaia_Single (Problem : Problem_Record;
         Model   : Unbounded_String) return Result_Record;
   function Get_Provider (Model : Unbounded_String) return Unbounded_String;
   function Read_File (Path : String) return String;
   procedure Write_File (Path : String; Content : String);

end GAIA_Support;