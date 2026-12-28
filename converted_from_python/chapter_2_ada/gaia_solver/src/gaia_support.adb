
package body GAIA_Support is

   function Evaluate_Gaia_Single (Problem : Problem_Record;
         Model   : Unbounded_String) return Result_Record is
      Result : Result_Record;
   begin
      return Result;

   end Evaluate_Gaia_Single;


   function Get_Provider (Model : Unbounded_String) return Unbounded_String is
   begin
      return To_Unbounded_String ("Get_Provider not yet coded");
   end Get_Provider;

end GAIA_Support;