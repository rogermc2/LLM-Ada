
with Ada.Streams; use Ada.Streams;

package body Common is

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