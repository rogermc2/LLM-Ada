
with Ada.Strings.Fixed; use Ada.Strings.Fixed;
with Ada.Strings.Maps.Constants; use Ada.Strings.Maps.Constants;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

package body GAIA_Support is

   function Evaluate_Gaia_Single (Problem : Problem_Record;
         Model   : Unbounded_String) return Result_Record is
      Result : Result_Record;
   begin
      return Result;

   end Evaluate_Gaia_Single;

   function Get_Provider (Model : Unbounded_String) return Unbounded_String is
      Pos : constant Natural :=
         Index (Source => To_String (Model), Set => Letter_Set);
   begin
      if Unbounded_Slice (Model, Pos, Pos + 9) = "anthropic/" then
         return To_Unbounded_String ("anthropic");
      else
         return To_Unbounded_String ("openai");
      end if;

   end Get_Provider;

end GAIA_Support;