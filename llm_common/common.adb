
with Ada.Streams; use Ada.Streams;

package body Common is

   protected body Semaphore is
      entry Acquire when Count > 0 is
      begin
         Count := Count - 1;
      end Acquire;

      procedure Release is
      begin
         Count := Count + 1;
      end Release;
   end Semaphore;

   function Get_Provider (Model : String) return String is
      Prefix : constant String := "anthropic/";
   begin
      if Model'Length >= Prefix'Length
      and then Model (Model'First .. Model'First + Prefix'Length - 1) = Prefix
      then
         return "anthropic";
      else
         return "openai";
      end if;

      end Get_Provider;

   function To_String (Data : Stream_Element_Array) return String is
         Result : String (1 .. Data'Length);
         J      : Natural := 0;
   begin
      for I in Data'Range loop
         J := J + 1;
         Result (J) := Character'Val (Data (I));
      end loop;

      return Result;

   end To_String;

end Common;