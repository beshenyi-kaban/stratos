with Stratos.Tracks;
with Stratos.Types; use Stratos.Types;

--  Decoder for EUROCONTROL ASTERIX surveillance messages, restricted
--  to CAT048 (monoradar target reports). CAT062 (system tracks) is
--  declared but not yet implemented.
--
--  References:
--    EUROCONTROL-SPEC-0149   ASTERIX overview
--    Part 4 (CAT048) edition 1.27
--
--  Bytes are big-endian on the wire ("network order"), the FSPEC is a
--  variable-length bitfield with FX continuation in the LSB.
package Stratos.Asterix is

   procedure Decode_CAT048
     (Buf : Octet_Array;
      P   : out Stratos.Tracks.Plot;
      Ok  : out Boolean);

end Stratos.Asterix;
