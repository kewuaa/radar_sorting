import struct
from typing import Iterator
from io import BufferedReader
from dataclasses import dataclass


@dataclass(order=False, eq=False)
class PDW:
    """ pulse decription word."""

    id: int
    toa: float
    doa: float
    rf: float
    pw: float
    pa: float

    @staticmethod
    def names() -> list[str]:
        return ["ID", "TOA", "DOA", "RF", "PW", "PA"]
    #enddef

    def values(self) -> list[int|float]:
        return [self.id, self.toa, self.doa, self.rf, self.pw, self.pa]
    #enddef

    def __iter__(self) -> Iterator[tuple[str, int|float]]:
        return zip(
            self.names(),
            self.values()
        )
    #enddef
#endclass


@dataclass(order=False, eq=False)
class Detail:
    """ detail information."""

    min: float
    mean: float
    max: float
    valid_count: int
    valid_list: list[int]

    @staticmethod
    def read(f: BufferedReader) -> "Detail":
        min, mean, max, valid_count, *valid_list = struct.unpack("<3fL32f", f.read(144))
        return Detail(min, mean, max, valid_count, valid_list)
    #enddef
#endclass


@dataclass(order=False, eq=False)
class EDW:
    """ emitter description word."""

    id: int
    rf: Detail
    pri: Detail
    pw: Detail
    doa: float
    pa: float
    used_pdw_count: int
    used_pdw_id: list[int]

    @staticmethod
    def _read_one(f: BufferedReader) -> "EDW":
        radar_id = struct.unpack("<LL", f.read(8))[0]
        rf = Detail.read(f)
        pri = Detail.read(f)
        pw = Detail.read(f)
        doa, pa, *_, used_pdw_count = struct.unpack("<2f2HL", f.read(16)) # skip 2 uint16
        *used_pdw_id, _, _ = struct.unpack(f"<{used_pdw_count}QLL", f.read(used_pdw_count*8 + 8)) # skip 2 uint32
        return EDW(
            radar_id,
            rf,
            pri,
            pw,
            doa,
            pa,
            used_pdw_count,
            used_pdw_id
        )
    #enddef

    @staticmethod
    def read_batch(f: BufferedReader, from_answer: bool = False) -> list["EDW"] | None:
        if f.peek(1) == '':
            return
        #endif
        if not from_answer:
            f.read(32) # skip head
        #endif
        radar_num = struct.unpack("<L", f.read(4))[0]
        radars = [
            EDW._read_one(f)
            for _ in range(radar_num)
        ]
        if from_answer:
            f.read(8) # skip 2 uint32
        else:
            f.read(4) # skip 1 uint32
        #endif
        return radars
    #enddef
#endclass
