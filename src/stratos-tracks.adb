with Ada.Calendar;          use Ada.Calendar;
with Ada.Unchecked_Deallocation;
with Stratos.Config;
with Stratos.Kalman;
with Stratos.Alerts;
with Stratos.Logging;

package body Stratos.Tracks is

   --  We maintain a fixed-capacity array of slots. A slot is "live" when
   --  Used = True. Track_Id is the slot index; ids are not recycled
   --  while a track is live.

   type Slot is record
      Used   : Boolean := False;
      State  : Track_State;
      Filter : Stratos.Kalman.Filter_Access;
   end record;

   type Slot_Array is array (Positive range <>) of Slot;
   type Slot_Array_Access is access Slot_Array;

   procedure Free is new Ada.Unchecked_Deallocation
     (Stratos.Kalman.Filter_Type, Stratos.Kalman.Filter_Access);

   --  Protected store. All mutating operations serialise through here
   --  so the library is safe to call from multiple input feeds.
   protected Store is
      procedure Init;
      procedure Insert
        (P : Plot; Id : out Track_Id);
      procedure Update_Existing
        (Id : Track_Id; P : Plot; Was_Emergency : out Boolean);
      procedure Drop (Id : Track_Id);
      procedure Sweep_Old (Cutoff : Time_Of_Day);
      function  Find_By_Address (A : ICAO_Address) return Track_Id;
      function  Find_Nearest    (P : Plot; Gate_M : Float) return Track_Id;
      function  Live_Count return Natural;
      function  All_Live  return Track_Array;
   private
      Slots : Slot_Array_Access;
      Live  : Natural := 0;
      Init_Done : Boolean := False;
   end Store;

   ------------------------------------------------------------------

   protected body Store is

      procedure Init is
      begin
         if Init_Done then
            return;
         end if;
         Slots := new Slot_Array (1 .. Stratos.Config.Tracks_Capacity);
         Init_Done := True;
      end Init;

      ------------------------------------------------------------

      function Find_By_Address (A : ICAO_Address) return Track_Id is
      begin
         if A = 0 then
            return No_Track;
         end if;
         for I in Slots'Range loop
            if Slots (I).Used
              and then Slots (I).State.Last_Plot.Has_Mode_S
              and then Slots (I).State.Last_Plot.Address = A
            then
               return Track_Id (I);
            end if;
         end loop;
         return No_Track;
      end Find_By_Address;

      ------------------------------------------------------------

      function Find_Nearest (P : Plot; Gate_M : Float) return Track_Id is
         use Stratos.Geo;
         Best    : Track_Id := No_Track;
         Best_D  : Float    := Gate_M;
         D       : Float;
      begin
         for I in Slots'Range loop
            if Slots (I).Used then
               D := Great_Circle_M
                      (Slots (I).State.Last_Plot.Position, P.Position);
               if D < Best_D then
                  Best_D := D;
                  Best   := Track_Id (I);
               end if;
            end if;
         end loop;
         return Best;
      end Find_Nearest;

      ------------------------------------------------------------

      procedure Insert (P : Plot; Id : out Track_Id) is
      begin
         for I in Slots'Range loop
            if not Slots (I).Used then
               Slots (I).Used   := True;
               Slots (I).Filter := new Stratos.Kalman.Filter_Type;
               Stratos.Kalman.Initialise (Slots (I).Filter.all, P);
               Slots (I).State :=
                 (Id            => Track_Id (I),
                  Last_Plot     => P,
                  X | Y | Z     => 0.0,
                  Vx | Vy | Vz  => 0.0,
                  Last_Updated  => P.Time,
                  Updates       => 1,
                  Squawk        => P.Squawk,
                  Emergency     =>
                     P.Squawk = 8#7500# or else
                     P.Squawk = 8#7600# or else
                     P.Squawk = 8#7700#);
               Live := Live + 1;
               Id := Track_Id (I);
               return;
            end if;
         end loop;
         --  No free slot. Caller will see the sentinel.
         Id := No_Track;
      end Insert;

      ------------------------------------------------------------

      procedure Update_Existing
        (Id : Track_Id; P : Plot; Was_Emergency : out Boolean)
      is
         I : constant Positive := Positive (Id);
      begin
         if not Slots (I).Used then
            raise Stale_Track;
         end if;
         Stratos.Kalman.Step (Slots (I).Filter.all, P);
         declare
            S : Track_State renames Slots (I).State;
         begin
            S.Last_Plot    := P;
            S.Last_Updated := P.Time;
            S.Updates      := S.Updates + 1;
            S.Squawk       := P.Squawk;
            Was_Emergency  := S.Emergency;
            S.Emergency    :=
              P.Squawk = 8#7500# or else
              P.Squawk = 8#7600# or else
              P.Squawk = 8#7700#;
            Stratos.Kalman.Read_State
              (Slots (I).Filter.all,
               S.X, S.Y, S.Z, S.Vx, S.Vy, S.Vz);
         end;
      end Update_Existing;

      ------------------------------------------------------------

      procedure Drop (Id : Track_Id) is
         I : constant Positive := Positive (Id);
      begin
         if not Slots (I).Used then
            return;
         end if;
         Free (Slots (I).Filter);
         Slots (I).Used := False;
         Slots (I).Filter := null;
         Live := Live - 1;
      end Drop;

      ------------------------------------------------------------

      procedure Sweep_Old (Cutoff : Time_Of_Day) is
      begin
         for I in Slots'Range loop
            if Slots (I).Used then
               --  Cutoff is "the oldest time we still consider live".
               --  Any track last seen before the cutoff is stale.
               if Slots (I).State.Last_Updated < Cutoff then
                  Free (Slots (I).Filter);
                  Slots (I).Used := False;
                  Live := Live - 1;
               end if;
            end if;
         end loop;
      end Sweep_Old;

      ------------------------------------------------------------

      function Live_Count return Natural is (Live);

      function All_Live return Track_Array is
         Result : Track_Array (1 .. Live);
         K      : Natural := 0;
      begin
         for I in Slots'Range loop
            if Slots (I).Used then
               K := K + 1;
               Result (K) := Slots (I).State;
            end if;
         end loop;
         return Result;
      end All_Live;

   end Store;

   ------------------------------------------------------------------
   --  Public API
   ------------------------------------------------------------------

   procedure Update (P : Plot; Id : out Track_Id) is
      Existing : Track_Id;
      Was_Emerg : Boolean := False;
   begin
      Store.Init;

      if P.Has_Mode_S then
         Existing := Store.Find_By_Address (P.Address);
      else
         --  2 NM correlation gate for primary-only returns.
         Existing := Store.Find_Nearest (P, 2.0 * NM_To_M);
      end if;

      if Existing = No_Track then
         Store.Insert (P, Id);
         Stratos.Logging.Debug ("new track");
      else
         Store.Update_Existing (Existing, P, Was_Emerg);
         Id := Existing;
      end if;

      --  Fire an emergency notification on first observation of a
      --  special-purpose code. Notify outside the protected action so
      --  alert handlers can re-enter the track store if they wish.
      if (P.Squawk = 8#7500# or else P.Squawk = 8#7600#
            or else P.Squawk = 8#7700#)
        and then not Was_Emerg
      then
         Stratos.Alerts.Notify_Emergency (Id, P.Squawk);
      end if;
   end Update;

   procedure Retire (Id : Track_Id) is
   begin
      Store.Drop (Id);
   end Retire;

   procedure Sweep (Now : Time_Of_Day) is
      Cutoff : constant Time_Of_Day :=
        Now - Duration (Stratos.Config.Track_Timeout_S);
   begin
      Store.Sweep_Old (Cutoff);
   end Sweep;

   function Snapshot return Track_Array is (Store.All_Live);

   function Count return Natural is (Store.Live_Count);

end Stratos.Tracks;
