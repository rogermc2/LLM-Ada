
--  From Build_an_AI_Agent_(From_Scratch) Listing 2.2 Basic OpenAI API call
with Ada.Environment_Variables;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;

with AWS.Client;
with AWS.Headers;
with AWS.Messages;
with AWS.Response;
with GNATCOLL.JSON; use GNATCOLL.JSON;

with Common; use Common;

package body Basic_Openai_Call is
   --  Converted from Python code:
   --  from openai import OpenAI
   --  client = OpenAI()
   --  response = client.chat.completions.create(
   --  model="gpt-5-mini",
   --  messages=[
   --  {"role": "system", "content": "You are a helpful assistant."},
   --  {"role": "user", "content": "What is the capital of France?"}
   --  ]
   --  )
   --  print(response.choices[0].message.content)

   --  To verify the exact ID string that /v1/chat/completions
   --  expects query Ollama's OpenAI-compatible models endpoint:
   --   curl http://localhost:11434/v1/models

   procedure Chat_Completion is
      Api_Key : constant String :=
         Ada.Environment_Variables.Value ("OPENAI_API_KEY", "ollama");
      Model_Name : constant String :=
         Ada.Environment_Variables.Value
         (Name => "OPENAI_MODEL", Default => "llama3.2");
      System_Msg : constant JSON_Value := Create_Object;
      User_Msg   : constant JSON_Value := Create_Object;
      Request    : constant JSON_Value := Create_Object;
      Messages   : JSON_Array := Empty_Array;
      Headers    : AWS.Headers.List;
      Reply      : AWS.Response.Data;
      Status     : AWS.Messages.Status_Code;
      Reply_Json : JSON_Value;
      Choices    : JSON_Array;
      First      : JSON_Value;
      Message    : JSON_Value := Create_Object;

   begin
      --  Build the messages array
      --  {"role": "system", "content": "You are a helpful assistant."}
      Set_Field (System_Msg, "role", Create ("system"));
      Set_Field (System_Msg, "content",
         Create ("You are a helpful assistant."));

      --  {"role": "user", "content": "What is the capital of France?"}
      Set_Field (User_Msg, "role", Create ("user"));
      Set_Field (User_Msg, "content",
         Create ("What is the capital of France?"));
      Append (Messages, System_Msg);
      Append (Messages, User_Msg);

      --  Build the request body
      --  Set_Field (Request, "model", Create ("gpt-5-mini"));
      Set_Field (Request, "model", Model_Name);
      Set_Field (Request, "messages", Messages);

      --  Set HTTP headers
      --  AWS.Headers.Set.Add
      --  (Headers, "Authorization", "Bearer " & Api_Key);
      Message.Set_Field ("Authorization", "Bearer " & Api_Key);
      Append (Messages, Message);

      --  Send the request
      --  Point URL at local Ollama server
      Reply := AWS.Client.Post
      (URL => "http://localhost:11434/v1/chat/completions",
         Data  => Write (Request, Compact => True),
         Content_Type => "application/json",
         Headers => Headers);
      Put_Line ("Chat_Completion request sent");

      Status := Reply.Status_Code;
      case Status is
         when AWS.Messages.S400 => Put_Line ("Chat_Completion Status: " &
         AWS.Messages.Status_Code'Image (Status) &  " (Client _error)");
         Put_Line ("Is Ollama running? " &
            "If not, start it in Terminal with 'ollama serve'.");
         when AWS.Messages.S401 => Put_Line ("Chat_Completion Status: " &
         AWS.Messages.Status_Code'Image (Status) &  " (Unauthorized)");
         when others => null;
      end case;
      --  Put_Line ("Chat_Completion Status: " &
      --    AWS.Messages.Status_Code'Image (Status));
      --  Parse the response using GNATColl_JSON
      Reply_Json := Read (To_String (AWS.Response.Message_Body (Reply)));

      if Has_Field (Reply_Json, "error") then
         raise Program_Error
         with "Ollama error: " & Write (Get (Reply_Json, "error"),
          Compact => True);
      end if;

      --  choices is a list is that you can request multiple responses with an
      --  n parameter although typically only the first one is used.
      if not Has_Field (Reply_Json, "choices") or else
         Kind (Get (Reply_Json, "choices")) /= JSON_Array_Type
      then
         raise Program_Error
         with "Unexpected reply JSON: " & Write (Reply_Json, Compact => True);
      end if;

      Choices := Get (Reply_Json, "choices");
      First   := Get (Choices, 1);
      Message := Get (First, "message");
      Put_Line ("Received message content:");
      Put_Line ("   " & Get (Message, "content"));

   exception
      when anError : others =>
      Put_Line ("Chat_Completion error: " &
      (Exception_Information (anError)));
      raise;

   end Chat_Completion;

end Basic_Openai_Call;