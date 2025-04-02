import struct
from pathlib import Path

from .types import EDW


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

    def read(self) -> AnswerPerBeat | None:
        return EDW.read_batch(self._file, True)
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
