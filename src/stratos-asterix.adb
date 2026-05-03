with Ada.Calendar;
with Interfaces; use Interfaces;

package body Stratos.Asterix is

   --  Field-presence indicator (FSPEC) parsing.
   --
   --  Each octet of the FSPEC carries seven data-item-presence bits in
   --  positions 7..1 (MSB-first), and the FX continuation bit in
   --  position 0 (LSB). When FX = 1, another FSPEC octet follows.
   --
   --  The bit numbering here corresponds to the data-item index within
   --  the User Application Profile, starting at 1 for the most
   --  significant bit of the first octet.

   subtype FRN is Positive range 1 .. 28;

   type Bool_Array is array (FRN) of Boolean;

   procedure Parse_FSPEC
     (Buf  : Octet_Array;
      Bits : out Bool_Array;
      Used : out Natural)
   is
      Idx  : Natural := Buf'First;
      Pos  : FRN := 1;
   begin
      Bits := (others => False);
      loop
         exit when Idx > Buf'Last;
         declare
            B : constant U8 := Buf (Idx);
         begin
            for K in 0 .. 6 loop
               if (B and Shift_Left (U8'(1), K + 1)) /= 0 then
                  Bits (Pos) := True;
               end if;
               Pos := Pos + 1;
               exit when Pos > FRN'Last;
            end loop;
            Idx := Idx + 1;
            exit when (B and 16#01#) = 0;
         end;
      end loop;
      Used := Idx - Buf'First;
   end Parse_FSPEC;

   ------------------------------------------------------------------

   function Read_U16 (Buf : Octet_Array; At_Pos : Positive) return U16 is
   begin
      return Shift_Left (U16 (Buf (At_Pos)), 8) or U16 (Buf (At_Pos + 1));
   end Read_U16;

   function Read_I16 (Buf : Octet_Array; At_Pos : Positive) return I16 is
      U : constant U16 := Read_U16 (Buf, At_Pos);
   begin
      return I16 (U);
   end Read_I16;

   ------------------------------------------------------------------
   --  Decode_CAT048
   --
   --  Minimal CAT048 decoder. Recognised data items:
   --    I048/010   Data source identifier        (FRN 1, 2 octets)
   --    I048/140   Time of day                   (FRN 2, 3 octets)
   --    I048/020   Target report descriptor      (FRN 3, 1+ octets, FX)
   --    I048/040   Measured pos in polar coords  (FRN 4, 4 octets)
   --    I048/070   Mode-3/A code                 (FRN 5, 2 octets)
   --    I048/090   Flight level                  (FRN 6, 2 octets)
   --
   --  Higher-numbered items are skipped. The function returns Ok=False
   --  if the message length is inconsistent with the FSPEC.
   ------------------------------------------------------------------
   procedure Decode_CAT048
     (Buf : Octet_Array;
      P   : out Stratos.Tracks.Plot;
      Ok  : out Boolean)
   is
      Bits     : Bool_Array;
      FSPEC_N  : Natural;
      Idx      : Positive;
      Sec_TOD  : Float := 0.0;
      Rho_NM   : Float := 0.0;
      Theta_D  : Float := 0.0;
      FL       : Float := 0.0;
      Sq       : Squawk_Code := 0;
   begin
      Ok := False;
      P := (Time         => Ada.Calendar.Clock,
            Position     => (Lat => 0.0, Lon => 0.0, Alt => 0.0),
            Ground_Speed => 0.0,
            Track_Angle  => 0.0,
            Vertical_Rate => 0.0,
            Squawk       => 0,
            Address      => 0,
            Has_Mode_S   => False);

      if Buf'Length < 4 then
         return;
      end if;

      --  Skip the 3-octet record header (CAT + LEN). The FSPEC begins
      --  at the fourth octet.
      Parse_FSPEC (Buf (Buf'First + 3 .. Buf'Last), Bits, FSPEC_N);
      Idx := Buf'First + 3 + FSPEC_N;

      --  I048/010: Data source identifier (SAC/SIC).
      if Bits (1) then
         Idx := Idx + 2;
      end if;

      --  I048/140: Time of day, LSB = 1/128 s, 24-bit unsigned.
      if Bits (2) then
         declare
            T : constant U32 :=
              Shift_Left (U32 (Buf (Idx    )), 16) or
              Shift_Left (U32 (Buf (Idx + 1)),  8) or
                          U32 (Buf (Idx + 2));
         begin
            Sec_TOD := Float (T) / 128.0;
         end;
         Idx := Idx + 3;
      end if;

      --  I048/020: Target report descriptor; variable length with FX.
      if Bits (3) then
         loop
            exit when (Buf (Idx) and 16#01#) = 0;
            Idx := Idx + 1;
         end loop;
         Idx := Idx + 1;
      end if;

      --  I048/040: Measured polar coords (rho, theta).
      --    rho   = U16 LSB = 1/256 NM
      --    theta = U16 LSB = 360 / 2^15 degrees
      if Bits (4) then
         Rho_NM  := Float (Read_U16 (Buf, Idx))     / 256.0;
         Theta_D := Float (Read_U16 (Buf, Idx + 2))
                    * (360.0 / 2.0 ** 15);
         Idx := Idx + 4;
      end if;

      --  I048/070: Mode-3/A in octal, 12 bits in low nibble + low byte.
      if Bits (5) then
         declare
            W : constant U16 := Read_U16 (Buf, Idx);
         begin
            Sq := Squawk_Code (W and 16#0FFF#);
         end;
         Idx := Idx + 2;
      end if;

      --  I048/090: Flight level, signed 14-bit, LSB = 1/4 FL (= 25 ft).
      if Bits (6) then
         declare
            W : constant U16 := Read_U16 (Buf, Idx) and 16#3FFF#;
         begin
            FL := Float (W) * 0.25;
         end;
         Idx := Idx + 2;
      end if;

      --  We do not currently fold the radar-relative rho/theta back to
      --  absolute lat/lon here; the upstream pipeline performs that
      --  transformation once the radar site is known.
      pragma Unreferenced (Sec_TOD, Rho_NM, Theta_D);
      P.Squawk := Sq;
      P.Position.Alt := Altitude_Ft (FL * 100.0);
      Ok := Idx <= Buf'Last + 1;
   end Decode_CAT048;

end Stratos.Asterix;
