
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with GNATCOLL.JSON;         use GNATCOLL.JSON;

package HF_Datasets is

   Dataset_Error : exception;

   type Row_Entry is record
      Row_Idx : Natural := 0;
      Data    : JSON_Value := JSON_Null;
   end record;

   package Row_Vectors is new Ada.Containers.Vectors
      (Index_Type   => Natural,
       Element_Type => Row_Entry);

   type Dataset is record
      Name     : Unbounded_String;
      Config   : Unbounded_String;
      Split    : Unbounded_String;
      Features : JSON_Array := Empty_Array;
      Rows     : Row_Vectors.Vector;
   end record;

   function Load_Dataset
      (Name   : String;
       Config : String  := "default";
       Split  : String  := "train";
       Offset : Natural := 0;
       Length : Positive := 100) return Dataset;

   function Get_Field
      (Item  : Row_Entry;
       Field : String) return String;

end HF_Datasets;
