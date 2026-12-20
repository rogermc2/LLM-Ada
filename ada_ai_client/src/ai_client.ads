with Ada.Strings.Unbounded;

package AI_Client is
   use Ada.Strings.Unbounded;

   AI_Error : exception;

   type Client is tagged private;

   function Create
     (Endpoint : String := "http://localhost:11434/v1/chat/completions";
      Model    : String := "llama3.2";
      API_Key  : String := "ollama") return Client;

   --  Escapes special JSON characters
   --  (", \, newline, carriage return, tab, control chars)
   function Escape_JSON (Text : String) return String;

   --  Sends a single user prompt (with optional system instruction)
   --  and returns the reply
   function Chat
     (Self          : Client;
      User_Prompt   : String;
      System_Prompt : String := "") return String;

   --  Low-level helper to POST a raw JSON payload and
   --  return the HTTP response body
   function Post_JSON
     (Self         : Client;
      JSON_Payload : String) return String;

private
   type Client is tagged record
      Endpoint : Unbounded_String;
      Model    : Unbounded_String;
      API_Key  : Unbounded_String;
   end record;

end AI_Client;
