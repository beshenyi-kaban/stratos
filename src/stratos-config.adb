with Ada.Text_IO;
with Ada.Strings.Fixed;
with Ada.Strings.Maps;

package body Stratos.Config is

   Cfg_Lateral   : Float    := 5.0;
   Cfg_Vertical  : Float    := 1000.0;
   Cfg_Lookahead : Float    := 120.0;
   Cfg_Timeout   : Float    := 12.0;
   Cfg_Q_Accel   : Float    := 1.5;
   Cfg_Capacity  : Positive := 4096;

   ------------------------------------------------------------------
   --  Trim ASCII whitespace from both ends of S.
   ------------------------------------------------------------------
   function Trim (S : String) return String is
      use Ada.Strings;
      use Ada.Strings.Fixed;
      Spaces : constant Maps.Character_Set := Maps.To_Set (" " & ASCII.HT);
   begin
      return Trim (S, Spaces, Spaces);
   end Trim;

   ------------------------------------------------------------------

   procedure Apply (Key, Value : String) is
   begin
      if    Key = "sep.lateral_nm"   then Cfg_Lateral   := Float'Value (Value);
      elsif Key = "sep.vertical_ft"  then Cfg_Vertical  := Float'Value (Value);
      elsif Key = "stca.lookahead_s" then Cfg_Lookahead := Float'Value (Value);
      elsif Key = "track.timeout_s"  then Cfg_Timeout   := Float'Value (Value);
      elsif Key = "kalman.q_accel"   then Cfg_Q_Accel   := Float'Value (Value);
      elsif Key = "tracks.capacity"  then Cfg_Capacity  := Positive'Value (Value);
      elsif Key = "log.level"        then null;   --  handled elsewhere
      else
         raise Configuration_Error with "unknown key: " & Key;
      end if;
   exception
      when Constraint_Error =>
         raise Configuration_Error with "bad value for " & Key & ": " & Value;
   end Apply;

   ------------------------------------------------------------------

   procedure Load_File (Path : String) is
      use Ada.Text_IO;
      F : File_Type;
   begin
      Open (F, In_File, Path);
      while not End_Of_File (F) loop
         declare
            Line : constant String := Get_Line (F);
            Eq   : Natural;
         begin
            if Line'Length = 0 or else Line (Line'First) = '#' then
               null;
            else
               Eq := Ada.Strings.Fixed.Index (Line, "=");
               if Eq > 0 then
                  Apply
                    (Trim (Line (Line'First .. Eq - 1)),
                     Trim (Line (Eq + 1 .. Line'Last)));
               end if;
            end if;
         end;
      end loop;
      Close (F);
   end Load_File;

   ------------------------------------------------------------------

   function Sep_Lateral_NM    return Float    is (Cfg_Lateral);
   function Sep_Vertical_Ft   return Float    is (Cfg_Vertical);
   function STCA_Lookahead_S  return Float    is (Cfg_Lookahead);
   function Track_Timeout_S   return Float    is (Cfg_Timeout);
   function Kalman_Q_Accel    return Float    is (Cfg_Q_Accel);
   function Tracks_Capacity   return Positive is (Cfg_Capacity);

end Stratos.Config;
