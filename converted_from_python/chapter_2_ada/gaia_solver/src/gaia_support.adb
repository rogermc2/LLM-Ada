
--  with Ada.Directories;
with Ada.Strings.Fixed; use Ada.Strings.Fixed;
with Ada.Strings.Maps.Constants; use Ada.Strings.Maps.Constants;
with Ada.Text_IO; use Ada.Text_IO;

package body GAIA_Support is

   --  function Evaluate_Gaia_Single (Problem : Problem_Record;
   --       Model   : Unbounded_String) return Result_Record is
   --    Result : Result_Record;
   --  begin
   --    return Result;

   --  end Evaluate_Gaia_Single;

   function Get_Provider (Model : Unbounded_String) return Unbounded_String is
      Pos : constant Natural :=
         Index (Source => To_String (Model), Set => Letter_Set);
   begin
      Put_Line ("Get_Provider Pos: " & Integer'Image (Pos));
      Put_Line ("Get_Provider Model: " & To_String (Model));
      if Pos > 9 and then Unbounded_Slice (Model, Pos, Pos + 9) =
         To_Unbounded_String ("anthropic/")
      then
         return To_Unbounded_String ("anthropic");
      else
         return To_Unbounded_String ("openai");
      end if;

   exception
      when others =>
         Put_Line ("Get_Provider Pos: " & Integer'Image (Pos));
         raise;

   end Get_Provider;

   --  procedure Delete_If_Exists (Path : String) is
   --  begin
   --    if Ada.Directories.Exists (Path) then
   --       Ada.Directories.Delete_File (Path);
   --    end if;
   --  end Delete_If_Exists;

   function Read_File (Path : String) return String is
      File   : Ada.Text_IO.File_Type;
      Buffer : Unbounded_String;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         Append (Buffer, Ada.Text_IO.Get_Line (File));
         if not Ada.Text_IO.End_Of_File (File) then
            Append (Buffer, ASCII.LF);
         end if;
      end loop;
      Ada.Text_IO.Close (File);
      return To_String (Buffer);

   exception
      when others =>
         if Ada.Text_IO.Is_Open (File) then
            Ada.Text_IO.Close (File);
         end if;
         raise;

   end Read_File;

   procedure Write_File (Path : String; Content : String) is
      File : Ada.Text_IO.File_Type;
   begin
      Ada.Text_IO.Create (File, Ada.Text_IO.Out_File, Path);
      Ada.Text_IO.Put (File, Content);
      Ada.Text_IO.Close (File);
   end Write_File;

end GAIA_Support;