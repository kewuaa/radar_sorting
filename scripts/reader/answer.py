import struct
from pathlib import Path
from dataclasses import dataclass


@dataclass(order=False, eq=False)
class Detail:
    """ detail information."""

    min: float
    mean: float
    max: float
    valid_count: int
    valid_list: list[int]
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
#endclass


type AnswerPerBeat = list[EDW]
type Answers = list[AnswerPerBeat]


class Reader:
    """ answer reader."""

    def __init__(self, answer_path: str | Path) -> None:
        if not Path(answer_path).exists():
            raise RuntimeError("invalid answer path")
        #endif
        self._file = open(answer_path, "rb")
        self._read_head()
    #enddef

    def _read_head(self) -> None:
        head = struct.unpack("<HHI8B", self._file.read(16))
        _ = head
    #enddef

    def _read_detail(self) -> Detail:
        min, mean, max, valid_count, *valid_list = struct.unpack("<3fL32f", self._file.read(144))
        return Detail(min, mean, max, valid_count, valid_list)
    #enddef

    def _read_one_radar(self) -> EDW:
        f = self._file
        radar_id = struct.unpack("<LL", f.read(8))[0]
        rf = self._read_detail()
        pri = self._read_detail()
        pw = self._read_detail()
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

    def read(self) -> AnswerPerBeat | None:
        if self._file.peek(1) == '':
            return
        #endif
        radar_num = struct.unpack("<L", self._file.read(4))[0]
        radars = [
            self._read_one_radar()
            for _ in range(radar_num)
        ]
        self._file.read(8) # skip 2 uint32
        return radars
    #enddef

    def read_to_end(self) -> Answers:
        answer = []
        while self._file.peek(1) != b'':
            answer.append(self.read())
        #endwhile
        return answer
    #enddef

    def __del__(self) -> None:
        if hasattr(self, "_file"):
            self._file.close()
        #endif
    #enddef
#endclass


if __name__ == "__main__":
    reader = Reader("data/ANSWER/PC_Competition_Data_1.RadarAnswer")
    answer = reader.read_to_end()
    print(len(answer))
#endif
