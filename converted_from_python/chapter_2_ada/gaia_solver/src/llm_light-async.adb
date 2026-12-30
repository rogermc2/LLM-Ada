
with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Exceptions;
with Ada.Streams.Stream_IO;
with Ada.Unchecked_Deallocation;

with GNAT.OS_Lib;
with GNATCOLL.JSON; use GNATCOLL.JSON;

package body LLM_Light.Async is

   type Response_Access is access Model_Response;

   procedure Free_Response is new Ada.Unchecked_Deallocation
     (Object => Model_Response,
      Name   => Response_Access);

   protected type Result_Box is
      procedure Store_Success (Res : Response_Access);
      procedure Store_Failure (Msg : String);
      function Finished return Boolean;
      entry Wait_Ready
        (Res : out Response_Access;
         Err : out Unbounded_String;
         Ok  : out Boolean);
   private
      Done   : Boolean          := False;
      Passed : Boolean          := False;
      Value  : Response_Access  := null;
      Error  : Unbounded_String := Null_Unbounded_String;
   end Result_Box;

   protected body Result_Box is
      procedure Store_Success (Res : Response_Access) is
      begin
         Value  := Res;
         Passed := True;
         Done   := True;
      end Store_Success;

      procedure Store_Failure (Msg : String) is
      begin
         Error  := To_Unbounded_String (Msg);
         Passed := False;
         Done   := True;
      end Store_Failure;

      function Finished return Boolean is
      begin
         return Done;
      end Finished;

      entry Wait_Ready
        (Res : out Response_Access;
         Err : out Unbounded_String;
         Ok  : out Boolean) when Done
      is
      begin
         Res := Value;
         Err := Error;
         Ok  := Passed;
      end Wait_Ready;
   end Result_Box;

   type Message_Array_Access is access Chat_Message_Array;

   procedure Free_Messages is new Ada.Unchecked_Deallocation
     (Object => Chat_Message_Array,
      Name   => Message_Array_Access);

   type Shared_State is record
      Box         : Result_Box;
      Model       : Unbounded_String;
      Endpoint    : Unbounded_String;
      Messages    : Message_Array_Access := null;
      Max_Retries : Natural := 2;
   end record;

   procedure Free_State is new Ada.Unchecked_Deallocation
     (Object => Shared_State,
      Name   => Shared_State_Access);

   task type Worker_Task (State : Shared_State_Access);

   procedure Free_Worker is new Ada.Unchecked_Deallocation
     (Object => Worker_Task,
      Name   => Worker_Access);

   procedure Write_File (Path : String; Content : String) is
      use Ada.Streams.Stream_IO;
      F : File_Type;
   begin
      Create (F, Out_File, Path);
      String'Write (Stream (F), Content);
      Close (F);
   end Write_File;

   function Read_File (Path : String) return String is
      use Ada.Streams.Stream_IO;
      F    : File_Type;
      Size : Natural;
   begin
      Open (F, In_File, Path);
      Size := Natural (Ada.Streams.Stream_IO.Size (F));
      declare
         Buf : String (1 .. Size);
      begin
         if Size > 0 then
            String'Read (Stream (F), Buf);
         end if;
         Close (F);
         return Buf;
      end;
   end Read_File;

   procedure Safe_Delete (Path : String) is
   begin
      if Ada.Directories.Exists (Path) then
         Ada.Directories.Delete_File (Path);
      end if;
   exception
      when others =>
         null;
   end Safe_Delete;

   function Build_Payload
     (Model    : String;
      Messages : Chat_Message_Array) return String
   is
      Root : constant JSON_Value := Create_Object;
      Arr  : JSON_Array          := Empty_Array;
   begin
      Root.Set_Field ("model", Model);
      for M of Messages loop
         declare
            Obj : constant JSON_Value := Create_Object;
         begin
            Obj.Set_Field ("role", To_String (M.Role));
            Obj.Set_Field ("content", To_String (M.Content));
            Append (Arr, Obj);
         end;
      end loop;
      Root.Set_Field ("messages", Arr);
      return Write (Root, Compact => True);
   end Build_Payload;

   function Parse_Response
     (Raw_JSON       : String;
      Fallback_Model : String) return Response_Access
   is
      Root : constant JSON_Value := Read (Raw_JSON);
   begin
      if Root.Has_Field ("error") then
         declare
            Err_Val : constant JSON_Value := Root.Get ("error");
         begin
            if Err_Val.Kind = JSON_Object_Type
              and then Err_Val.Has_Field ("message")
            then
               raise Program_Error with String'(Err_Val.Get ("message"));
            end if;
            raise Program_Error with Write (Err_Val, Compact => True);
         end;
      end if;

      if not Root.Has_Field ("choices") then
         raise Program_Error with "JSON response missing 'choices'";
      end if;

      declare
         Arr   : constant JSON_Array := Root.Get ("choices");
         Count : constant Natural    := Length (Arr);
         Res   : constant Response_Access := new Model_Response;
         --   new Model_Response (Choice_Count => Count);
      begin
         if Root.Has_Field ("model") then
            Res.Model := To_Unbounded_String (String'(Root.Get ("model")));
         else
            Res.Model := To_Unbounded_String (Fallback_Model);
         end if;

         for I in 1 .. Count loop
            declare
               Item : constant JSON_Value := Get (Arr, I);
               Msg  : JSON_Value;
            begin
               if Item.Has_Field ("index") then
                  Res.Choices (I).Index :=
                     Natural (Integer'(Item.Get ("index")));
               else
                  Res.Choices (I).Index := I - 1;
               end if;

               if Item.Has_Field ("message") then
                  Msg := Item.Get ("message");
                  if Msg.Has_Field ("role") then
                     Res.Choices (I).Message.Role :=
                       To_Unbounded_String (String'(Msg.Get ("role")));
                  end if;
                  if Msg.Has_Field ("content")
                    and then Msg.Get ("content").Kind = JSON_String_Type
                  then
                     Res.Choices (I).Message.Content :=
                       To_Unbounded_String (String'(Msg.Get ("content")));
                  end if;
               end if;
            end;
         end loop;

         return Res;
      end;
   end Parse_Response;

   task body Worker_Task is
      use GNAT.OS_Lib;
      Curl_Path : GNAT.OS_Lib.String_Access := Locate_Exec_On_Path ("curl");
      Req_FD    : File_Descriptor;
      Req_Name  : Temp_File_Name;
      Resp_FD   : File_Descriptor;
      Resp_Name : Temp_File_Name;
   begin
      if Curl_Path = null then
         State.Box.Store_Failure ("curl executable not found on PATH");
      --    return;
      --  end if;

      elsif not Ada.Environment_Variables.Exists ("OPENAI_API_KEY") then
         GNAT.OS_Lib.Free (Curl_Path);
         State.Box.Store_Failure ("OPENAI_API_KEY is not set");
      --    return;
      --  end if;

      else
         Create_Temp_File (Req_FD, Req_Name);
         Close (Req_FD);
         Create_Temp_File (Resp_FD, Resp_Name);
         Close (Resp_FD);

         declare
            Req_File  : constant String :=
               Req_Name (Req_Name'First .. Req_Name'Last - 1);
            Resp_File : constant String :=
               Resp_Name (Resp_Name'First .. Resp_Name'Last - 1);
            API_Key   : constant String :=
               Ada.Environment_Variables.Value ("OPENAI_API_KEY");
            Payload   : constant String :=
            Build_Payload (To_String (State.Model), State.Messages.all);
            Success   : Boolean := False;
         begin
            Write_File (Req_File, Payload);

            for Attempt in 0 .. State.Max_Retries loop
               declare
                  Args : GNAT.OS_Lib.Argument_List :=
                  (1 => new String'("-sS"),
                     2 => new String'("-X"),
                     3 => new String'("POST"),
                     4 => new String'(To_String (State.Endpoint)),
                     5 => new String'("-H"),
                     6 => new String'("Content-Type: application/json"),
                     7 => new String'("-H"),
                     8 => new String'("Authorization: Bearer " & API_Key),
                     9 => new String'("--data-binary"),
                     10 => new String'("@" & Req_File),
                     11 => new String'("-o"),
                     12 => new String'(Resp_File));
               begin
                  GNAT.OS_Lib.Spawn (Curl_Path.all, Args, Success);
                  for A of Args loop
                     GNAT.OS_Lib.Free (A);
                  end loop;
               end;

               exit when Success;
               if Attempt < State.Max_Retries then
                  delay 0.5 * Duration (Attempt + 1);
               end if;
            end loop;

            if not Success then
               Safe_Delete (Req_File);
               Safe_Delete (Resp_File);
               GNAT.OS_Lib.Free (Curl_Path);
               State.Box.Store_Failure ("curl request failed after retries");
            else
               declare
                  Raw : constant String := Read_File (Resp_File);
                  Res : constant Response_Access :=
                  Parse_Response (Raw, To_String (State.Model));
               begin
                  Safe_Delete (Req_File);
                  Safe_Delete (Resp_File);
                  GNAT.OS_Lib.Free (Curl_Path);
                  State.Box.Store_Success (Res);
               end;
            end if;
         end;
      end if;

   exception
      when E : others =>
         GNAT.OS_Lib.Free (Curl_Path);
         State.Box.Store_Failure (Ada.Exceptions.Exception_Information (E));

   end Worker_Task;

   function Make_Message
     (Role    : String;
      Content : String) return Chat_Message
   is
   begin
      return
        (Role    => To_Unbounded_String (Role),
         Content => To_Unbounded_String (Content));
   end Make_Message;

   function Acompletion
     (Model       : String;
      Messages    : Chat_Message_Array;
      Endpoint    : String  := "https://openai.com";
      Max_Retries : Natural := 2) return Completion_Future
   is
      State : constant Shared_State_Access := new Shared_State;
   begin
      State.Model       := To_Unbounded_String (Model);
      State.Endpoint    := To_Unbounded_String (Endpoint);
      State.Messages    := new Chat_Message_Array'(Messages);
      State.Max_Retries := Max_Retries;
      return (State => State, Worker => new Worker_Task (State));
   end Acompletion;

   function Is_Done (Item : Completion_Future) return Boolean is
   begin
      return Item.State /= null and then Item.State.Box.Finished;
   end Is_Done;

   function Await (Item : in out Completion_Future) return Model_Response is
      Res : Response_Access;
      Err : Unbounded_String;
      Ok  : Boolean;
   begin
      if Item.State = null then
         raise Program_Error with
            "Completion_Future is empty or already freed";
      end if;

      Item.State.Box.Wait_Ready (Res, Err, Ok);
      if not Ok then
         raise Program_Error with To_String (Err);
      end if;

      declare
         Copy : constant Model_Response := Res.all;
      begin
         Free_Response (Res);
         return Copy;
      end;
   end Await;

   procedure Free (Item : in out Completion_Future) is
   begin
      if Item.State /= null then
         while not Item.State.Box.Finished loop
            delay 0.01;
         end loop;
         Free_Messages (Item.State.Messages);
         Free_Worker (Item.Worker);
         Free_State (Item.State);
      end if;
   end Free;

   function Parse_Response (Raw_JSON : String) return Model_Response is
      Result : Model_Response;
      Parsed : constant Read_Result := Read (Raw_JSON);
      Root   : JSON_Value;
      --  Arr    : JSON_Array;
   begin
      if Parsed.Success then
      --    return Result;
      --  end if;
         Root := Parsed.Value;
         --  if Root.Kind /= JSON_Object_Type and then
         if Root.Kind = JSON_Object_Type and then
         --    return Result;
         --  end if;
         --  if
            Has_Field (Root, "id") and then
               Get (Root, "id").Kind = JSON_String_Type
         then
            --  Result.Id := To_Unbounded_String (String'(Get (Root, "id")));
               Result.Id := Get (Root, "id");
         end if;
      end if;

      return Result;

   end Parse_Response;

   function Read_Reply (Job : in out Completion_Future)
      return Unbounded_String is
      use Ada.Containers;
      Message  : Unbounded_String;
   begin
      declare
         Response : constant Model_Response := Await (Job);
      begin
         if Response.Choices.Length > 0 then
            Message := Response.Choices.First_Element.Message.Content;
         else
            Message := To_Unbounded_String ("No choices returned.");
         end if;
      end;

      Free (Job);

      return Message;

   exception
      when others => Free (Job);
         raise;

   end Read_Reply;

end LLM_Light.Async;
