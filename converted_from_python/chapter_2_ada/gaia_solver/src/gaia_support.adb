
with Ada.Directories;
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

   procedure Delete_If_Exists (Path : String) is
   begin
      if Ada.Directories.Exists (Path) then
         Ada.Directories.Delete_File (Path);
      end if;
   end Delete_If_Exists;

   function Parse_Response (Raw_JSON : String) return Model_Response is
      Root     : constant JSON_Value := Read (Raw_JSON);
      Result   : Model_Response;
      Choices  : JSON_Array;
      Entry_V  : JSON_Value;
      Msg_V    : JSON_Value;
      Parsed_C : Choice;
   begin
      if Root.Has_Field ("error") then
         declare
            Err_V : constant JSON_Value := Root.Get ("error");
         begin
            if Err_V.Kind = JSON_Object_Type
              and then Err_V.Has_Field ("message")
            then
               raise Program_Error with String'(Err_V.Get ("message"));
            else
               raise Program_Error with "API returned an error payload";
            end if;
         end;
      end if;

      if Root.Has_Field ("id") then
         Result.Id := To_Unbounded_String (String'(Root.Get ("id")));
      end if;

      if Root.Has_Field ("model") then
         Result.Model := To_Unbounded_String (String'(Root.Get ("model")));
      end if;

      if Root.Has_Field ("created") then
         Result.Created := Root.Get ("created");
      end if;

      if Root.Has_Field ("choices") then
         Choices := Root.Get ("choices");
         for I in 1 .. Length (Choices) loop
            Entry_V  := Get (Choices, I);
            Parsed_C := (others => <>);

            if Entry_V.Has_Field ("index") then
               Parsed_C.Index := Entry_V.Get ("index");
            end if;

            if Entry_V.Has_Field ("finish_reason")
              and then Entry_V.Get ("finish_reason").Kind = JSON_String_Type
            then
               Parsed_C.Finish_Reason :=
                 To_Unbounded_String
                   (String'(Entry_V.Get ("finish_reason")));
            end if;

            if Entry_V.Has_Field ("message") then
               Msg_V := Entry_V.Get ("message");
               if Msg_V.Has_Field ("role") then
                  Parsed_C.Message.Role :=
                    String_To_Role (String'(Msg_V.Get ("role")));
               end if;
               if Msg_V.Has_Field ("content")
                 and then Msg_V.Get ("content").Kind = JSON_String_Type
               then
                  Parsed_C.Message.Content :=
                    To_Unbounded_String (String'(Msg_V.Get ("content")));
               end if;
               if Msg_V.Has_Field ("name")
                 and then Msg_V.Get ("name").Kind = JSON_String_Type
               then
                  Parsed_C.Message.Name :=
                    To_Unbounded_String (String'(Msg_V.Get ("name")));
               end if;
            end if;

            Result.Choices.Append (Parsed_C);
         end loop;
      end if;

      return Result;

   end Parse_Response;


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