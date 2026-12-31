
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Gaia_Types; use Gaia_Types;

package GAIA_Support is

   function Evaluate_Gaia_Single (Problem : Problem_Record;
         Model   : Unbounded_String) return Result_Record;

end GAIA_Support;