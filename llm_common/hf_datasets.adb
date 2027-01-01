
with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Streams.Stream_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO;

with GNAT.OS_Lib;
with GNAT.Strings;

package body HF_Datasets is

   function Image (Value : Natural) return String is
   begin
      return Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Left);
   end Image;

   function URL_Encode (Text : String) return String is
      Hex    : constant String := "0123456789ABCDEF";
      Result : Unbounded_String;
      Code   : Natural;
   begin
      for Ch of Text loop
         case Ch is
            when 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9'
               | '-' | '_' | '.' | '~' =>
               Append (Result, Ch);
            when others =>
               Code := Character'Pos (Ch);
               Append (Result, '%');
               Append (Result, Hex (Code / 16 + 1));
               Append (Result, Hex (Code mod 16 + 1));
         end case;
      end loop;
      return To_String (Result);
   end URL_Encode;

   function Read_File (Path : String) return String is
      use Ada.Streams;
      use Ada.Streams.Stream_IO;

      File   : File_Type;
      Size   : Natural;
      Buffer : String_Access := null;
   begin
      Open (File, In_File, Path);
      Size := Natural (Ada.Streams.Stream_IO.Size (File));

      declare
         Raw  : Stream_Element_Array (1 .. Stream_Element_Offset (Size));
         Last : Stream_Element_Offset;
         Text : String (1 .. Size);
      begin
         if Size > 0 then
            Read (File, Raw, Last);
            for I in 1 .. Size loop
               Text (I) := Character'Val (Raw (Stream_Element_Offset (I)));
            end loop;
         end if;
         Close (File);
         return Text;
      end;
   exception
      when others =>
         if Is_Open (File) then
            Close (File);
         end if;
         Free (Buffer);
         raise;

   end Read_File;

   function Load_Dataset
      (Name   : String;
       Config : String   := "default";
       Split  : String   := "train";
       Offset : Natural  := 0;
       Length : Positive := 100) return Dataset
   is
      use GNAT.OS_Lib;

      Slice_Len : constant Positive := Positive'Min (Length, 100);
      URL       : constant String :=
         "https://datasets-server.huggingface.co/rows"
         & "?dataset=" & URL_Encode (Name)
         & "&config="  & URL_Encode (Config)
         & "&split="   & URL_Encode (Split)
         & "&offset="  & Image (Offset)
         & "&length="  & Image (Slice_Len);

      Curl_Path : GNAT.Strings.String_Access := Locate_Exec_On_Path ("curl");
      Temp_FD   : File_Descriptor;
      Temp_Name : Temp_File_Name;
      Success   : Boolean := False;
      Has_Token : constant Boolean :=
         Ada.Environment_Variables.Exists ("HF_TOKEN");
      Result    : Dataset;
   begin
      if Curl_Path = null then
         raise Dataset_Error with "curl not found on PATH";
      end if;
   
      Ada.Text_IO.Put_Line ("HF_TOKEN present: " & Boolean'Image (Has_Token));

      Create_Temp_File (Temp_FD, Temp_Name);
      Close (Temp_FD);

      declare
         Out_Path : constant String :=
            Temp_Name (Temp_Name'First .. Temp_Name'Last - 1);
         Auth_Hdr : constant String :=
            (if Has_Token
             then "Authorization: Bearer "
                  & Ada.Environment_Variables.Value ("HF_TOKEN")
             else "");
         Args_With_Auth : Argument_List :=
            (new String'("-fsSL"),
             new String'("-H"),
             new String'(Auth_Hdr),
             new String'("-o"),
             new String'(Out_Path),
             new String'(URL));
         Args_No_Auth : Argument_List :=
            (new String'("-fsSL"),
             new String'("-o"),
             new String'(Out_Path),
             new String'(URL));
      begin
         if Has_Token then
            Spawn (Curl_Path.all, Args_With_Auth, Success);
         else
            Ada.Text_IO.Put_Line ("Load_Dataset Has_Token: " &
             Boolean'Image (Has_Token));
            Spawn (Curl_Path.all, Args_No_Auth, Success);
         end if;

         for A of Args_With_Auth loop
            Free (A);
         end loop;
         for A of Args_No_Auth loop
            Free (A);
         end loop;
         Free (Curl_Path);

         if not Success then
            if Ada.Directories.Exists (Out_Path) then
               Ada.Directories.Delete_File (Out_Path);
            end if;
            raise Dataset_Error with "HTTP request failed for " & URL;
         end if;

         declare
            Payload : constant String := Read_File (Out_Path);
            Root    : constant JSON_Value := Read (Payload);
            Rows    : JSON_Array;
            Item    : JSON_Value;
         begin
            if Ada.Directories.Exists (Out_Path) then
               Ada.Directories.Delete_File (Out_Path);
            end if;

            if Has_Field (Root, "error") then
               raise Dataset_Error with String'(Get (Root, "error"));
            end if;

            Result.Name   := To_Unbounded_String (Name);
            Result.Config := To_Unbounded_String (Config);
            Result.Split  := To_Unbounded_String (Split);

            if Has_Field (Root, "features") then
               Result.Features := Get (Root, "features");
            end if;

            if Has_Field (Root, "rows") then
               Rows := Get (Root, "rows");
               for I in 1 .. GNATCOLL.JSON.Length (Rows) loop
                  Item := Array_Element (Rows, I);
                  Result.Rows.Append
                     (Row_Entry'
                        (Row_Idx => Get (Item, "row_idx"),
                         Data    => Get (Item, "row")));
               end loop;
            end if;
         end;
      end;

      return Result;

   exception
      when others =>
         Ada.Text_IO.Put_Line ("Load_Dataset failed");
         raise;
         return Result;

   end Load_Dataset;

   function Get_Field
      (Item  : Row_Entry;
       Field : String) return String
   is
      Val : JSON_Value;
   begin
      if not Has_Field (Item.Data, Field) then
         return "";
      end if;

      Val := Get (Item.Data, Field);
      if Kind (Val) = JSON_String_Type then
         return Get (Val);
      else
         return Write (Val);
      end if;

   end Get_Field;

end HF_Datasets;
