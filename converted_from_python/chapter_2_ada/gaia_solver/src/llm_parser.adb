
   package body Llm_Parser is

      function Parse_Response (Self : Llm_Client; Response : Api_Response)
        return Llm_Response is
         Choice        : constant Choice_Source := Response.Choices.First_Element;
         Content_Items : Content_Vectors.Vector;
      begin
         if Length (Choice.Message.Content) > 0 then
            Content_Items.Append
              ((Kind    => Message_Item,
                Role    => To_Unbounded_String ("assistant"),
                Content => Choice.Message.Content));
         end if;

         if not Choice.Message.Tool_Calls.Is_Empty then
            for Tc of Choice.Message.Tool_Calls loop
               Content_Items.Append
                 ((Kind         => Tool_Call_Item,
                   Tool_Call_Id => Tc.Id,
                   Name         => Tc.Function_Name,
                   Arguments    => Json_Loads (To_String (Tc.Function_Arguments))));
            end loop;
         end if;

         return
           (Content       => Content_Items,
            Input_Tokens  => Response.Usage.Prompt_Tokens,
            Output_Tokens => Response.Usage.Completion_Tokens);

      end Parse_Response;

   end Llm_Parser;
