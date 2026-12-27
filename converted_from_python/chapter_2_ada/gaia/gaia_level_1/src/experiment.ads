
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Strings.Hash;

with Gaia_Types; use Gaia_Types;

package Experiment is

   --  dict[str, str]
   package String_Dicts is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => String,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys =>  "=");
   subtype Dict is String_Dicts.Map;
   function "=" (L, R : String) return Boolean;
   function "=" (L, R : Dict) return Boolean;

   --  list[dict]
   package Dict_Vectors is new Ada.Containers.Vectors
      (Index_Type => Positive, Element_Type => Dict);

   package Results_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      --  Element_Type    => Dict_Vectors.Vector,
      Element_Type    => Result_Vectors.Vector,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys =>  "=",
      "="             => Result_Vectors."=");

   --  list[str]
   package Model_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => String);

   procedure Run_Experiment (Problems : Problem_Vectors.Vector;
   Models : Model_Vectors.Vector; Results : out Results_Maps.Map);

end Experiment;