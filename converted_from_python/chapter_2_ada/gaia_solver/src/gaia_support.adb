
package body GAIA_Support is

   function Evaluate_Gaia_Single (Problem : Problem_Record;
         Model   : Unbounded_String) return Result_Record is
      Result : Result_Record;
   begin
      return Result;

   end Evaluate_Gaia_Single;

   function Get_Provider (Model : Unbounded_String) return Unbounded_String is
   begin
      if Unbounded_Slice (Model, 1, 10) = "anthropic/" then
         return To_Unbounded_String ("anthropic");
      else
         return To_Unbounded_String ("openai");
      end if;

   end Get_Provider;

end GAIA_Support;