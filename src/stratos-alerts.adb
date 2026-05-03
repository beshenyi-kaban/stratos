with Ada.Containers.Hashed_Maps;
with Ada.Containers.Vectors;
with Ada.Strings.Hash;
with Ada.Strings.Fixed;

package body Stratos.Alerts is

   ------------------------------------------------------------------
   --  Handler registry
   ------------------------------------------------------------------

   package Handler_Vec is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Alert_Handler);

   Handlers : Handler_Vec.Vector;

   procedure Register (H : Alert_Handler) is
   begin
      Handlers.Append (H);
   end Register;

   procedure Fanout (A : Alert) is
   begin
      for H of Handlers loop
         H (A);
      end loop;
   end Fanout;

   ------------------------------------------------------------------
   --  Pair deduplication
   --
   --  We key on the concatenation of the two track ids. While a pair
   --  has an outstanding alert the same conflict will not re-emit.
   ------------------------------------------------------------------

   package Pair_Map is new Ada.Containers.Hashed_Maps
     (Key_Type        => String,
      Element_Type    => Stratos.Conflict.Severity,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=",
      "="             => Stratos.Conflict."=");

   Active : Pair_Map.Map;

   function Pair_Key (A, B : Track_Id) return String is
     (Track_Id'Image (A) & "/" & Track_Id'Image (B));

   ------------------------------------------------------------------

   procedure Build_Message
     (Buf : in out String; Len : out Natural; Text : String)
   is
      use Ada.Strings.Fixed;
      N : constant Natural := Natural'Min (Text'Length, Buf'Length);
   begin
      Buf (Buf'First .. Buf'First + N - 1) := Text (Text'First .. Text'First + N - 1);
      if N < Buf'Length then
         Buf (Buf'First + N .. Buf'Last) := (others => ' ');
      end if;
      Len := N;
   end Build_Message;

   ------------------------------------------------------------------

   procedure Submit (C : Stratos.Conflict.Pair_Conflict) is
      Key  : constant String := Pair_Key (C.A, C.B);
      Prev : Pair_Map.Cursor;
      A    : Alert;
   begin
      Prev := Active.Find (Key);
      if Pair_Map.Has_Element (Prev) then
         --  Already alerted for this pair. Upgrade severity if needed.
         if C.Level > Pair_Map.Element (Prev) then
            Active.Replace_Element (Prev, C.Level);
            A.Kind := Conflict_Pair;
            A.A := C.A; A.B := C.B;
            A.Severity := C.Level;
            Build_Message (A.Message, A.Msg_Len, "STCA upgrade");
            Fanout (A);
         end if;
         return;
      end if;

      Active.Insert (Key, C.Level);
      A.Kind := Conflict_Pair;
      A.A := C.A; A.B := C.B;
      A.Severity := C.Level;
      Build_Message (A.Message, A.Msg_Len, "STCA");
      Fanout (A);
   end Submit;

   ------------------------------------------------------------------

   procedure Notify_Emergency (T : Track_Id; S : Squawk_Code) is
      A : Alert;
   begin
      A.Kind := Emergency_Squawk;
      A.A := T; A.B := No_Track;
      A.Squawk := S;
      --  ICAO Annex 10 priority order: 7500 (unlawful interference)
      --  takes precedence, then 7700 (general emergency), then 7600
      --  (radio failure).
      if S = 8#7500# then
         A.Severity := Stratos.Conflict.Warning;
         Build_Message (A.Message, A.Msg_Len, "HIJACK");
      elsif S = 8#7700# then
         A.Severity := Stratos.Conflict.Warning;
         Build_Message (A.Message, A.Msg_Len, "EMERGENCY");
      else
         A.Severity := Stratos.Conflict.Caution;
         Build_Message (A.Message, A.Msg_Len, "RADIO FAIL");
      end if;
      Fanout (A);
   end Notify_Emergency;

   ------------------------------------------------------------------

   procedure Sweep is
   begin
      --  Conservative: clear all dedup state once per cycle. The next
      --  Evaluate pass will re-insert any still-active conflicts.
      Active.Clear;
   end Sweep;

end Stratos.Alerts;
