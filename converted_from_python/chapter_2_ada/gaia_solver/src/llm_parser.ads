
--  Listing 4.13 Parsing the LLM API’s response
with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Containers.Vectors; 

package Llm_Parser is

   -- Dependency shapes inferred from how the Python code reads the API response.
   -- The real API client types were not shown and must be substituted.

   type Tool_Call_Source is record
      Id                 : Unbounded_String;
      Function_Name      : Unbounded_String;
      Function_Arguments : Unbounded_String;  -- JSON text, as in tc.function.arguments
   end record;

   package Tool_Call_Source_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Tool_Call_Source);

   type Message_Source is record
      Content    : Unbounded_String;  -- empty string plays the role of a falsy value
      Tool_Calls : Tool_Call_Source_Vectors.Vector;  -- empty vector plays the role of None/[]
   end record;

   type Choice_Source is record
      Message : Message_Source;
   end record;

   package Choice_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Choice_Source);

   type Usage_Source is record
      Prompt_Tokens     : Natural;
      Completion_Tokens : Natural;
   end record;

   type Api_Response is record
      Choices : Choice_Vectors.Vector;
      Usage   : Usage_Source;
   end record;

   -- Generic package: JSON type, JSON parser and client type are supplied by the user
   -- (Python's json module and the owning class were not shown).
   generic
      type Json_Value is private;
      with function Json_Loads (Text : String) return Json_Value;
      type Llm_Client is limited private;
   package Llm_Parse_Package is

      type Item_Kind is (Message_Item, Tool_Call_Item);

      -- Corresponds to Message(...) and ToolCall(...) in content_items
      type Content_Item (Kind : Item_Kind := Message_Item) is record
         case Kind is
            when Message_Item =>
               Role    : Unbounded_String;
               Content : Unbounded_String;
            when Tool_Call_Item =>
               Tool_Call_Id : Unbounded_String;
               Name         : Unbounded_String;
               Arguments    : Json_Value;
         end case;
      end record;

      package Content_Vectors is new Ada.Containers.Vectors
        (Index_Type => Positive, Element_Type => Content_Item);

      -- Corresponds to LlmResponse(content=..., usage_metadata={...})
      type Llm_Response is record
         Content       : Content_Vectors.Vector;
         Input_Tokens  : Natural;
         Output_Tokens : Natural;
      end record;

      function Parse_Response (Self     : Llm_Client;
         Response : Api_Response) return Llm_Response;
   end Llm_Parse_Package;

end Llm_Parser;